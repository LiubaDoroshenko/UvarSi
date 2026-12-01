// Prázdný stav: widget, který se ukáže, když není co zobrazit
// Používají ho obrazovky if (provider.isEmpty) return const EmptyView();
import 'package:flutter/material.dart';

// Text "Zatím tu nic není" je v constants.dart
import '../utils/constants.dart';

class EmptyView extends StatelessWidget {
  // Text, který se zobrazí. Když ho nezadáme, použije se textEmpty.
  // Díky tomu jde widget použít i s jinou zprávou: EmptyView(message: '...')
  final String message;

  const EmptyView({super.key, this.message = textEmpty});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        // Sloupec bude jen tak vysoký, jak potřebuje obsah
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.no_meals,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          // SizedBox: prázdné místo mezi ikonou a textem
          const SizedBox(height: 16),
          // Samotný text zprávy
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}