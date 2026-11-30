// Lokálne oznámenia: inicializácia, žiadosť o povolenie (Android 13+)
// a oznámenie "Recept stažen" po stiahnutí receptu.
// Žiadna chyba z oznámení nesmie zhodiť aplikáciu, preto všetko chytáme.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../utils/constants.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  int _nextId = 0; // každé oznámenie má vlastné ID, aby sa neprepisovali

  // Zavolať raz pri štarte aplikácie (v main.dart)
  Future<void> init() async {
    if (_initialized) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Bez oznámení sa dá fungovať, appka ide ďalej
    }
  }

  // Požiada o povolenie zobrazovať oznámenia (na Androide 13+ sa zobrazí dialóg,
  // na starších verziách sa nič nedeje). Vráti true, ak je povolenie udelené.
  // Odporúčam volať z initState() hlavnej obrazovky, keď už aplikácia beží.
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  // Zobrazí oznámenie "Recept stažen" s názvom receptu
  Future<void> showDownloaded(String recipeName) async {
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          notificationChannelId,
          notificationChannelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );
      await _plugin.show(
        id: _nextId++,
        title: textRecipeDownloaded,
        body: recipeName,
        notificationDetails: details,
      );
    } catch (_) {
      // Ak používateľ oznámenia zakázal, nič sa nedeje
    }
  }
}
