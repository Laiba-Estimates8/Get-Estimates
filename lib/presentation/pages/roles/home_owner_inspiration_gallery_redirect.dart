import 'package:app/app/router/app_router.dart';
import 'package:flutter/material.dart';

/// Replaces removed Front Elevation / Style screens with the inspiration gallery.
class HomeOwnerInspirationGalleryRedirect extends StatefulWidget {
  const HomeOwnerInspirationGalleryRedirect({
    super.key,
    this.fallbackArguments = const <String, dynamic>{},
  });

  /// Used when the route has no arguments (e.g. Railings from hub).
  final Map<String, dynamic> fallbackArguments;

  @override
  State<HomeOwnerInspirationGalleryRedirect> createState() =>
      _HomeOwnerInspirationGalleryRedirectState();
}

class _HomeOwnerInspirationGalleryRedirectState
    extends State<HomeOwnerInspirationGalleryRedirect> {
  bool _didSchedule = false;

  static void _stripLegacyKeys(Map<String, dynamic> m) {
    m.remove('safetyGrillsFrontElevationId');
    m.remove('safetyGrillsStyleId');
    m.remove('safetyGrillsStyle');
    m.remove('frontElevationStyle');
    m.remove('mainGateStyle');
    m.remove('selectedStyle');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didSchedule) return;
    _didSchedule = true;

    final raw = ModalRoute.of(context)?.settings.arguments;
    final merged = Map<String, dynamic>.from(widget.fallbackArguments);
    if (raw is Map) {
      merged.addAll(Map<String, dynamic>.from(raw));
    }
    _stripLegacyKeys(merged);
    if (!merged.containsKey('materialType')) {
      merged['materialType'] = 'UPVC';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        AppRouter.homeOwnerInspirationGallery,
        arguments: merged,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
