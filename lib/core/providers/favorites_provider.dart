import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesProvider extends ChangeNotifier {
  static const _artisanKey = 'fav_artisans';
  static const _productKey = 'fav_products';

  List<String> _favoriteArtisanIds = [];
  List<String> _favoriteProductIds = [];

  List<String> get favoriteArtisanIds =>
      List.unmodifiable(_favoriteArtisanIds);
  List<String> get favoriteProductIds =>
      List.unmodifiable(_favoriteProductIds);

  bool isArtisanFavorite(String id) => _favoriteArtisanIds.contains(id);
  bool isProductFavorite(String id) => _favoriteProductIds.contains(id);

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final artisanJson = prefs.getString(_artisanKey);
    final productJson = prefs.getString(_productKey);
    _favoriteArtisanIds = artisanJson != null
        ? List<String>.from(jsonDecode(artisanJson))
        : [];
    _favoriteProductIds = productJson != null
        ? List<String>.from(jsonDecode(productJson))
        : [];
    notifyListeners();
  }

  Future<void> toggleArtisanFavorite(String id) async {
    if (_favoriteArtisanIds.contains(id)) {
      _favoriteArtisanIds.remove(id);
    } else {
      _favoriteArtisanIds.add(id);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> toggleProductFavorite(String id) async {
    if (_favoriteProductIds.contains(id)) {
      _favoriteProductIds.remove(id);
    } else {
      _favoriteProductIds.add(id);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clearAllFavorites() async {
    _favoriteArtisanIds.clear();
    _favoriteProductIds.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_artisanKey, jsonEncode(_favoriteArtisanIds));
    await prefs.setString(_productKey, jsonEncode(_favoriteProductIds));
  }
}
