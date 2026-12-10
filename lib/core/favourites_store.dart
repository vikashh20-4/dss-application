import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the user's favourite station ids and keeps them saved on the device.
///
/// It is a single shared instance so the Stations, Map and Home screens all
/// read and update the same set. Screens listen to it (it is a
/// [ChangeNotifier]) and rebuild when a station is favourited or unfavourited.
class FavouritesStore extends ChangeNotifier {
  FavouritesStore._();

  /// The one shared instance.
  static final FavouritesStore instance = FavouritesStore._();

  static const String _key = 'favourite_station_ids';

  final Set<String> _ids = <String>{};
  bool _loaded = false;

  /// The favourite station ids (read-only view).
  Set<String> get ids => Set.unmodifiable(_ids);

  bool get isEmpty => _ids.isEmpty;

  bool isFavourite(String stationId) => _ids.contains(stationId);

  /// Loads saved favourites from the device. Safe to call more than once.
  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _ids
        ..clear()
        ..addAll(prefs.getStringList(_key) ?? const []);
    } catch (_) {
      // No storage available (e.g. first run): start empty.
    }
    _loaded = true;
    notifyListeners();
  }

  /// Adds or removes a station from favourites and saves.
  Future<void> toggle(String stationId) async {
    if (stationId.isEmpty) return;
    if (!_ids.add(stationId)) _ids.remove(stationId);
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, _ids.toList());
    } catch (_) {
      // Saving failed (storage unavailable): keep the in-memory set anyway.
    }
  }
}
