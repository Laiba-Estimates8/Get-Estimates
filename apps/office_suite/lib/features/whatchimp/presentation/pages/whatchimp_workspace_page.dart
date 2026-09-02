import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:office_suite/features/whatchimp/data/repositories/firestore_whatchimp_repository.dart';
import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/repositories/whatchimp_repository.dart';
import 'package:office_suite/features/whatchimp/domain/usecases/watch_whatchimp_overview.dart';
import 'package:office_suite/features/whatchimp/domain/usecases/load_whatchimp_provider_snapshot.dart';
import 'package:office_suite/features/whatchimp/presentation/cubit/whatchimp_cubit.dart';
import 'package:office_suite/modules/tickets/screens/tickets_screen.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatChimpWorkspacePage extends StatelessWidget {
  const WhatChimpWorkspacePage({super.key, this.repository});

  final WhatChimpRepository? repository;

  @override
  Widget build(BuildContext context) {
    final source = repository ?? FirestoreWhatChimpRepository();
    return BlocProvider(
      create: (_) => WhatChimpCubit(
        WatchWhatChimpOverviewUseCase(source),
        LoadWhatChimpProviderSnapshotUseCase(source),
      )..start(),
      child: const _WorkspaceView(),
    );
  }
}

class _WorkspaceView extends StatelessWidget {
  const _WorkspaceView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WhatChimpCubit, WhatChimpState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              _WorkspaceHeader(state: state),
              _SectionBar(selected: state.section),
              Expanded(child: _sectionBody(state)),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionBody(WhatChimpState state) {
    return switch (state.section) {
      WhatChimpSection.overview => _OverviewPage(state: state),
      WhatChimpSection.inbox => const TicketsScreen(
        workspaceTitle: 'Omnichannel Inbox',
        workspaceDescription:
            'Website, Homeowner App, Fabricator App, and WhatsApp conversations in one queue.',
        initialChannel: 'All',
        isWhatChimpWorkspace: true,
      ),
      WhatChimpSection.audience => _AudiencePage(
        overview: state.overview,
        provider: state.provider,
      ),
      WhatChimpSection.campaigns => _CampaignsPage(provider: state.provider),
      WhatChimpSection.automation => _AutomationPage(provider: state.provider),
      WhatChimpSection.aiStudio => const _AiStudioPage(),
      WhatChimpSection.channels => const _ChannelsPage(),
      WhatChimpSection.analytics => _AnalyticsPage(
        overview: state.overview,
        provider: state.provider,
      ),
    };
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({required this.state});
  final WhatChimpState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D5A48), Color(0xFF4A8B6D)],
        ),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: Color(0x26FFFFFF),
                child: Icon(Icons.forum_rounded, color: Colors.white),
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WhatChimp Operations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Every customer channel, one support workspace',
                    style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeaderPill(
                icon: Icons.chat_bubble_outline,
                label: '${state.overview.totalConversations} conversations',
              ),
              const SizedBox(width: 8),
              _HeaderPill(
                icon: Icons.mark_chat_unread_outlined,
                label: '${state.overview.unread} unread',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0x24FFFFFF),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.selected});
  final WhatChimpSection selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      child: SizedBox(
        height: 58,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          scrollDirection: Axis.horizontal,
          itemCount: WhatChimpSection.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final section = WhatChimpSection.values[index];
            final active = section == selected;
            return ChoiceChip(
              selected: active,
              onSelected: (_) =>
                  context.read<WhatChimpCubit>().selectSection(section),
              avatar: Icon(
                _sectionIcon(section),
                size: 17,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
              label: Text(section.label),
              labelStyle: TextStyle(
                color: active ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surfaceHover,
              side: BorderSide(
                color: active ? AppColors.primary : AppColors.border,
              ),
              showCheckmark: false,
            );
          },
        ),
      ),
    );
  }
}

