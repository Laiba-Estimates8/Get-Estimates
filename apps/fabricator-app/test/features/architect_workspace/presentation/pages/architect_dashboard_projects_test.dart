import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_dashboard_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dashboard shows only the two latest architect projects', () {
    const projects = [
      ArchitectProjectItem(title: 'First', client: '', status: 'Planning'),
      ArchitectProjectItem(title: 'Second', client: '', status: 'Active'),
      ArchitectProjectItem(title: 'Third', client: '', status: 'Completed'),
    ];

    final visible = latestArchitectDashboardProjects(projects);

    expect(visible.map((project) => project.title), ['Third', 'Second']);
  });
}
