import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';

class ApiConnectionsScreen extends StatefulWidget {
  const ApiConnectionsScreen({super.key});

  @override
  State<ApiConnectionsScreen> createState() => _ApiConnectionsScreenState();
}

class _ApiConnectionsScreenState extends State<ApiConnectionsScreen> {
  static const Map<String, _DeptTemplate> _templates = {
    'vetting': _DeptTemplate(
      label: 'Vetting Requests',
      description: 'Connect submitted vetting requests and status timeline.',
      endpointLabels: {
        'list': 'List endpoint',
        'detail': 'Detail endpoint',
        'timeline': 'Timeline endpoint',
        'sync': 'Sync changes endpoint',
      },
    ),
    'bids': _DeptTemplate(
      label: 'Live Bids',
      description:
          'Connect live bids, proposal acceptance and project generation APIs.',
      endpointLabels: {
        'list': 'Live bids list endpoint',
        'detail': 'Bid detail endpoint',
        'acceptProposal': 'Accept proposal endpoint',
        'generateProject': 'Generate project endpoint',
      },
    ),
    'vendors': _DeptTemplate(
      label: 'Vendors & KYC',
      description:
          'Connect vendor onboarding, KYC verification and profile APIs.',
      endpointLabels: {
        'list': 'Vendors list endpoint',
        'profile': 'Vendor profile endpoint',
        'kyc': 'KYC endpoint',
        'onboarding': 'Onboarding endpoint',
      },
    ),
    'support': _DeptTemplate(
      label: 'Support Messaging',
      description: 'Connect conversations, messages and unread counters.',
      endpointLabels: {
        'conversations': 'Conversations endpoint',
        'messages': 'Messages endpoint',
        'sendMessage': 'Send message endpoint',
        'unreadCount': 'Unread count endpoint',
      },
    ),
  };

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _baseUrlCtrl = TextEditingController();
  final TextEditingController _authValueCtrl = TextEditingController();
  final TextEditingController _workspaceCtrl = TextEditingController();
  final TextEditingController _healthPathCtrl = TextEditingController(
    text: '/health',
  );
  final TextEditingController _websocketUrlCtrl = TextEditingController();
  final TextEditingController _webhookSecretCtrl = TextEditingController();
  final TextEditingController _headersCtrl = TextEditingController();
  final Map<String, TextEditingController> _endpointCtrls = {};

  bool _enabled = false;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String _selectedDept = _templates.keys.first;
  String _authType = 'bearer';
  String _realtimeType = 'none';
  String? _lastTestResult;
  String? _lastSavedAtText;
  Set<String> _viewerRoles = const <String>{};

