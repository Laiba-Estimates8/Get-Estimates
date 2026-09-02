import 'package:flutter/material.dart';
import 'package:office_suite/modules/tickets/screens/tickets_screen.dart';

/// Dedicated Office Suite workspace for the additive WhatChimp/PDF workflow.
///
/// It intentionally reuses the shared Support Desk conversation contract so
/// website and app chat history remains consistent. The module opens on the
/// combined queue and never changes external WhatChimp configuration.
class WhatChimpScreen extends StatelessWidget {
  const WhatChimpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TicketsScreen(
      workspaceTitle: 'WhatChimp',
      workspaceDescription:
          'Manage Website, Homeowner App, Fabricator App, and WhatsApp conversations from one Office Suite workspace.',
      initialChannel: 'All',
      isWhatChimpWorkspace: true,
    );
  }
}
