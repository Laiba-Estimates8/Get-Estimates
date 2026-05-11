import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/presentation/widgets/home_owner_ar_window_place_view.dart';
import 'package:flutter/material.dart';

/// Fullscreen routed AR placement for a window GLB ([modelSrc] route argument).
class HomeOwnerArWindowPlacePage extends StatefulWidget {
  const HomeOwnerArWindowPlacePage({super.key});

  @override
  State<HomeOwnerArWindowPlacePage> createState() =>
      _HomeOwnerArWindowPlacePageState();
}

class _HomeOwnerArWindowPlacePageState extends State<HomeOwnerArWindowPlacePage> {
  @override
  void initState() {
    super.initState();
    if (!kShowArWindowPlaceFeature) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kShowArWindowPlaceFeature) {
      return const Scaffold(body: SizedBox.shrink());
    }

    final raw = ModalRoute.of(context)?.settings.arguments;
    final map = raw is Map ? raw : const <dynamic, dynamic>{};
    final modelSrc = map['modelSrc']?.toString().trim() ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: const Text('Place in room'),
      ),
      body: modelSrc.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No model URL. Open this screen from preview after generating a window.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          : HomeOwnerArWindowPlaceView(modelUrl: modelSrc),
    );
  }
}
