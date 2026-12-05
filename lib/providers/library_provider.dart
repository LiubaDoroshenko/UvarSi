// Stav obrazovky "Moje": prepínač Oblíbené / Stažené, vyhľadávanie podľa
// názvu a filter kategórie v rámci zvoleného zoznamu.
//
// Stažené sa čítajú z lokálnej databázy (fungujú aj offline).
// Oblíbené majú v databáze iba ID, samotné recepty sa dotiahnu z API,
// preto bez internetu ukážeme hlášku "Pro oblíbené je potřeba internet".

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import '../utils/exceptions.dart';

enum LibraryTab { favorites, downloads }

class LibraryProvider extends ChangeNotifier {
  final ApiService _api;
  final DatabaseService _db;

  LibraryProvider({required ApiService api, required DatabaseService db})
    : _api = api,
      _db = db;

  LibraryTab _tab = LibraryTab.favorites;
  List<Recipe> _items = []; // všetky recepty zvoleného zoznamu
  String _query = '';
  String? _selectedCategory;
  bool _isLoading = false;
  String? _errorMessage;

  int _requestId = 0; // zahodí odpoveď, ktorá prišla po prepnutí záložky
  bool _disposed = false;

  // ---- Čo číta UI ----

  LibraryTab get tab => _tab;
  String get query => _query;
  String? get selectedCategory => _selectedCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Kategórie, ktoré sa v aktuálnom zozname naozaj vyskytujú (pre filter)
  List<String> get categories {
    final result = _items
        .map((r) => r.category)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList();
    result.sort();
    return result;
  }

  // Zoznam po aplikovaní hľadania a filtra kategórie (to UI vykresľuje)
  List<Recipe> get visible {
    final q = _query.toLowerCase();
    return _items.where((r) {
      final name = r.name.toLowerCase();
      final matchesName =
          q.isEmpty || name.startsWith(q) || name.contains(' $q');
      final matchesCategory =
          _selectedCategory == null || r.category == _selectedCategory;
      return matchesName && matchesCategory;
    }).toList();
  }

  // true = nič na zobrazenie (UI ukáže EmptyView)
  bool get isEmpty => !_isLoading && _errorMessage == null && visible.isEmpty;

  // ---- Akcie z UI ----

  // Prepnutie medzi Oblíbené a Stažené; hľadanie a filter sa vynulujú
  void setTab(LibraryTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    _query = '';
    _selectedCategory = null;
    _items = [];
    load();
  }

  // Načíta zvolený zoznam. Volať pri zobrazení obrazovky a po návrate z detailu
  // (silent = bez indikátora načítania, zoznam sa len ticho obnoví).
  Future<void> load({bool silent = false}) async {
    final id = ++_requestId;
    final tab = _tab;

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final loaded = tab == LibraryTab.favorites
          ? await _loadFavorites()
          : await _db.getDownloads();
      if (id != _requestId) return;

      _items = loaded;
      _errorMessage = null;

      // Zvolená kategória už v zozname nemusí existovať (recept odstránený)
      if (_selectedCategory != null &&
          !_items.any((r) => r.category == _selectedCategory)) {
        _selectedCategory = null;
      }
    } on NoInternetException {
      if (id != _requestId) return;
      _items = [];
      _errorMessage = tab == LibraryTab.favorites
          ? textFavoritesNeedInternet
          : textNoInternet;
    } on AppException catch (e) {
      if (id != _requestId) return;
      _items = [];
      _errorMessage = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _items = [];
      _errorMessage = textApiError;
    } finally {
      if (id == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Vyhľadávanie podľa názvu v rámci zoznamu (lokálne, bez API)
  void setQuery(String text) {
    _query = text.trim();
    notifyListeners();
  }

  // Filter kategórie; opätovné kliknutie na tú istú ho zruší
  void selectCategory(String? category) {
    _selectedCategory = category == _selectedCategory ? null : category;
    notifyListeners();
  }

  // Tlačidlo "Zkusit znovu"
  Future<void> retry() => load();

  // ---- Interné pomocné metódy ----

  // Oblíbené: ID z databázy, plné recepty z API (paralelne)
  Future<List<Recipe>> _loadFavorites() async {
    final ids = await _db.getFavoriteIds();
    if (ids.isEmpty) return [];

    // Chyba pripojenia (NoInternetException) prejde von a zruší celé načítanie
    final fetched = await Future.wait(ids.map(_fetchFavorite));
    final recipes = fetched.whereType<Recipe>().toList();

    // Keď sa nepodarilo načítať ani jeden, ide o chybu servera, nie o prázdny zoznam
    if (recipes.isEmpty) {
      throw ApiException('Žádný oblíbený recept se nepodařilo načíst');
    }
    return recipes;
  }

  Future<Recipe?> _fetchFavorite(String id) async {
    try {
      return await _api.getById(id);
    } on ApiException {
      // API recept už nepozná: jeden chýbajúci nemá zhodiť celý zoznam
      return null;
    }
  }

  // Po zrušení obrazovky už nesmieme volať notifyListeners
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
