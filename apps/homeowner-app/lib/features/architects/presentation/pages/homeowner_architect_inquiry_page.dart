import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/architects/data/architect_inquiry_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const _inquiryGreen = Color(0xFF4F9672);
const _inquiryInk = Color(0xFF17252B);
const _inquiryMuted = Color(0xFF667A82);

class HomeownerArchitectInquiryPage extends StatefulWidget {
  const HomeownerArchitectInquiryPage({super.key});

  @override
  State<HomeownerArchitectInquiryPage> createState() =>
      _HomeownerArchitectInquiryPageState();
}

class _HomeownerArchitectInquiryPageState
    extends State<HomeownerArchitectInquiryPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _nameController.dispose();
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final architectUid =
        (RouteArgs.string(args, 'architectUid') ??
                RouteArgs.string(args, 'uid') ??
                RouteArgs.string(args, 'architectId') ??
                '')
            .trim();
    final architectName =
        RouteArgs.string(args, 'architectName') ?? 'Architect';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F7),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _sending ? null : () => Navigator.maybePop(context),
          color: _inquiryGreen,
          icon: const Icon(Icons.arrow_back_rounded, color: _inquiryInk),
        ),
        title: const Text(
          'New conversation',
          style: TextStyle(color: _inquiryInk, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              _buildHero(architectName),
              const SizedBox(height: 22),
              const Text(
                'Tell us about your project',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: _inquiryInk,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'A little context helps the architect prepare a more useful response.',
                style: TextStyle(color: _inquiryMuted, height: 1.4),
              ),
              const SizedBox(height: 18),
              _field(
                controller: _nameController,
                label: 'Your name',
                hint: 'How should the architect address you?',
                icon: Icons.person_outline_rounded,
                validator: _required,
              ),
              _field(
                controller: _titleController,
                label: 'Project title',
                hint: 'e.g. Modern living room renovation',
                icon: Icons.home_work_outlined,
                validator: _required,
              ),
              _field(
                controller: _locationController,
                label: 'Project location',
                hint: 'City or neighborhood (optional)',
                icon: Icons.location_on_outlined,
              ),
              _field(
                controller: _descriptionController,
                label: 'Project brief',
                hint: 'What would you like help with?',
                icon: Icons.edit_note_rounded,
                maxLines: 5,
                validator: _required,
              ),
              const SizedBox(height: 8),
              _buildPrivacyNote(),
              const SizedBox(height: 18),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _sending ? null : () => _send(architectUid),
                  style: FilledButton.styleFrom(
                    backgroundColor: _inquiryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _inquiryGreen.withValues(
                      alpha: .45,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  icon: _sending
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_sending ? 'Sending securely…' : 'Send inquiry'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero(String architectName) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF214D3A), Color(0xFF4F9672)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _inquiryGreen.withValues(alpha: .22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.architecture_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'You’re reaching out to',
                  style: TextStyle(color: Color(0xFFD9F2E4), fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  architectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Architecture consultation',
                  style: TextStyle(color: Color(0xFFE8F8EE), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4EF),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, color: _inquiryGreen, size: 19),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your inquiry is shared only with this architect. You can continue the conversation from your messages.',
              style: TextStyle(
                color: _inquiryInk,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        validator: validator,
        textInputAction: maxLines == 1
            ? TextInputAction.next
            : TextInputAction.newline,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: maxLines > 1,
          prefixIcon: Padding(
            padding: EdgeInsets.only(bottom: maxLines > 1 ? 58 : 0),
            child: Icon(icon, color: _inquiryGreen),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(color: _inquiryGreen, width: 1.4),
          ),
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required';
    return null;
  }

  Future<void> _send(String architectUid) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (architectUid.trim().isEmpty) {
      _showError('This architect profile is no longer available.');
      return;
    }
    setState(() => _sending = true);
    try {
      await ArchitectInquiryService.instance.createInquiry(
        architectUid: architectUid,
        homeownerName: _nameController.text,
        projectTitle: _titleController.text,
        projectType: 'Architecture consultation',
        location: _locationController.text,
        description: _descriptionController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _sending = false);
        _showError(_friendlyError(error));
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _friendlyError(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Your session expired. Please sign in again and retry.';
        case 'unavailable':
          return 'Connection is unavailable. Check your internet and retry.';
        case 'unauthenticated':
          return 'Please sign in before sending an inquiry.';
      }
    }
    if (error is StateError) {
      return error.message.toString();
    }
    return 'We couldn’t send your inquiry. Please try again.';
  }
}
