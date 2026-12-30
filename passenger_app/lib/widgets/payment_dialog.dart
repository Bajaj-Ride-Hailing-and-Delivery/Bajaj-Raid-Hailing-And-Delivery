import 'package:flutter/material.dart';
import 'package:passenger_app/l10n/app_localizations.dart';

class PaymentDialog extends StatefulWidget {
  final String fareAmount;
  final String paymentMethod;
  final double walletCreditApplied;

  const PaymentDialog({
    super.key,
    required this.fareAmount,
    this.paymentMethod = 'cash',
    this.walletCreditApplied = 0,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isCash = widget.paymentMethod == 'cash';
    final isSupportedDigitalMethod = widget.paymentMethod == 'telebirr' ||
        widget.paymentMethod == 'cbe_birr';
    final canConfirmPayment = isCash || isSupportedDigitalMethod;
    final instruction = isCash
        ? strings.cashPaymentInstruction
        : isSupportedDigitalMethod
            ? strings.digitalPaymentInstruction
            : strings.unsupportedPaymentMethod;
    final confirmationLabel =
        isCash ? strings.confirmCashReceived : strings.confirmTransferCompleted;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        margin: const EdgeInsets.all(5.0),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 21),
            Text(
              strings.tripPaymentTitle,
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 21),
            const Divider(height: 1.5, color: Colors.black54, thickness: 1.0),
            const SizedBox(height: 16),
            Text(
              '${strings.amountDueLabel}: ETB ${widget.fareAmount}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (widget.walletCreditApplied > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '${strings.walletCreditLabel}: ETB ${widget.walletCreditApplied.toStringAsFixed(2)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                instruction,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black),
              ),
            ),
            const SizedBox(height: 31),
            if (canConfirmPayment)
              ElevatedButton(
                onPressed: () => Navigator.pop(context, 'paid'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCash
                      ? Colors.black
                      : widget.paymentMethod == 'telebirr'
                          ? const Color(0xFF0072CE)
                          : const Color(0xFF1E5631),
                ),
                child: Text(
                  confirmationLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
              child: Text(strings.close,
                  style: TextStyle(color: Colors.white)),
            ),
            const SizedBox(height: 31),
          ],
        ),
      ),
    );
  }
}
