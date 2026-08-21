import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/architects/data/architect_inquiry_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const _architectGreen = Color(0xFF4F9672);
const _architectInk = Color(0xFF17252B);
const _architectMuted = Color(0xFF667A82);
const _architectMist = Color(0xFFEAF4EF);

class HomeownerArchitectProfilePage extends StatelessWidget {
  const HomeownerArchitectProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final architectUid = RouteArgs.string(args, 'architectUid') ?? '';
    final fallbackName = RouteArgs.string(args, 'architectName') ?? 'Architect';
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: AppBar(
        title: const Text(
          'Architect profile',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFF7FAF8),
        actions: [
          IconButton(
            tooltip: 'Share architect profile',
            onPressed: architectUid.isEmpty
                ? null
                : () => _shareProfile(context, architectUid),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: architectUid.isEmpty
            ? null
            : FirebaseFirestore.instance
                  .collection('architect_public_profiles')
                  .doc(architectUid)
                  .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Profile is temporarily unavailable.'),
            );
          }
          final data = snapshot.data?.data() ?? const <String, dynamic>{};
          final workspace = data['architectWorkspace'] is Map
              ? Map<String, dynamic>.from(data['architectWorkspace'] as Map)
              : const <String, dynamic>{};
          final name =
              '${data['profileName'] ?? workspace['profileName'] ?? ''}'.trim()
                      .isNotEmpty
              ? '${data['profileName'] ?? workspace['profileName']}'.trim()
              : fallbackName;
          final role =
              '${data['profileRole'] ?? workspace['profileRole'] ?? ''}'.trim().isNotEmpty
                  ? '${data['profileRole'] ?? workspace['profileRole']}'.trim()
                  :
              'Architect & Interior Designer';
          final bio =
              '${data['profileBio'] ?? workspace['profileBio'] ?? ''}'.trim().isNotEmpty
                  ? '${data['profileBio'] ?? workspace['profileBio']}'.trim()
                  :
              'Design thoughtful spaces for your next project.';
          final specialties =
              '${data['profileSpecialties'] ?? workspace['profileSpecialties'] ?? ''}'.trim();
          final photoUrl = (data['profilePhotoUrl'] ??
                  workspace['profilePhotoUrl'] ??
                  '')
              .toString()
              .trim();
          final portfolio = _stringMapList(
            data['portfolio'] ?? workspace['portfolio'],
          );
          final projects = _stringMapList(data['projects'] ?? workspace['projects']);
          final designs = (data['designs'] ?? workspace['designs']) is List
              ? (data['designs'] ?? workspace['designs']) as List
              : const [];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_architectGreen, Color(0xFF2F7058)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x254F9672),
                      blurRadius: 22,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .16),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          tooltip: 'Share profile',
                          onPressed: architectUid.isEmpty
                              ? null
                              : () => _shareProfile(context, architectUid),
                          color: Colors.white,
                          icon: const Icon(Icons.ios_share_rounded),
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: Colors.white,
                      backgroundImage: photoUrl.isEmpty
                          ? null
                          : NetworkImage(photoUrl),
                      child: photoUrl.isEmpty
                          ? const Icon(
                              Icons.architecture_rounded,
                              size: 42,
                              color: _architectGreen,
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .86),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .86),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _statCard(
                    (data['yearsExperience'] ?? workspace['yearsExperience'] ?? '—')
                        .toString(),
                    'Experience',
                  ),
                  _statCard(portfolio.length.toString(), 'Portfolio'),
                  _statCard(projects.length.toString(), 'Projects'),
                  _statCard(designs.length.toString(), 'Designs'),
                ],
              ),
              if (specialties.isNotEmpty) ...[
                const SizedBox(height: 22),
                _sectionHeading('Design approach', Icons.auto_awesome_rounded),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _architectMist,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    specialties,
                    style: const TextStyle(
                      color: _architectInk,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _sectionHeading('Portfolio & work', Icons.auto_awesome_outlined),
              const SizedBox(height: 10),
              Text(
                '${portfolio.length} portfolio projects · ${projects.length} recent projects · ${designs.length} original designs',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              if (portfolio.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final item in portfolio.take(4))
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                      leading: const CircleAvatar(
                        child: Icon(Icons.picture_as_pdf_outlined),
                      ),
                      title: Text(item['title'] ?? 'Portfolio project'),
                      subtitle: Text(
                        item['description']?.isNotEmpty == true
                            ? item['description']!
                            : item['fileName'] ?? 'Portfolio document',
                      ),
                      trailing: item['documentUrl']?.isNotEmpty == true
                          ? IconButton(
                              tooltip: 'Open portfolio document',
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => _openDocument(
                                context,
                                item['documentUrl']!,
                              ),
                            )
                          : null,
                    ),
                  ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: architectUid.isEmpty
                    ? null
                    : () => _showInquiryForm(context, architectUid, name),
                icon: const Icon(Icons.chat_bubble_outline),
                style: FilledButton.styleFrom(
                  backgroundColor: _architectGreen,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
                label: const Text('Send inquiry'),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _statCard(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDCE9E2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: _architectGreen,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: _architectMuted),
            ),
          ],
        ),
      ),
    );
  }

  static List<Map<String, String>> _stringMapList(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((entry) {
      final map = Map<String, dynamic>.from(entry);
      return <String, String>{
        'title': '${map['title'] ?? map['name'] ?? 'Portfolio project'}',
        'description': '${map['detail'] ?? map['description'] ?? map['summary'] ?? ''}',
        'documentUrl': '${map['documentUrl'] ?? ''}',
        'fileName': '${map['fileName'] ?? ''}',
      };
    }).toList(growable: false);
  }

  static Future<void> _openDocument(
    BuildContext context,
    String url,
  ) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This portfolio document could not be opened.'),
          ),
        );
      }
    }
  }

  static Widget _sectionHeading(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }

  Future<void> _shareProfile(BuildContext context, String architectUid) async {
    await SharePlus.instance.share(
      ShareParams(
        title: 'Architect profile',
        text:
            'View this architect profile and portfolio in Get Estimates: '
            'getestimates://architect/$architectUid',
      ),
    );
  }

  Future<void> _showInquiryForm(
    BuildContext context,
    String architectUid,
    String architectName,
  ) async {
    final title = TextEditingController();
    final location = TextEditingController();
    final description = TextEditingController();
    final name = TextEditingController();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFFF7FAF8),
      builder: (dialogContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(dialogContext).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                'Start a conversation',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: _architectInk,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Share a few details and $architectName will get back to you.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _architectMuted),
              ),
              const SizedBox(height: 20),
              _inquiryField(
                controller: name,
                label: 'Your name',
                icon: Icons.person_outline_rounded,
              ),
              _inquiryField(
                controller: title,
                label: 'Project title',
                icon: Icons.home_work_outlined,
              ),
              _inquiryField(
                controller: location,
                label: 'Project location',
                icon: Icons.location_on_outlined,
              ),
              _inquiryField(
                controller: description,
                label: 'Tell the architect about your project',
                icon: Icons.edit_note_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Not now'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (name.text.trim().isEmpty ||
                            title.text.trim().isEmpty ||
                            description.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please complete your name, project title, and message.',
                              ),
                            ),
                          );
                          return;
                        }
                        try {
                          await ArchitectInquiryService.instance.createInquiry(
                            architectUid: architectUid,
                            homeownerName: name.text,
                            projectTitle: title.text,
                            projectType: 'Architecture consultation',
                            location: location.text,
                            description: description.text,
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } catch (error) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text('Could not send inquiry: $error'),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Send inquiry'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inquiry sent to the architect.')),
      );
    }
    title.dispose();
    location.dispose();
    description.dispose();
    name.dispose();
  }

  static Widget _inquiryField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: _architectGreen),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
