// Ukladanie fotiek stiahnutých receptov do pamäte zariadenia.
// Fotky ležia v priečinku aplikácie, takže ich ostatné aplikácie nevidia
// a zmažú sa spolu s odinštalovaním.

import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utils/constants.dart';
import '../utils/exceptions.dart';

class ImageStorageService {
  final http.Client _client;

  ImageStorageService({http.Client? client})
    : _client = client ?? http.Client();

  // Stiahne fotku z URL a uloží ju ako <id>.<prípona>.
  // Vráti cestu k uloženému súboru. Opakované volanie súbor len prepíše.
  Future<String> download(String url, String id) async {
    if (url.isEmpty) {
      throw ApiException('Recept nemá fotografii');
    }

    // 1) Sieťová časť: chyby tu znamenajú problém s pripojením alebo serverom
    final List<int> bytes;
    try {
      final response = await _client.get(Uri.parse(url)).timeout(apiTimeout);
      if (response.statusCode != 200) {
        throw ApiException('Fotografie: HTTP ${response.statusCode}');
      }
      bytes = response.bodyBytes;
    } on IOException {
      throw NoInternetException();
    } on http.ClientException {
      throw NoInternetException();
    } on TimeoutException {
      throw ApiException('Stažení fotografie trvalo příliš dlouho');
    }

    // 2) Zápis do súboru: chyby tu znamenajú problém s úložiskom, nie so sieťou
    try {
      final dir = await _imagesDirectory();
      final extension = p.extension(Uri.parse(url).path);
      final fileName = '$id${extension.isEmpty ? '.jpg' : extension}';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on FileSystemException catch (e) {
      throw ApiException('Fotografii nelze uložit: ${e.message}');
    }
  }

  // Zmaže fotku zo zariadenia. Ak súbor neexistuje, nič sa nedeje.
  Future<void> delete(String path) async {
    if (path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Nepodarilo sa zmazať: nie je dôvod kvôli tomu zhadzovať aplikáciu
    }
  }

  // Priečinok pre fotky; vytvorí sa pri prvom použití
  Future<Directory> _imagesDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, imagesFolder));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