IconData _sectionIcon(WhatChimpSection section) => switch (section) {
  WhatChimpSection.overview => Icons.dashboard_outlined,
  WhatChimpSection.inbox => Icons.forum_outlined,
  WhatChimpSection.audience => Icons.groups_outlined,
  WhatChimpSection.campaigns => Icons.campaign_outlined,
  WhatChimpSection.automation => Icons.account_tree_outlined,
  WhatChimpSection.aiStudio => Icons.auto_awesome_outlined,
  WhatChimpSection.channels => Icons.hub_outlined,
  WhatChimpSection.analytics => Icons.query_stats_outlined,
};

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({required this.state});
  final WhatChimpState state;

  @override
  Widget build(BuildContext context) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    return _PageScroll(
      children: [
        if (state.error != null)
          _Notice(
            text: 'Live support data could not be loaded. ${state.error}',
            error: true,
          ),
        const _PageTitle(
          title: 'Operations overview',
          subtitle:
              'Live support workload plus every WhatChimp management area.',
        ),
        _MetricGrid(overview: state.overview),
        const SizedBox(height: 12),
        _ProviderHealth(state: state),
        const SizedBox(height: 22),
        const _SectionTitle('Quick actions'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickAction(
              icon: Icons.forum_outlined,
              label: 'Open inbox',
              onTap: () => context.read<WhatChimpCubit>().selectSection(
                WhatChimpSection.inbox,
              ),
            ),
            _QuickAction(
              icon: Icons.groups_outlined,
              label: 'Manage audience',
              onTap: () => context.read<WhatChimpCubit>().selectSection(
                WhatChimpSection.audience,
              ),
            ),
            _QuickAction(
              icon: Icons.campaign_outlined,
              label: 'Broadcast center',
              onTap: () => context.read<WhatChimpCubit>().selectSection(
                WhatChimpSection.campaigns,
              ),
            ),
            _QuickAction(
              icon: Icons.auto_awesome_outlined,
              label: 'AI Studio',
              onTap: () => context.read<WhatChimpCubit>().selectSection(
                WhatChimpSection.aiStudio,
              ),
            ),
            _QuickAction(
              icon: Icons.add_link,
              label: 'Connect channel',
              onTap: () => context.read<WhatChimpCubit>().selectSection(
                WhatChimpSection.channels,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _Notice(
          text:
              'WhatsApp, Website, Homeowner App, and Fabricator App use the existing shared support backend. External social channels stay configuration-required until their own OAuth credentials and webhooks are connected.',
        ),
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.overview});
  final WhatChimpOverview overview;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      _MetricCard(
        'Conversations',
        overview.totalConversations,
        Icons.chat_bubble_outline,
        AppColors.info,
      ),
      _MetricCard(
        'Audience',
        overview.uniqueAudience,
        Icons.groups_outlined,
        AppColors.chartPurple,
      ),
      _MetricCard(
        'Unread',
        overview.unread,
        Icons.mark_chat_unread_outlined,
        AppColors.warning,
      ),
      _MetricCard(
        'Unassigned',
        overview.unassigned,
        Icons.person_add_alt,
        AppColors.chartBlue,
      ),
      _MetricCard(
        'Human control',
        overview.humanControlled,
        Icons.support_agent,
        AppColors.chartTeal,
      ),
      _MetricCard(
        'Due follow-ups',
        overview.dueFollowUps,
        Icons.schedule,
        AppColors.error,
      ),
      _MetricCard(
        'Resolved',
        overview.resolved,
        Icons.task_alt,
        AppColors.success,
      ),
    ],
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.label, this.value, this.icon, this.color);
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 178,
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration,
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: AppText.h2),
              Text(
                label,
                style: AppText.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProviderHealth extends StatelessWidget {
  const _ProviderHealth({required this.state});

  final WhatChimpState state;

  @override
  Widget build(BuildContext context) {
    if (state.providerLoading) {
      return const _Notice(text: 'Refreshing the secure WhatChimp connection…');
    }
    if (state.providerError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Text(
                'WhatChimp provider data is unavailable. Existing website and app conversations remain active. ${state.providerError}',
                style: AppText.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
            OutlinedButton.icon(
              onPressed: context.read<WhatChimpCubit>().refreshProvider,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final provider = state.provider;
    final status = provider.connected
        ? provider.partial
              ? 'Connected with some provider areas unavailable'
              : 'Connected securely to WhatChimp'
        : 'WhatChimp operations credentials are not active';
    final color = provider.connected
        ? provider.partial
              ? AppColors.warning
              : AppColors.success
        : AppColors.error;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: .12),
                  child: Icon(Icons.cloud_done_outlined, color: color),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(status, style: AppText.h3),
                      Text(
                        '${provider.subscribers.length} subscribers · '
                        '${provider.templates.length} templates · '
                        '${provider.botFlows.length} flows',
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: context.read<WhatChimpCubit>().refreshProvider,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}

class _AudiencePage extends StatelessWidget {
  const _AudiencePage({required this.overview, required this.provider});
  final WhatChimpOverview overview;
  final WhatChimpProviderSnapshot provider;

  @override
  Widget build(BuildContext context) => _PageScroll(
    children: [
      const _PageTitle(
        title: 'Audience',
        subtitle:
            'A numberless view of customers represented by support threads.',
      ),
      _MetricGrid(overview: overview),
      const SizedBox(height: 12),
      _Notice(
        text:
            '${provider.subscribers.length} WhatChimp subscribers loaded securely. Phone numbers are not returned to Office Suite.',
      ),
      const SizedBox(height: 22),
      const _SectionTitle('Audience by channel'),
      const SizedBox(height: 10),
      if (overview.channelCounts.isEmpty)
        const _EmptyPanel('No channel activity is available yet.')
      else
        ...overview.channelCounts.entries.map(
          (entry) => _ProgressRow(
            label: entry.key,
            value: entry.value,
            total: overview.totalConversations,
          ),
        ),
      const SizedBox(height: 18),
      _ProviderAction(
        title: 'Advanced subscriber segmentation',
        description:
            'Labels, lists, sequences, import/export, retention, subscription state, and bot/AI reply controls.',
        url: 'https://app.whatchimp.com/subscriber-manager?channel=whatsapp',
      ),
    ],
  );
}

class _CampaignsPage extends StatelessWidget {
  const _CampaignsPage({required this.provider});
  final WhatChimpProviderSnapshot provider;
  @override
  Widget build(BuildContext context) => _PageScroll(
    children: [
      const _PageTitle(
        title: 'Campaigns',
        subtitle:
            'Broadcast preparation, templates, audiences, scheduling, and delivery reporting.',
      ),
      _Notice(
        text:
            '${provider.templates.length} approved/provider templates are available to the workspace.',
      ),
      const SizedBox(height: 10),
      const _Notice(
        text:
            'Campaign sending remains provider-controlled so Office Suite never bypasses WhatsApp consent, templates, payment status, or the 24-hour messaging policy.',
      ),
      const SizedBox(height: 16),
      const _CapabilityGrid(
        items: [
          _Capability(
            'WhatsApp broadcasts',
            'Audience selection, approved templates, scheduling, delivered/opened/unreached reporting.',
            Icons.campaign_outlined,
            'Provider ready',
          ),
          _Capability(
            'SMS campaigns',
            'Available after an SMS API is configured in WhatChimp.',
            Icons.sms_outlined,
            'Configuration required',
          ),
          _Capability(
            'Approved templates',
            'Use provider-approved templates when the WhatsApp reply window is closed.',
            Icons.article_outlined,
            'Connected to inbox',
          ),
          _Capability(
            'WhatsApp Ads',
            'Click-to-WhatsApp ad entry flows and campaign attribution.',
            Icons.ads_click,
            'Provider managed',
          ),
        ],
      ),
      const SizedBox(height: 16),
      const _ProviderAction(
        title: 'Open broadcast manager',
        description: 'Create or review a real provider campaign.',
        url: 'https://app.whatchimp.com/whatsapp/broadcast/list',
      ),
    ],
  );
}

class _AutomationPage extends StatelessWidget {
  const _AutomationPage({required this.provider});
  final WhatChimpProviderSnapshot provider;
  @override
  Widget build(BuildContext context) => _PageScroll(
    children: [
      const _PageTitle(
        title: 'Automation',
        subtitle:
            'Manage the customer journey before and after a human agent joins.',
      ),
      _Notice(
        text:
            '${provider.botFlows.length} bot flows, ${provider.sequences.length} sequences, ${provider.labels.length} labels, and ${provider.teamMembers.length} team members loaded from WhatChimp.',
      ),
      const SizedBox(height: 16),
      const _CapabilityGrid(
        items: [
          _Capability(
            'Keyword replies',
            'Trigger approved replies for greetings, estimates, materials, pricing, and support.',
            Icons.key_outlined,
            'Provider managed',
          ),
          _Capability(
            'Follow-up sequences',
            'Schedule multi-step customer follow-ups and stop them after a reply.',
            Icons.low_priority,
            'Provider managed',
          ),
          _Capability(
            'Quick actions',
            'Reusable agent actions for common support outcomes.',
            Icons.bolt_outlined,
            'Provider managed',
          ),
          _Capability(
            'Outbound actions',
            'Controlled actions initiated from a conversation workflow.',
            Icons.outbound_outlined,
            'Provider managed',
          ),
          _Capability(
            'Webhook workflows',
            'Connect verified events to internal systems.',
            Icons.webhook_outlined,
            'Plan/configuration required',
          ),
          _Capability(
            'Appointments',
            'Booking automation when the provider feature is enabled.',
            Icons.event_available_outlined,
            'Plan/configuration required',
          ),
        ],
      ),
      const SizedBox(height: 16),
      const _ProviderAction(
        title: 'Open Bot Manager',
        description:
            'Configure live keyword replies, flows, sequences, and actions.',
        url: 'https://app.whatchimp.com/bot-manager?channel=whatsapp',
      ),
    ],
  );
}

class _AiStudioPage extends StatelessWidget {
  const _AiStudioPage();
  @override
  Widget build(BuildContext context) => const _PageScroll(
    children: [
      _PageTitle(
        title: 'AI Studio',
        subtitle: 'Agent configuration, knowledge, routing, and human handoff.',
      ),
      _Notice(
        text:
            'The live WhatChimp account currently needs an AI agent, knowledge sources, training, and activation before provider AI replies can be treated as ready.',
      ),
      SizedBox(height: 16),
      _CapabilityGrid(
        items: [
          _Capability(
            'AI agent',
            'System prompt, tone, supported tasks, and safe escalation rules.',
            Icons.smart_toy_outlined,
            'Setup required',
          ),
          _Capability(
            'Knowledge sources',
            'Get Estimates services, materials, process, FAQs, and support policy.',
            Icons.menu_book_outlined,
            'Training required',
          ),
          _Capability(
            'Human handoff',
            'Office Suite can claim the thread and later return it to AI.',
            Icons.support_agent,
            'Live',
          ),
          _Capability(
            'Response controls',
            'Enable or disable bot and AI replies per subscriber.',
            Icons.tune,
            'Provider managed',
          ),
        ],
      ),
      SizedBox(height: 16),
      _ProviderAction(
        title: 'Configure and train AI',
        description:
            'Create the live agent, add knowledge, test it, then activate routing.',
        url: 'https://app.whatchimp.com/goto-settings/training-campaign-tab',
      ),
    ],
  );
}

class _ChannelsPage extends StatelessWidget {
  const _ChannelsPage();
  @override
  Widget build(BuildContext context) => _PageScroll(
    children: [
      const _PageTitle(
        title: 'Channels & integrations',
        subtitle:
            'Live Get Estimates sources plus every requested messaging, social, and commerce connector.',
      ),
      const _Notice(
        text:
            'A channel is marked Live only when Office Suite already receives its real conversation data. “Configuration required” means OAuth/API access and webhook work are still needed.',
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth >= 1000
              ? (constraints.maxWidth - 36) / 4
              : constraints.maxWidth >= 650
              ? (constraints.maxWidth - 24) / 3
              : constraints.maxWidth >= 430
              ? (constraints.maxWidth - 12) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: whatChimpChannelCatalog
                .map(
                  (channel) => SizedBox(
                    width: width,
                    child: _ChannelCard(channel: channel),
                  ),
                )
                .toList(),
          );
        },
      ),
      const SizedBox(height: 16),
      const _ProviderAction(
        title: 'Manage WhatChimp connections',
        description:
            'Review WhatsApp, Google, Shopify, WooCommerce, and Salla provider connections.',
        url: 'https://app.whatchimp.com/connect-manager',
      ),
    ],
  );
}

class _AnalyticsPage extends StatelessWidget {
  const _AnalyticsPage({required this.overview, required this.provider});
  final WhatChimpOverview overview;
  final WhatChimpProviderSnapshot provider;
  @override
  Widget build(BuildContext context) {
    final resolutionRate = overview.totalConversations == 0
        ? 0
        : (overview.resolved * 100 / overview.totalConversations).round();
    return _PageScroll(
      children: [
        const _PageTitle(
          title: 'Analytics',
          subtitle:
              'Live Office Suite support workload and channel distribution.',
        ),
        _MetricGrid(overview: overview),
        const SizedBox(height: 12),
        _Notice(
          text:
              'Provider data: ${provider.subscribers.length} subscribers, ${provider.templates.length} templates, ${provider.botFlows.length} flows, ${provider.catalogs.length} catalogs.',
        ),
        const SizedBox(height: 22),
        _ProgressRow(
          label: 'Resolution rate',
          value: resolutionRate,
          total: 100,
          suffix: '%',
        ),
        const SizedBox(height: 12),
        ...overview.channelCounts.entries.map(
          (entry) => _ProgressRow(
            label: entry.key,
            value: entry.value,
            total: overview.totalConversations,
          ),
        ),
        const SizedBox(height: 18),
        const _ProviderAction(
          title: 'Open provider analytics',
          description:
              'Review subscriber growth, broadcasts, sequences, webhooks, token usage, and AI training status.',
          url: 'https://app.whatchimp.com/dashboard',
        ),
      ],
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.channel});
  final WhatChimpChannel channel;
  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (channel.state) {
      WhatChimpConnectionState.live => (AppColors.success, 'Live'),
      WhatChimpConnectionState.providerManaged => (
        AppColors.info,
        'Provider managed',
      ),
      WhatChimpConnectionState.configurationRequired => (
        AppColors.warning,
        'Configuration required',
      ),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 168),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .12),
                child: Icon(_channelIcon(channel.id), color: color),
              ),
              const Spacer(),
              _StatusChip(label: label, color: color),
            ],
          ),
          const SizedBox(height: 14),
          Text(channel.label, style: AppText.h3),
          const SizedBox(height: 4),
          Text(channel.category, style: AppText.label),
          const SizedBox(height: 8),
          Text(channel.description, style: AppText.bodySmall),
        ],
      ),
    );
  }
}

