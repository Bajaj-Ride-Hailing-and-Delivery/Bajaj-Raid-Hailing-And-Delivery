import 'package:flutter/material.dart';
import 'package:passenger_app/l10n/app_localizations.dart';

class FareAdjustmentDialog extends StatelessWidget {
  final double originalFare;
  final double proposedFare;
  final double walletCreditApplied;

  const FareAdjustmentDialog({
    super.key,
    required this.originalFare,
    required this.proposedFare,
    required this.walletCreditApplied,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final adjustment = proposedFare - originalFare;
    return AlertDialog(
      title: Text(strings.fareAdjustmentTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.fareAdjustmentReason),
          const SizedBox(height: 16),
          Text(
            '${strings.originalFareLabel}: ETB ${originalFare.toStringAsFixed(2)}',
          ),
          Text(
            '${strings.proposedFareLabel}: ETB ${proposedFare.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (walletCreditApplied > 0) ...[
            Text(
              '${strings.walletCreditLabel}: ETB ${walletCreditApplied.toStringAsFixed(2)}',
            ),
            Text(
              '${strings.amountDueLabel}: ETB ${((proposedFare - walletCreditApplied).clamp(0, double.infinity)).toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
          Text(
            '${strings.differenceLabel}: ${adjustment >= 0 ? '+' : ''}ETB ${adjustment.toStringAsFixed(2)}',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.decideLater),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, 'reject'),
          child: Text(strings.keepOriginalFare),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, 'accept'),
          child: Text(strings.acceptAdjustment),
        ),
      ],
    );
  }
}
