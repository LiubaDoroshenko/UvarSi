// Obrazovka 3: Moje. Nahoře přepínač Oblíbené / Stažené, pod ním vyhledávání
// podle názvu a filtr kategorie v rámci zvoleného seznamu.
// Všechna data a logiku má LibraryProvider; tato obrazovka je jen zobrazuje.
// (Horní lištu a spodní navigaci dodává MainShell, proto tu není Scaffold.)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../providers/library_provider.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/filter_bar.dart';
import '../widgets/loading_view.dart';
import '../widgets/recipe_card.dart';
import '../providers/recipe_provider.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';
import '../services/notification_service.dart';
import 'recipe_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  // Ovladač vyhledávacího pole: umíme z kódu text vymazat
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Přepnutí mezi Oblíbené a Stažené. Provider při přepnutí zruší hledání
  // i filtr, proto vymažeme i text v poli.
  void _changeTab(LibraryTab tab) {
    _searchController.clear();
    context.read<LibraryProvider>().setTab(tab);
  }

  // Otevře detail receptu a po návratu obnoví seznam
  Future<void> _openDetail(Recipe recipe) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChangeNotifierProvider(
          create: (_) => RecipeProvider(
            recipe: recipe,
            api: ctx.read<ApiService>(),
            db: ctx.read<DatabaseService>(),
            images: ctx.read<ImageStorageService>(),
            notifications: ctx.read<NotificationService>(),
          )..load(),
          child: const RecipeDetailScreen(),
        ),
      ),
    );
    // Po zavření detailu mohlo dojít ke změně (odebráno z oblíbených / ze stažených)
    if (!mounted) return;
    context.read<LibraryProvider>().load(silent: true);
  }

  // Co se ukáže pod filtrem (stejně jako na domovské obrazovce)
  Widget _buildContent(LibraryProvider provider) {
    // Něco se načítá -> kolečko
    if (provider.isLoading) return const LoadingView();

    // Chyba -> zpráva a tlačítko "Zkusit znovu".
    // Bez internetu je to u Oblíbených "Pro oblíbené je potřeba internet"
    final error = provider.errorMessage;
    if (error != null) {
      return ErrorView(message: error, onRetry: provider.retry);
    }

    // Prázdný seznam nebo nic nenalezeno -> "Zatím tu nic není"
    if (provider.isEmpty) return const EmptyView();

    // Jinak seznam receptů (provider.visible = po hledání a filtru)
    return ListView(
      children: [
        for (final recipe in provider.visible)
          RecipeCard(recipe: recipe, onTap: () => _openDetail(recipe)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Obrazovka se překreslí při každé změně provideru
    final provider = context.watch<LibraryProvider>();

    return Column(
      children: [
        // Přepínač Oblíbené / Stažené
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Center(
            child: SegmentedButton<LibraryTab>(
              segments: const [
                ButtonSegment(
                  value: LibraryTab.favorites,
                  label: Text('Oblíbené'),
                  icon: Icon(Icons.favorite),
                ),
                ButtonSegment(
                  value: LibraryTab.downloads,
                  label: Text('Stažené'),
                  icon: Icon(Icons.download_done),
                ),
              ],
              // Která možnost je právě zvolená
              selected: {provider.tab},
              // Po klepnutí dostaneme množinu s jednou zvolenou možností
              onSelectionChanged: (selection) => _changeTab(selection.first),
            ),
          ),
        ),

        // Vyhledávání podle názvu v rámci zvoleného seznamu
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _searchController,
            onChanged: provider.setQuery,
            decoration: InputDecoration(
              hintText: 'Hledat v seznamu podle názvu',
              prefixIcon: const Icon(Icons.search),
              // "x" vpravo, jen když je v poli nějaký text
              suffixIcon: provider.query.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _searchController.clear();
                  provider.setQuery('');
                },
              )
                  : null,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(28)),
              ),
            ),
          ),
        ),

        // Filtr kategorie (jen kategorie, kuchyně se tu nepoužívají)
        FilterBar(
          categories: provider.categories,
          selectedCategory: provider.selectedCategory,
          onCategorySelected: provider.selectCategory,
        ),

        // Zbytek obrazovky zabere obsah (kolečko, chyba, prázdno nebo seznam)
        Expanded(child: _buildContent(provider)),
      ],
    );
  }
}