IconData _channelIcon(String id) => switch (id) {
  'website' => Icons.language,
  'homeowner' => Icons.home_outlined,
  'fabricator' => Icons.handyman_outlined,
  'whatsapp' => Icons.chat,
  'google' => Icons.travel_explore,
  'sms' => Icons.sms_outlined,
  'email' => Icons.email_outlined,
  'facebook' => Icons.facebook,
  'instagram' => Icons.camera_alt_outlined,
  'telegram' => Icons.send_outlined,
  'linkedin' => Icons.work_outline,
  'tiktok' => Icons.music_note,
  'x' => Icons.alternate_email,
  'shopify' || 'woocommerce' || 'salla' => Icons.shopping_bag_outlined,
  _ => Icons.hub_outlined,
};

class _Capability {
  const _Capability(this.title, this.description, this.icon, this.status);
  final String title;
  final String description;
  final IconData icon;
  final String status;
}

class _CapabilityGrid extends StatelessWidget {
  const _CapabilityGrid({required this.items});
  final List<_Capability> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth >= 760
          ? (constraints.maxWidth - 12) / 2
          : constraints.maxWidth;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: items
            .map(
              (item) => Container(
                width: width,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: .1),
                      child: Icon(item.icon, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: AppText.h3),
                          const SizedBox(height: 4),
                          Text(item.description, style: AppText.bodySmall),
                          const SizedBox(height: 10),
                          _StatusChip(
                            label: item.status,
                            color:
                                item.status == 'Live' ||
                                    item.status == 'Connected to inbox'
                                ? AppColors.success
                                : AppColors.info,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class _ProviderAction extends StatelessWidget {
  const _ProviderAction({
    required this.title,
    required this.description,
    required this.url,
  });
  final String title;
  final String description;
  final String url;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFE9F5F0),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primary.withValues(alpha: .28)),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: AppColors.primary,
          child: Icon(Icons.open_in_new, color: Colors.white, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.h3),
              const SizedBox(height: 3),
              Text(description, style: AppText.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => launchUrl(Uri.parse(url)),
          child: const Text('Open'),
        ),
      ],
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
  );
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.value,
    required this.total,
    this.suffix = '',
  });
  final String label;
  final int value;
  final int total;
  final String suffix;
  @override
  Widget build(BuildContext context) {
    final progress = total <= 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text('$value$suffix', style: AppText.h3),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.background,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  );
}

class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.h1),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: AppText.h2);
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.error = false});
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: error ? AppColors.errorSurface : AppColors.infoSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline : Icons.info_outline,
          color: error ? AppColors.error : AppColors.info,
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: AppText.bodySmall.copyWith(
              color: error ? AppColors.error : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: _cardDecoration,
    child: Text(text, textAlign: TextAlign.center, style: AppText.bodySmall),
  );
}

final BoxDecoration _cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadow.card,
);
