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

// Kostra s dolními záložkami.
// StatefulWidget = widget se stavem (pamatuje si vybranou záložku)
class MainShell extends StatefulWidget {
  const MainShell({super.key}); // Konstruktor

  // Říká Flutteru, kde je třída se stavem
  @override
  State<MainShell> createState() => _MainShellState();
}

// Třída se stavem; "_" na začátku = soukromá (vidět jen v tomto souboru)
class _MainShellState extends State<MainShell> {
  int _currentIndex = 0; // Číslo vybrané záložky: 0 = Domů, 1 = Moje

  // Seznam obrazovek v pořadí záložek (zatím jen zástupné texty)
  final _screens = const [
    Center(child: Text('Domů')), // Center dá obsah doprostřed
    Center(child: Text('Moje')),
  ];

  @override
  void initState() {
    super.initState();
    // Na Androide 13+ sa zobrazí dialóg s povolením oznámení.
    // Robíme to tu, keď už aplikácia beží (dialóg sa tak zobrazí spoľahlivo).
    context.read<NotificationService>().requestPermission();
  }

  // build() se zavolá znovu při každém setState()
  @override
  Widget build(BuildContext context) {
    // Scaffold = kostra obrazovky (horní lišta, obsah, dolní lišta)
    return Scaffold(
      appBar: AppBar(title: const Text('Recepty')), // Horní lišta s nadpisem
      // IndexedStack drží obe obrazovky nažive, takže sa pri prepnutí záložky
      // nestratí napísané hľadanie ani poloha v zozname
      body: IndexedStack(index: _currentIndex, children: _screens),
      // Dolní navigační lišta
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex, // Která záložka je zvýrazněná
        // Při klepnutí na záložku dostaneme její číslo do proměnné "i".
        // setState() změní číslo a řekne Flutteru, ať obrazovku překreslí
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        // Tlačítka lišty; pořadí musí odpovídat seznamu _screens
        destinations: const [
          // Ikona domečku + popisek
          NavigationDestination(icon: Icon(Icons.home), label: 'Domů'),
          // Ikona srdíčka + popisek
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Moje'),
        ],
      ),
    );
  }
}
