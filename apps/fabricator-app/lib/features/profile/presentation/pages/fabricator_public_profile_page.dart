import 'package:app/core/di/injector.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/profile/application/usecases/load_public_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/submit_fabricator_public_review_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_fabricator_review_bundle_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FabricatorPublicProfilePage extends StatefulWidget {
  const FabricatorPublicProfilePage({required this.slug, super.key});

  final String slug;

  @override
  State<FabricatorPublicProfilePage> createState() =>
      _FabricatorPublicProfilePageState();
}

class _FabricatorPublicProfilePageState
    extends State<FabricatorPublicProfilePage> {
  late final Future<Result<FabricatorProfile>> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = getIt<LoadPublicProfileUseCase>()(widget.slug);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Result<FabricatorProfile>>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final result = snapshot.data;
        return result?.when(
              success: (profile) => _PublicProfileView(profile: profile),
              failure: (failure) => _PublicProfileScaffold(
                child: _CenteredMessageCard(
                  title: 'Profile unavailable',
                  message: failure.message,
                ),
              ),
            ) ??
            const _PublicProfileScaffold(
              child: Center(
                child: CircularProgressIndicator(color: _PublicPalette.green),
              ),
            );
      },
    );
  }
}

class _PublicProfileView extends StatelessWidget {
  const _PublicProfileView({required this.profile});

  final FabricatorProfile profile;

