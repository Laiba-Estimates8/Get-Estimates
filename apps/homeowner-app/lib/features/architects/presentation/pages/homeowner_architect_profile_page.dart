import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/architects/data/architect_inquiry_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class HomeownerArchitectProfilePage extends StatelessWidget {
  const HomeownerArchitectProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final architectUid = RouteArgs.string(args, 'architectUid') ?? '';
    final fallbackName = RouteArgs.string(args, 'architectName') ?? 'Architect';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Architect Profile'),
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
              CircleAvatar(
                radius: 38,
                child: const Icon(Icons.architecture, size: 34),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(role, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              Text(bio),
              if (specialties.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Specialties: $specialties'),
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
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.photo_library_outlined),
                    ),
                    title: Text(item['title'] ?? 'Portfolio project'),
                    subtitle: Text(item['description'] ?? 'Architectural work'),
                  ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: architectUid.isEmpty
                    ? null
                    : () => _showInquiryForm(context, architectUid, name),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Contact Architect'),
              ),
            ],
          );
        },
      ),
    );
  }

  static List<Map<String, String>> _stringMapList(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((entry) {
      final map = Map<String, dynamic>.from(entry);
      return <String, String>{
        'title': '${map['title'] ?? map['name'] ?? 'Portfolio project'}',
        'description': '${map['description'] ?? map['summary'] ?? 'Architectural work'}',
      };
    }).toList(growable: false);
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
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Contact $architectName'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Your name'),
              ),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Project title'),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: 'Project location',
                ),
              ),
              TextField(
                controller: description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Tell the architect about your project',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty || title.text.trim().isEmpty) return;
              await ArchitectInquiryService.instance.createInquiry(
                architectUid: architectUid,
                homeownerName: name.text,
                projectTitle: title.text,
                projectType: 'Architecture consultation',
                location: location.text,
                description: description.text,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('Send inquiry'),
          ),
        ],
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
}
