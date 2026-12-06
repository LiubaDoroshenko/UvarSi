//obrazovka detailu receptu ukáže jeden konkrétní recept, detaily, tlačítka (oblíbené / stáhnout)
//otevírá se Z obrazovky Domů nebo Moje přes Navigator.push (funkce _openDetail)
//a zakryje i spodní lištu, proto má vlastní Scaffold (vlastní horní lištu s tlačítkem zpět).
//je propojený s RecipeProvider
// dart:io – potřebujeme třídu File (otevření fotky uložené v telefonu)
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recipe_provider.dart';
import '../utils/constants.dart';

import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

// StatelessWidget = Widget jen vykreslí to,co provider právě obsahuje.
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key});
  @override
  Widget build(BuildContext context) {
    // context.watch<RecipeProvider>() = "dej mi provider a PŘEKRESLI tuto
    // obrazovku při každé jeho změně (notifyListeners)".
    final provider = context.watch<RecipeProvider>();
    return Scaffold(
      // AppBar = horní lišta. Šipku zpět přidá Flutter sám.
      appBar: AppBar(
        //název receptu.
        title: Text(
          provider.recipe.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis, // dlouhý název zkrátí na "..."
        ),
      ),
      body: SafeArea(
        top: false,
        child: _buildContent(context, provider),
      ),
    );
  }

  // _buildContent – vybere, co ukázat uprostřed obrazovky.
  Widget _buildContent(BuildContext context, RecipeProvider provider) {
    if (provider.isLoading) {
      return const LoadingView();
    }

    if (provider.errorMessage != null) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.retry,
      );
    }
    // Všechno v pořádku -> nakreslíme recept
    return _buildDetail(context, provider);
  }

  // _buildDetail – samotný obsah receptu
  Widget _buildDetail(BuildContext context, RecipeProvider provider) {
    // Zkratka
    final recipe = provider.recipe;

    // ИЗМЕНЕНО: API někdy vkládá do postupu samostatné řádky "Step 2", "Step 3"...
    // a některé kroky mají vlastní číslo na začátku ("1. ", "2) ").
    // Řádky "Step N" vyřadíme a vlastní čísla odstraníme,
    // aby se čísla neduplikovala s naším číslováním
    final steps = recipe.steps
        .where(
          (s) => !RegExp(r'^step\s*\d+\.?$', caseSensitive: false).hasMatch(s),
    )
        .map((s) => s.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), ''))
        .toList();

    //SingleChildScrollView = dá se posouvat prstem,bez něj by dlouhý recept přetekl přes okraj
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //FOTKA. ClipRRect = ořízne svůj obsah do zaoblených rohů
          ClipRRect(
            borderRadius: BorderRadius.circular(12), // zaoblení 12 px
            // Fotku řeší pomocná metoda _buildImage
            child: _buildImage(recipe.localImagePath, recipe.thumbnail),
          ),
          const SizedBox(height: 16),

          //NÁZEV. Text s velkým stylem nadpisu z aktuálního tématu aplikace
          Text(recipe.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),

          // KATEGORIE A KUCHYNĚ. Wrap = jako Row, ale když se nevejde, zalomí na další řádek
          Wrap(
            spacing: 8,
            children: [
              // "if" uvnitř seznamu: štítek(Сhip) vložíme jen když hodnota existuje.
              if (recipe.category.isNotEmpty)
                Chip(label: Text(recipe.category)),
              if (recipe.area.isNotEmpty) Chip(label: Text(recipe.area)),
            ],
          ),
          const SizedBox(height: 16),

          // TLAČÍTKA. Row: dvě tlačítka v jedné řadě
          Row(
            children: [
              Expanded(
                // OutlinedButton.icon = tlačítko s obrysem, ikonou a textem
                child: OutlinedButton.icon(
                  //onPressed = co se stane po kliknutí. Když je null, tlačítko je šedé a neklikatelné.
                  //Aktivní je když: recept je celý načtený (canAct) a neprobíhá předchozí kliknutí (isFavoriteBusy).
                  onPressed: provider.canAct && !provider.isFavoriteBusy
                      ? () => _run(context, provider.toggleFavorite)
                      : null,
                  // Ikona: plné srdce = už je v oblíbených, prázdné = není
                  icon: Icon(
                    provider.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                  ),
                  // Text se mění podle stavu: "Odebrat..." / "Do oblíbených"
                  label: Text(
                    provider.isFavorite ? textRemoveFavorite : textAddFavorite,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                // FilledButton.icon = plné (barevné) tlačítko s ikonou a textem
                child: FilledButton.icon(
                  //pro stahování
                  onPressed: provider.canAct && !provider.isDownloadBusy
                      ? () => _run(context, provider.toggleDownload)
                      : null,
                  // Ikona: během stahování malé točící se kolečko,
                  // koš (je stažený) nebo šipka dolů (není)
                  icon: provider.isDownloadBusy
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Icon(
                    provider.isDownloaded
                        ? Icons.delete_outline
                        : Icons.download,
                  ),
                  // "Odstranit ze stažených" / "Stáhnout"
                  label: Text(
                    provider.isDownloaded ? textRemoveDownload : textDownload,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          //INGREDIENCE
          Text('Ingredience', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),

          // "for" uvnitř seznamu children: pro KAŽDOU ingredienci vytvoří jeden řádek(Padding + Row)
          for (final ingredient in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(ingredient.name)),
                  // Množství vpravo (např. "200 g")
                  Text(ingredient.measure),
                ],
              ),
            ),
          const SizedBox(height: 24),

          //POSTUP
          Text('Postup', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),

          // ИЗМЕНЕНО: Klasický "for" s číslem i: potřebujeme pořadové číslo kroku.
          // steps = postup rozdělený na řádky, bez "Step N" a bez vlastních čísel.
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                // start = číslo i text začínají nahoře (když se krok zalomí na víc řádků)
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Číslo kroku tučně:
                  Text(
                    '${i + 1}. ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  // Text kroku; Expanded zajistí zalomení na další řádek
                  Expanded(child: Text(steps[i])),
                ],
              ),
            ),
        ],
      ),
    );
  }

  //_buildImage – vrátí widget s fotkou receptu.
  //localPath = cesta k fotce v telefonu (u stažených receptů, jinak null)
  //url = adresa fotky na internetu
  Widget _buildImage(String? localPath, String url) {
    // Náhradní obrázek, když se fotka nepodaří načíst
    final placeholder = Container(
      height: 240,
      color: Colors.grey.shade300,
      child: const Icon(Icons.restaurant, size: 64),
    );

    // Máme cestu k souboru v telefonu -> stažený recept
    if (localPath != null) {
      // Image.file = obrázek ze souboru v zařízení
      return Image.file(
        File(localPath), // File = odkaz na soubor na dané cestě
        height: 240,
        width: double.infinity,
        fit: BoxFit.cover,
        // Když se soubor nepodaří otevřít, ukáže se placeholder
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    // Jinak fotka z internetu. Image.network = obrázek stažený z adresy
    return Image.network(
      url,
      height: 240,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  // _run – spustí akci z provideru (toggleFavorite nebo toggleDownload)
  // Parametr "action" je funkce, která vrací Future<String?>:
  // Future = výsledek přijde až později (čekáme na databázi / internet)
  Future<void> _run(
      BuildContext context,
      Future<String?> Function() action,
      ) async {
    // await = počkej, až akce doběhne, a vezmi její výsledek
    final error = await action();
    // context.mounted = obrazovka ještě existuje
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }
}