  @override
  Widget build(BuildContext context) {
    return _PublicProfileScaffold(
      child: StreamBuilder<Result<FabricatorReviewBundle>>(
        stream: getIt<WatchFabricatorReviewBundleUseCase>()(
          fabricatorId: profile.userId,
        ),
        builder: (context, reviewSnapshot) {
          final bundle = reviewSnapshot.data?.when(
            success: (value) => value,
            failure: (_) => null,
          );
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PublicPageHeader(
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 18),
                _ProfileHero(profile: profile, bundle: bundle),
                const SizedBox(height: 18),
                _AboutCard(profile: profile),
                const SizedBox(height: 18),
                _PastProjectsPreview(ownerUserId: profile.userId),
                const SizedBox(height: 18),
                _ReviewSectionCard(
                  title: 'Homeowner Reviews',
                  subtitle:
                      'Verified reviews from real homeowner project relationships.',
                  stats:
                      bundle?.homeownerStats ??
                      FabricatorReviewStats(
                        averageRating: profile.homeownerReviewAverageRating,
                        reviewCount: profile.homeownerReviewCount,
                      ),
                  reviews:
                      bundle?.homeownerReviews ??
                      const <FabricatorReviewItem>[],
                  accentColor: _PublicPalette.green,
                  actionLabel: null,
                  onAction: null,
                  helperText: null,
                ),
                const SizedBox(height: 18),
                _ReviewSectionCard(
                  title: 'Public Reviews',
                  subtitle:
                      'Open feedback from shared-profile visitors. Shown separately from verified homeowner reviews.',
                  stats:
                      bundle?.publicStats ??
                      FabricatorReviewStats(
                        averageRating: profile.publicReviewAverageRating,
                        reviewCount: profile.publicReviewCount,
                      ),
                  reviews:
                      bundle?.publicReviews ?? const <FabricatorReviewItem>[],
                  accentColor: const Color(0xFF0F766E),
                  actionLabel:
                      (bundle?.publicReviewsEnabled ??
                          profile.publicReviewsEnabled)
                      ? 'Write Public Review'
                      : null,
                  onAction:
                      (bundle?.publicReviewsEnabled ??
                          profile.publicReviewsEnabled)
                      ? () => _showPublicReviewSheet(context, profile: profile)
                      : null,
                  helperText:
                      bundle?.publicReviewAvailabilityMessage ??
                      (profile.publicReviewsEnabled
                          ? null
                          : 'Public reviews are currently disabled for this profile.'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPublicReviewSheet(
    BuildContext context, {
    required FabricatorProfile profile,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SubmitPublicReviewSheet(profile: profile),
    );
  }
}

class _PublicProfileScaffold extends StatelessWidget {
  const _PublicProfileScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _PublicPalette.green),
        scaffoldBackgroundColor: _PublicPalette.background,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      child: Scaffold(body: child),
    );
  }
}

class _PublicPageHeader extends StatelessWidget {
  const _PublicPageHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        const SizedBox(width: 8),
        Text(
          'Fabricator Profile',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _PublicPalette.strongText,
          ),
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.profile, this.bundle});

  final FabricatorProfile profile;
  final FabricatorReviewBundle? bundle;

  @override
  Widget build(BuildContext context) {
    final homeownerStats =
        bundle?.homeownerStats ??
        FabricatorReviewStats(
          averageRating: profile.homeownerReviewAverageRating,
          reviewCount: profile.homeownerReviewCount,
        );
    final publicStats =
        bundle?.publicStats ??
        FabricatorReviewStats(
          averageRating: profile.publicReviewAverageRating,
          reviewCount: profile.publicReviewCount,
        );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: _PublicPalette.soft,
                backgroundImage: profile.hasProfileImage
                    ? NetworkImage(profile.profileImageUrl)
                    : null,
                child: profile.hasProfileImage
                    ? null
                    : Text(
                        profile.initials,
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: _PublicPalette.text,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _PublicPalette.strongText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.displayWorkCategory,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: _PublicPalette.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      profile.displayCity,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: _PublicPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricPill(
                label: 'Verified homeowner',
                value: homeownerStats.averageLabel,
                icon: Icons.verified_rounded,
                color: _PublicPalette.green,
              ),
              _MetricPill(
                label: 'Public reviews',
                value: publicStats.averageLabel,
                icon: Icons.public_rounded,
                color: const Color(0xFF0F766E),
              ),
              _MetricPill(
                label: 'Share URL',
                value: profile.resolvedPublicProfileSlug,
                icon: Icons.link_rounded,
                color: const Color(0xFF2563EB),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: _PublicPalette.strongText,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: _PublicPalette.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.profile});

  final FabricatorProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _PublicPalette.strongText,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            profile.displayAbout,
            style: GoogleFonts.poppins(
              fontSize: 14,
              height: 1.55,
              color: _PublicPalette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _PastProjectsPreview extends StatelessWidget {
  const _PastProjectsPreview({required this.ownerUserId});

  final String ownerUserId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Past Projects',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _PublicPalette.strongText,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('fabricators')
                .doc(ownerUserId)
                .collection('past_projects')
                .where('isPublishedOnProfile', isEqualTo: true)
                .orderBy('displayOrder')
                .limit(3)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: CircularProgressIndicator(
                      color: _PublicPalette.green,
                    ),
                  ),
                );
              }
              final docs =
                  snapshot.data?.docs ??
                  const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              if (docs.isEmpty) {
                return Text(
                  'No public past projects shared yet.',
                  style: GoogleFonts.poppins(color: _PublicPalette.muted),
                );
              }
              return Column(
                children: docs
                    .map((doc) {
                      final data = doc.data();
                      final title = (data['title'] ?? '').toString().trim();
                      final summary = (data['summary'] ?? '').toString().trim();
                      final description = (data['description'] ?? '')
                          .toString()
                          .trim();
                      return Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: _PublicPalette.soft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title.isEmpty ? 'Untitled project' : title,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                color: _PublicPalette.strongText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summary.isEmpty ? description : summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: _PublicPalette.text,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReviewSectionCard extends StatelessWidget {
  const _ReviewSectionCard({
    required this.title,
    required this.subtitle,
    required this.stats,
    required this.reviews,
    required this.accentColor,
    required this.actionLabel,
    required this.onAction,
    required this.helperText,
  });

  final String title;
  final String subtitle;
  final FabricatorReviewStats stats;
  final List<FabricatorReviewItem> reviews;
  final Color accentColor;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _PublicPalette.strongText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: _PublicPalette.muted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null && onAction != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${stats.averageLabel} · ${stats.countLabel}',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          if (helperText != null && helperText!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              helperText!,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _PublicPalette.text,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (reviews.isEmpty)
            Text(
              'No reviews published yet.',
              style: GoogleFonts.poppins(color: _PublicPalette.muted),
            )
          else
            for (final review in reviews) ...[
              _ReviewTile(review: review, accentColor: accentColor),
              if (review != reviews.last) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.accentColor});

  final FabricatorReviewItem review;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PublicPalette.soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.displayReviewerName,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: _PublicPalette.strongText,
                  ),
                ),
              ),
              Icon(Icons.star_rounded, size: 16, color: accentColor),
              const SizedBox(width: 4),
              Text(
                review.rating.toStringAsFixed(1),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (review.verified)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4EE),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Verified homeowner',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _PublicPalette.green,
                ),
              ),
            ),
          Text(
            review.displayReviewText,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: _PublicPalette.text,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitPublicReviewSheet extends StatefulWidget {
  const _SubmitPublicReviewSheet({required this.profile});

  final FabricatorProfile profile;

  @override
  State<_SubmitPublicReviewSheet> createState() =>
      _SubmitPublicReviewSheetState();
}

class _SubmitPublicReviewSheetState extends State<_SubmitPublicReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _reviewController = TextEditingController();
  double _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final result = await getIt<SubmitFabricatorPublicReviewUseCase>()(
      SubmitFabricatorPublicReviewInput(
        fabricatorId: widget.profile.userId,
        fabricatorSlug: widget.profile.resolvedPublicProfileSlug,
        displayName: _nameController.text.trim(),
        city: _cityController.text.trim(),
        reviewText: _reviewController.text.trim(),
        rating: _rating,
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    result.when(
      success: (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Public review submitted.')),
        );
      },
      failure: (failure) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Write Public Review',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _PublicPalette.strongText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your review will appear separately from verified homeowner reviews.',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    color: _PublicPalette.muted,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Your name'),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Please enter your name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'City (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Rating',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
                Slider(
                  value: _rating,
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: _rating.toStringAsFixed(0),
                  onChanged: (value) => setState(() => _rating = value),
                ),
                TextFormField(
                  controller: _reviewController,
                  minLines: 4,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Review',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 8
                      ? 'Please write a little more detail.'
                      : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: _PublicPalette.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      _submitting ? 'Submitting...' : 'Submit Review',
                    ),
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

class _CenteredMessageCard extends StatelessWidget {
  const _CenteredMessageCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: _PublicPalette.strongText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: _PublicPalette.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicPalette {
  const _PublicPalette._();

  static const background = Color(0xFFF4F7FA);
  static const soft = Color(0xFFF1F5F9);
  static const strongText = Color(0xFF0F172A);
  static const text = Color(0xFF334155);
  static const muted = Color(0xFF64748B);
  static const green = Color(0xFF3B7259);
}
