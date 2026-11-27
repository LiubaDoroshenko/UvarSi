// Model receptu: třída Recipe popisuje jeden recept (název, fotka, kategorie,
// kuchyně, ingredience, postup) a umí ho vytvořit z JSON odpovědi API
// i z řádku lokální databáze. Používají ji API, databáze, providery i obrazovky.

// Převod do/z JSON textu (potřebujeme pro uložení ingrediencí do databáze)
import 'dart:convert';

// Jedna ingredience: název a množství (např. "soy sauce" a "3/4 cup")
class Ingredient {
  final String name; // Název ingredience
  final String measure; // Množství (může být prázdné)

  const Ingredient({required this.name, required this.measure});

  // Vytvoření z Map (když čteme z databáze)
  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      name: map['name'] as String? ?? '',
      measure: map['measure'] as String? ?? '',
    );
  }

  // Převod na Map (když ukládáme do databáze)
  Map<String, dynamic> toMap() => {'name': name, 'measure': measure};
}

// Jeden recept. "final" = hodnoty se po vytvoření nemění
class Recipe {
  final String id; // idMeal z API (je to text, ne číslo)
  final String name;
  final String thumbnail; // Adresa fotografie na internetu
  final String category; // Kategorie (u filtru z API prázdná)
  final String area; // Kuchyně (u filtru z API prázdná)
  final String instructions; // Postup jedním textem (u filtru prázdný)
  final List<Ingredient> ingredients;
  final String? localImagePath; // Cesta k fotce v zařízení; null = nestažená

  const Recipe({
    required this.id,
    required this.name,
    required this.thumbnail,
    this.category = '',
    this.area = '',
    this.instructions = '',
    this.ingredients = const [],
    this.localImagePath,
  });

  // Vytvoření receptu z JSON odpovědi TheMealDB.
  factory Recipe.fromJson(Map<String, dynamic> json) {
    // API vrací ingredience jako 20 samostatných polí, složíme je do seznamu
    final ingredients = <Ingredient>[];
    for (var i = 1; i <= 20; i++) {
      final name = (json['strIngredient$i'] as String?)?.trim() ?? '';
      final measure = (json['strMeasure$i'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      ingredients.add(Ingredient(name: name, measure: measure));
    }

    return Recipe(
      id: json['idMeal'].toString(),
      name: json['strMeal'] as String? ?? '',
      thumbnail: json['strMealThumb'] as String? ?? '',
      category: json['strCategory'] as String? ?? '',
      area: json['strArea'] as String? ?? '',
      instructions: json['strInstructions'] as String? ?? '',
      ingredients: ingredients,
    );
  }

  // Vytvoření receptu ze řádku databáze (tabulka downloads)
  factory Recipe.fromMap(Map<String, dynamic> map) {
    // Ingredience jsou v databázi uložené jako JSON text, vrátíme je na seznam
    final rawIngredients = jsonDecode(map['ingredients'] as String) as List;
    return Recipe(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      thumbnail: map['thumbnail'] as String? ?? '',
      category: map['category'] as String? ?? '',
      area: map['area'] as String? ?? '',
      instructions: map['instructions'] as String? ?? '',
      ingredients: rawIngredients
          .map((e) => Ingredient.fromMap(e as Map<String, dynamic>))
          .toList(),
      localImagePath: map['local_image_path'] as String?,
    );
  }

  // Převod receptu na Map pro uložení do databáze
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'thumbnail': thumbnail,
      'category': category,
      'area': area,
      'instructions': instructions,
      // Databáze neumí ukládat seznamy, proto ingredience uložíme jako text
      'ingredients': jsonEncode(ingredients.map((e) => e.toMap()).toList()),
      'local_image_path': localImagePath,
    };
  }

  // Kopie receptu s novou cestou k fotce (po stažení nebo po odstranění)
  Recipe withLocalImagePath(String? path) {
    return Recipe(
      id: id,
      name: name,
      thumbnail: thumbnail,
      category: category,
      area: area,
      instructions: instructions,
      ingredients: ingredients,
      localImagePath: path,
    );
  }

  // Postup rozdělený na jednotlivé kroky (podle řádků textu)
  List<String> get steps {
    return instructions
        .split(RegExp(r'[\r\n]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  // true, pokud recept přišel z filtru a chybí mu detaily.
  // Pak je potřeba dotáhnout celý recept přes lookup.php?i=ID
  bool get isPartial => instructions.isEmpty && ingredients.isEmpty;
}