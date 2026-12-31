import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api_service.dart';

class MaintenanceTrackerPage extends StatefulWidget {
  const MaintenanceTrackerPage({super.key});

  @override
  State<MaintenanceTrackerPage> createState() => _MaintenanceTrackerPageState();
}

class _MaintenanceTrackerPageState extends State<MaintenanceTrackerPage> {
  late Future<Map<String, dynamic>> _profileFuture;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final profile = await ApiService.getProfile();
    final driverProfile = profile['driver_profile'];
    if (driverProfile is! Map<String, dynamic>) {
      throw StateError('driver_maintenance_profile_unavailable');
    }
    return driverProfile;
  }

  DateTime? _parseDate(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return AppLocalizations.of(context)!.notRecorded;
    return date.toIso8601String().split('T').first;
  }

  Future<void> _updateDate({
    required String field,
    required DateTime? currentDate,
    required bool allowPastDate,
  }) async {
    final strings = AppLocalizations.of(context)!;
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate:
          currentDate != null && (allowPastDate || !currentDate.isBefore(today))
              ? currentDate
              : today,
      firstDate: allowPastDate ? DateTime(2000) : today,
      lastDate: allowPastDate ? today : DateTime(today.year + 10, 12, 31),
    );
    if (date == null || !mounted) return;

    setState(() => _saving = true);
    final isoDate = date.toIso8601String().split('T').first;
    try {
      final response = await ApiService.updateDriverProfile(
        lastOilChangeDate: field == 'last_oil_change_date' ? isoDate : null,
        vehicleInspectionExpiry:
            field == 'vehicle_inspection_expiry' ? isoDate : null,
        insuranceRenewalDate:
            field == 'insurance_renewal_date' ? isoDate : null,
      );
      if (!mounted) return;

      if (response['statusCode'] == 200) {
        setState(() => _profileFuture = _loadProfile());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.maintenanceDateUpdated),
          ),
        );
        return;
      }

      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message ?? strings.couldNotSaveDate),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dateTile({
    required String title,
    required String field,
    required Map<String, dynamic> profile,
    required bool allowPastDate,
    String? reminderText,
  }) {
    final date = _parseDate(profile[field]);
    return ListTile(
      leading: const Icon(Icons.event_available_outlined),
      title: Text(title),
      subtitle: Text([
        _formatDate(date),
        if (reminderText != null) reminderText,
      ].join('\n')),
      isThreeLine: reminderText != null,
      trailing: _saving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.edit_calendar_outlined),
      onTap: _saving
          ? null
          : () => _updateDate(
                field: field,
                currentDate: date,
                allowPastDate: allowPastDate,
              ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.vehicleMaintenance)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.couldNotLoadMaintenance,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _profileFuture = _loadProfile());
                      },
                      icon: const Icon(Icons.refresh),
                      label: Text(strings.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          final profile = snapshot.data!;
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  strings.maintenanceIntro,
                ),
              ),
              _dateTile(
                title: strings.lastOilChange,
                field: 'last_oil_change_date',
                profile: profile,
                allowPastDate: true,
              ),
              const Divider(height: 1),
              _dateTile(
                title: strings.inspectionExpiry,
                field: 'vehicle_inspection_expiry',
                profile: profile,
                allowPastDate: false,
                reminderText: strings.reminderBeforeExpiry,
              ),
              const Divider(height: 1),
              _dateTile(
                title: strings.insuranceRenewal,
                field: 'insurance_renewal_date',
                profile: profile,
                allowPastDate: false,
                reminderText: strings.reminderBeforeRenewal,
              ),
            ],
          );
        },
      ),
    );
  }
}
