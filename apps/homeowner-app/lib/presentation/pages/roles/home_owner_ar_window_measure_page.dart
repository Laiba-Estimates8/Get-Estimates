import 'package:app/core/feature_flags/home_owner_ar_features.dart';
import 'package:app/presentation/widgets/home_owner_ar_window_measure_view.dart';
import 'package:flutter/material.dart';

/// Routed AR measure screen (same content as [showHomeOwnerArWindowMeasureOverlay]).
class HomeOwnerArWindowMeasurePage extends StatefulWidget {
  const HomeOwnerArWindowMeasurePage({super.key});

  @override
  State<HomeOwnerArWindowMeasurePage> createState() =>
      _HomeOwnerArWindowMeasurePageState();
}

class _HomeOwnerArWindowMeasurePageState
    extends State<HomeOwnerArWindowMeasurePage> {
  @override
  void initState() {
    super.initState();
    if (!kShowArWindowMeasureFeature) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kShowArWindowMeasureFeature) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('AR measure')),
      body: HomeOwnerArWindowMeasureView(
        onApply: (widthM, heightM) {
          Navigator.of(
            context,
          ).pop(<String, dynamic>{'widthM': widthM, 'heightM': heightM});
        },
      ),
    );
  }
}
