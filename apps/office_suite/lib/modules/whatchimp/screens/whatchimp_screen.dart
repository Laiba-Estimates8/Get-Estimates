import 'package:flutter/material.dart';
import 'package:office_suite/features/whatchimp/presentation/pages/whatchimp_workspace_page.dart';

/// Dedicated Office Suite workspace for the additive WhatChimp/PDF workflow.
///
/// It intentionally reuses the shared Support Desk conversation contract so
/// website and app chat history remains consistent. The module opens on the
/// combined queue and never changes external WhatChimp configuration.
class WhatChimpScreen extends StatelessWidget {
  const WhatChimpScreen({super.key});

  @override
  Widget build(BuildContext context) => const WhatChimpWorkspacePage();
}
