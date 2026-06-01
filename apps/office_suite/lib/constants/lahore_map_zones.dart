import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Approximate Lahore sales-territory boundaries (outline polygons, not boxes).
class LahoreMapZone {
  const LahoreMapZone({
    required this.id,
    required this.name,
    required this.color,
    required this.outline,
  });

  final String id;
  final String name;
  final Color color;

  /// Territory boundary traced along major roads / neighbourhood edges.
  final List<LatLng> outline;
}

/// Returns true when [point] lies inside [polygon] (ray-casting).
bool pointInLahoreZone(LatLng point, List<LatLng> polygon) {
  if (polygon.length < 3) return false;

  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final xi = polygon[i].longitude;
    final yi = polygon[i].latitude;
    final xj = polygon[j].longitude;
    final yj = polygon[j].latitude;

    final intersects = ((yi > point.latitude) != (yj > point.latitude)) &&
        (point.longitude <
            (xj - xi) * (point.latitude - yi) / (yj - yi) + xi);
    if (intersects) inside = !inside;
  }
  return inside;
}

/// Lahore MAG territory outlines — coordinates follow real area boundaries
/// rather than axis-aligned rectangles.
const List<LahoreMapZone> kLahoreMapZones = [
  LahoreMapZone(
    id: 'gulberg',
    name: 'Zone 1: Gulberg / Liberty',
    color: Color(0xFF1E88E5),
    outline: [
      LatLng(31.5245, 74.3260),
      LatLng(31.5310, 74.3340),
      LatLng(31.5325, 74.3460),
      LatLng(31.5290, 74.3565),
      LatLng(31.5210, 74.3590),
      LatLng(31.5135, 74.3550),
      LatLng(31.5085, 74.3460),
      LatLng(31.5075, 74.3360),
      LatLng(31.5100, 74.3280),
      LatLng(31.5165, 74.3240),
    ],
  ),
  LahoreMapZone(
    id: 'dha',
    name: 'Zone 2: DHA / Cantt',
    color: Color(0xFF43A047),
    outline: [
      LatLng(31.5040, 74.3520),
      LatLng(31.5075, 74.3680),
      LatLng(31.5050, 74.3860),
      LatLng(31.4960, 74.3980),
      LatLng(31.4820, 74.4010),
      LatLng(31.4680, 74.3960),
      LatLng(31.4560, 74.3820),
      LatLng(31.4540, 74.3660),
      LatLng(31.4600, 74.3540),
      LatLng(31.4720, 74.3480),
      LatLng(31.4880, 74.3470),
      LatLng(31.4980, 74.3490),
    ],
  ),
  LahoreMapZone(
    id: 'johar',
    name: 'Zone 3: Johar Town / Allama Iqbal Town',
    color: Color(0xFFF9A825),
    outline: [
      LatLng(31.4920, 74.2380),
      LatLng(31.4960, 74.2580),
      LatLng(31.4940, 74.2780),
      LatLng(31.4880, 74.2940),
      LatLng(31.4760, 74.3000),
      LatLng(31.4620, 74.2980),
      LatLng(31.4500, 74.2880),
      LatLng(31.4420, 74.2720),
      LatLng(31.4400, 74.2540),
      LatLng(31.4460, 74.2400),
      LatLng(31.4580, 74.2340),
      LatLng(31.4720, 74.2320),
      LatLng(31.4840, 74.2340),
    ],
  ),
  LahoreMapZone(
    id: 'model',
    name: 'Zone 4: Model Town / Garden Town',
    color: Color(0xFF8E24AA),
    outline: [
      LatLng(31.5160, 74.2920),
      LatLng(31.5190, 74.3040),
      LatLng(31.5170, 74.3180),
      LatLng(31.5100, 74.3280),
      LatLng(31.5000, 74.3300),
      LatLng(31.4900, 74.3260),
      LatLng(31.4840, 74.3160),
      LatLng(31.4820, 74.3040),
      LatLng(31.4860, 74.2940),
      LatLng(31.4940, 74.2880),
      LatLng(31.5040, 74.2870),
      LatLng(31.5120, 74.2890),
    ],
  ),
  LahoreMapZone(
    id: 'bahria',
    name: 'Zone 5: Bahria Town / Ring Road (South)',
    color: Color(0xFF00897B),
    outline: [
      LatLng(31.3920, 74.1480),
      LatLng(31.3960, 74.1680),
      LatLng(31.3920, 74.1880),
      LatLng(31.3820, 74.2040),
      LatLng(31.3680, 74.2060),
      LatLng(31.3560, 74.1960),
      LatLng(31.3480, 74.1780),
      LatLng(31.3460, 74.1580),
      LatLng(31.3520, 74.1420),
      LatLng(31.3640, 74.1360),
      LatLng(31.3780, 74.1380),
    ],
  ),
  LahoreMapZone(
    id: 'old',
    name: 'Zone 6: Walled City / Old Lahore',
    color: Color(0xFFE53935),
    outline: [
      LatLng(31.5780, 74.2980),
      LatLng(31.5800, 74.3120),
      LatLng(31.5780, 74.3280),
      LatLng(31.5720, 74.3420),
      LatLng(31.5620, 74.3480),
      LatLng(31.5500, 74.3460),
      LatLng(31.5420, 74.3360),
      LatLng(31.5380, 74.3220),
      LatLng(31.5400, 74.3080),
      LatLng(31.5480, 74.2980),
      LatLng(31.5600, 74.2940),
      LatLng(31.5700, 74.2940),
    ],
  ),
];