  /// Latest probe per department key (`vetting`, `bids`, …).
  final Map<String, _DeptConnectivity> _connectivity = {};
  bool _connectivityLoading = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadViewerRoles());
    _loadConfig();
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _authValueCtrl.dispose();
    _workspaceCtrl.dispose();
    _healthPathCtrl.dispose();
    _websocketUrlCtrl.dispose();
    _webhookSecretCtrl.dispose();
    _headersCtrl.dispose();
    for (final c in _endpointCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final template = _templates[_selectedDept]!;
    setState(() {
      _loading = true;
      _lastTestResult = null;
    });
    try {
      _logFirestoreEvent(
        'firestore_query_start',
        department: _selectedDept,
        operation: 'load_department_config',
        documentPath: 'api_integrations/$_selectedDept',
      );
      final snap = await _db
          .collection('api_integrations')
          .doc(_selectedDept)
          .get();
      final data = snap.data() ?? <String, dynamic>{};
      _logFirestoreEvent(
        'firestore_query_success',
        department: _selectedDept,
        operation: 'load_department_config',
        documentPath: 'api_integrations/$_selectedDept',
        fields: <String, Object?>{
          'exists': snap.exists,
          'enabled': data['enabled'] == true,
        },
      );
      _enabled = data['enabled'] == true;
      _authType = (data['authType'] as String?) ?? 'bearer';
      _realtimeType = (data['realtimeType'] as String?) ?? 'none';
      _baseUrlCtrl.text = (data['baseUrl'] as String?) ?? '';
      _authValueCtrl.text = (data['authValue'] as String?) ?? '';
      _workspaceCtrl.text = (data['workspaceId'] as String?) ?? '';
      _healthPathCtrl.text = (data['healthPath'] as String?) ?? '/health';
      _websocketUrlCtrl.text = (data['websocketUrl'] as String?) ?? '';
      _webhookSecretCtrl.text = (data['webhookSecret'] as String?) ?? '';
      final headers =
          (data['customHeaders'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
      _headersCtrl.text = headers.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('\n');

      final endpoints =
          (data['endpoints'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
      for (final key in template.endpointLabels.keys) {
        _endpointCtrls.putIfAbsent(key, () => TextEditingController());
        _endpointCtrls[key]!.text = (endpoints[key] as String?) ?? '';
      }

      final ts = data['updatedAt'] as Timestamp?;
      if (ts != null) {
        final dt = ts.toDate().toLocal();
        _lastSavedAtText =
            '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } else {
        _lastSavedAtText = null;
      }
    } catch (e, st) {
      _logFirestoreEvent(
        'firestore_query_error',
        department: _selectedDept,
        operation: 'load_department_config',
        documentPath: 'api_integrations/$_selectedDept',
        error: e,
        stackTrace: st,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load API config: $e')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
      unawaited(_runAllConnectivityChecks());
    }
  }

  Map<String, String> _parseHeaders() {
    final out = <String, String>{};
    for (final raw in _headersCtrl.text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final idx = line.indexOf(':');
      if (idx <= 0) continue;
      final k = line.substring(0, idx).trim();
      final v = line.substring(idx + 1).trim();
      if (k.isNotEmpty && v.isNotEmpty) out[k] = v;
    }
    return out;
  }

  Map<String, String> _buildRequestHeaders() {
    final headers = <String, String>{
      'Accept': 'application/json',
      ..._parseHeaders(),
    };
    if (_workspaceCtrl.text.trim().isNotEmpty) {
      headers['X-Workspace-Id'] = _workspaceCtrl.text.trim();
    }
    final token = _authValueCtrl.text.trim();
    if (_authType == 'bearer' && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else if (_authType == 'apiKey' && token.isNotEmpty) {
      headers['x-api-key'] = token;
    }
    return headers;
  }

  String _joinUrl(String base, String path) {
    final cleanBase = base.trim().replaceAll(RegExp(r'/$'), '');
    final cleanPath = path.trim().isEmpty ? '/health' : path.trim();
    final fixedPath = cleanPath.startsWith('/') ? cleanPath : '/$cleanPath';
    return '$cleanBase$fixedPath';
  }

  static String _firestoreCollectionForDept(String dept) {
    switch (dept) {
      case 'vetting':
        return 'vetting_requests';
      case 'bids':
        return 'bid_projects';
      case 'vendors':
        return 'fabricators';
      case 'support':
        return 'support_threads';
      default:
        return 'vetting_requests';
    }
  }

  Map<String, Object?> _integrationLogFields({
    required String department,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    return <String, Object?>{
      'feature': 'integrations',
      'route': '/integrations/api-connections',
      'department': department,
      'traceId': traceId,
      ...fields,
    };
  }

  void _logFirestoreEvent(
    String event, {
    required String department,
    required String operation,
    String? documentPath,
    String? collection,
    String? traceId,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    final payload = _integrationLogFields(
      department: department,
      traceId: traceId,
      fields: <String, Object?>{
        'operation': operation,
        'documentPath': documentPath,
        'collection': collection,
        ...fields,
      },
    );
    if (error != null) {
      OfficeSuiteLogger.error(
        event,
        payload,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    OfficeSuiteLogger.info(event, payload);
  }

  void _logHttpStart({
    required String department,
    required String traceId,
    required String operation,
    required String method,
    required String url,
    required Map<String, String> headers,
  }) {
    OfficeSuiteLogger.httpRequestStart(
      method: method,
      url: url,
      headers: headers,
      fields: _integrationLogFields(
        department: department,
        traceId: traceId,
        fields: <String, Object?>{'operation': operation},
      ),
    );
  }

  void _logHttpSuccess({
    required String department,
    required String traceId,
    required String operation,
    required String method,
    required String url,
    required int statusCode,
    required int durationMs,
    required int bodyLength,
  }) {
    OfficeSuiteLogger.httpResponseSuccess(
      method: method,
      url: url,
      statusCode: statusCode,
      durationMs: durationMs,
      bodyLength: bodyLength,
      fields: _integrationLogFields(
        department: department,
        traceId: traceId,
        fields: <String, Object?>{'operation': operation},
      ),
    );
  }

  void _logHttpError({
    required String department,
    required String traceId,
    required String operation,
    required String method,
    required String url,
    required int durationMs,
    Object? error,
    StackTrace? stackTrace,
  }) {
    OfficeSuiteLogger.httpResponseError(
      method: method,
      url: url,
      durationMs: durationMs,
      error: error,
      stackTrace: stackTrace,
      fields: _integrationLogFields(
        department: department,
        traceId: traceId,
        fields: <String, Object?>{'operation': operation},
      ),
    );
  }

  Map<String, String> _headersFromConfigMap(Map<String, dynamic> data) {
    final headers = <String, String>{'Accept': 'application/json'};
    final custom =
        (data['customHeaders'] as Map?)?.cast<String, dynamic>() ?? {};
    for (final e in custom.entries) {
      final v = e.value;
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isEmpty) continue;
      headers[e.key.toString().trim()] = s;
    }
    final ws = (data['workspaceId'] as String?)?.trim() ?? '';
    if (ws.isNotEmpty) {
      headers['X-Workspace-Id'] = ws;
    }
    final authType = (data['authType'] as String?) ?? 'bearer';
    final token = (data['authValue'] as String?)?.trim() ?? '';
    if (authType == 'bearer' && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else if (authType == 'apiKey' && token.isNotEmpty) {
      headers['x-api-key'] = token;
    }
    return headers;
  }

  Future<void> _loadViewerRoles() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.trim().isEmpty) return;
    try {
      _logFirestoreEvent(
        'firestore_query_start',
        department: _selectedDept,
        operation: 'load_viewer_roles',
        documentPath: 'users/$uid',
      );
      final snap = await _db.collection('users').doc(uid).get();
      if (!mounted || !snap.exists) return;
      _logFirestoreEvent(
        'firestore_query_success',
        department: _selectedDept,
        operation: 'load_viewer_roles',
        documentPath: 'users/$uid',
        fields: <String, Object?>{'exists': snap.exists},
      );
      setState(() => _viewerRoles = userRolesFromDoc(snap.data()).toSet());
      unawaited(_runAllConnectivityChecks());
    } catch (error, stackTrace) {
      _logFirestoreEvent(
        'firestore_query_error',
        department: _selectedDept,
        operation: 'load_viewer_roles',
        documentPath: 'users/$uid',
        error: error,
        stackTrace: stackTrace,
      );
      // Keep least-privilege mode when the directory read is unavailable.
    }
  }

  bool get _canRunBusinessFirestoreProbe =>
      _viewerRoles.contains('cto') || _viewerRoles.contains('superadmin');

  Future<_DeptConnectivity> _probeFirestorePath(String dept) async {
    final collection = _firestoreCollectionForDept(dept);
    final traceId = OfficeSuiteLogger.traceId('api-$dept');
    try {
      _logFirestoreEvent(
        'firestore_query_start',
        department: dept,
        operation: 'probe_business_collection',
        collection: collection,
        traceId: traceId,
      );
      await _db
          .collection(collection)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      _logFirestoreEvent(
        'firestore_query_success',
        department: dept,
        operation: 'probe_business_collection',
        collection: collection,
        traceId: traceId,
      );
      return _DeptConnectivity(
        ok: true,
        mode: 'firestore',
        message: 'Live data OK — reached Firestore collection $collection.',
      );
    } on FirebaseException catch (e, st) {
      _logFirestoreEvent(
        'firestore_query_error',
        department: dept,
        operation: 'probe_business_collection',
        collection: collection,
        traceId: traceId,
        fields: <String, Object?>{'firebaseCode': e.code},
        error: e,
        stackTrace: st,
      );
      return _DeptConnectivity(
        ok: false,
        mode: 'firestore',
        message: '${e.code}: ${e.message ?? 'permission or network error'}',
      );
    } catch (e, st) {
      _logFirestoreEvent(
        'firestore_query_error',
        department: dept,
        operation: 'probe_business_collection',
        collection: collection,
        traceId: traceId,
        error: e,
        stackTrace: st,
      );
      return _DeptConnectivity(ok: false, mode: 'firestore', message: '$e');
    }
  }

  Future<_DeptConnectivity> _probeHttpFromMap(
    String dept,
    Map<String, dynamic> data,
  ) async {
    final baseUrl = (data['baseUrl'] as String?)?.trim() ?? '';
    final healthPath = (data['healthPath'] as String?)?.trim() ?? '/health';
    if (baseUrl.isEmpty) {
      return _DeptConnectivity(
        ok: false,
        mode: 'http',
        message: 'External API is enabled but Base URL is empty.',
      );
    }
    final traceId = OfficeSuiteLogger.traceId('api-$dept');
    final stopwatch = Stopwatch();
    try {
      final url = _joinUrl(baseUrl, healthPath);
      final uri = Uri.parse(url);
      final headers = _headersFromConfigMap(data);
      stopwatch.start();
      _logHttpStart(
        department: dept,
        traceId: traceId,
        operation: 'probe_http_health',
        method: 'GET',
        url: url,
        headers: headers,
      );
      final res = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      stopwatch.stop();
      final ok = res.statusCode >= 200 && res.statusCode < 300;
      _logHttpSuccess(
        department: dept,
        traceId: traceId,
        operation: 'probe_http_health',
        method: 'GET',
        url: url,
        statusCode: res.statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
        bodyLength: res.body.length,
      );
      return _DeptConnectivity(
        ok: ok,
        mode: 'http',
        message: ok
            ? 'HTTP health OK ($url → ${res.statusCode})'
            : 'HTTP health failed (${res.statusCode}) at $url',
      );
    } catch (e, st) {
      if (stopwatch.isRunning) {
        stopwatch.stop();
      }
      _logHttpError(
        department: dept,
        traceId: traceId,
        operation: 'probe_http_health',
        method: 'GET',
        url: _joinUrl(baseUrl, healthPath),
        durationMs: stopwatch.elapsedMilliseconds,
        error: e,
        stackTrace: st,
      );
      return _DeptConnectivity(
        ok: false,
        mode: 'http',
        message: 'HTTP error: $e',
      );
    }
  }

  Future<_DeptConnectivity> _probeDepartmentDoc(String dept) async {
    Map<String, dynamic> data = {};
    final traceId = OfficeSuiteLogger.traceId('api-$dept');
    try {
      _logFirestoreEvent(
        'firestore_query_start',
        department: dept,
        operation: 'load_department_config_server',
        documentPath: 'api_integrations/$dept',
        traceId: traceId,
      );
      final snap = await _db
          .collection('api_integrations')
          .doc(dept)
          .get(const GetOptions(source: Source.server));
      data = snap.data() ?? {};
      _logFirestoreEvent(
        'firestore_query_success',
        department: dept,
        operation: 'load_department_config_server',
        documentPath: 'api_integrations/$dept',
        traceId: traceId,
        fields: <String, Object?>{
          'exists': snap.exists,
          'enabled': data['enabled'] == true,
        },
      );
    } catch (e, st) {
      _logFirestoreEvent(
        'firestore_query_error',
        department: dept,
        operation: 'load_department_config_server',
        documentPath: 'api_integrations/$dept',
        traceId: traceId,
        error: e,
        stackTrace: st,
      );
      return _DeptConnectivity(
        ok: false,
        mode: 'config',
        message: 'Could not read api_integrations/$dept: $e',
      );
    }

    final enabled = data['enabled'] == true;
    final baseUrl = (data['baseUrl'] as String?)?.trim() ?? '';
    if (enabled && baseUrl.isNotEmpty) {
      return _probeHttpFromMap(dept, data);
    }
    if (!_canRunBusinessFirestoreProbe) {
      return const _DeptConnectivity(
        ok: true,
        mode: 'config',
        message:
            'Firebase mode active. Business collection probe skipped for this role; API configuration is still editable here.',
      );
    }
    return _probeFirestorePath(dept);
  }

  Future<void> _runAllConnectivityChecks() async {
    if (!mounted) return;
    setState(() {
      _connectivityLoading = true;
      _connectivity.clear();
    });
    final next = <String, _DeptConnectivity>{};
    for (final dept in _templates.keys) {
      next[dept] = await _probeDepartmentDoc(dept);
    }
    if (!mounted) return;
    setState(() {
      _connectivity
        ..clear()
        ..addAll(next);
      _connectivityLoading = false;
    });
  }

  Widget _statusDot(String dept) {
    if (_connectivityLoading && !_connectivity.containsKey(dept)) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Theme.of(context).colorScheme.outline,
        ),
      );
    }
    final s = _connectivity[dept];
    if (s == null) {
      return Icon(Icons.help_outline, size: 18, color: AppColors.border);
    }
    return Icon(
      s.ok ? Icons.check_circle : Icons.error_outline,
      size: 20,
      color: s.ok ? AppColors.success : AppColors.error,
    );
  }

  Widget _buildConnectivityOverview() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.hub_outlined,
                  size: 22,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Connectivity status',
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _connectivityLoading
                      ? null
                      : _runAllConnectivityChecks,
                  icon: _connectivityLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(
                    _connectivityLoading ? 'Checking…' : 'Refresh all',
                  ),
                ),
              ],
            ),
            Text(
              'Each row matches a department tab. Green = data path reachable; red shows the error. '
              'External API toggle + Base URL switches a department to HTTP health; otherwise Firebase is checked. '
              'Technology Development accounts use a config-only Firebase check to avoid exposing business collections.',
              style: AppText.bodySmall,
            ),
            const SizedBox(height: 12),
            ..._templates.entries.map((entry) {
              final dept = entry.key;
              final label = entry.value.label;
              final s = _connectivity[dept];
              final busy = _connectivityLoading && s == null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: busy
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.outline,
                              ),
                            )
                          : _statusDot(dept),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (s != null) ...[
                            Text(
                              '${s.mode == 'firestore'
                                  ? 'Firebase (default)'
                                  : s.mode == 'http'
                                  ? 'External HTTP'
                                  : 'Config'} · ${s.message}',
                              style: AppText.bodySmall.copyWith(
                                color: s.ok
                                    ? AppColors.textSecondary
                                    : AppColors.error,
                              ),
                            ),
                          ] else if (!busy)
                            Text(
                              'Not checked yet.',
                              style: AppText.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _selectedDeptStatusBanner() {
    final s = _connectivity[_selectedDept];
    if (s == null && !_connectivityLoading) return const SizedBox.shrink();
    if (_connectivityLoading && s == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text('Checking connectivity…', style: AppText.bodySmall),
          ],
        ),
      );
    }
    if (s == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: s.ok
            ? AppColors.success.withValues(alpha: 0.09)
            : AppColors.error.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: s.ok
              ? AppColors.success.withValues(alpha: 0.45)
              : AppColors.error,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            s.ok ? Icons.check_circle_outline : Icons.error_outline,
            color: s.ok ? AppColors.success : AppColors.error,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.message,
              style: AppText.bodySmall.copyWith(
                color: s.ok ? AppColors.textPrimary : AppColors.error,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _testConnection() async {
    final baseUrl = _baseUrlCtrl.text.trim();
    if (baseUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Base URL is required to test.')),
      );
      return;
    }
    setState(() {
      _testing = true;
      _lastTestResult = null;
    });
    final traceId = OfficeSuiteLogger.traceId('api-$_selectedDept');
    final stopwatch = Stopwatch();
    try {
      final url = _joinUrl(baseUrl, _healthPathCtrl.text);
      final uri = Uri.parse(url);
      final headers = _buildRequestHeaders();
      stopwatch.start();
      _logHttpStart(
        department: _selectedDept,
        traceId: traceId,
        operation: 'manual_http_health_test',
        method: 'GET',
        url: url,
        headers: headers,
      );
      final res = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      stopwatch.stop();
      final ok = res.statusCode >= 200 && res.statusCode < 300;
      _logHttpSuccess(
        department: _selectedDept,
        traceId: traceId,
        operation: 'manual_http_health_test',
        method: 'GET',
        url: url,
        statusCode: res.statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
        bodyLength: res.body.length,
      );
      setState(() {
        _lastTestResult = ok
            ? 'Connected successfully (${res.statusCode})'
            : 'Connection failed (${res.statusCode})';
      });
    } catch (e, st) {
      if (stopwatch.isRunning) {
        stopwatch.stop();
      }
      _logHttpError(
        department: _selectedDept,
        traceId: traceId,
        operation: 'manual_http_health_test',
        method: 'GET',
        url: _joinUrl(baseUrl, _healthPathCtrl.text),
        durationMs: stopwatch.elapsedMilliseconds,
        error: e,
        stackTrace: st,
      );
      setState(() => _lastTestResult = 'Connection failed: $e');
    } finally {
      if (mounted) setState(() => _testing = false);
      unawaited(_runAllConnectivityChecks());
    }
  }

  Future<void> _saveConfig() async {
    setState(() => _saving = true);
    try {
      final template = _templates[_selectedDept]!;
      final endpoints = <String, String>{};
      for (final key in template.endpointLabels.keys) {
        endpoints[key] = _endpointCtrls[key]?.text.trim() ?? '';
      }
      _logFirestoreEvent(
        'firestore_write_start',
        department: _selectedDept,
        operation: 'save_department_config',
        documentPath: 'api_integrations/$_selectedDept',
        fields: <String, Object?>{
          'enabled': _enabled,
          'authType': _authType,
          'baseUrlPresent': _baseUrlCtrl.text.trim().isNotEmpty,
          'workspacePresent': _workspaceCtrl.text.trim().isNotEmpty,
          'headers': OfficeSuiteLogger.redactHeaders(_parseHeaders()),
        },
      );
      await _db.collection('api_integrations').doc(_selectedDept).set({
        'department': _selectedDept,
        'departmentLabel': template.label,
        'enabled': _enabled,
        'baseUrl': _baseUrlCtrl.text.trim(),
        'authType': _authType,
        'authValue': _authValueCtrl.text.trim(),
        'workspaceId': _workspaceCtrl.text.trim(),
        'healthPath': _healthPathCtrl.text.trim(),
        'realtimeType': _realtimeType,
        'websocketUrl': _websocketUrlCtrl.text.trim(),
        'webhookSecret': _webhookSecretCtrl.text.trim(),
        'customHeaders': _parseHeaders(),
        'endpoints': endpoints,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _auth.currentUser?.uid ?? '',
      }, SetOptions(merge: true));
      _logFirestoreEvent(
        'firestore_write_success',
        department: _selectedDept,
        operation: 'save_department_config',
        documentPath: 'api_integrations/$_selectedDept',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${template.label} API connection saved.')),
      );
      await _loadConfig();
    } catch (e, st) {
      _logFirestoreEvent(
        'firestore_write_error',
        department: _selectedDept,
        operation: 'save_department_config',
        documentPath: 'api_integrations/$_selectedDept',
        error: e,
        stackTrace: st,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save API config: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final template = _templates[_selectedDept]!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Department API Connections',
            style: AppText.h2.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Super Admin can configure API connectivity per department for Admin Panel integration.',
            style: AppText.bodySmall,
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.cloud_sync_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Real-time data in this portal',
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vetting, bids, vendors, and messaging screens already listen live to '
                    'your Firebase Firestore collections (same project as homeowner and '
                    'fabricator apps). You do not need Base URL or bearer tokens here unless '
                    'you are integrating a separate backend.',
                    style: AppText.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Optional fields below are for external HTTP APIs or '
                    'WebSocket/webhooks. Leave them blank and toggle Off if '
                    'you only use Firebase.',
                    style: AppText.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildConnectivityOverview(),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _templates.entries.map((entry) {
              final selected = entry.key == _selectedDept;
              final deptKey = entry.key;
              return ChoiceChip(
                avatar: _statusDot(deptKey),
                label: Text(entry.value.label),
                selected: selected,
                onSelected: (_) {
                  if (selected) return;
                  setState(() => _selectedDept = deptKey);
                  _loadConfig();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: _loading
                ? const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(template.label, style: AppText.h3),
                          ),
                          Switch(
                            value: _enabled,
                            onChanged: (v) => setState(() => _enabled = v),
                          ),
                        ],
                      ),
                      Text(template.description, style: AppText.bodySmall),
                      const SizedBox(height: 10),
                      _selectedDeptStatusBanner(),
                      _textField(
                        _baseUrlCtrl,
                        'Base URL',
                        hint: 'https://api.example.com',
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _authType,
                              decoration: const InputDecoration(
                                labelText: 'Auth Type',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'bearer',
                                  child: Text('Bearer Token'),
                                ),
                                DropdownMenuItem(
                                  value: 'apiKey',
                                  child: Text('API Key'),
                                ),
                                DropdownMenuItem(
                                  value: 'none',
                                  child: Text('None'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _authType = v ?? 'none'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _textField(
                              _authValueCtrl,
                              _authType == 'apiKey'
                                  ? 'API Key'
                                  : 'Bearer Token',
                              obscure: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _textField(
                              _workspaceCtrl,
                              'Workspace ID header value',
                              hint: 'ws_001',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _textField(
                              _healthPathCtrl,
                              'Health path',
                              hint: '/health',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _realtimeType,
                              decoration: const InputDecoration(
                                labelText: 'Realtime Mode',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'none',
                                  child: Text('None'),
                                ),
                                DropdownMenuItem(
                                  value: 'websocket',
                                  child: Text('WebSocket'),
                                ),
                                DropdownMenuItem(
                                  value: 'webhook',
                                  child: Text('Webhook'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _realtimeType = v ?? 'none'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _textField(
                              _websocketUrlCtrl,
                              'WebSocket URL',
                              hint: 'wss://api.example.com/ws',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _textField(
                        _webhookSecretCtrl,
                        'Webhook Secret (if webhook mode)',
                        obscure: true,
                      ),
                      const SizedBox(height: 10),
                      _textField(
                        _headersCtrl,
                        'Custom Headers (one per line, key: value)',
                        maxLines: 4,
                        hint: 'X-App-Source: OfficeSuite\nX-Region: ke',
                      ),
                      const SizedBox(height: 12),
                      Text('Department Endpoints', style: AppText.body),
                      const SizedBox(height: 8),
                      ...template.endpointLabels.entries.map((entry) {
                        _endpointCtrls.putIfAbsent(
                          entry.key,
                          () => TextEditingController(),
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _textField(
                            _endpointCtrls[entry.key]!,
                            entry.value,
                            hint: '/api/v1/...',
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: _saving ? null : _saveConfig,
                            icon: _saving
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              _saving ? 'Saving...' : 'Save Connection',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _testing ? null : _testConnection,
                            icon: _testing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.link_outlined),
                            label: Text(
                              _testing ? 'Testing...' : 'Test Connection',
                            ),
                          ),
                        ],
                      ),
                      if (_lastTestResult != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _lastTestResult!,
                          style: AppText.bodySmall.copyWith(
                            color: _lastTestResult!.startsWith('Connected')
                                ? AppColors.success
                                : AppColors.error,
                          ),
                        ),
                      ],
                      if (_lastSavedAtText != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Last saved: $_lastSavedAtText',
                          style: AppText.label,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    bool obscure = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      obscureText: obscure,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}

class _DeptConnectivity {
  const _DeptConnectivity({
    required this.ok,
    required this.mode,
    required this.message,
  });

  final bool ok;

  /// `firestore` — default data path; `http` — external health; `config` — read settings failed.
  final String mode;
  final String message;
}

class _DeptTemplate {
  const _DeptTemplate({
    required this.label,
    required this.description,
    required this.endpointLabels,
  });

  final String label;
  final String description;
  final Map<String, String> endpointLabels;
}
