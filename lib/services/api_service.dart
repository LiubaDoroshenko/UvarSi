// Služba pre komunikáciu s TheMealDB (REST API).
// Všetky metódy hádžu iba NoInternetException alebo ApiException,
// takže providery vedia zobraziť zrozumiteľnú hlášku namiesto pádu.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/recipe.dart';
import '../utils/constants.dart';
import '../utils/exceptions.dart';

class ApiService {
  final http.Client _client;

  // Klienta je možné podhodiť (hodí sa v testoch), inak sa vytvorí nový
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // Hľadanie receptov podľa názvu (vracia plné recepty)
  Future<List<Recipe>> search(String query) async {
    final meals = await _fetchMeals('search.php', {'s': query.trim()});
    return meals.map(Recipe.fromJson).toList();
  }

  // Filter podľa kategórie. API vráti len id, názov a fotku,
  // preto doplníme kategóriu z filtra; plný detail príde cez getById.
  Future<List<Recipe>> filterByCategory(String category) async {
    final meals = await _fetchMeals('filter.php', {'c': category});
    return meals.map((m) => _partial(m, category: category)).toList();
  }

  // Filter podľa kuchyne (rovnaké obmedzenie ako pri kategórii)
  Future<List<Recipe>> filterByArea(String area) async {
    final meals = await _fetchMeals('filter.php', {'a': area});
    return meals.map((m) => _partial(m, area: area)).toList();
  }

  // Plný detail jedného receptu
  Future<Recipe> getById(String id) async {
    final meals = await _fetchMeals('lookup.php', {'i': id});
    if (meals.isEmpty) {
      throw ApiException('Recept s id $id nebyl nalezen');
    }
    return Recipe.fromJson(meals.first);
  }

  // Náhodné recepty. Bezplatné API vráti naraz iba jeden, preto spravíme
  // viac volaní paralelne a odstránime duplicity (výsledok môže byť kratší).
  Future<List<Recipe>> getRandom([int count = randomRecipesCount]) async {
    final results = await Future.wait(
      List.generate(count, (_) => _fetchMeals('random.php')),
    );

    final unique = <String, Recipe>{};
    for (final meals in results) {
      for (final meal in meals) {
        final recipe = Recipe.fromJson(meal);
        unique[recipe.id] = recipe;
      }
    }
    return unique.values.toList();
  }

  // Zoznam kategórií do filtra
  Future<List<String>> getCategories() async {
    final meals = await _fetchMeals('list.php', {'c': 'list'});
    return _names(meals, 'strCategory');
  }

  // Zoznam kuchýň do filtra
  Future<List<String>> getAreas() async {
    final meals = await _fetchMeals('list.php', {'a': 'list'});
    return _names(meals, 'strArea');
  }

  // ---- Pomocné metódy ----

  // Z JSONu filtra vyrobí neúplný recept s dosadenou kategóriou/kuchyňou
  Recipe _partial(
    Map<String, dynamic> json, {
    String category = '',
    String area = '',
  }) {
    final recipe = Recipe.fromJson(json);
    return Recipe(
      id: recipe.id,
      name: recipe.name,
      thumbnail: recipe.thumbnail,
      category: category,
      area: area,
    );
  }

  // Vytiahne z položiek jedno textové pole, bez prázdnych a zoradené
  List<String> _names(List<Map<String, dynamic>> items, String key) {
    final names = items
        .map((e) => (e[key] as String?)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    names.sort();
    return names;
  }

  // Stiahne zoznam "meals" z odpovede. Keď API nič nenájde, vráti
  // null alebo text, čo berieme ako prázdny zoznam.
  Future<List<Map<String, dynamic>>> _fetchMeals(
    String endpoint, [
    Map<String, String> params = const {},
  ]) async {
    final json = await _getJson(endpoint, params);
    final meals = json['meals'];
    if (meals is! List) return [];
    return meals.whereType<Map<String, dynamic>>().toList();
  }

  // Jedno HTTP volanie s prevodom všetkých chýb na naše výnimky
  Future<Map<String, dynamic>> _getJson(
    String endpoint,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse(
      '$apiBaseUrl/$endpoint',
    ).replace(queryParameters: params.isEmpty ? null : params);

    try {
      final response = await _client.get(uri).timeout(apiTimeout);

      if (response.statusCode != 200) {
        throw ApiException('HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw ApiException('Neočekávaný formát odpovědi');
      }
      return decoded;
    } on IOException {
      // SocketException a spol.: nie je sieť alebo sa nedá pripojiť
      throw NoInternetException();
    } on http.ClientException {
      // http balík takto obaľuje chyby pripojenia
      throw NoInternetException();
    } on TimeoutException {
      throw ApiException('Server neodpověděl včas');
    } on FormatException {
      throw ApiException('Neplatný JSON');
    }
  }
}
