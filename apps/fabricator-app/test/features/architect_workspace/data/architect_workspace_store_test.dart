import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('architect project preserves visual asset URLs', () {
    const project = ArchitectProjectItem(
      title: 'Courtyard residence',
      client: 'DHA Lahore',
      status: 'Planning',
      description: 'A light-filled family residence.',
      assetUrls: [
        'https://example.com/cover.jpg',
        'https://example.com/plan.png',
      ],
    );

    final restored = ArchitectProjectItem.fromJson(project.toJson());

    expect(restored.title, project.title);
    expect(restored.description, project.description);
    expect(restored.assetUrls, project.assetUrls);
  });

  test('architect service preserves name and rate', () {
    const service = ArchitectServiceItem(name: '3D visualization', rate: '250');

    final restored = ArchitectServiceItem.fromJson(service.toJson());

    expect(restored.name, '3D visualization');
    expect(restored.rate, '250');
  });
}
