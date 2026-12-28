import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/address_models.dart';
import '../services/api_service.dart';

class FavoriteLocationsPage extends StatefulWidget {
  final AddressModel? locationToSave;

  const FavoriteLocationsPage({super.key, this.locationToSave});

  @override
  State<FavoriteLocationsPage> createState() => _FavoriteLocationsPageState();
}

class _FavoriteLocationsPageState extends State<FavoriteLocationsPage> {
  late Future<List<Map<String, dynamic>>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _favoritesFuture = _loadFavorites();
  }

  Future<List<Map<String, dynamic>>> _loadFavorites() async {
    final response = await ApiService.getFavorites();
    if (response['statusCode'] != 200) {
      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      throw StateError(message ?? 'favorite_locations_load_failed');
    }
    final data = response['data'];
    if (data is! List) {
      throw StateError('favorite_locations_response_invalid');
    }
    return data
        .whereType<Map>()
        .map((favorite) => Map<String, dynamic>.from(favorite))
        .toList();
  }

  Future<void> _addCurrentLocation() async {
    final strings = AppLocalizations.of(context)!;
    final location = widget.locationToSave;
    if (location?.latitudePosition == null ||
        location?.longitudePosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.selectDestinationFirst)),
      );
      return;
    }

    final controller = TextEditingController();
    final nickname = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.saveFavorite),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 50,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: strings.nickname,
            hintText: strings.nicknameExamples,
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(strings.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (nickname == null || !mounted) return;
    if (nickname.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.enterNickname)),
      );
      return;
    }

    final response = await ApiService.addFavorite(
      nickname: nickname,
      landmarkName: location!.placeName ?? strings.savedLocation,
      latitude: location.latitudePosition!,
      longitude: location.longitudePosition!,
    );
    if (!mounted) return;
    if (response['statusCode'] != 201) {
      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message ?? strings.couldNotSaveLocation)),
      );
      return;
    }
    setState(() => _favoritesFuture = _loadFavorites());
  }

  Future<void> _deleteFavorite(Map<String, dynamic> favorite) async {
    final strings = AppLocalizations.of(context)!;
    final response = await ApiService.deleteFavorite(
      favorite['id']?.toString() ?? '',
    );
    if (!mounted) return;
    if (response['statusCode'] != 200) {
      final data = response['data'];
      final message = data is Map ? data['error']?.toString() : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message ?? strings.couldNotRemoveLocation)),
      );
      return;
    }
    setState(() => _favoritesFuture = _loadFavorites());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.favoriteLocations)),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _favoritesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error.toString();
            final message =
                error.contains('favorite_locations_response_invalid')
                    ? strings.invalidFavoritesResponse
                    : error.contains('favorite_locations_load_failed')
                        ? strings.couldNotLoadFavorites
                        : error;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message),
              ),
            );
          }
          final favorites = snapshot.data ?? [];
          if (favorites.isEmpty) {
            return Center(
              child: Text(strings.noFavorites),
            );
          }
          return ListView.separated(
            itemCount: favorites.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final favorite = favorites[index];
              return ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(
                  favorite['nickname']?.toString() ?? strings.favoriteLocations,
                ),
                subtitle: Text(
                  favorite['landmark_name']?.toString() ?? strings.savedLocation,
                ),
                onTap: () => Navigator.pop(context, favorite),
                trailing: IconButton(
                  tooltip: strings.removeFavorite,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteFavorite(favorite),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: widget.locationToSave == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _addCurrentLocation,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(strings.saveDestination),
            ),
    );
  }
}
