import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';

class ReferralPage extends StatefulWidget {
  const ReferralPage({super.key});

  @override
  State<ReferralPage> createState() => _ReferralPageState();
}

class _ReferralPageState extends State<ReferralPage> {
  final TextEditingController _codeController = TextEditingController();
  late Future<Map<String, dynamic>> _statusFuture;
  late Future<Map<String, dynamic>> _loyaltyFuture;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _statusFuture = _loadStatus();
    _loyaltyFuture = _loadLoyaltyStatus();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadStatus() async {
    final response = await ApiService.getReferralStatus();
    if (response['statusCode'] != 200 || response['data'] is! Map) {
      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      throw StateError(message ?? 'referral_details_load_failed');
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<Map<String, dynamic>> _loadLoyaltyStatus() async {
    final response = await ApiService.getPassengerRewardStatus();
    if (response['statusCode'] != 200 || response['data'] is! Map) {
      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      throw StateError(message ?? 'loyalty_details_load_failed');
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<void> _applyCode() async {
    final strings = AppLocalizations.of(context)!;
    final code = _codeController.text.trim();
    if (code.isEmpty || _isApplying) return;
    setState(() => _isApplying = true);
    try {
      final response = await ApiService.applyReferral(code);
      if (!mounted) return;
      if (response['statusCode'] != 200) {
        final data = response['data'];
        final message = data is Map ? data['error']?.toString() : null;
        throw StateError(message ?? strings.couldNotApplyReferral);
      }
      _codeController.clear();
      setState(() => _statusFuture = _loadStatus());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.referralCodeApplied)),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.referFriend)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _statusFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error.toString();
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error.contains('referral_details_load_failed')
                      ? strings.couldNotLoadReferral
                      : error,
                ),
              ),
            );
          }
          final status = snapshot.data!;
          final referralCode = status['referral_code']?.toString() ?? '';
          final bonus = status['referral_bonus_etb'] ?? 0;
          final walletBalance = status['wallet_balance_etb'] ?? 0;
          final referredCount = status['referred_count'] ?? 0;
          final walletTransactions = status['wallet_transactions'] is List
              ? status['wallet_transactions'] as List
              : const [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Icon(Icons.card_giftcard, size: 64, color: Colors.indigo),
              const SizedBox(height: 12),
              Text(
                strings.inviteFriends,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  title: Text(strings.yourReferralCode),
                  subtitle: SelectableText(
                    referralCode,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  trailing: IconButton(
                    tooltip: strings.copyReferralCode,
                    icon: const Icon(Icons.copy),
                    onPressed: referralCode.isEmpty
                        ? null
                        : () async {
                            await Clipboard.setData(
                              ClipboardData(text: referralCode),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(strings.referralCodeCopied),
                              ),
                            );
                          },
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: Text(strings.successfulReferrals),
                  trailing: Text('$referredCount'),
                ),
              ),
              Card(
                child: ListTile(
                  title: Text(strings.walletBalance),
                  subtitle: Text(
                    strings.referralWalletInfo,
                  ),
                  trailing: Text('ETB $walletBalance'),
                ),
              ),
              Card(
                child: ListTile(
                  title: Text(strings.referralRewardsEarned),
                  trailing: Text('ETB $bonus'),
                ),
              ),
              FutureBuilder<Map<String, dynamic>>(
                future: _loyaltyFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Card(
                      child: ListTile(
                        leading: CircularProgressIndicator(),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Card(
                      child: ListTile(
                        title: Text(strings.loyaltyRewards),
                        subtitle: Text(strings.couldNotLoadLoyalty),
                      ),
                    );
                  }
                  final loyalty = snapshot.data!;
                  final enabled = loyalty['loyalty_enabled'] == true;
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.stars_outlined),
                      title: Text(strings.loyaltyRewards),
                      subtitle: Text(
                        enabled
                            ? '${strings.loyaltyEarnedThisMonth}: ETB ${loyalty['loyalty_earned_this_month_etb'] ?? '0.00'} / ${loyalty['loyalty_monthly_cap_etb'] ?? '0.00'}'
                            : strings.loyaltyProgramDisabled,
                      ),
                    ),
                  );
                },
              ),
              if (walletTransactions.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
                  child: Text(
                    strings.recentWalletActivity,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...walletTransactions.whereType<Map>().map((transaction) {
                  final amount = transaction['amount_etb']?.toString() ?? '0';
                  final description = transaction['description']?.toString() ??
                      strings.walletCreditEntry;
                  return ListTile(
                    dense: true,
                    title: Text(description),
                    trailing: Text('ETB $amount'),
                  );
                }),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: strings.referralCodePrompt,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _isApplying ? null : _applyCode,
                child: _isApplying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(strings.applyCode),
              ),
            ],
          );
        },
      ),
    );
  }
}
