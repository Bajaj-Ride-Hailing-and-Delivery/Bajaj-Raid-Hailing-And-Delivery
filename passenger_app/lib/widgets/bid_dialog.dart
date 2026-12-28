import 'package:flutter/material.dart';
import 'package:passenger_app/l10n/app_localizations.dart';

class BidDialogWidget extends StatefulWidget {
  final double? initialFareAmount;
  final ValueChanged<double?> onBidAmountChanged;

  const BidDialogWidget({
    super.key,
    required this.initialFareAmount,
    required this.onBidAmountChanged,
  });

  @override
  _BidDialogWidgetState createState() => _BidDialogWidgetState();
}

class _BidDialogWidgetState extends State<BidDialogWidget> {
  final TextEditingController bidController = TextEditingController();
  String? _enteredBidAmount;

  @override
  void initState() {
    super.initState();
    bidController.text = widget.initialFareAmount.toString();
    _enteredBidAmount = widget.initialFareAmount?.toString();
  }

  void _showBidDialog(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(strings.setBidAmount),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: bidController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelStyle: const TextStyle(color: Colors.white),
                  filled: true,
                  fillColor: Colors.grey[800],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  errorText: _validateBidAmount(),
                  helperText: '${strings.bidMustBetween} ETB '
                      '${_calculateLowerLimit().toStringAsFixed(2)} and ETB '
                      '${_calculateUpperLimit().toStringAsFixed(2)}',
                  helperStyle: const TextStyle(color: Colors.black),
                ),
                style: const TextStyle(color: Colors.white),
                onChanged: (value) {
                  setState(() {
                    _enteredBidAmount = value; // Update the entered bid amount
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: Text(
                strings.cancel,
                style: TextStyle(color: Colors.black),
              ),
            ),
            TextButton(
              onPressed: () {
                if (_validateBidAmount() == null) {
                  double? bidAmount = double.tryParse(bidController.text);
                  widget.onBidAmountChanged(bidAmount);
                  Navigator.of(context).pop(); // Close the dialog
                }
              },
              child: Text(
                strings.ok,
                style: TextStyle(color: Colors.black),
              ),
            ),
          ],
        );
      },
    );
  }

  String? _validateBidAmount() {
    double fare = widget.initialFareAmount!;
    double bid = double.tryParse(bidController.text) ?? 0.0;

    double lowerLimit = _calculateLowerLimit();
    double upperLimit = _calculateUpperLimit();

    if (bid < lowerLimit || bid > upperLimit) {
      final strings = AppLocalizations.of(context)!;
      return '${strings.bidMustBetween} ETB '
          '${lowerLimit.toStringAsFixed(2)} and ETB '
          '${upperLimit.toStringAsFixed(2)}';
    }
    return null;
  }

  double _calculateLowerLimit() {
    return widget.initialFareAmount! * 0.90; // 10% lower
  }

  double _calculateUpperLimit() {
    return widget.initialFareAmount! * 1.20; // 20% higher
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
      onPressed: () => _showBidDialog(context),
      child: Text(
        _enteredBidAmount == null || _validateBidAmount() != null
            ? strings.setBid
            : '${strings.bidLabel}: ETB $_enteredBidAmount',
        style: const TextStyle(color: Colors.white),
      ),
    );
  }
}
