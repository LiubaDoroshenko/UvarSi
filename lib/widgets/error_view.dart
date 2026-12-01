// Chybový stav: widget s chybovou zprávou a tlačítkem "Zkusit znovu".
// Používají ho obrazovky, když provider hlásí chybu (errorMessage není null),

import 'package:flutter/material.dart';

import '../utils/constants.dart';

class ErrorView extends StatelessWidget {
  // Text chyby, který se ukáže uživateli (např. "Bez připojení k internetu")
  final String message;

  // Funkce, která se zavolá po klepnutí na tlačítko "Zkusit znovu".
  // Co přesně se stane, určí obrazovka (provider.retry).
  final VoidCallback onRetry;

  // "required" = oba parametry je nutné vždy zadat, widget bez nich nejde vytvořit
  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      // Padding: odsazení od okrajů, aby se dlouhý text nedotýkal kraje displeje
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          // Sloupec bude jen tak vysoký, jak potřebuje obsah
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            // Mezera mezi ikonou a textem
            const SizedBox(height: 16),
            // Chybová zpráva
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              // Po klepnutí se zavolá funkce, kterou widget dostal
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(textRetry),
            ),
          ],
        ),
      ),
    );
  }
}