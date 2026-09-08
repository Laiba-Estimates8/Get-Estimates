import 'package:flutter/material.dart';

class LaunchPromotionDialog extends StatelessWidget {
  const LaunchPromotionDialog({super.key});

  static const _green = Color(0xFF143E30);
  static const _lime = Color(0xFFDDF3B0);
  static const _cardMaxWidth = 362.0;

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final alignment = platform == TargetPlatform.android
        ? const Alignment(0, 0.46)
        : const Alignment(0, 0.7);

    return Dialog(
      alignment: alignment,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: AspectRatio(
                aspectRatio: 0.7,
                child: ClipRRect(
                  key: const ValueKey('launch-promotion-card'),
                  borderRadius: BorderRadius.circular(26),
                  child: ColoredBox(
                    color: _green,
                    child: Stack(
                      children: [
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(24, 28, 64, 26),
                                child: Text(
                                  'GET ESTIMATES',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  'BIG IDEAS. BEAUTIFUL HOMES.',
                                  style: TextStyle(
                                    color: _lime,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(24, 12, 24, 16),
                                child: Text(
                                  'Your dream\nhome\nstarts here.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 38,
                                    height: 1.08,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  'Discover designs. Plan your budget.\nBring your space to life.',
                                  style: TextStyle(
                                    color: Color(0xFFDBE7DF),
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Image.asset(
                                    'assets/images/home_owner_hero_bg.jpg',
                                    height: 235,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    excludeFromSemantics: true,
                                  ),
                                  const Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            _green,
                                            Colors.transparent,
                                            Color(0xCC143E30),
                                          ],
                                          stops: [0, 0.35, 1],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_outlined,
                                          color: _lime,
                                          size: 18,
                                        ),
                                        SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'A little inspiration. Endless possibilities.',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton(
                            tooltip: 'Close promotion',
                            onPressed: () => Navigator.of(context).pop(false),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 18,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              minimumSize: const Size(44, 44),
                              shape: const RoundedRectangleBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: _lime,
                  foregroundColor: _green,
                  minimumSize: const Size.fromHeight(56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Explore designs'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
