import 'package:app/core/navigation/route_args.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architects/data/architect_inquiry_service.dart';
import 'package:app/features/architects/data/architect_project_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:app/shared/widgets/firestore_image.dart';

const _architectGreen = Color(0xFF4F9672);
const _architectInk = Color(0xFF17252B);
const _architectMuted = Color(0xFF667A82);
const _architectMist = Color(0xFFEAF4EF);

class HomeownerArchitectProfilePage extends StatelessWidget {
  const HomeownerArchitectProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final architectUid =
        (RouteArgs.string(args, 'architectUid') ??
                RouteArgs.string(args, 'uid') ??
                RouteArgs.string(args, 'architectId') ??
                '')
            .trim();
    final fallbackName = RouteArgs.string(args, 'architectName') ?? 'Designer';
    final fallbackAvatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text(
          'Designer Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => _handleBack(context),
          icon: const Icon(Icons.arrow_back_rounded),
          color: AppColors.primaryGrStart,
        ),
        backgroundColor: const Color(0xFFF4F7FB),
        foregroundColor: const Color(0xFF101828),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Share designer profile',
            onPressed: architectUid.isEmpty
                ? null
                : () => _shareProfile(context, architectUid),
            color: _architectGreen,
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
              '${data['profileName'] ?? workspace['profileName'] ?? ''}'
                  .trim()
                  .isNotEmpty
              ? '${data['profileName'] ?? workspace['profileName']}'.trim()
              : fallbackName;
          const role = 'Designer';
          final bio =
              '${data['profileBio'] ?? workspace['profileBio'] ?? ''}'
                  .trim()
                  .isNotEmpty
              ? '${data['profileBio'] ?? workspace['profileBio']}'.trim()
              : 'Design thoughtful spaces for your next project.';
          final specialties =
              '${data['profileSpecialties'] ?? workspace['profileSpecialties'] ?? ''}'
                  .trim();
          final photoUrl =
              (data['profilePhotoUrl'] ??
                      data['avatarUrl'] ??
                      workspace['profilePhotoUrl'] ??
                      fallbackAvatarUrl)
                  .toString()
                  .trim();
          final portfolio = _stringMapList(
            data['portfolio'] ?? workspace['portfolio'],
          );
          final projects = _stringMapList(
            data['projects'] ?? workspace['projects'],
          );
          final designs = (data['designs'] ?? workspace['designs']) is List
              ? (data['designs'] ?? workspace['designs']) as List
              : const [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3F9),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F3D2B),
                      blurRadius: 12,
                      offset: Offset(0, 5),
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
                          color: _architectGreen,
                          icon: const Icon(Icons.ios_share_rounded),
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFFDDEDE5),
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
                    if (data['verificationStatus'] == 'approved' &&
                        data['profileComplete'] == true &&
                        !['suspended', 'disabled', 'rejected'].contains(data['accountStatus']))
                      Tooltip(
                        message: 'Verified Designer',
                        child: Semantics(label: 'Verified Designer',
                          child: const Icon(Icons.verified, color: _architectGreen)),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        role,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _architectMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _architectInk,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Message designer',
                          onPressed: architectUid.isEmpty
                              ? null
                              : () => _openInquiry(
                                  context,
                                  architectUid,
                                  name,
                                  photoUrl,
                                ),
                          color: _architectGreen,
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _architectMuted,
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
                    (data['yearsExperience'] ??
                            workspace['yearsExperience'] ??
                            '—')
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
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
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
                              color: _architectGreen,
                              onPressed: () =>
                                  _openDocument(context, item['documentUrl']!),
                            )
                          : null,
                    ),
                  ),
              ],
              if (projects.isNotEmpty) ...[
                const SizedBox(height: 24),
                _sectionHeading('Projects', Icons.home_work_outlined),
                const SizedBox(height: 10),
                for (final project in projects.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _projectCard(project),
                  ),
              ],
              const SizedBox(height: 28),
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
    return raw
        .whereType<Map>()
        .map((entry) {
          final map = Map<String, dynamic>.from(entry);
          return <String, String>{
            'title': '${map['title'] ?? map['name'] ?? 'Portfolio project'}',
            'description':
                '${map['detail'] ?? map['description'] ?? map['summary'] ?? ''}',
            'documentUrl': '${map['documentUrl'] ?? ''}',
            'fileName': '${map['fileName'] ?? ''}',
            'imageUrl': architectProjectImage(map),
            'location': '${map['location'] ?? map['locationLabel'] ?? ''}',
            'date': '${map['completedOn'] ?? map['date'] ?? ''}',
            'price': '${map['priceLabel'] ?? map['budget'] ?? ''}',
          };
        })
        .toList(growable: false);
  }

  static Widget _projectCard(Map<String, String> project) {
    final imageUrl = project['imageUrl']?.trim() ?? '';
    final title = project['title']?.trim().isNotEmpty == true
        ? project['title']!.trim()
        : 'Architecture project';
    final description = project['description']?.trim() ?? '';
    final location = project['location']?.trim() ?? '';
    final date = project['date']?.trim() ?? '';
    final price = project['price']?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE9E2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D173B2A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 92,
              height: 88,
              child: imageUrl.isNotEmpty
                  ? FirestoreImage(uri: imageUrl, fit: BoxFit.cover)
                  : const ColoredBox(
                      color: _architectMist,
                      child: Icon(
                        Icons.architecture_rounded,
                        color: _architectGreen,
                        size: 34,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _architectInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _architectMuted,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    if (location.isNotEmpty)
                      _projectMeta(Icons.location_on_outlined, location),
                    if (date.isNotEmpty)
                      _projectMeta(Icons.event_available_outlined, date),
                    if (price.isNotEmpty)
                      _projectMeta(Icons.payments_outlined, price),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: _architectGreen),
        ],
      ),
    );
  }

  static Widget _projectMeta(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _architectGreen),
        const SizedBox(width: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _architectMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  static Future<void> _openDocument(BuildContext context, String url) async {
    if (url.trim().isEmpty) return;
    final result = await AppRouter.push<bool>(
      context,
      AppRouter.homeOwnerPortfolioPdfViewer,
      arguments: <String, String>{
        'documentUrl': url.trim(),
        'documentTitle': 'Portfolio document',
      },
    );
    if (result == false && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This portfolio document could not be opened.'),
        ),
      );
    }
  }

  static Widget _sectionHeading(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  Future<void> _shareProfile(BuildContext context, String architectUid) async {
    await SharePlus.instance.share(
      ShareParams(
        title: 'Designer profile',
        text:
            'View this designer profile and portfolio in Get Estimates: '
            'getestimates://architect/$architectUid',
      ),
    );
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  Future<void> _openInquiry(
    BuildContext context,
    String architectUid,
    String architectName,
    String architectAvatarUrl,
  ) async {
    try {
      final inquiryId = await ArchitectInquiryService.instance
          .ensureDirectConversation(
            architectUid: architectUid,
            architectName: architectName,
            architectAvatarUrl: architectAvatarUrl,
          );
      if (!context.mounted) return;
      await AppRouter.push<void>(
        context,
        AppRouter.homeOwnerArchitectChat,
        arguments: <String, String>{
          'inquiryId': inquiryId,
          'architectUid': architectUid,
          'architectName': architectName,
          'architectAvatarUrl': architectAvatarUrl,
          'homeownerName': architectName,
          'projectTitle': 'Architecture consultation',
        },
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Conversation could not be opened: $error')),
      );
    }
  }
}
