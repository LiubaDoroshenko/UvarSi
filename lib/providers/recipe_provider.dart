// Stav detailu jedného receptu: načítanie plného receptu, oblíbený a stažený.
// Pre každé otvorenie detailu sa vytvorí nová inštancia (pre konkrétny recept).
//
// Stažený recept sa otvorí z lokálnej databázy, takže funguje aj bez internetu.

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';
import '../utils/exceptions.dart';

class RecipeProvider extends ChangeNotifier {
  final ApiService _api;
  final DatabaseService _db;
  final ImageStorageService _images;
  final NotificationService _notifications;

  // Začíname s receptom zo zoznamu (môže byť neúplný, napr. z filtra);
  // plný detail sa doplní v load()
  Recipe _recipe;

  bool _isLoading = false;
  String? _errorMessage;
  bool _isFavorite = false;
  bool _isDownloaded = false;
  bool _isFavoriteBusy = false; // zabraňuje dvojitému kliknutiu
  bool _isDownloadBusy = false;
  bool _disposed = false;

  RecipeProvider({
    required Recipe recipe,
    required ApiService api,
    required DatabaseService db,
    required ImageStorageService images,
    required NotificationService notifications,
  }) : _recipe = recipe,
       _api = api,
       _db = db,
       _images = images,
       _notifications = notifications;

  // ---- Čo číta UI ----

  Recipe get recipe => _recipe;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage; // nie je null = ukáž ErrorView
  bool get isFavorite => _isFavorite;
  bool get isDownloaded => _isDownloaded;
  bool get isFavoriteBusy => _isFavoriteBusy;
  bool get isDownloadBusy => _isDownloadBusy;

  // Tlačidlá majú byť aktívne, až keď je recept načítaný celý
  bool get canAct => !_isLoading && _errorMessage == null && !_recipe.isPartial;

  // ---- Akcie z UI ----

  // Zistí stav oblíbený/stažený a doplní plný recept.
  // Volá sa pri otvorení detailu aj pri "Zkusit znovu".
  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _isFavorite = await _db.isFavorite(_recipe.id);

      // Najprv skúsime lokálnu databázu (funguje bez internetu)
      final saved = await _db.getDownload(_recipe.id);
      if (saved != null) {
        _recipe = saved;
        _isDownloaded = true;
      } else {
        _isDownloaded = false;
        if (_recipe.isPartial) {
          _recipe = await _api.getById(_recipe.id);
        }
      }
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = textApiError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() => load();

  // Pridá alebo odoberie recept z oblíbených.
  // Vráti text chyby (na SnackBar), alebo null keď všetko prebehlo v poriadku.
  Future<String?> toggleFavorite() async {
    if (_isFavoriteBusy) return null;
    _isFavoriteBusy = true;
    notifyListeners();

    try {
      if (_isFavorite) {
        await _db.removeFavorite(_recipe.id);
      } else {
        await _db.addFavorite(_recipe.id);
      }
      _isFavorite = !_isFavorite;
      return null;
    } catch (_) {
      return textApiError;
    } finally {
      _isFavoriteBusy = false;
      notifyListeners();
    }
  }

  // Stiahne recept (text do databázy, fotka do zariadenia), alebo ho odstráni.
  // Vráti text chyby (na SnackBar), alebo null keď všetko prebehlo v poriadku.
  Future<String?> toggleDownload() async {
    if (_isDownloadBusy || _recipe.isPartial) return null;
    _isDownloadBusy = true;
    notifyListeners();

    try {
      if (_isDownloaded) {
        await _removeDownload();
      } else {
        await _download();
      }
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return textApiError;
    } finally {
      _isDownloadBusy = false;
      notifyListeners();
    }
  }

  // ---- Interné pomocné metódy ----

  Future<void> _download() async {
    // Najprv fotka: keď zlyhá (nie je internet), nezostane v databáze
    // polovičný záznam
    String? imagePath;
    if (_recipe.thumbnail.isNotEmpty) {
      imagePath = await _images.download(_recipe.thumbnail, _recipe.id);
    }

    final saved = _recipe.withLocalImagePath(imagePath);
    try {
      await _db.saveDownload(saved);
    } catch (_) {
      // Zápis do databázy zlyhal: fotku nenecháme visieť v zariadení
      if (imagePath != null) await _images.delete(imagePath);
      rethrow;
    }

    _recipe = saved;
    _isDownloaded = true;
    await _notifications.showDownloaded(saved.name);
  }

  Future<void> _removeDownload() async {
    final imagePath = _recipe.localImagePath;

    // Najprv záznam v databáze; keby zlyhalo mazanie súboru, zostane len
    // nepoužitá fotka, nie záznam s odkazom na neexistujúci súbor
    await _db.deleteDownload(_recipe.id);
    if (imagePath != null) await _images.delete(imagePath);

    _recipe = _recipe.withLocalImagePath(null);
    _isDownloaded = false;
  }

  // Po zatvorení detailu už nesmieme volať notifyListeners (napr. keď
  // sťahovanie dobehne až po návrate späť)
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
