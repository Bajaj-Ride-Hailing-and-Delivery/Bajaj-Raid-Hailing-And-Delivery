import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_service.dart';

class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  late Future<Map<String, dynamic>> _earningsFuture;

  @override
  void initState() {
    super.initState();
    _earningsFuture = ApiService.getEnhancedEarnings();
  }

  double _amount(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _paymentMethodLabel(Object? value, AppLocalizations strings) {
    switch (value?.toString()) {
      case 'cash':
        return strings.cash;
      case 'telebirr':
        return strings.telebirr;
      case 'cbe_birr':
        return strings.cbeBirr;
      case 'wallet':
        return strings.wallet;
      default:
        return value?.toString() ?? '';
    }
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.indigo),
        title: Text(title),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _periodCard(
    String title,
    Map<String, dynamic> values,
    AppLocalizations strings,
  ) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text('${values['trips'] ?? 0} ${strings.tripsLabel}'),
        trailing: Text('ETB ${_amount(values['earnings']).toStringAsFixed(2)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.earnings)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _earningsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('${strings.couldNotLoadEarnings} ${snapshot.error}'),
            );
          }

          final response = snapshot.data;
          if (response == null || response['statusCode'] != 200) {
            final data = response?['data'];
            final message = data is Map
                ? data['error']?.toString() ?? strings.earningsRequestFailed
                : strings.earningsRequestFailed;
            return Center(child: Text(message));
          }

          final data = response['data'];
          if (data is! Map<String, dynamic>) {
            return Center(child: Text(strings.earningsResponseInvalid));
          }
          final summary = data['summary'];
          final today = data['today'];
          final week = data['this_week'];
          final month = data['this_month'];
          final byPayment = data['by_payment_method'];
          final bonuses = data['bonuses'];
          final incentive = data['weekly_incentive'];
          if (summary is! Map<String, dynamic> ||
              today is! Map<String, dynamic> ||
              week is! Map<String, dynamic> ||
              month is! Map<String, dynamic> ||
              byPayment is! Map<String, dynamic> ||
              bonuses is! Map<String, dynamic>) {
            return Center(child: Text(strings.earningsResponseIncomplete));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _summaryCard(
                strings.walletBalance,
                'ETB ${_amount(summary['wallet_balance']).toStringAsFixed(2)}',
                Icons.account_balance_wallet,
              ),
              _summaryCard(
                strings.lifetimeEarnings,
                'ETB ${_amount(summary['lifetime_earnings']).toStringAsFixed(2)}',
                Icons.payments,
              ),
              _summaryCard(
                strings.completedTrips,
                '${summary['total_trips'] ?? 0}',
                Icons.directions_car,
              ),
              _summaryCard(
                strings.averageFare,
                'ETB ${_amount(summary['average_fare']).toStringAsFixed(2)}',
                Icons.calculate,
              ),
              const SizedBox(height: 8),
              _periodCard(strings.today, today, strings),
              _periodCard(strings.lastSevenDays, week, strings),
              _periodCard(strings.lastThirtyDays, month, strings),
              ListTile(
                title: Text(strings.earningsByPaymentMethod),
              ),
              for (final entry in byPayment.entries)
                Card(
                  child: ListTile(
                    title: Text(_paymentMethodLabel(entry.key, strings)),
                    trailing: Text(
                      'ETB ${_amount(entry.value).toStringAsFixed(2)}',
                    ),
                  ),
                ),
              _summaryCard(
                strings.peakHourEarnings,
                'ETB ${_amount(bonuses['peak_hour_earnings']).toStringAsFixed(2)}',
                Icons.trending_up,
              ),
              if (incentive is Map<String, dynamic>)
                Card(
                  child: ListTile(
                    leading:
                        const Icon(Icons.flag_outlined, color: Colors.indigo),
                    title: Text(strings.weeklyIncentive),
                    subtitle: incentive['enabled'] == true
                        ? Text(
                            '${incentive['completed_paid_trips'] ?? 0} / ${incentive['weekly_trip_target'] ?? 0} ${strings.tripsLabel}',
                          )
                        : Text(strings.weeklyIncentiveNotActive),
                    trailing: incentive['earned'] == true
                        ? Text(
                            '${strings.weeklyIncentiveEarned}\nETB ${_amount(incentive['earned_etb']).toStringAsFixed(2)}',
                            textAlign: TextAlign.end,
                          )
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
