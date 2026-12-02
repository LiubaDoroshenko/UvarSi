// Karta receptu v seznamu: fotka vlevo, název a kategorie/kuchyně vpravo.
// Používá se na domovské obrazovce i v "Moje". Po klepnutí zavolá onTap,
// kterým obrazovka otevře detail receptu:

// dart:io potřebujeme pro File (fotka uložená v zařízení)
import 'dart:io';

import 'package:flutter/material.dart';

// Třída Recipe: z ní bereme název, fotku, kategorii a kuchyni
import '../models/recipe.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;

  // Co se stane po klepnutí na kartu (určí obrazovka)
  final VoidCallback onTap;

  const RecipeCard({super.key, required this.recipe, required this.onTap});

  // Pomocná metoda: vrátí widget s fotkou receptu. "_"  = soukromá metoda
  Widget _buildImage(BuildContext context) {
    // Náhradní obrázek, když fotka chybí nebo se nepodaří načíst
    final placeholder = Container(
      width: 96,
      height: 96,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.restaurant),
    );

    // Stažený recept má fotku uloženou v zařízení: funguje i bez internetu
    final localPath = recipe.localImagePath;
    if (localPath != null) {
      return Image.file(
        File(localPath),
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        // Když soubor chybí nebo je poškozený, ukáže se náhradní obrázek
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }

    // Recept bez fotky
    if (recipe.thumbnail.isEmpty) return placeholder;

    // Ostatní recepty: fotka se stáhne z internetu
    return Image.network(
      recipe.thumbnail,
      width: 96,
      height: 96,
      fit: BoxFit.cover,
      // Při chybě (např. bez internetu) opět náhradní obrázek, aplikace nespadne
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pod názvem ukážeme kategorii a kuchyni, ale jen ty, které jsou vyplněné
    final details = [
      recipe.category,
      recipe.area,
    ].where((s) => s.isNotEmpty).join(' • ');

    return Card(
      // Odsazení karty od okrajů a od sousedních karet
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      // Ořízne obsah podle zaoblených rohů karty (fotka zaoblí rohy také)
      clipBehavior: Clip.antiAlias,
      // InkWell = reaguje na klepnutí a ukáže efekt vlnky
      child: InkWell(
        onTap: onTap,
        // Row: fotka a text vedle sebe
        child: Row(
          children: [
            // Vlevo fotka
            _buildImage(context),
            // Vpravo text: Expanded vezme všechno zbylé místo v řádku
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                // Column: název a pod ním kategorie/kuchyně
                child: Column(
                  // Text zarovnaný doleva
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: Theme.of(context).textTheme.titleMedium,
                      // Dlouhý název se zkrátí na 2 řádky a doplní se "..."
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Druhý řádek ukážeme jen když je co ukázat
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        details,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}