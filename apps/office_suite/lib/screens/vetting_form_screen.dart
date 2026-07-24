import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:office_suite/theme/app_theme.dart';

// ─── Constants ────────────────────────────────────────────────────────────────

const _kCategories = [
  'Main Gate',
  'Railings & Grills',
  'Windows',
  'Wardrobe Panel',
];

const _kSiteConditions = [
  'Ready for installation',
  'Plaster pending',
  'Flooring pending',
  'Clear access',
];
const _kGrades = ['A', 'B', 'C', 'Fail'];

// ── Main Gate options ──
const _gateMatTypes = [
  'Mild Steel (MS)',
  'Stainless Steel (SS)',
  'Wrought Iron',
  'Wood-Clad',
];
const _gateGauges = ['14 SWG', '16 SWG', '18 SWG', '20 SWG', 'Custom'];
const _gateOps = [
  'Sliding',
  'Swing (Double Leaf)',
  'Swing (Single Leaf)',
  'Automated/Motorized',
];
const _gateFinish = [
  'Red Oxide (Base)',
  'Enamel Paint',
  'Powder Coated',
  'Spray Paint',
  'Deco Finish',
];
const _gateColors = ['Black', 'White', 'Golden', 'Grey', 'Custom'];

// ── Railings & Grills options ──
const _grillMats = [
  'Mild Steel (MS) Flat Bar',
  'MS Square Bar',
  'Stainless Steel (SS) 304',
  'Wrought Iron',
];
const _grillDesigns = [
  'Horizontal Bars',
  'Vertical Bars',
  'Grid/Check',
  'Ornamental/Floral',
];
const _grillGauges = [
  '3/8" solid bar',
  '1/2" solid bar',
  '16 SWG pipe',
  '18 SWG pipe',
];
const _grillInstall = [
  'Screw fix (inside frame)',
  'Grout/Pin fix (into masonry)',
  'Welded to sub-frame',
];
const _grillPaint = ['Powder Coated', 'Enamel Paint', 'Galvanized'];

// ── Windows options ──
const _winMats = ['Aluminium', 'uPVC', 'Wood'];
const _winBrands = ['Chawla', 'Prime', 'Sarfraz', 'Euro', 'Local/Unbranded'];
const _winSections = [
  '100mm (4 inch)',
  '75mm (3 inch)',
  '24mm (Economy)',
  '5mm (Slide)',
  'Casement',
];
const _winGauges = ['1.2mm', '1.6mm', '2.0mm', '2.5mm'];
const _winGlassType = ['Float Glass', 'Tempered Glass', 'Double Glazed'];
const _winGlassColor = [
  'Clear',
  'Tinted (Green/Blue/Brown)',
  'Reflective (Mercury)',
];
const _winGlassThick = ['5mm', '6mm', '8mm', '12mm+'];
const _winLockType = ['Handle Lock', 'Button Lock', 'Concealed Lock'];
const _winFlyScreen = ['Stainless Steel Mesh', 'Fiber Mesh', 'None'];
const _winProfileColor = [
  'Champagne',
  'Silver',
  'Black',
  'White',
  'Wood-grain',
];

// ── Wardrobe Panel options ──
const _wrdMats = ['MDF', 'Lamination Board', 'Ply-wood', 'Aluminium Frame'];
const _wrdSurface = [
  'High Gloss',
  'Super Gloss',
  'Tactile/Texture',
  'Matt',
  'Glass/Mirror Insert',
];
const _wrdDoor = ['Sliding Channels', 'Hinged'];
const _wrdHardware = [
  'Hydraulic Hinges',
  'Soft-Close Channels',
  'Standard Magnetic Catch',
];

// ═══════════════════════════════════════════════════════════════════════════════
//  VETTING FORM SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class VettingFormScreen extends StatefulWidget {
  const VettingFormScreen({super.key, this.vettingRequestId});
  final String? vettingRequestId;

  @override
  State<VettingFormScreen> createState() => _VettingFormScreenState();
}

