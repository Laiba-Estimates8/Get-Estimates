import 'dart:async';

import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';

class SeededFabricatorPastProjectsRepository
    implements FabricatorPastProjectsRepository {
  SeededFabricatorPastProjectsRepository() {
    _projects = List<FabricatorPastProject>.from(_seedProjects);
    _controller = StreamController<List<FabricatorPastProject>>.broadcast(
      onListen: _emit,
    );
  }

  static const List<FabricatorPastProject>
  _seedProjects = <FabricatorPastProject>[
    FabricatorPastProject(
      id: 'pp-main-gate-001',
      title: 'Modern Main Gate Installation',
      summary: 'Steel main gate with pedestrian panel and matte finish.',
      description:
          'A custom-fabricated main gate installed for a residential client with a concealed hinge setup, laser-cut detailing, and weather-safe powder coating.',
      locationLabel: 'DHA Phase 6, Lahore',
      startedOn: '2026-06-05',
      completedOn: '2026-06-21',
      priceLabel: 'PKR 485,000',
      displayOrder: 0,
      tags: <String>['main_gate', 'steel', 'powder_coated'],
      imageUris: <String>[
        'assets/images/fabricator_main_gate_icon.png',
        'assets/images/front_elevation_straight.png',
        'assets/images/front_elevation_victorian.png',
      ],
    ),
    FabricatorPastProject(
      id: 'pp-windows-002',
      title: 'UPVC Window Upgrade',
      summary: 'Double-glazed UPVC windows for a corner home renovation.',
      description:
          'Replaced older aluminum frames with energy-efficient UPVC windows across the front elevation and upper bedrooms.',
      locationLabel: 'Bahria Town, Lahore',
      startedOn: '2026-05-02',
      completedOn: '2026-05-14',
      priceLabel: 'PKR 310,000',
      displayOrder: 1,
      tags: <String>['windows', 'upvc', 'double_glazed'],
      imageUris: <String>[
        'assets/images/frame_upvc_preview.png',
        'assets/images/frame_12_aluminum_preview.png',
      ],
    ),
    FabricatorPastProject(
      id: 'pp-grills-003',
      title: 'Balcony Railings And Grills',
      summary: 'Decorative safety grills and railings for a duplex home.',
      description:
          'Designed and installed custom balcony railings with matching window grills using a clean geometric pattern and weather-resistant coating.',
      locationLabel: 'Johar Town, Lahore',
      startedOn: '2026-03-20',
      completedOn: '2026-04-02',
      priceLabel: 'PKR 265,000',
      displayOrder: 2,
      tags: <String>['railings_grills', 'balcony', 'safety_grills'],
      imageUris: <String>[
        'assets/images/fabricator_safety_grills_icon.svg',
        'assets/images/front_elevation_italian.png',
      ],
    ),
  ];

  late final StreamController<List<FabricatorPastProject>> _controller;
  late List<FabricatorPastProject> _projects;

  @override
  Stream<List<FabricatorPastProject>> watchProjects() => _controller.stream;

  @override
  Future<FabricatorPastProject?> loadProjectById(String projectId) async {
    try {
      return _sortedProjects.firstWhere((project) => project.id == projectId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProject(FabricatorPastProject project) async {
    final existingIndex = _projects.indexWhere((item) => item.id == project.id);
    final nextProject = project.copyWith(
      displayOrder: existingIndex == -1
          ? _projects.length
          : project.displayOrder,
    );
    if (existingIndex == -1) {
      _projects = <FabricatorPastProject>[..._projects, nextProject];
    } else {
      final updated = List<FabricatorPastProject>.from(_projects);
      updated[existingIndex] = nextProject;
      _projects = updated;
    }
    _emit();
  }

  @override
  Future<void> reorderProjects(List<String> orderedIds) async {
    final byId = <String, FabricatorPastProject>{
      for (final project in _projects) project.id: project,
    };
    final reordered = <FabricatorPastProject>[];
    for (var index = 0; index < orderedIds.length; index += 1) {
      final project = byId[orderedIds[index]];
      if (project == null) {
        continue;
      }
      reordered.add(project.copyWith(displayOrder: index));
    }
    for (final project in _projects) {
      if (orderedIds.contains(project.id)) {
        continue;
      }
      reordered.add(project.copyWith(displayOrder: reordered.length));
    }
    _projects = reordered;
    _emit();
  }

  List<FabricatorPastProject> get _sortedProjects {
    final copy = List<FabricatorPastProject>.from(_projects);
    copy.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return copy;
  }

  void _emit() {
    if (_controller.isClosed) {
      return;
    }
    _controller.add(_sortedProjects);
  }
}
