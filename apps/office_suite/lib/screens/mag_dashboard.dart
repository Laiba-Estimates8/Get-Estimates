import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:office_suite/widgets/role_dashboard_with_modules.dart';
import 'package:office_suite/services/leads_service.dart';
import 'package:office_suite/models/lead_model.dart';
import 'package:office_suite/theme/breakpoints.dart';

class MAGDashboard extends StatelessWidget {
  const MAGDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardWithModules(
      title: 'Marketing, Analytics & Growth',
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
  final Set<Polygon> _zonePolygons = _buildLahoreZonePolygons();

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

        final markers = <Marker>{};
        for (final l in leads) {
          if (l.hasLocation) {
            markers.add(Marker(
              markerId: MarkerId(l.id),
              position: LatLng(l.latitude!, l.longitude!),
              infoWindow: InfoWindow(
                  title: l.customerName.isNotEmpty ? l.customerName : l.address,
                  snippet: '${l.status} • ${l.phone}'),
              icon: BitmapDescriptor.defaultMarkerWithHue(_markerHue(l.status)),
            ));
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
                children: [
                  _StatCard(
                      label: 'Total Leads',
                      value: '$total',
                      icon: Icons.person_search,
                      color: const Color(0xFF3C2A11)),
                  _StatCard(
                      label: 'Assigned',
                      value: '$assigned',
                      icon: Icons.assignment_ind,
                      color: Colors.blue),
                  _StatCard(
                      label: 'Approved',
                      value: '$approved',
                      icon: Icons.check_circle,
                      color: Colors.green),
                ].map((w) {
                  final columns = adaptiveColumns(context,
                      compact: 1, medium: 2, expanded: 3);
                  final width = (MediaQuery.of(context).size.width -
                          (16 * 2) -
                          ((columns - 1) * 12)) /
                      columns;
                  return SizedBox(
                      width: width.clamp(220, 380).toDouble(), child: w);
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
                          Text('Lead Heat Map',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 300,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: GoogleMap(
                            initialCameraPosition: const CameraPosition(
                              target: LatLng(31.5204, 74.3487),
                              zoom: 10.8,
                            ),
                            markers: markers,
                            polygons: _zonePolygons,
                            mapToolbarEnabled: false,
                            zoomControlsEnabled: false,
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
                              label: 'Interested', color: Colors.amber),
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
                                horizontal: 10, vertical: 8),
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
              LayoutBuilder(builder: (context, constraints) {
                final compact = constraints.maxWidth < 680;
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('All Leads',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => _showCreateLead(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Create Lead'),
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF3C2A11)),
                      ),
                    ],
                  );
                }
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('All Leads',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    FilledButton.icon(
                      onPressed: () => _showCreateLead(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Create Lead'),
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF3C2A11)),
                    ),
                  ],
                );
              }),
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

  double _markerHue(String status) {
    switch (status) {
      case 'Assigned':
        return BitmapDescriptor.hueBlue;
      case 'Interested':
        return BitmapDescriptor.hueYellow;
      case 'Vetting':
        return BitmapDescriptor.hueViolet;
      case 'BidSent':
        return BitmapDescriptor.hueCyan;
      case 'Approved':
        return BitmapDescriptor.hueGreen;
      case 'Rejected':
        return BitmapDescriptor.hueRed;
      default:
        return BitmapDescriptor.hueRose;
    }
  }

  static Set<Polygon> _buildLahoreZonePolygons() {
    final zones = _lahoreZones;
    return zones.map((z) {
      return Polygon(
        polygonId: PolygonId(z.id),
        points: z.points,
        fillColor: z.color.withValues(alpha: 0.12),
        strokeColor: z.color.withValues(alpha: 0.8),
        strokeWidth: 2,
      );
    }).toSet();
  }

  Map<_LahoreZone, _ZoneStats> _computeZoneStats(List<LeadModel> leads) {
    final map = <_LahoreZone, _ZoneStats>{
      for (final z in _lahoreZones) z: _ZoneStats(),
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

  _LahoreZone? _zoneFor(double lat, double lng) {
    for (final z in _lahoreZones) {
      if (lat >= z.minLat &&
          lat <= z.maxLat &&
          lng >= z.minLng &&
          lng <= z.maxLng) {
        return z;
      }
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
                    labelText: 'Name', hintText: 'Customer / Applicant name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                    labelText: 'Phone', hintText: '+92 3XX XXX XXXX'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                    controller: plotCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Plot No', hintText: '123-A'),
                  )),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextField(
                    controller: blockCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Block', hintText: 'D'),
                  )),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextField(
                    controller: sectorCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Sector', hintText: 'C-1'),
                  )),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: areaCtrl,
                decoration: const InputDecoration(
                    labelText: 'Area', hintText: 'e.g. DHA Phase 6, Lahore'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: schemeCtrl,
                decoration: const InputDecoration(
                    labelText: 'Scheme Name', hintText: 'e.g. Bahria Town'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3C2A11)),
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

              await LeadsService().createLead(LeadModel(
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
              ));
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lead created')));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _LahoreZone {
  const _LahoreZone({
    required this.id,
    required this.name,
    required this.color,
    required this.points,
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
  });

  final String id;
  final String name;
  final Color color;
  final List<LatLng> points;
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;
}

