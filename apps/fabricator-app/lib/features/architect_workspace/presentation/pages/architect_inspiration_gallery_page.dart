import 'package:app/core/di/injector.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/pages/fabricator_inspiration_gallery_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Architect-facing entry point for the shared Inspiration Gallery.
///
/// The gallery intentionally uses the same production repository and
/// presentation flow as Fabricator/Homeowner so categories, filters, images,
/// wishlist state, and previews remain consistent across roles.
class ArchitectInspirationGalleryPage extends StatelessWidget {
  const ArchitectInspirationGalleryPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<InspirationGalleryCubit>(
      create: (_) =>
          getIt<InspirationGalleryCubit>()
            ..initialize(const InspirationGalleryRoutePayload()),
      child: FabricatorInspirationGalleryPage(onBack: onBack),
    );
  }
}
