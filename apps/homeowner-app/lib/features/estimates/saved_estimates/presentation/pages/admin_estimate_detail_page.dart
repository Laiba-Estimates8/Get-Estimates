import 'package:app/features/estimates/shared/domain/entities/admin_estimate_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Displays the saved admin quote without fetching or recalculating live rates.
class AdminEstimateDetailPage extends StatelessWidget {
  const AdminEstimateDetailPage({super.key, required this.estimate});
  final AdminEstimateSnapshot estimate;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Your estimate')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'PREPARED BY GET ESTIMATES',
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            estimate.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (estimate.customerName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(estimate.customerName),
            ),
          if (estimate.reference.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Reference: ${estimate.reference.substring(0, estimate.reference.length < 8 ? estimate.reference.length : 8).toUpperCase()}',
              ),
            ),
          const SizedBox(height: 24),
          for (final item in estimate.items)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${item.width} × ${item.height} ft · Quantity ${item.quantity}',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      money.format(item.total),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Divider(height: 32),
          Text(
            'Estimated total',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            money.format(estimate.total),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (estimate.notes.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Scope notes', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(estimate.notes),
          ],
          const SizedBox(height: 24),
          const Text(
            'This is the estimate prepared for you. Final quotation depends on site measurements and confirmed scope.',
          ),
        ],
      ),
    );
  }
}
