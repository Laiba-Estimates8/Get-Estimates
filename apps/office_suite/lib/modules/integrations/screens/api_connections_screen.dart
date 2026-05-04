import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
  final TextEditingController _healthPathCtrl =
      TextEditingController(text: '/health');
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

  @override
  void initState() {
    super.initState();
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
      final snap =
          await _db.collection('api_integrations').doc(_selectedDept).get();
      final data = snap.data() ?? <String, dynamic>{};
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
      _headersCtrl.text =
          headers.entries.map((e) => '${e.key}: ${e.value}').join('\n');

      final endpoints = (data['endpoints'] as Map?)?.cast<String, dynamic>() ??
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load API config: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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
    try {
      final url = _joinUrl(baseUrl, _healthPathCtrl.text);
      final uri = Uri.parse(url);
      final res = await http
          .get(uri, headers: _buildRequestHeaders())
          .timeout(const Duration(seconds: 12));
      final ok = res.statusCode >= 200 && res.statusCode < 300;
      setState(() {
        _lastTestResult = ok
            ? 'Connected successfully (${res.statusCode})'
            : 'Connection failed (${res.statusCode})';
      });
    } catch (e) {
      setState(() => _lastTestResult = 'Connection failed: $e');
    } finally {
      if (mounted) setState(() => _testing = false);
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${template.label} API connection saved.')),
      );
      await _loadConfig();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save API config: $e')),
      );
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
          Text('Department API Connections',
              style: AppText.h2.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Super Admin can configure API connectivity per department for Admin Panel integration.',
            style: AppText.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _templates.entries.map((entry) {
              final selected = entry.key == _selectedDept;
              return ChoiceChip(
                label: Text(entry.value.label),
                selected: selected,
                onSelected: (_) {
                  if (selected) return;
                  setState(() => _selectedDept = entry.key);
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
                      const SizedBox(height: 12),
                      _textField(_baseUrlCtrl, 'Base URL',
                          hint: 'https://api.example.com'),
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
                                    child: Text('Bearer Token')),
                                DropdownMenuItem(
                                    value: 'apiKey', child: Text('API Key')),
                                DropdownMenuItem(
                                    value: 'none', child: Text('None')),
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
                                    value: 'none', child: Text('None')),
                                DropdownMenuItem(
                                    value: 'websocket',
                                    child: Text('WebSocket')),
                                DropdownMenuItem(
                                    value: 'webhook', child: Text('Webhook')),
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
                            entry.key, () => TextEditingController());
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
                            label:
                                Text(_saving ? 'Saving...' : 'Save Connection'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _testing ? null : _testConnection,
                            icon: _testing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.link_outlined),
                            label: Text(
                                _testing ? 'Testing...' : 'Test Connection'),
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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
      ),
    );
  }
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