class _ZoneStats {
  int total = 0;
  int newLeads = 0;
  int assigned = 0;
  int vetting = 0;
  int approved = 0;
}

const List<_LahoreZone> _lahoreZones = [
  _LahoreZone(
    id: 'gulberg',
    name: 'Zone 1: Gulberg/Liberty',
    color: Color(0xFF1E88E5),
    points: [
      LatLng(31.530, 74.338),
      LatLng(31.530, 74.355),
      LatLng(31.510, 74.355),
      LatLng(31.510, 74.338),
    ],
    minLat: 31.510,
    maxLat: 31.530,
    minLng: 74.338,
    maxLng: 74.355,
  ),
  _LahoreZone(
    id: 'dha',
    name: 'Zone 2: DHA/Cantt',
    color: Color(0xFF43A047),
    points: [
      LatLng(31.500, 74.355),
      LatLng(31.500, 74.392),
      LatLng(31.460, 74.392),
      LatLng(31.460, 74.355),
    ],
    minLat: 31.460,
    maxLat: 31.500,
    minLng: 74.355,
    maxLng: 74.392,
  ),
  _LahoreZone(
    id: 'johar',
    name: 'Zone 3: Johar/Iqbal',
    color: Color(0xFFF9A825),
    points: [
      LatLng(31.490, 74.250),
      LatLng(31.490, 74.300),
      LatLng(31.450, 74.300),
      LatLng(31.450, 74.250),
    ],
    minLat: 31.450,
    maxLat: 31.490,
    minLng: 74.250,
    maxLng: 74.300,
  ),
  _LahoreZone(
    id: 'model',
    name: 'Zone 4: Model/Garden',
    color: Color(0xFF8E24AA),
    points: [
      LatLng(31.512, 74.300),
      LatLng(31.512, 74.330),
      LatLng(31.488, 74.330),
      LatLng(31.488, 74.300),
    ],
    minLat: 31.488,
    maxLat: 31.512,
    minLng: 74.300,
    maxLng: 74.330,
  ),
  _LahoreZone(
    id: 'bahria',
    name: 'Zone 5: Bahria/Ring',
    color: Color(0xFF00897B),
    points: [
      LatLng(31.382, 74.160),
      LatLng(31.382, 74.220),
      LatLng(31.340, 74.220),
      LatLng(31.340, 74.160),
    ],
    minLat: 31.340,
    maxLat: 31.382,
    minLng: 74.160,
    maxLng: 74.220,
  ),
  _LahoreZone(
    id: 'old',
    name: 'Zone 6: Old Lahore',
    color: Color(0xFFE53935),
    points: [
      LatLng(31.570, 74.310),
      LatLng(31.570, 74.350),
      LatLng(31.540, 74.350),
      LatLng(31.540, 74.310),
    ],
    minLat: 31.540,
    maxLat: 31.570,
    minLng: 74.310,
    maxLng: 74.350,
  ),
];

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
            child: const Icon(Icons.person, color: Colors.white, size: 18)),
        title: Text(
          lead.customerName.isNotEmpty ? lead.customerName : lead.fullAddress,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
            '${lead.phone.isNotEmpty ? lead.phone : lead.fullAddress} • ${lead.status}'),
        trailing: Text(lead.status,
            style: TextStyle(
                color: _color(lead.status),
                fontWeight: FontWeight.bold,
                fontSize: 12)),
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
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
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
                child: Icon(icon, color: Colors.white, size: 18)),
            const SizedBox(height: 8),
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label,
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                textAlign: TextAlign.center),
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