class _VettingFormScreenState extends State<VettingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _submitting = false;
  bool _loadingRequest = false;
  Map<String, int> _assignedCategoryQuantities = {};
  double? _receiptAmount;
  String? _receiptNumber;

  // Category selection
  String _category = _kCategories.first;

  // ── Main Gate fields ──
  String _gateMat = _gateMatTypes.first;
  String _gateGauge = _gateGauges.first;
  String _gateOp = _gateOps.first;
  String _gateFin = _gateFinish.first;
  String _gateColor = _gateColors.first;
  final _gateH = TextEditingController();
  final _gateW = TextEditingController();
  bool _gateWeld = false,
      _gateLock = false,
      _gateHinge = false,
      _gateRust = false;

  // ── Railings & Grills fields ──
  String _grillMat = _grillMats.first;
  String _grillDesign = _grillDesigns.first;
  String _grillGauge = _grillGauges.first;
  String _grillInst = _grillInstall.first;
  String _grillCoat = _grillPaint.first;
  final _grillH = TextEditingController();
  final _grillW = TextEditingController();
  int _grillWeldStrength = 3;
  int _grillPaintUniform = 3;

  // ── Windows fields ──
  String _winMat = _winMats.first;
  String _winBrand = _winBrands.first;
  String _winSection = _winSections.first;
  String _winGauge = _winGauges.first;
  String _winGT = _winGlassType.first;
  String _winGC = _winGlassColor.first;
  String _winGTh = _winGlassThick.first;
  String _winLock = _winLockType.first;
  String _winFly = _winFlyScreen.first;
  String _winPC = _winProfileColor.first;
  final _winH = TextEditingController();
  final _winW = TextEditingController();
  String _winRubber = 'Pass', _winSilicon = 'Pass', _winSlide = 'Pass';

  // ── Wardrobe fields ──
  String _wrdMat = _wrdMats.first;
  String _wrdSurf = _wrdSurface.first;
  String _wrdDoorMech = _wrdDoor.first;
  String _wrdHw = _wrdHardware.first;
  final _wrdH = TextEditingController();
  final _wrdW = TextEditingController();
  final _wrdD = TextEditingController();
  final _wrdDefects = TextEditingController();

  // ── Universal fields ──
  String _siteCondition = _kSiteConditions.first;
  bool _measurementsVerified = false;
  bool _sampleCollected = false;
  final _remarks = TextEditingController();
  String _grade = 'A';

  @override
  void initState() {
    super.initState();
    _loadAssignedRequestContext();
  }

  @override
  void dispose() {
    for (final c in [
      _gateH,
      _gateW,
      _grillH,
      _grillW,
      _winH,
      _winW,
      _wrdH,
      _wrdW,
      _wrdD,
      _wrdDefects,
      _remarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _normalizeReqCategory(String raw) {
    final key = raw.trim().toLowerCase();
    if (key == 'main gate') return 'Main Gate';
    if (key == 'safety grill' ||
        key == 'safety grills' ||
        key == 'railings & grills') {
      return 'Railings & Grills';
    }
    if (key == 'window' || key == 'windows') return 'Windows';
    if (key == 'wardrobe panel' || key == 'wardrobe & panels') {
      return 'Wardrobe Panel';
    }
    return raw;
  }

  Future<void> _loadAssignedRequestContext() async {
    final reqId = widget.vettingRequestId;
    if (reqId == null || reqId.isEmpty) return;
    setState(() => _loadingRequest = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('vetting_requests')
          .doc(reqId)
          .get();
      if (!snap.exists) return;
      final data = snap.data() ?? <String, dynamic>{};
      final rawQty =
          (data['categoryQuantities'] as Map<String, dynamic>? ?? {});
      final qty = <String, int>{};
      for (final e in rawQty.entries) {
        final name = _normalizeReqCategory(e.key);
        final v = (e.value as num?)?.toInt() ?? 0;
        if (v > 0 && _kCategories.contains(name)) {
          qty[name] = v;
        }
      }
      final amount =
          (data['netPayable'] as num?)?.toDouble() ??
          (data['vettingCharges'] as num?)?.toDouble();
      final receiptNo = data['receiptNumber'] as String?;
      if (!mounted) return;
      setState(() {
        _assignedCategoryQuantities = qty;
        _receiptAmount = amount;
        _receiptNumber = receiptNo;
        if (qty.isNotEmpty && !qty.keys.contains(_category)) {
          _category = qty.keys.first;
        }
      });
    } finally {
      if (mounted) setState(() => _loadingRequest = false);
    }
  }

  Map<String, dynamic> _buildFormData() {
    final data = <String, dynamic>{
      'category': _category,
      'siteCondition': _siteCondition,
      'measurementsVerified': _measurementsVerified,
      'sampleCollected': _sampleCollected,
      'remarks': _remarks.text.trim(),
      'overallGrade': _grade,
    };

    switch (_category) {
      case 'Main Gate':
        data.addAll({
          'materialType': _gateMat,
          'gauge': _gateGauge,
          'gateOperation': _gateOp,
          'finish': _gateFin,
          'color': _gateColor,
          'height': _gateH.text.trim(),
          'width': _gateW.text.trim(),
          'weldingSmooth': _gateWeld,
          'lockFunctioning': _gateLock,
          'hingesAligned': _gateHinge,
          'rustVisible': _gateRust,
        });
        break;
      case 'Railings & Grills':
        data.addAll({
          'material': _grillMat,
          'designStyle': _grillDesign,
          'barThickness': _grillGauge,
          'installMethod': _grillInst,
          'coating': _grillCoat,
          'height': _grillH.text.trim(),
          'width': _grillW.text.trim(),
          'weldStrengthRating': _grillWeldStrength,
          'paintUniformRating': _grillPaintUniform,
        });
        break;
      case 'Windows':
        data.addAll({
          'material': _winMat,
          'brand': _winBrand,
          'section': _winSection,
          'profileGauge': _winGauge,
          'glassType': _winGT,
          'glassColor': _winGC,
          'glassThickness': _winGTh,
          'lockType': _winLock,
          'flyScreen': _winFly,
          'profileColor': _winPC,
          'height': _winH.text.trim(),
          'width': _winW.text.trim(),
          'rubberGasket': _winRubber,
          'siliconSealing': _winSilicon,
          'slidingSmoothness': _winSlide,
        });
        break;
      case 'Wardrobe Panel':
        data.addAll({
          'structureMaterial': _wrdMat,
          'panelSurface': _wrdSurf,
          'doorMechanism': _wrdDoorMech,
          'hardware': _wrdHw,
          'height': _wrdH.text.trim(),
          'width': _wrdW.text.trim(),
          'depth': _wrdD.text.trim(),
          'defects': _wrdDefects.text.trim(),
        });
        break;
    }
    return data;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .get();
      final userData = userDoc.data() ?? {};

      final formData = _buildFormData();
      formData['submittedBy'] = user?.uid ?? '';
      formData['officerName'] = userData['name'] ?? user?.email ?? '';
      formData['officerEmployeeId'] = userData['employeeId'] ?? '';
      formData['submittedAt'] = FieldValue.serverTimestamp();
      if (widget.vettingRequestId != null) {
        formData['vettingRequestId'] = widget.vettingRequestId;
        formData['requestCategoryQuantities'] = _assignedCategoryQuantities;
        formData['receiptAmount'] = _receiptAmount;
        formData['receiptNumber'] = _receiptNumber;
        formData['selectedCategoryQty'] =
            _assignedCategoryQuantities[_category];
      }

      final ref = await FirebaseFirestore.instance
          .collection('vetting_forms')
          .add(formData);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VettingFormSubmissionView(docId: ref.id),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ─── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Site Vetting Officer Form'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_loadingRequest) ...[
                const LinearProgressIndicator(minHeight: 2),
                const SizedBox(height: 12),
              ],
              if (_assignedCategoryQuantities.isNotEmpty) ...[
                _SectionTitle('Assigned Vetting Request Details'),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.vettingRequestId != null)
                        Text(
                          'Request ID: ${widget.vettingRequestId}',
                          style: AppText.bodySmall,
                        ),
                      const SizedBox(height: 6),
                      ..._assignedCategoryQuantities.entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '${e.key}: Qty ${e.value}',
                            style: AppText.bodySmall,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        readOnly: true,
                        initialValue: _receiptAmount != null
                            ? 'PKR ${_receiptAmount!.toStringAsFixed(0)}'
                            : '—',
                        decoration: InputDecoration(
                          labelText: _receiptNumber != null
                              ? 'Receipt Amount ($_receiptNumber)'
                              : 'Receipt Amount',
                          prefixIcon: const Icon(Icons.receipt_long_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Category selector ──
              _SectionTitle('Select Category'),
              _dropdown(
                _assignedCategoryQuantities.isNotEmpty
                    ? _assignedCategoryQuantities.keys.toList()
                    : _kCategories,
                _category,
                (v) => setState(() => _category = v!),
              ),
              if (_assignedCategoryQuantities[_category] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Assigned quantity for $_category: ${_assignedCategoryQuantities[_category]}',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(height: 20),

              // ── Category-specific fields ──
              if (_category == 'Main Gate') _mainGateFields(),
              if (_category == 'Railings & Grills') _safetyGrillFields(),
              if (_category == 'Windows') _windowsFields(),
              if (_category == 'Wardrobe Panel') _wardrobeFields(),

              const Divider(height: 32),

              // ── Universal fields ──
              _SectionTitle('Universal Inspection Fields'),
              _label('Site Condition'),
              _dropdown(
                _kSiteConditions,
                _siteCondition,
                (v) => setState(() => _siteCondition = v!),
              ),
              const SizedBox(height: 12),
              _yesNoTile(
                'Measurements Verified?',
                _measurementsVerified,
                (v) => setState(() => _measurementsVerified = v),
              ),
              _yesNoTile(
                'Material Sample Collected?',
                _sampleCollected,
                (v) => setState(() => _sampleCollected = v),
              ),
              const SizedBox(height: 12),
              _label('Officer Remarks'),
              TextFormField(
                controller: _remarks,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Enter inspection remarks…',
                ),
              ),
              const SizedBox(height: 12),
              _label('Overall Grade'),
              _dropdown(_kGrades, _grade, (v) => setState(() => _grade = v!)),
              const SizedBox(height: 28),

              // ── Submit ──
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(_submitting ? 'Submitting…' : 'Submit Form'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Main Gate ──────────────────────────────────────────────────────────────

  Widget _mainGateFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle('Main Gate Details'),
      _label('Material Type'),
      _dropdown(_gateMatTypes, _gateMat, (v) => setState(() => _gateMat = v!)),
      _label('Gauge (Thickness)'),
      _dropdown(
        _gateGauges,
        _gateGauge,
        (v) => setState(() => _gateGauge = v!),
      ),
      _label('Gate Operation'),
      _dropdown(_gateOps, _gateOp, (v) => setState(() => _gateOp = v!)),
      _label('Dimensions'),
      Row(
        children: [
          Expanded(child: _inputField(_gateH, 'Height (ft/in)')),
          const SizedBox(width: 10),
          Expanded(child: _inputField(_gateW, 'Width (ft/in)')),
        ],
      ),
      _label('Finish/Paint Quality'),
      _dropdown(_gateFinish, _gateFin, (v) => setState(() => _gateFin = v!)),
      _label('Color'),
      _dropdown(
        _gateColors,
        _gateColor,
        (v) => setState(() => _gateColor = v!),
      ),
      const SizedBox(height: 12),
      _label('Quality Checklist'),
      _yesNoTile(
        'Welding joints ground smooth?',
        _gateWeld,
        (v) => setState(() => _gateWeld = v),
      ),
      _yesNoTile(
        'Lock/Latch functioning?',
        _gateLock,
        (v) => setState(() => _gateLock = v),
      ),
      _yesNoTile(
        'Hinges aligned?',
        _gateHinge,
        (v) => setState(() => _gateHinge = v),
      ),
      _yesNoTile(
        'Rust spots visible?',
        _gateRust,
        (v) => setState(() => _gateRust = v),
      ),
    ],
  );

  // ─── Railings & Grills ───────────────────────────────────────────────────────────

  Widget _safetyGrillFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle('Railings & Grills Details'),
      _label('Material'),
      _dropdown(_grillMats, _grillMat, (v) => setState(() => _grillMat = v!)),
      _label('Design Style'),
      _dropdown(
        _grillDesigns,
        _grillDesign,
        (v) => setState(() => _grillDesign = v!),
      ),
      _label('Gauge/Bar Thickness'),
      _dropdown(
        _grillGauges,
        _grillGauge,
        (v) => setState(() => _grillGauge = v!),
      ),
      _label('Installation Method'),
      _dropdown(
        _grillInstall,
        _grillInst,
        (v) => setState(() => _grillInst = v!),
      ),
      _label('Paint/Coating'),
      _dropdown(
        _grillPaint,
        _grillCoat,
        (v) => setState(() => _grillCoat = v!),
      ),
      _label('Dimensions'),
      Row(
        children: [
          Expanded(child: _inputField(_grillH, 'Height (ft/in)')),
          const SizedBox(width: 10),
          Expanded(child: _inputField(_grillW, 'Width (ft/in)')),
        ],
      ),
      const SizedBox(height: 12),
      _label('Quality Ratings'),
      _ratingRow(
        'Weld Strength',
        _grillWeldStrength,
        (v) => setState(() => _grillWeldStrength = v),
      ),
      _ratingRow(
        'Paint Uniformity',
        _grillPaintUniform,
        (v) => setState(() => _grillPaintUniform = v),
      ),
    ],
  );

  // ─── Windows ────────────────────────────────────────────────────────────────

  Widget _windowsFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle('Windows Details'),
      _label('Material/Profile'),
      _dropdown(_winMats, _winMat, (v) => setState(() => _winMat = v!)),
      _label('Brand/Company'),
      _dropdown(_winBrands, _winBrand, (v) => setState(() => _winBrand = v!)),
      _label('Section/Series'),
      _dropdown(
        _winSections,
        _winSection,
        (v) => setState(() => _winSection = v!),
      ),
      _label('Gauge (Profile Thickness)'),
      _dropdown(_winGauges, _winGauge, (v) => setState(() => _winGauge = v!)),
      _label('Glass Type'),
      _dropdown(_winGlassType, _winGT, (v) => setState(() => _winGT = v!)),
      _label('Glass Color'),
      _dropdown(_winGlassColor, _winGC, (v) => setState(() => _winGC = v!)),
      _label('Glass Thickness'),
      _dropdown(_winGlassThick, _winGTh, (v) => setState(() => _winGTh = v!)),
      _label('Lock Type'),
      _dropdown(_winLockType, _winLock, (v) => setState(() => _winLock = v!)),
      _label('Fly Screen'),
      _dropdown(_winFlyScreen, _winFly, (v) => setState(() => _winFly = v!)),
      _label('Profile Color'),
      _dropdown(_winProfileColor, _winPC, (v) => setState(() => _winPC = v!)),
      _label('Dimensions'),
      Row(
        children: [
          Expanded(child: _inputField(_winH, 'Height (ft/in)')),
          const SizedBox(width: 10),
          Expanded(child: _inputField(_winW, 'Width (ft/in)')),
        ],
      ),
      const SizedBox(height: 12),
      _label('Quality Check (Pass/Fail)'),
      _passFailRow(
        'Rubber Gasket Quality',
        _winRubber,
        (v) => setState(() => _winRubber = v),
      ),
      _passFailRow(
        'Silicon Sealing',
        _winSilicon,
        (v) => setState(() => _winSilicon = v),
      ),
      _passFailRow(
        'Sliding Smoothness',
        _winSlide,
        (v) => setState(() => _winSlide = v),
      ),
    ],
  );

  // ─── Wardrobe ───────────────────────────────────────────────────────────────

  Widget _wardrobeFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle('Wardrobe Panel Details'),
      _label('Structure Material'),
      _dropdown(_wrdMats, _wrdMat, (v) => setState(() => _wrdMat = v!)),
      _label('Panel Surface/Finish'),
      _dropdown(_wrdSurface, _wrdSurf, (v) => setState(() => _wrdSurf = v!)),
      _label('Door Mechanism'),
      _dropdown(
        _wrdDoor,
        _wrdDoorMech,
        (v) => setState(() => _wrdDoorMech = v!),
      ),
      _label('Hardware Quality'),
      _dropdown(_wrdHardware, _wrdHw, (v) => setState(() => _wrdHw = v!)),
      _label('Dimensions'),
      Row(
        children: [
          Expanded(child: _inputField(_wrdH, 'Height (ft/in)')),
          const SizedBox(width: 10),
          Expanded(child: _inputField(_wrdW, 'Width (ft/in)')),
          const SizedBox(width: 10),
          Expanded(child: _inputField(_wrdD, 'Depth (ft/in)')),
        ],
      ),
      const SizedBox(height: 12),
      _label('Defects Observation'),
      TextFormField(
        controller: _wrdDefects,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Scratches, alignment issues, chipping…',
        ),
      ),
    ],
  );

  // ─── Helpers ────────────────────────────────────────────────────────────────

  Widget _dropdown(
    List<String> items,
    String value,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(isDense: true),
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: Text(e, style: const TextStyle(fontSize: 13)),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: ctrl,
        decoration: InputDecoration(hintText: hint, isDense: true),
        keyboardType: TextInputType.text,
      ),
    );
  }

  Widget _yesNoTile(String title, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile.adaptive(
      title: Text(title, style: const TextStyle(fontSize: 13)),
      value: value,
      onChanged: (v) => onChanged(v),
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppColors.success,
    );
  }

  Widget _ratingRow(String label, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          ...List.generate(5, (i) {
            final star = i + 1;
            return IconButton(
              icon: Icon(
                star <= value ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 20,
              ),
              onPressed: () => onChanged(star),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28),
            );
          }),
          Text('$value/5', style: AppText.label),
        ],
      ),
    );
  }

  Widget _passFailRow(
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Pass',
                label: Text('Pass', style: TextStyle(fontSize: 11)),
              ),
              ButtonSegment(
                value: 'Fail',
                label: Text('Fail', style: TextStyle(fontSize: 11)),
              ),
            ],
            selected: {value},
            onSelectionChanged: (s) => onChanged(s.first),
            style: ButtonStyle(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Text(
      text,
      style: AppText.body.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(text, style: AppText.h3.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SUBMISSION VIEW (instant print)
// ═══════════════════════════════════════════════════════════════════════════════

class VettingFormSubmissionView extends StatelessWidget {
  const VettingFormSubmissionView({super.key, required this.docId});
  final String docId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Submission Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print / Save PDF',
            onPressed: () => _printPdf(context),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('vetting_forms')
            .doc(docId)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!.data() as Map<String, dynamic>;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _SubmissionCard(data: data, docId: docId),
          );
        },
      ),
    );
  }

  Future<void> _printPdf(BuildContext context) async {
    final snap = await FirebaseFirestore.instance
        .collection('vetting_forms')
        .doc(docId)
        .get();
    if (!snap.exists) return;
    final data = snap.data()!;
    final pdf = _buildPdf(data);
    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }

  pw.Document _buildPdf(Map<String, dynamic> d) {
    final pdf = pw.Document();
    final category = d['category'] ?? '';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => [
          pw.Text(
            'SITE VETTING REPORT',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Category: $category',
            style: const pw.TextStyle(fontSize: 14),
          ),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text(
            'Officer: ${d['officerName'] ?? '-'}  (${d['officerEmployeeId'] ?? '-'})',
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'SPECIFICATIONS',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          ..._pdfRows(d, category),
          pw.SizedBox(height: 16),
          pw.Text(
            'UNIVERSAL INSPECTION',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          _pdfRow('Site Condition', d['siteCondition']),
          _pdfRow(
            'Measurements Verified',
            d['measurementsVerified'] == true ? 'Yes' : 'No',
          ),
          _pdfRow(
            'Sample Collected',
            d['sampleCollected'] == true ? 'Yes' : 'No',
          ),
          _pdfRow('Overall Grade', d['overallGrade']),
          pw.SizedBox(height: 8),
          pw.Text(
            'Remarks:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(d['remarks'] ?? '-'),
        ],
      ),
    );
    return pdf;
  }

  List<pw.Widget> _pdfRows(Map<String, dynamic> d, String cat) {
    final skip = {
      'category',
      'siteCondition',
      'measurementsVerified',
      'sampleCollected',
      'remarks',
      'overallGrade',
      'submittedBy',
      'officerName',
      'officerEmployeeId',
      'submittedAt',
      'vettingRequestId',
    };
    return d.entries
        .where((e) => !skip.contains(e.key))
        .map((e) => _pdfRow(_humanize(e.key), '${e.value}'))
        .toList();
  }

  pw.Widget _pdfRow(String label, dynamic value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 180,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
          pw.Expanded(
            child: pw.Text('$value', style: const pw.TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }

  String _humanize(String key) {
    return key
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
        .replaceAll('_', ' ')
        .trim()
        .split(' ')
        .map(
          (w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '',
        )
        .join(' ');
  }
}

// ─── Submission card (reused in both detail & admin list) ─────────────────────

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.data, required this.docId});
  final Map<String, dynamic> data;
  final String docId;

  Color _gradeColor(String g) {
    switch (g) {
      case 'A':
        return AppColors.success;
      case 'B':
        return Colors.blue;
      case 'C':
        return Colors.orange;
      default:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = data['category'] ?? '-';
    final grade = data['overallGrade'] ?? '-';
    final officer = data['officerName'] ?? '-';
    final empId = data['officerEmployeeId'] ?? '-';
    final ts = data['submittedAt'];
    final dateStr = ts is Timestamp
        ? '${ts.toDate().day}/${ts.toDate().month}/${ts.toDate().year} ${ts.toDate().hour}:${ts.toDate().minute.toString().padLeft(2, '0')}'
        : '-';

    final skip = {
      'category',
      'siteCondition',
      'measurementsVerified',
      'sampleCollected',
      'remarks',
      'overallGrade',
      'submittedBy',
      'officerName',
      'officerEmployeeId',
      'submittedAt',
      'vettingRequestId',
    };
    final specEntries = data.entries
        .where((e) => !skip.contains(e.key))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, const Color(0xFF5A3D1F)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  grade,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: AppText.h2.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Officer: $officer ($empId)',
                      style: AppText.label.copyWith(color: Colors.white70),
                    ),
                    Text(
                      'Submitted: $dateStr',
                      style: AppText.label.copyWith(color: Colors.white60),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _gradeColor(grade),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Grade $grade',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Specifications
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Specifications',
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const Divider(),
                ...specEntries.map(
                  (e) => _DetailRow(
                    label: _humanize(e.key),
                    value: _formatValue(e.value),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Universal inspection
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Universal Inspection',
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const Divider(),
                _DetailRow(
                  label: 'Site Condition',
                  value: data['siteCondition'] ?? '-',
                ),
                _DetailRow(
                  label: 'Measurements Verified',
                  value: data['measurementsVerified'] == true ? 'Yes' : 'No',
                  valueColor: data['measurementsVerified'] == true
                      ? AppColors.success
                      : AppColors.error,
                ),
                _DetailRow(
                  label: 'Sample Collected',
                  value: data['sampleCollected'] == true ? 'Yes' : 'No',
                  valueColor: data['sampleCollected'] == true
                      ? AppColors.success
                      : AppColors.error,
                ),
                _DetailRow(
                  label: 'Overall Grade',
                  value: grade,
                  valueColor: _gradeColor(grade),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Remarks
        if ((data['remarks'] ?? '').toString().isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Officer Remarks',
                    style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Divider(),
                  Text(data['remarks'] as String, style: AppText.body),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _humanize(String key) => key
      .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
      .replaceAll('_', ' ')
      .trim()
      .split(' ')
      .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
      .join(' ');

  String _formatValue(dynamic v) {
    if (v is bool) return v ? 'Yes' : 'No';
    return '$v';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});
  final String label, value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 200,
            child: Text(
              label,
              style: AppText.body.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppText.body.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  ADMIN/SUPERADMIN: ALL SUBMISSIONS LIST
// ═══════════════════════════════════════════════════════════════════════════════

class VettingFormSubmissionsScreen extends StatefulWidget {
  const VettingFormSubmissionsScreen({super.key});

  @override
  State<VettingFormSubmissionsScreen> createState() =>
      _VettingFormSubmissionsScreenState();
}

class _VettingFormSubmissionsScreenState
    extends State<VettingFormSubmissionsScreen> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  String _gradeFilter = 'All';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase().trim()),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('vetting_forms')
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const _VettingSubmissionsLoading();
          }
          if (snap.hasError) {
            return _VettingSubmissionsError(message: '${snap.error}');
          }

          final allDocs = snap.data?.docs ?? [];
          var docs = allDocs;

          if (_gradeFilter != 'All') {
            docs = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['overallGrade'] == _gradeFilter;
            }).toList();
          }

          if (_search.isNotEmpty) {
            docs = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              final cat = (data['category'] ?? '').toString().toLowerCase();
              final officer = (data['officerName'] ?? '')
                  .toString()
                  .toLowerCase();
              final empId = (data['officerEmployeeId'] ?? '')
                  .toString()
                  .toLowerCase();
              return cat.contains(_search) ||
                  officer.contains(_search) ||
                  empId.contains(_search);
            }).toList();
          }

          return Stack(
            children: [
              const Positioned.fill(child: _VettingSubmissionsBackdrop()),
              CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    sliver: SliverToBoxAdapter(
                      child: _AnimatedSubmissionEntrance(
                        child: _VettingSubmissionsHero(
                          total: allDocs.length,
                          visible: docs.length,
                          gradeCounts: _gradeCounts(allDocs),
                          activeGrade: _gradeFilter,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                    sliver: SliverToBoxAdapter(
                      child: _AnimatedSubmissionEntrance(
                        delay: const Duration(milliseconds: 80),
                        child: _VettingSubmissionsToolbar(
                          controller: _searchCtrl,
                          search: _search,
                          gradeFilter: _gradeFilter,
                          onClear: () {
                            _searchCtrl.clear();
                            setState(() => _search = '');
                          },
                          onGradeChanged: (v) =>
                              setState(() => _gradeFilter = v),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    sliver: SliverToBoxAdapter(
                      child: _SubmissionsResultHeader(
                        visible: docs.length,
                        total: allDocs.length,
                        search: _search,
                        grade: _gradeFilter,
                      ),
                    ),
                  ),
                  if (docs.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
                        child: _VettingSubmissionsEmpty(
                          search: _search,
                          grade: _gradeFilter,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                      sliver: SliverList.builder(
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final data = docs[i].data() as Map<String, dynamic>;
                          final docId = docs[i].id;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AnimatedSubmissionEntrance(
                              delay: Duration(
                                milliseconds: ((i * 35).clamp(0, 260)).toInt(),
                              ),
                              child: _PremiumSubmissionCard(
                                data: data,
                                docId: docId,
                                index: i,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Map<String, int> _gradeCounts(List<QueryDocumentSnapshot<Object?>> docs) {
    final counts = <String, int>{'A': 0, 'B': 0, 'C': 0, 'Fail': 0};
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final grade = (data['overallGrade'] ?? 'Fail').toString();
      counts[grade] = (counts[grade] ?? 0) + 1;
    }
    return counts;
  }

  // Kept only as a short-term reference while this legacy screen is refreshed.
  // ignore: unused_element
  Widget _legacyBuild(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                const Icon(Icons.fact_check, color: Colors.white, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Vetting Form Submissions',
                        style: AppText.h2.copyWith(color: Colors.white),
                      ),
                      Text(
                        'All officer submissions',
                        style: AppText.label.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search + filter
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search by officer, category…',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _search = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _gradeFilter,
                  underline: const SizedBox(),
                  items: ['All', 'A', 'B', 'C', 'Fail']
                      .map(
                        (g) => DropdownMenuItem(
                          value: g,
                          child: Text('Grade: $g'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _gradeFilter = v!),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('vetting_forms')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var docs = snap.data?.docs ?? [];

                // Grade filter
                if (_gradeFilter != 'All') {
                  docs = docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    return data['overallGrade'] == _gradeFilter;
                  }).toList();
                }

                // Search filter
                if (_search.isNotEmpty) {
                  docs = docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final cat = (data['category'] ?? '')
                        .toString()
                        .toLowerCase();
                    final officer = (data['officerName'] ?? '')
                        .toString()
                        .toLowerCase();
                    final empId = (data['officerEmployeeId'] ?? '')
                        .toString()
                        .toLowerCase();
                    return cat.contains(_search) ||
                        officer.contains(_search) ||
                        empId.contains(_search);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 56,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _search.isNotEmpty
                              ? 'No submissions match "$_search"'
                              : 'No vetting form submissions yet.',
                          style: AppText.h3.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final docId = docs[i].id;
                    return _SubmissionListTile(data: data, docId: docId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionListTile extends StatelessWidget {
  const _SubmissionListTile({required this.data, required this.docId});
  final Map<String, dynamic> data;
  final String docId;

  Color _gradeColor(String g) {
    switch (g) {
      case 'A':
        return AppColors.success;
      case 'B':
        return Colors.blue;
      case 'C':
        return Colors.orange;
      default:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = data['category'] ?? '-';
    final grade = data['overallGrade'] ?? '-';
    final officer = data['officerName'] ?? '-';
    final empId = data['officerEmployeeId'] ?? '';
    final ts = data['submittedAt'];
    final dateStr = ts is Timestamp
        ? '${ts.toDate().day}/${ts.toDate().month}/${ts.toDate().year}'
        : '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VettingFormSubmissionView(docId: docId),
          ),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _gradeColor(grade).withValues(alpha: 0.12),
                child: Text(
                  grade,
                  style: TextStyle(
                    color: _gradeColor(grade),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category, style: AppText.h3),
                    const SizedBox(height: 2),
                    Text('$officer  •  $empId', style: AppText.label),
                    Text(
                      dateStr,
                      style: AppText.label.copyWith(color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumSubmissionCard extends StatelessWidget {
  const _PremiumSubmissionCard({
    required this.data,
    required this.docId,
    required this.index,
  });

  final Map<String, dynamic> data;
  final String docId;
  final int index;

  @override
  Widget build(BuildContext context) {
    final category = (data['category'] ?? '-').toString();
    final grade = (data['overallGrade'] ?? '-').toString();
    final officer = (data['officerName'] ?? '-').toString();
    final empId = (data['officerEmployeeId'] ?? '').toString();
    final ts = data['submittedAt'];
    final dateStr = ts is Timestamp
        ? DateFormat('dd MMM yyyy').format(ts.toDate())
        : '-';
    final timeStr = ts is Timestamp
        ? DateFormat('hh:mm a').format(ts.toDate())
        : '-';
    final gradeColor = _submissionGradeColor(grade);

    return _SubmissionHoverLift(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VettingFormSubmissionView(docId: docId),
            ),
          ),
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFD7E5DE)),
              boxShadow: AppShadow.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        gradeColor.withValues(alpha: 0.18),
                        gradeColor.withValues(alpha: 0.07),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: gradeColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      grade,
                      style: TextStyle(
                        color: gradeColor,
                        fontWeight: FontWeight.w900,
                        fontSize: grade.length > 2 ? 13 : 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            category,
                            style: AppText.h3.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          _SubmissionMiniBadge(
                            icon: Icons.workspace_premium_outlined,
                            label: 'Grade $grade',
                            color: gradeColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _SubmissionInfoChip(
                            icon: Icons.person_outline_rounded,
                            label: officer,
                          ),
                          if (empId.trim().isNotEmpty)
                            _SubmissionInfoChip(
                              icon: Icons.badge_outlined,
                              label: empId,
                            ),
                          _SubmissionInfoChip(
                            icon: Icons.calendar_month_outlined,
                            label: dateStr,
                          ),
                          _SubmissionInfoChip(
                            icon: Icons.schedule_outlined,
                            label: timeStr,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4FAF7),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '#${(index + 1).toString().padLeft(2, '0')}',
                        style: AppText.label.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VettingSubmissionsHero extends StatefulWidget {
  const _VettingSubmissionsHero({
    required this.total,
    required this.visible,
    required this.gradeCounts,
    required this.activeGrade,
  });

  final int total;
  final int visible;
  final Map<String, int> gradeCounts;
  final String activeGrade;

  @override
  State<_VettingSubmissionsHero> createState() =>
      _VettingSubmissionsHeroState();
}

class _VettingSubmissionsHeroState extends State<_VettingSubmissionsHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B4C3E), Color(0xFF2F765F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF123C32,
                ).withValues(alpha: 0.18 + (_controller.value * 0.08)),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -36,
                top: -46,
                child: _SubmissionOrb(
                  size: 156,
                  alpha: 0.12 + (_controller.value * 0.03),
                ),
              ),
              Positioned(
                right: 176,
                bottom: -72,
                child: _SubmissionOrb(size: 120, alpha: 0.06),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 860;
                  final intro = _SubmissionHeroIntro(
                    activeGrade: widget.activeGrade,
                  );
                  final metrics = _SubmissionHeroMetrics(
                    total: widget.total,
                    visible: widget.visible,
                    gradeCounts: widget.gradeCounts,
                  );
                  return wide
                      ? Row(
                          children: [
                            Expanded(child: intro),
                            const SizedBox(width: 22),
                            SizedBox(width: 520, child: metrics),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            intro,
                            const SizedBox(height: 18),
                            metrics,
                          ],
                        );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SubmissionHeroIntro extends StatelessWidget {
  const _SubmissionHeroIntro({required this.activeGrade});

  final String activeGrade;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: const Icon(
            Icons.assignment_turned_in_outlined,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vetting Form Submissions',
                style: AppText.h1.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Review officer-submitted vetting forms, grades, categories, and field inspection history.',
                style: AppText.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.84),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const _SubmissionHeroPill(
                    icon: Icons.verified_outlined,
                    label: 'Officer submissions',
                  ),
                  _SubmissionHeroPill(
                    icon: Icons.filter_alt_outlined,
                    label: activeGrade == 'All'
                        ? 'All grades'
                        : 'Grade $activeGrade active',
                  ),
                  const _SubmissionHeroPill(
                    icon: Icons.auto_awesome_outlined,
                    label: 'Premium review board',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubmissionHeroMetrics extends StatelessWidget {
  const _SubmissionHeroMetrics({
    required this.total,
    required this.visible,
    required this.gradeCounts,
  });

  final int total;
  final int visible;
  final Map<String, int> gradeCounts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _SubmissionMetric(
            label: 'Total',
            value: '$total',
            icon: Icons.inventory_2_outlined,
          ),
          _SubmissionMetric(
            label: 'Visible',
            value: '$visible',
            icon: Icons.visibility_outlined,
          ),
          _SubmissionMetric(
            label: 'Grade A',
            value: '${gradeCounts['A'] ?? 0}',
            icon: Icons.workspace_premium_outlined,
          ),
          _SubmissionMetric(
            label: 'Needs review',
            value: '${(gradeCounts['C'] ?? 0) + (gradeCounts['Fail'] ?? 0)}',
            icon: Icons.report_problem_outlined,
          ),
        ],
      ),
    );
  }
}

class _SubmissionMetric extends StatelessWidget {
  const _SubmissionMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white.withValues(alpha: 0.82), size: 18),
            const SizedBox(height: 10),
            Text(
              value,
              style: AppText.h2.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(label, style: AppText.label.copyWith(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

class _SubmissionHeroPill extends StatelessWidget {
  const _SubmissionHeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 15),
          const SizedBox(width: 6),
          Text(label, style: AppText.label.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _VettingSubmissionsToolbar extends StatelessWidget {
  const _VettingSubmissionsToolbar({
    required this.controller,
    required this.search,
    required this.gradeFilter,
    required this.onClear,
    required this.onGradeChanged,
  });

  final TextEditingController controller;
  final String search;
  final String gradeFilter;
  final VoidCallback onClear;
  final ValueChanged<String> onGradeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD7E5DE)),
        boxShadow: AppShadow.card,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 700;
          final searchBox = TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Search by officer, employee ID, or category...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onClear,
                    )
                  : null,
            ),
          );
          final gradeBox = _GradeFilterDropdown(
            value: gradeFilter,
            onChanged: onGradeChanged,
          );
          return narrow
              ? Column(
                  children: [searchBox, const SizedBox(height: 10), gradeBox],
                )
              : Row(
                  children: [
                    Expanded(child: searchBox),
                    const SizedBox(width: 12),
                    SizedBox(width: 188, child: gradeBox),
                  ],
                );
        },
      ),
    );
  }
}

class _GradeFilterDropdown extends StatelessWidget {
  const _GradeFilterDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.workspace_premium_outlined, size: 18),
        labelText: 'Grade',
      ),
      items: [
        'All',
        'A',
        'B',
        'C',
        'Fail',
      ].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _SubmissionsResultHeader extends StatelessWidget {
  const _SubmissionsResultHeader({
    required this.visible,
    required this.total,
    required this.search,
    required this.grade,
  });

  final int visible;
  final int total;
  final String search;
  final String grade;

  @override
  Widget build(BuildContext context) {
    final filterText = [
      if (grade != 'All') 'Grade $grade',
      if (search.isNotEmpty) 'Search "$search"',
    ].join(' • ');
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            color: AppColors.primary,
            size: 18,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$visible submission${visible == 1 ? '' : 's'} shown',
                style: AppText.h3.copyWith(fontWeight: FontWeight.w900),
              ),
              Text(
                filterText.isEmpty
                    ? 'Showing all $total officer submissions'
                    : filterText,
                style: AppText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VettingSubmissionsEmpty extends StatefulWidget {
  const _VettingSubmissionsEmpty({required this.search, required this.grade});

  final String search;
  final String grade;

  @override
  State<_VettingSubmissionsEmpty> createState() =>
      _VettingSubmissionsEmptyState();
}

class _VettingSubmissionsEmptyState extends State<_VettingSubmissionsEmpty>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.search.isNotEmpty || widget.grade != 'All';
    return Center(
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) =>
            Transform.scale(scale: 1 + (_pulse.value * 0.025), child: child),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFD7E5DE)),
            boxShadow: AppShadow.card,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE4F8EF), Color(0xFFD7EFE7)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                  size: 42,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                filtered ? 'No matching submissions' : 'No submissions yet',
                style: AppText.h2.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                filtered
                    ? 'Try clearing the search or changing the grade filter.'
                    : 'Officer vetting form submissions will appear here once submitted.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmissionInfoChip extends StatelessWidget {
  const _SubmissionInfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF4FAF7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(label, style: AppText.label),
        ],
      ),
    );
  }
}

class _SubmissionMiniBadge extends StatelessWidget {
  const _SubmissionMiniBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: AppText.label.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _SubmissionHoverLift extends StatefulWidget {
  const _SubmissionHoverLift({required this.child});

  final Widget child;

  @override
  State<_SubmissionHoverLift> createState() => _SubmissionHoverLiftState();
}

class _SubmissionHoverLiftState extends State<_SubmissionHoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.01 : 1,
        duration: AppDuration.fast,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          child: widget.child,
        ),
      ),
    );
  }
}

class _AnimatedSubmissionEntrance extends StatelessWidget {
  const _AnimatedSubmissionEntrance({
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 460 + delay.inMilliseconds),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _VettingSubmissionsBackdrop extends StatefulWidget {
  const _VettingSubmissionsBackdrop();

  @override
  State<_VettingSubmissionsBackdrop> createState() =>
      _VettingSubmissionsBackdropState();
}

class _VettingSubmissionsBackdropState
    extends State<_VettingSubmissionsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _SubmissionsBackdropPainter(progress: _controller.value),
      ),
    );
  }
}

class _SubmissionsBackdropPainter extends CustomPainter {
  const _SubmissionsBackdropPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.primary.withValues(alpha: 0.055);
    final drift = progress * 18;
    canvas.drawCircle(Offset(size.width - 122, 108 + drift), 96, paint);
    canvas.drawCircle(Offset(86, size.height - 118 - drift), 136, paint);
  }

  @override
  bool shouldRepaint(covariant _SubmissionsBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _SubmissionOrb extends StatelessWidget {
  const _SubmissionOrb({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: alpha)),
      ),
    );
  }
}

class _VettingSubmissionsLoading extends StatelessWidget {
  const _VettingSubmissionsLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }
}

class _VettingSubmissionsError extends StatelessWidget {
  const _VettingSubmissionsError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Text(
          'Could not load vetting form submissions.\n$message',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.error),
        ),
      ),
    );
  }
}

Color _submissionGradeColor(String grade) {
  switch (grade) {
    case 'A':
      return AppColors.success;
    case 'B':
      return AppColors.info;
    case 'C':
      return AppColors.warning;
    default:
      return AppColors.error;
  }
}
