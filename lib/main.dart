// Knihovna Material Design: obsahuje hotové widgety (Scaffold, AppBar, Text...)
import 'package:flutter/material.dart';
// Balík provider: sprístupní služby a stav všetkým obrazovkám
import 'package:provider/provider.dart';

import 'providers/home_provider.dart';
import 'providers/library_provider.dart';
import 'services/api_service.dart';
import 'services/database_service.dart';
import 'services/image_storage_service.dart';
import 'services/notification_service.dart';

import 'screens/main_shell.dart';

// main() sa zavolá ako prvé pri spustení aplikácie.
// Je "async", lebo pred štartom musíme počkať na inicializáciu oznámení.
Future<void> main() async {
  // Nutné, keď sa pred runApp() používajú pluginy (oznámenia, databáza)
  WidgetsFlutterBinding.ensureInitialized();

  // Služby vytvoríme raz a zdieľame ich v celej aplikácii
  final api = ApiService();
  final db = DatabaseService();
  final images = ImageStorageService();
  final notifications = NotificationService();
  await notifications.init();

  // runApp() udělá z RecipeApp kořen stromu widgetů
  runApp(
    // MultiProvider zaregistruje všetko, čo obrazovky potrebujú
    MultiProvider(
      providers: [
        // Služby: obrazovky a RecipeProvider si ich vyžiadajú cez context.read
        Provider.value(value: api),
        Provider.value(value: db),
        Provider.value(value: images),
        Provider.value(value: notifications),
        // Stav domovskej obrazovky; ".." hneď spustí prvé načítanie
        ChangeNotifierProvider(
          create: (_) => HomeProvider(api: api)..loadInitial(),
        ),
        // Stav obrazovky "Moje"
        ChangeNotifierProvider(
          create: (_) => LibraryProvider(api: api, db: db)..load(),
        ),
      ],
      child: const RecipeApp(),
    ),
  );
}

// Hlavní widget aplikace. StatelessWidget = widget bez stavu (nic si nepamatuje)
class RecipeApp extends StatelessWidget {
  // Konstruktor; "super.key" je klíč, podle kterého Flutter rozeznává widgety
  const RecipeApp({super.key});

  // Přepisujeme metodu build() od rodiče
  @override
  // build() popisuje, jak widget vypadá; musí vrátit widget
  Widget build(BuildContext context) {
    // MaterialApp = obal celé aplikace (název, téma, první obrazovka)
    return MaterialApp(
      title: 'Recepty', // Název aplikace
      // Téma: Flutter si z oranžové sám vytvoří celou barevnou paletu
      theme: ThemeData(colorSchemeSeed: Colors.orange),
      // První obrazovka, která se ukáže po spuštění
      home: const MainShell(),
    );
  }
}

