import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import '../../domain/layout_plan.dart';
import '../bloc/layout_plan_cubit.dart';

const _green = Color(0xFF24866D);

class LayoutPlansPage extends StatelessWidget {
  const LayoutPlansPage({super.key});

  Future<void> _signIn(BuildContext context) async {
    final cubit = context.read<LayoutPlanCubit>();
    if (!await cubit.save() || !context.mounted) return;
    await HomeownerAuthGate.requireAuth(
      context,
      title: 'Sign in to send your layout request',
      message:
          'Your requirements are saved. Sign in, then review and submit them.',
      intent: const HomeownerAuthIntent(
        routeName: AppRouter.homeOwnerLayoutPlans,
        routeArguments: {'claimGuestDraft': true},
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LayoutPlanCubit, LayoutPlanState>(
        builder: (context, state) {
          final cubit = context.read<LayoutPlanCubit>();
          final canPop =
              !state.busy &&
              (!state.editing || (state.draft?.step ?? 0) == 0) &&
              state.selectedId == null;
          return PopScope(
            canPop: canPop,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) cubit.back();
            },
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  state.editing
                      ? 'Plan your layout'
                      : state.selectedId == null
                      ? 'My layout requests'
                      : 'Your layout request',
                ),
                leading: BackButton(
                  onPressed: state.busy
                      ? null
                      : () {
                          if (canPop) {
                            Navigator.of(context).maybePop();
                          } else {
                            cubit.back();
                          }
                        },
                ),
                actions: [
                  if (state.editing)
                    TextButton(
                      onPressed: state.busy ? null : cubit.showRequests,
                      child: const Text('My requests'),
                    ),
                ],
              ),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      children: [
                        if (state.busy)
                          const LinearProgressIndicator(color: _green),
                        if (state.error != null)
                          Container(
                            width: double.infinity,
                            color: Theme.of(context).colorScheme.errorContainer,
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.error!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: state.busy ? null : cubit.retry,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: state.loading
                              ? const Center(child: CircularProgressIndicator())
                              : state.draft == null
                              ? Center(
                                  child: FilledButton(
                                    onPressed: cubit.initialize,
                                    child: const Text('Reload layout planning'),
                                  ),
                                )
                              : state.editing
                              ? _wizard(context, state)
                              : state.selectedId != null
                              ? _details(context, state)
                              : _requests(context, state),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _wizard(BuildContext context, LayoutPlanState state) {
    final cubit = context.read<LayoutPlanCubit>();
    final draft = state.draft!;
    const titles = [
      'Tell us about your plot',
      'Make room for your family',
      'Add your inspiration',
      'Review your requirements',
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (draft.step + 1) / 4,
                      color: _green,
                      minHeight: 5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Step ${draft.step + 1} of 4'),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                titles[draft.step],
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                state.saved
                    ? 'Draft saved on this device'
                    : 'Your progress stays on this device',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(draft.step),
            padding: const EdgeInsets.all(20),
            child: AbsorbPointer(
              absorbing: state.busy,
              child: switch (draft.step) {
                0 => _plot(context, draft),
                1 => _requirements(context, draft),
                2 => _references(context, draft),
                _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _brief(context, draft.brief),
                    const SizedBox(height: 12),
                    Text(
                      '${draft.references.length} reference images attached',
                    ),
                    const SizedBox(height: 16),
                    const _Notice(
                      text:
                          'Our team will review your requirements and prepare a layout concept. Delivery timing and any service charges will be confirmed by the team. This does not place a paid order.',
                    ),
                  ],
                ),
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              if (draft.step > 0) ...[
                OutlinedButton(
                  onPressed: state.busy ? null : cubit.back,
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: state.busy
                      ? null
                      : draft.step < 3
                      ? cubit.next
                      : () async {
                          if (!state.signedIn) {
                            await _signIn(context);
                            return;
                          }
                          await cubit.submit();
                        },
                  icon: Icon(
                    draft.step == 3 ? Icons.send_outlined : Icons.arrow_forward,
                  ),
                  label: Text(
                    draft.step < 3
                        ? 'Continue'
                        : state.signedIn
                        ? 'Submit request'
                        : 'Sign in to submit',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(
    BuildContext context,
    LayoutDraft draft,
    String key,
    String label, {
    bool numeric = false,
    int lines = 1,
    int maxLength = 100,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: ValueKey('${draft.id}:$key'),
      initialValue: draft.brief[key],
      maxLines: lines,
      maxLength: maxLength,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : lines > 1
          ? TextInputType.multiline
          : TextInputType.text,
      onChanged: (value) => context.read<LayoutPlanCubit>().change(key, value),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        border: const OutlineInputBorder(),
      ),
    ),
  );
  Widget _choice(
    BuildContext context,
    LayoutDraft draft,
    String key,
    String label,
    List<String> choices,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      key: ValueKey('${draft.id}:$key:${draft.brief[key]}'),
      initialValue: choices.contains(draft.brief[key])
          ? draft.brief[key]
          : choices.first,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: choices
          .map((value) => DropdownMenuItem(value: value, child: Text(value)))
          .toList(),
      onChanged: (value) {
        if (value != null) context.read<LayoutPlanCubit>().change(key, value);
      },
    ),
  );
  Widget _plot(BuildContext context, LayoutDraft draft) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _field(context, draft, 'city', 'City / locality'),
      _choice(context, draft, 'unit', 'Measurement unit', ['ft', 'm']),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _field(
              context,
              draft,
              'width',
              'Width (${draft.brief['unit']})',
              numeric: true,
              maxLength: 10,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _field(
              context,
              draft,
              'depth',
              'Depth (${draft.brief['unit']})',
              numeric: true,
              maxLength: 10,
            ),
          ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: Text(
          'Enter actual plot dimensions. Changing the unit keeps the numbers you entered; check them before continuing.',
        ),
      ),
      _choice(context, draft, 'roadSide', 'Road-facing side', [
        'North',
        'South',
        'East',
        'West',
        'Not sure',
      ]),
      _counter(context, draft, 'floors', 'Floors (including ground)', 1, 4),
    ],
  );
  Widget _counter(
    BuildContext context,
    LayoutDraft draft,
    String key,
    String label,
    int min,
    int max,
  ) {
    final value = int.tryParse(draft.brief[key]) ?? min;
    final cubit = context.read<LayoutPlanCubit>();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            IconButton(
              tooltip: 'Fewer $label',
              onPressed: value > min
                  ? () => cubit.change(key, '${value - 1}')
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            SizedBox(
              width: 28,
              child: Text('$value', textAlign: TextAlign.center),
            ),
            IconButton(
              tooltip: 'More $label',
              onPressed: value < max
                  ? () => cubit.change(key, '${value + 1}')
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requirements(BuildContext context, LayoutDraft draft) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Room counts are totals across all floors.'),
      const SizedBox(height: 12),
      _counter(context, draft, 'bedrooms', 'Bedrooms', 1, 20),
      _counter(context, draft, 'bathrooms', 'Bathrooms', 1, 20),
      _counter(context, draft, 'kitchens', 'Kitchens', 1, 10),
      _counter(context, draft, 'parking', 'Parking spaces', 0, 10),
      _counter(context, draft, 'household', 'Household members', 1, 50),
      const SizedBox(height: 12),
      _field(
        context,
        draft,
        'budget',
        'Approximate construction budget (optional)',
      ),
      _field(
        context,
        draft,
        'preferences',
        'Preferences (optional)',
        lines: 3,
        maxLength: 1000,
      ),
      const Padding(
        padding: EdgeInsets.only(bottom: 16),
        child: Text(
          'For example: open kitchen, courtyard, elderly access, privacy or a separate rental portion.',
        ),
      ),
      _field(
        context,
        draft,
        'notes',
        'Site details / special requirements (optional)',
        lines: 4,
        maxLength: 3000,
      ),
    ],
  );
  Widget _references(BuildContext context, LayoutDraft draft) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Add photos of your plot, a sketch, or designs you like. You can also continue without references.',
      ),
      const SizedBox(height: 16),
      for (var i = 0; i < draft.references.length; i++)
        Card(
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(draft.references[i].localPath),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image_not_supported_outlined),
              ),
            ),
            title: Text('Reference ${i + 1}'),
            trailing: IconButton(
              tooltip: 'Remove reference ${i + 1}',
              icon: const Icon(Icons.close),
              onPressed: () =>
                  context.read<LayoutPlanCubit>().removeReference(i),
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: draft.references.length < 5
            ? context.read<LayoutPlanCubit>().attach
            : null,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Add a reference image'),
      ),
      const SizedBox(height: 8),
      const Text('Up to 5 JPEG or PNG images • 10 MB each'),
    ],
  );
  Widget _brief(BuildContext context, LayoutBrief brief) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your design brief',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Divider(),
          Text(
            '${brief['city']} • ${brief['width']} × ${brief['depth']} ${brief['unit']}',
          ),
          Text('Road-facing side: ${brief['roadSide']}'),
          Text(
            '${brief['floors']} floors • ${brief['bedrooms']} bedrooms • ${brief['bathrooms']} bathrooms',
          ),
          Text(
            '${brief['kitchens']} kitchens • ${brief['parking']} parking spaces • ${brief['household']} household members',
          ),
          if (brief['budget'].isNotEmpty) Text('Budget: ${brief['budget']}'),
          if (brief['preferences'].isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(brief['preferences']),
          ],
          if (brief['notes'].isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(brief['notes']),
          ],
        ],
      ),
    ),
  );

  Widget _requests(BuildContext context, LayoutPlanState state) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      FilledButton.icon(
        onPressed: state.busy ? null : context.read<LayoutPlanCubit>().edit,
        icon: const Icon(Icons.add),
        label: const Text('Plan your layout / resume draft'),
      ),
      const SizedBox(height: 20),
      if (!state.signedIn) ...[
        const _Notice(
          text:
              'Sign in to see requests you have submitted. Your draft remains on this device.',
        ),
        TextButton(
          onPressed: () => _signIn(context),
          child: const Text('Sign in'),
        ),
      ] else if (state.requests.isEmpty)
        const _Notice(
          text:
              'No requests to show yet. Submit your requirements to start planning.',
        ),
      for (final request in state.requests)
        Card(
          child: ListTile(
            leading: const Icon(Icons.architecture, color: _green),
            title: Text(
              '${request.brief['city']} · ${request.brief['width']} × ${request.brief['depth']} ${request.brief['unit']}',
            ),
            subtitle: Text(
              '${request.statusLabel}${request.fromCache ? ' • Saved copy' : ''}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.read<LayoutPlanCubit>().select(request.id),
          ),
        ),
    ],
  );

  Widget _details(BuildContext context, LayoutPlanState state) {
    final request = state.selected;
    if (request == null) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.check_circle_outline, color: _green, size: 48),
          const SizedBox(height: 16),
          const Text(
            'Loading your request details…',
            textAlign: TextAlign.center,
          ),
          Text('Request ID: ${state.selectedId}', textAlign: TextAlign.center),
          TextButton(
            onPressed: context.read<LayoutPlanCubit>().retry,
            child: const Text('Refresh'),
          ),
          TextButton(
            onPressed: context.read<LayoutPlanCubit>().showRequests,
            child: const Text('All requests'),
          ),
        ],
      );
    }
    final progress = switch (request.status) {
      'in_design' => 1,
      'under_review' => 2,
      'delivered' || 'completed' => 3,
      'revision_requested' => 1,
      _ => 0,
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          request.statusLabel,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SelectableText('Request ID: ${request.id}'),
        if (request.fromCache)
          const _Notice(
            text:
                'Showing a saved copy. Connect to the internet for the latest status.',
          ),
        const SizedBox(height: 16),
        for (var i = 0; i < 4; i++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              i < progress
                  ? Icons.check_circle
                  : i == progress
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: i <= progress ? _green : Colors.grey,
            ),
            title: Text(
              ['Submitted', 'Generating concept', 'Under review', 'Concept ready'][i],
            ),
          ),
        if (request.staffNote.isNotEmpty) _Notice(text: request.staffNote),
        if (request.status == 'needs_information')
          TextButton.icon(
            onPressed: () =>
                AppRouter.push(context, AppRouter.homeOwnerLiveChat),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Contact the team with your request ID'),
          ),
        _brief(context, request.brief),
        const SizedBox(height: 16),
        Text(
          'Your layout versions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (state.versionsLoading) const LinearProgressIndicator(),
        if (state.generating || request.status == 'in_design')
          const _Notice(
            text: 'Generating a preliminary concept from your requirements. This usually takes a short time.',
          ),
        if (state.generationError != null) ...[
          _Notice(text: state.generationError!),
          TextButton.icon(
            onPressed: state.generating
                ? null
                : context.read<LayoutPlanCubit>().retryGeneration,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry generation'),
          ),
        ],
        if (!state.versionsLoading &&
            !state.generating &&
            state.generationError == null &&
            state.versions.isEmpty &&
            request.status == 'submitted')
          const _Notice(
            text: 'Your preliminary layout concept is being generated automatically from this brief.',
          ),
        for (final version in state.versions)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    version.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    version.id == request.latestVersionId
                        ? 'Latest concept'
                        : 'Previous concept',
                  ),
                  if (version.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(version.notes),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: state.busy
                        ? null
                        : () async {
                            final bytes = await context
                                .read<LayoutPlanCubit>()
                                .readPdf(version);
                            if (bytes == null || !context.mounted) return;
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _LayoutPdfPage(
                                  bytes: bytes,
                                  title: version.title,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('View / download PDF'),
                  ),
                  if (version.id == request.latestVersionId &&
                      request.status == 'delivered') ...[
                    FilledButton(
                      onPressed: state.busy ? null : () => _accept(context),
                      child: const Text('Accept concept'),
                    ),
                    TextButton(
                      onPressed: state.busy ? null : () => _revision(context),
                      child: const Text('Request changes'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (request.responseNote.isNotEmpty)
          _Notice(text: 'Your response: ${request.responseNote}'),
        const SizedBox(height: 12),
        const Text(
          'Layouts are concepts for discussion. Construction drawings and approvals are a separate service.',
        ),
      ],
    );
  }

  Future<void> _accept(BuildContext context) async {
    final cubit = context.read<LayoutPlanCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Accept this concept?'),
        content: const Text(
          'This confirms your layout preference. It does not approve construction drawings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Keep reviewing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Accept concept'),
          ),
        ],
      ),
    );
    if (confirmed == true && !cubit.isClosed) await cubit.respond(accept: true);
  }

  Future<void> _revision(BuildContext context) async {
    final cubit = context.read<LayoutPlanCubit>();
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _RevisionDialog(),
    );
    if (note != null && !cubit.isClosed) {
      await cubit.respond(accept: false, note: note);
    }
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _green.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text),
  );
}

class _RevisionDialog extends StatefulWidget {
  const _RevisionDialog();
  @override
  State<_RevisionDialog> createState() => _RevisionDialogState();
}

class _RevisionDialogState extends State<_RevisionDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('What would you like to change?'),
    content: TextField(
      controller: controller,
      maxLines: 5,
      maxLength: 3000,
      autofocus: true,
      decoration: const InputDecoration(
        hintText: 'For example: increase the kitchen size…',
      ),
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: controller.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, controller.text.trim()),
        child: const Text('Send changes'),
      ),
    ],
  );
}

class _LayoutPdfPage extends StatelessWidget {
  const _LayoutPdfPage({required this.bytes, required this.title});
  final Uint8List bytes;
  final String title;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: [
        IconButton(
          tooltip: 'Save or share PDF',
          icon: const Icon(Icons.download_outlined),
          onPressed: () async {
            try {
              await Printing.sharePdf(
                bytes: bytes,
                filename: 'GetEstimates-layout.pdf',
              );
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not open sharing. Please try again.'),
                  ),
                );
              }
            }
          },
        ),
      ],
    ),
    body: SfPdfViewer.memory(bytes),
  );
}
