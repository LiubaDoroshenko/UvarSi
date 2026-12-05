// Stav domovskej obrazovky: vyhľadávanie podľa názvu, filtre (kategória
// alebo kuchyňa) a blok "Doporučené".
//
// TheMealDB dovolí naraz len jedno z: hľadanie podľa názvu / filter kategórie /
// filter kuchyne. Preto sa pri zvolení jedného ostatné automaticky zrušia.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../utils/exceptions.dart';

class HomeProvider extends ChangeNotifier {
  final ApiService _api;

  HomeProvider({required ApiService api}) : _api = api;

  // ---- Doporučené recepty + zoznamy pre filtre ----
  List<Recipe> _recommended = [];
  List<String> _categories = [];
  List<String> _areas = [];
  bool _recommendedLoading = false;
  String? _recommendedError;
  int _recommendedRequestId = 0;

  // ---- Výsledky hľadania alebo filtra ----
  List<Recipe> _results = [];
  String _query = '';
  String? _selectedCategory;
  String? _selectedArea;
  bool _searchLoading = false;
  String? _searchError;
  int _searchRequestId = 0;

  Timer? _debounce; // krátka pauza pri písaní, aby sme nevolali API po každom písmene
  bool _disposed = false;

  // ---- Čo číta UI ----

  List<String> get categories => _categories;
  List<String> get areas => _areas;
  String get query => _query;
  String? get selectedCategory => _selectedCategory;
  String? get selectedArea => _selectedArea;

  // true = používateľ hľadá alebo filtruje, ukazujú sa výsledky namiesto doporučených
  bool get hasActiveSearch =>
      _query.isNotEmpty || _selectedCategory != null || _selectedArea != null;

  // Zoznam, ktorý má UI práve vykresliť (doporučené alebo výsledky)
  List<Recipe> get recipes => hasActiveSearch ? _results : _recommended;

  bool get isLoading => hasActiveSearch ? _searchLoading : _recommendedLoading;

  // Text chyby, alebo null keď je všetko v poriadku (UI ukáže ErrorView)
  String? get errorMessage => hasActiveSearch ? _searchError : _recommendedError;

  // true = nič nenájdené / prázdny zoznam (UI ukáže EmptyView)
  bool get isEmpty => !isLoading && errorMessage == null && recipes.isEmpty;

  // ---- Akcie z UI ----

  // Prvé načítanie: doporučené + kategórie + kuchyne. Volá sa aj pri
  // "Zkusit znovu" a pri potiahnutí obrazovky nadol (obnovenie).
  Future<void> loadInitial() async {
    final id = ++_recommendedRequestId;
    _recommendedLoading = true;
    _recommendedError = null;
    notifyListeners();

    try {
      // Future.wait spustí všetko naraz a počká na všetky
      final data = await Future.wait<Object>([
        _api.getRandom(),
        _api.getCategories(),
        _api.getAreas(),
      ]);
      if (id != _recommendedRequestId) return;
      _recommended = data[0] as List<Recipe>;
      _categories = data[1] as List<String>;
      _areas = data[2] as List<String>;
    } on AppException catch (e) {
      if (id != _recommendedRequestId) return;
      _recommendedError = e.message;
    } catch (_) {
      if (id != _recommendedRequestId) return;
      _recommendedError = textApiError;
    } finally {
      if (id == _recommendedRequestId) {
        _recommendedLoading = false;
        notifyListeners();
      }
    }
  }

  // Zavolať pri každej zmene textu vo vyhľadávacom poli.
  // Zruší zvolený filter; výsledky prídu po krátkej pauze v písaní.
  void setQuery(String text) {
    _debounce?.cancel();
    final trimmed = text.trim();
    if (trimmed == _query) return;

    _query = trimmed;
    _selectedCategory = null;
    _selectedArea = null;

    if (_query.isEmpty) {
      _resetSearch();
      return;
    }

    // Indikátor ukážeme hneď, API zavoláme až po pauze
    _searchLoading = true;
    _searchError = null;
    notifyListeners();
    _debounce = Timer(const Duration(milliseconds: 400), _runSearch);
  }

  // Výber kategórie; opätovné kliknutie na tú istú filter zruší.
  // Text v hľadaní sa vymaže (query == ''), UI má vyčistiť aj textové pole.
  void selectCategory(String? category) {
    _debounce?.cancel();
    _selectedCategory = category == _selectedCategory ? null : category;
    _selectedArea = null;
    _query = '';
    _applyFilterChange();
  }

  // Výber kuchyne; funguje rovnako ako selectCategory
  void selectArea(String? area) {
    _debounce?.cancel();
    _selectedArea = area == _selectedArea ? null : area;
    _selectedCategory = null;
    _query = '';
    _applyFilterChange();
  }

  // Zruší hľadanie aj filtre a vráti doporučené
  void clearSearch() {
    _debounce?.cancel();
    _query = '';
    _selectedCategory = null;
    _selectedArea = null;
    _resetSearch();
  }

  // Tlačidlo "Zkusit znovu": zopakuje to, čo práve zlyhalo
  Future<void> retry() {
    return hasActiveSearch ? _runSearch() : loadInitial();
  }

  // ---- Interné pomocné metódy ----

  void _applyFilterChange() {
    if (hasActiveSearch) {
      _runSearch();
    } else {
      _resetSearch();
    }
  }

  // Zahodí výsledky a zneplatní prípadné rozbehnuté volanie
  void _resetSearch() {
    _searchRequestId++;
    _results = [];
    _searchLoading = false;
    _searchError = null;
    notifyListeners();
  }

  // Zavolá API podľa toho, čo je zvolené. Číslo požiadavky zaručí, že
  // pomalá stará odpoveď neprepíše novšiu.
  Future<void> _runSearch() async {
    final id = ++_searchRequestId;
    _searchLoading = true;
    _searchError = null;
    notifyListeners();

    try {
      final List<Recipe> found;
      if (_query.isNotEmpty) {
        // API hledá text kdekoli v názvu, proto výsledky dofiltrujeme:
        // necháme jen recepty, kde některé SLOVO začíná zadaným textem
        final q = _query.toLowerCase();
        final all = await _api.search(_query);
        found = all.where((r) {
          final name = r.name.toLowerCase();
          return name.startsWith(q) || name.contains(' $q');
        }).toList();
      } else if (_selectedCategory != null) {
        found = await _api.filterByCategory(_selectedCategory!);
      } else if (_selectedArea != null) {
        found = await _api.filterByArea(_selectedArea!);
      } else {
        found = const [];
      }
      if (id != _searchRequestId) return;
      _results = found;
    } on AppException catch (e) {
      if (id != _searchRequestId) return;
      _results = [];
      _searchError = e.message;
    } catch (_) {
      if (id != _searchRequestId) return;
      _results = [];
      _searchError = textApiError;
    } finally {
      if (id == _searchRequestId) {
        _searchLoading = false;
        notifyListeners();
      }
    }
  }

  // Po zrušení obrazovky už nesmieme volať notifyListeners (inak by appka spadla)
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
