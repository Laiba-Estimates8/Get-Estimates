enum WhatChimpSection {
  overview('Overview'),
  inbox('Inbox'),
  audience('Audience'),
  campaigns('Campaigns'),
  automation('Automation'),
  aiStudio('AI Studio'),
  channels('Channels'),
  analytics('Analytics');

  const WhatChimpSection(this.label);
  final String label;
}

enum WhatChimpConnectionState { live, providerManaged, configurationRequired }

class WhatChimpChannel {
  const WhatChimpChannel({
    required this.id,
    required this.label,
    required this.description,
    required this.state,
    required this.category,
  });

  final String id;
  final String label;
  final String description;
  final WhatChimpConnectionState state;
  final String category;
}

const whatChimpChannelCatalog = <WhatChimpChannel>[
  WhatChimpChannel(
    id: 'website',
    label: 'Website',
    description: 'Website chatbot and support handoffs.',
    state: WhatChimpConnectionState.live,
    category: 'Get Estimates',
  ),
  WhatChimpChannel(
    id: 'homeowner',
    label: 'Homeowner App',
    description: 'Homeowner support conversations.',
    state: WhatChimpConnectionState.live,
    category: 'Get Estimates',
  ),
  WhatChimpChannel(
    id: 'fabricator',
    label: 'Fabricator App',
    description: 'Fabricator support conversations.',
    state: WhatChimpConnectionState.live,
    category: 'Get Estimates',
  ),
  WhatChimpChannel(
    id: 'whatsapp',
    label: 'WhatsApp',
    description: 'WhatChimp webhook and approved-template messaging.',
    state: WhatChimpConnectionState.live,
    category: 'Messaging',
  ),
  WhatChimpChannel(
    id: 'google',
    label: 'Google',
    description: 'Google services integration managed by WhatChimp.',
    state: WhatChimpConnectionState.providerManaged,
    category: 'Integration',
  ),
  WhatChimpChannel(
    id: 'sms',
    label: 'SMS',
    description:
        'Broadcast transport available after an SMS provider is configured.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Messaging',
  ),
  WhatChimpChannel(
    id: 'email',
    label: 'Email',
    description: 'Requires an email API and inbound mailbox webhook.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Messaging',
  ),
  WhatChimpChannel(
    id: 'facebook',
    label: 'Facebook Messenger',
    description: 'Requires Meta page authorization and webhook routing.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'instagram',
    label: 'Instagram',
    description:
        'Requires an Instagram professional account and Meta authorization.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'telegram',
    label: 'Telegram',
    description: 'Requires a Telegram bot token and webhook.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'linkedin',
    label: 'LinkedIn',
    description: 'Provider routes LinkedIn automation through CloseChimp.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'tiktok',
    label: 'TikTok',
    description: 'Requires eligible TikTok Business messaging access.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'x',
    label: 'X / Twitter',
    description: 'Requires X developer messaging access and webhook setup.',
    state: WhatChimpConnectionState.configurationRequired,
    category: 'Social',
  ),
  WhatChimpChannel(
    id: 'shopify',
    label: 'Shopify',
    description: 'Commerce connector available in WhatChimp.',
    state: WhatChimpConnectionState.providerManaged,
    category: 'Commerce',
  ),
  WhatChimpChannel(
    id: 'woocommerce',
    label: 'WooCommerce',
    description: 'Commerce connector available in WhatChimp.',
    state: WhatChimpConnectionState.providerManaged,
    category: 'Commerce',
  ),
  WhatChimpChannel(
    id: 'salla',
    label: 'Salla',
    description: 'Commerce connector available in WhatChimp.',
    state: WhatChimpConnectionState.providerManaged,
    category: 'Commerce',
  ),
];

class WhatChimpOverview {
  const WhatChimpOverview({
    this.totalConversations = 0,
    this.unread = 0,
    this.unassigned = 0,
    this.humanControlled = 0,
    this.dueFollowUps = 0,
    this.resolved = 0,
    this.uniqueAudience = 0,
    this.channelCounts = const {},
  });

  final int totalConversations;
  final int unread;
  final int unassigned;
  final int humanControlled;
  final int dueFollowUps;
  final int resolved;
  final int uniqueAudience;
  final Map<String, int> channelCounts;
}

class WhatChimpProviderSnapshot {
  const WhatChimpProviderSnapshot({
    this.connected = false,
    this.partial = false,
    this.teamMembers = const [],
    this.templates = const [],
    this.botFlows = const [],
    this.subscribers = const [],
    this.labels = const [],
    this.sequences = const [],
    this.customFields = const [],
    this.catalogs = const [],
    this.refreshedAt,
  });

  final bool connected;
  final bool partial;
  final List<Map<String, dynamic>> teamMembers;
  final List<Map<String, dynamic>> templates;
  final List<Map<String, dynamic>> botFlows;
  final List<Map<String, dynamic>> subscribers;
  final List<Map<String, dynamic>> labels;
  final List<Map<String, dynamic>> sequences;
  final List<Map<String, dynamic>> customFields;
  final List<Map<String, dynamic>> catalogs;
  final DateTime? refreshedAt;

  static WhatChimpProviderSnapshot fromMap(Map<String, dynamic> data) {
    List<Map<String, dynamic>> list(String key) =>
        (data[key] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

    return WhatChimpProviderSnapshot(
      connected: data['connected'] == true,
      partial: data['partial'] == true,
      teamMembers: list('teamMembers'),
      templates: list('templates'),
      botFlows: list('botFlows'),
      subscribers: list('subscribers'),
      labels: list('labels'),
      sequences: list('sequences'),
      customFields: list('customFields'),
      catalogs: list('catalogs'),
      refreshedAt: data['refreshedAt'] is num
          ? DateTime.fromMillisecondsSinceEpoch(
              (data['refreshedAt'] as num).toInt(),
            )
          : null,
    );
  }
}
