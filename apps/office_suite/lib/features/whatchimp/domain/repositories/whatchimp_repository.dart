import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';

abstract class WhatChimpRepository {
  Stream<WhatChimpOverview> watchOverview();

  Future<WhatChimpProviderSnapshot> loadProviderSnapshot();
}
