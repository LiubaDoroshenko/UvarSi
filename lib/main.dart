// Knihovna Material Design: obsahuje hotové widgety (Scaffold, AppBar, Text...)
import 'package:flutter/material.dart';

// main() se zavolá jako první při spuštění aplikace
// "=>" je zkrácený zápis: proveď tento příkaz a skonči
// runApp() udělá z RecipeApp kořen stromu widgetů
void main() => runApp(const RecipeApp());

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

  // build() se zavolá znovu při každém setState()
  @override
  Widget build(BuildContext context) {
    // Scaffold = kostra obrazovky (horní lišta, obsah, dolní lišta)
    return Scaffold(
      appBar: AppBar(title: const Text('Recepty')), // Horní lišta s nadpisem
      body: _screens[_currentIndex], // Obsah: obrazovka podle vybrané záložky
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