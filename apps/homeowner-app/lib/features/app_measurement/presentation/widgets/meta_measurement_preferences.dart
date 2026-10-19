import 'package:flutter/material.dart';
import '../../data/meta_measurement_repository_impl.dart';
import '../../domain/manage_meta_measurement.dart';
import '../../domain/meta_measurement_repository.dart';
import '../cubit/meta_measurement_cubit.dart';

Future<void> showMetaMeasurementPreferences(
  BuildContext context, {
  bool onlyIfUndecided = false,
  MetaMeasurementRepository? repository,
}) async {
  final cubit = MetaMeasurementCubit(
    ManageMetaMeasurement(repository ?? MetaMeasurementRepositoryImpl.instance),
  );
  try {
    if (!cubit.configured) return;
    await cubit.load();
    if (!context.mounted) return;
    if (onlyIfUndecided && cubit.state != null) {
      await cubit.appOpened();
      return;
    }
    final route = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ad measurement'),
        content: const Text(
          'Allow app install and session activity to be shared with Meta to '
          'measure our advertising? Your phone number and profile are not '
          'included. You can change this in Profile Settings. On iOS, your '
          'device will also ask for tracking permission.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    final allowed = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(route);
    await route.completed;
    if (allowed == null) return;
    // Native ATT prompts are requested after our dialog transition completes.
    final saved = await cubit.choose(allowed);
    if (!saved && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'Preference saved. Measurement is unavailable right now.',
          ),
        ),
      );
    }
  } finally {
    await cubit.close();
  }
}
