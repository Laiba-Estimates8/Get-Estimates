import 'package:flutter/material.dart';

class SpaceRoom {
  const SpaceRoom({
    required this.id,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    this.imageUrl,
    this.iconSvgBase64,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String? imageUrl;
  final String? iconSvgBase64;
}
