// Kostra aplikace: horní lišta, dolní navigace se záložkami Domů a Moje
// a mezi nimi aktuálně zvolená obrazovka.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/library_provider.dart';
import '../services/notification_service.dart';
import 'home_screen.dart';
import 'library_screen.dart';

// StatefulWidget, protože si pamatujeme, která záložka je vybraná
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0; // 0 = Domů, 1 = Moje

  // Obrazovky v pořadí záložek
  final _screens = const [HomeScreen(), LibraryScreen()];

  @override
  void initState() {
    super.initState();
    // Na Androidu 13+ se zobrazí dialog s povolením oznámení.
    // Děláme to tady, až když aplikace běží, aby se dialog ukázal spolehlivě.
    context.read<NotificationService>().requestPermission();
  }

  // Klepnutí na záložku
  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    // Při přechodu na "Moje" obnovíme seznam: mezitím mohl být nějaký recept
    // přidán do oblíbených nebo stažen. silent = bez kolečka načítání.
    if (index == 1) {
      context.read<LibraryProvider>().load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recepty')),
      // IndexedStack drží obě obrazovky naživu, takže se při přepnutí záložky
      // neztratí napsané hledání ani poloha v seznamu
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Domů'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Moje'),
        ],
      ),
    );
  }
}