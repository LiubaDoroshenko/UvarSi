// Lokálna databáza (sqflite): tabuľka favorites (iba ID receptov)
// a tabuľka downloads (kompletné stiahnuté recepty).

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/recipe.dart';
import '../utils/constants.dart';

class DatabaseService {
  // Držíme Future, nie hotovú databázu: keď dve volania prídu naraz,
  // databáza sa otvorí iba raz
  Future<Database>? _dbFuture;

  Future<Database> get _db => _dbFuture ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), dbName);
    return openDatabase(path, version: dbVersion, onCreate: _onCreate);
  }

  // Vytvorenie tabuliek pri prvom spustení
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableFavorites (
        id TEXT PRIMARY KEY
      )
    ''');
    await db.execute('''
      CREATE TABLE $tableDownloads (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        thumbnail TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT '',
        area TEXT NOT NULL DEFAULT '',
        instructions TEXT NOT NULL DEFAULT '',
        ingredients TEXT NOT NULL DEFAULT '[]',
        local_image_path TEXT
      )
    ''');
  }

  // ---- Oblíbené ----

  // ignore = opakované kliknutie nevytvorí duplicitu
  Future<void> addFavorite(String id) async {
    final db = await _db;
    await db.insert(
      tableFavorites,
      {'id': id},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeFavorite(String id) async {
    final db = await _db;
    await db.delete(tableFavorites, where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> isFavorite(String id) async {
    final db = await _db;
    final rows = await db.query(
      tableFavorites,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  // Najnovšie pridané oblíbené sú prvé
  Future<List<String>> getFavoriteIds() async {
    final db = await _db;
    final rows = await db.query(tableFavorites, orderBy: 'rowid DESC');
    return rows.map((r) => r['id'] as String).toList();
  }

  // ---- Stažené ----

  // replace = opakované stiahnutie len prepíše existujúci záznam
  Future<void> saveDownload(Recipe recipe) async {
    final db = await _db;
    await db.insert(
      tableDownloads,
      recipe.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteDownload(String id) async {
    final db = await _db;
    await db.delete(tableDownloads, where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> isDownloaded(String id) async {
    final db = await _db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM $tableDownloads WHERE id = ?',
        [id],
      ),
    );
    return (count ?? 0) > 0;
  }

  // Vráti stiahnutý recept, alebo null ak nie je stiahnutý (či je záznam poškodený)
  Future<Recipe?> getDownload(String id) async {
    final db = await _db;
    final rows = await db.query(
      tableDownloads,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      return Recipe.fromMap(rows.first);
    } catch (_) {
      return null;
    }
  }

  // Všetky stiahnuté recepty podľa názvu; poškodený riadok preskočíme,
  // aby kvôli nemu nespadol celý zoznam
  Future<List<Recipe>> getDownloads() async {
    final db = await _db;
    final rows = await db.query(tableDownloads, orderBy: 'name COLLATE NOCASE');
    final recipes = <Recipe>[];
    for (final row in rows) {
      try {
        recipes.add(Recipe.fromMap(row));
      } catch (_) {
        continue;
      }
    }
    return recipes;
  }
}
