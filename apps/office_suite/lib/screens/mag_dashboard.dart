import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:office_suite/constants/lahore_map_zones.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/models/lead_model.dart';
import 'package:office_suite/theme/breakpoints.dart';

class MAGDashboard extends StatelessWidget {
  const MAGDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Market Analysis & Growth',
      icon: Icons.insights,
      subtitle: 'Lead generation and market scaling',
      role: 'MAG',
      capabilities: const [
        'Generate and analyze Hot Maps for high-density areas.',
        'Create and route new leads into Office Suite.',
        'Update pricing catalogs on the admin panel.',
        'Generate and assign site-visit tasks to FSEs.',
      ],
      homeBuilder: (context, role) => const _MAGHomeView(),
    );
  }
}

class _MAGHomeView extends StatefulWidget {
  const _MAGHomeView();

  @override
  State<_MAGHomeView> createState() => _MAGHomeViewState();
}

class _MAGHomeViewState extends State<_MAGHomeView> {
  final LeadsService _leadsService = LeadsService();
  final MapController _mapController = MapController();
  final List<Polygon> _zonePolygons = _buildLahoreZonePolygons();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _leadsService.getLeadsStream(),
      builder: (context, snapshot) {
        final leads = snapshot.hasData
            ? snapshot.data!.docs
                  .map((d) => LeadModel.fromFirestore(d))
                  .toList()
            : <LeadModel>[];

        final total = leads.length;
        final assigned = leads.where((l) => l.status == 'Assigned').length;
        final approved = leads.where((l) => l.status == 'Approved').length;

        final markers = <Marker>[];
        for (final l in leads) {
          if (l.hasLocation) {
            final title = l.customerName.isNotEmpty
                ? l.customerName
                : l.address;
            markers.add(
              Marker(
                point: LatLng(l.latitude!, l.longitude!),
                width: 22,
                height: 22,
                child: Tooltip(
                  message: '$title\n${l.status} • ${l.phone}',
                  child: Container(
                    decoration: BoxDecoration(
                      color: _markerColor(l.status),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
        }

        final zoneStats = _computeZoneStats(leads);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Stats row ──
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children:
                    [
                      _StatCard(
                        label: 'Total Leads',
                        value: '$total',
                        icon: Icons.person_search,
                        color: const Color(0xFF3C2A11),
                      ),
                      _StatCard(
                        label: 'Assigned',
                        value: '$assigned',
                        icon: Icons.assignment_ind,
                        color: Colors.blue,
                      ),
                      _StatCard(
                        label: 'Approved',
                        value: '$approved',
                        icon: Icons.check_circle,
                        color: Colors.green,
                      ),
                    ].map((w) {
                      final columns = adaptiveColumns(
                        context,
                        compact: 1,
                        medium: 2,
                        expanded: 3,
                      );
                      final width =
                          (MediaQuery.of(context).size.width -
                              (16 * 2) -
                              ((columns - 1) * 12)) /
                          columns;
                      return SizedBox(
                        width: width.clamp(220, 380).toDouble(),
                        child: w,
                      );
                    }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Lead Heat Map ──
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.map, color: Color(0xFF3C2A11)),
                          SizedBox(width: 8),
                          Text(
                            'Lead Heat Map',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 300,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(
                            children: [
                              FlutterMap(
                                mapController: _mapController,
                                options: const MapOptions(
                                  initialCenter: LatLng(31.5204, 74.3487),
                                  initialZoom: 10.8,
                                  minZoom: 8,
                                  maxZoom: 18,
                                  interactionOptions: InteractionOptions(
                                    flags:
                                        InteractiveFlag.all &
                                        ~InteractiveFlag.rotate,
                                  ),
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                                    subdomains: const ['a', 'b', 'c', 'd'],
                                    userAgentPackageName:
                                        'com.getestimates.office_suite',
                                  ),
                                  PolygonLayer(polygons: _zonePolygons),
                                  MarkerLayer(markers: markers),
                                ],
                              ),
                              Positioned(
                                right: 8,
                                bottom: 8,
                                child: _LeadMapZoomControls(
                                  controller: _mapController,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: const [
                          _MapLegendDot(label: 'New', color: Colors.grey),
                          _MapLegendDot(label: 'Assigned', color: Colors.blue),
                          _MapLegendDot(
                            label: 'Interested',
                            color: Colors.amber,
                          ),
                          _MapLegendDot(label: 'Vetting', color: Colors.purple),
                          _MapLegendDot(label: 'BidSent', color: Colors.teal),
                          _MapLegendDot(label: 'Approved', color: Colors.green),
                          _MapLegendDot(label: 'Rejected', color: Colors.red),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Lahore Zone Coverage (from lead coordinates)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: zoneStats.entries.map((e) {
                          final z = e.key;
                          final s = e.value;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: z.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: z.color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '${z.name}: ${s.total}  '
                              '(New ${s.newLeads}, Assigned ${s.assigned}, Vetting ${s.vetting}, Approved ${s.approved})',
                              style: TextStyle(
                                fontSize: 12,
                                color: z.color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Lead list ──
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 680;
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'All Leads',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () => _showCreateLead(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Create Lead'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF3C2A11),
                          ),
                        ),
                      ],
                    );
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'All Leads',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _showCreateLead(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Create Lead'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3C2A11),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              if (leads.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No leads yet. Create one above.')),
                )
              else
                ...leads.map((l) => _LeadRow(lead: l)),
            ],
          ),
        );
      },
    );
  }

  Color _markerColor(String status) {
    switch (status) {
      case 'Assigned':
        return Colors.blue;
      case 'Interested':
        return Colors.amber;
      case 'Vetting':
        return Colors.purple;
      case 'BidSent':
        return Colors.teal;
      case 'Approved':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  static List<Polygon> _buildLahoreZonePolygons() {
    return kLahoreMapZones.map((z) {
      return Polygon(
        points: z.outline,
        color: z.color.withValues(alpha: 0.06),
        borderColor: z.color,
        borderStrokeWidth: 2.5,
      );
    }).toList();
  }

  Map<LahoreMapZone, _ZoneStats> _computeZoneStats(List<LeadModel> leads) {
    final map = <LahoreMapZone, _ZoneStats>{
      for (final z in kLahoreMapZones) z: _ZoneStats(),
    };
    for (final lead in leads) {
      if (!lead.hasLocation) continue;
      final zone = _zoneFor(lead.latitude!, lead.longitude!);
      if (zone == null) continue;
      final stats = map[zone]!;
      stats.total++;
      switch (lead.status) {
        case 'New':
          stats.newLeads++;
          break;
        case 'Assigned':
          stats.assigned++;
          break;
        case 'Vetting':
          stats.vetting++;
          break;
        case 'Approved':
          stats.approved++;
          break;
      }
    }
    return map;
  }

  LahoreMapZone? _zoneFor(double lat, double lng) {
    final point = LatLng(lat, lng);
    for (final z in kLahoreMapZones) {
      if (pointInLahoreZone(point, z.outline)) return z;
    }
    return null;
  }

  void _showCreateLead(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final plotCtrl = TextEditingController();
    final blockCtrl = TextEditingController();
    final sectorCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final schemeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Lead'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Customer / Applicant name',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  hintText: '+92 3XX XXX XXXX',
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: plotCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Plot No',
                        hintText: '123-A',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: blockCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Block',
                        hintText: 'D',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: sectorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sector',
                        hintText: 'C-1',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: areaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Area',
                  hintText: 'e.g. DHA Phase 6, Lahore',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: schemeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Scheme Name',
                  hintText: 'e.g. Bahria Town',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3C2A11),
            ),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final parts = <String>[];
              if (plotCtrl.text.trim().isNotEmpty) {
                parts.add('Plot ${plotCtrl.text.trim()}');
              }
              if (blockCtrl.text.trim().isNotEmpty) {
                parts.add('Block ${blockCtrl.text.trim()}');
              }
              if (sectorCtrl.text.trim().isNotEmpty) {
                parts.add('Sector ${sectorCtrl.text.trim()}');
              }
              if (areaCtrl.text.trim().isNotEmpty) {
                parts.add(areaCtrl.text.trim());
              }
              if (schemeCtrl.text.trim().isNotEmpty) {
                parts.add(schemeCtrl.text.trim());
              }

              await LeadsService().createLead(
                LeadModel(
                  id: '',
                  customerName: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  address: parts.join(', '),
                  status: 'New',
                  createdBy: 'mag',
                  createdAt: DateTime.now(),
                  plotNo: plotCtrl.text.trim().isNotEmpty
                      ? plotCtrl.text.trim()
                      : null,
                  block: blockCtrl.text.trim().isNotEmpty
                      ? blockCtrl.text.trim()
                      : null,
                  sector: sectorCtrl.text.trim().isNotEmpty
                      ? sectorCtrl.text.trim()
                      : null,
                  area: areaCtrl.text.trim().isNotEmpty
                      ? areaCtrl.text.trim()
                      : null,
                  schemeName: schemeCtrl.text.trim().isNotEmpty
                      ? schemeCtrl.text.trim()
                      : null,
                ),
              );
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Lead created')));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _ZoneStats {
  int total = 0;
  int newLeads = 0;
  int assigned = 0;
  int vetting = 0;
  int approved = 0;
}

class _LeadRow extends StatelessWidget {
  const _LeadRow({required this.lead});
  final LeadModel lead;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _color(lead.status),
          child: const Icon(Icons.person, color: Colors.white, size: 18),
        ),
        title: Text(
          lead.customerName.isNotEmpty ? lead.customerName : lead.fullAddress,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '${lead.phone.isNotEmpty ? lead.phone : lead.fullAddress} • ${lead.status}',
        ),
        trailing: Text(
          lead.status,
          style: TextStyle(
            color: _color(lead.status),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Color _color(String s) {
    switch (s) {
      case 'Assigned':
        return Colors.blue;
      case 'Interested':
        return Colors.amber;
      case 'Vetting':
        return Colors.purple;
      case 'BidSent':
        return Colors.teal;
      case 'Approved':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color,
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MapLegendDot extends StatelessWidget {
  const _MapLegendDot({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

/// Compact frosted-glass zoom controls pinned to the map's bottom-right.
class _LeadMapZoomControls extends StatelessWidget {
  const _LeadMapZoomControls({required this.controller});

  final MapController controller;

  static const double _minZoom = 8;
  static const double _maxZoom = 18;

  void _zoomBy(double delta) {
    final camera = controller.camera;
    final next = (camera.zoom + delta).clamp(_minZoom, _maxZoom);
    controller.move(camera.center, next);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FrostGlassMapButton(
                label: '+',
                tooltip: 'Zoom in',
                onPressed: () => _zoomBy(1),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.55),
              ),
              _FrostGlassMapButton(
                label: '−',
                tooltip: 'Zoom out',
                onPressed: () => _zoomBy(-1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrostGlassMapButton extends StatelessWidget {
  const _FrostGlassMapButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  static const double _size = 32;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: _size,
            height: _size,
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF3C2A11),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
