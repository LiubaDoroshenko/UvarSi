// ===== 1) Importy: co všechno tento soubor používá =====
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // dostane nás k HomeProvideru

import '../models/recipe.dart';
import '../providers/home_provider.dart';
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


// StatefulWidget = widget, který si něco pamatuje (tady textové pole)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// Tady je "paměť" a veškerá práce obrazovky
class _HomeScreenState extends State<HomeScreen> {
  //Ovladač textového pole, umíme z kódu textové pole vymazat
  final _searchController = TextEditingController();

  // Když obrazovka zaniká, ovladač se musí vypnout
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Uzivatel Klepl na kategorii/kuchyni: vymažeme text v poli a řekneme provideru, co se vybralo.
  // (Hledat podle názvu a filtrovat najednou nejde)
  void _selectCategory(String category) {
    _searchController.clear();
    context.read<HomeProvider>().selectCategory(category);
  }
  void _selectArea(String area) {
    _searchController.clear();
    context.read<HomeProvider>().selectArea(area);
  }

  // Klepl na "x" v poli: smažeme text a zrušíme hledání i filtry
  void _clearSearch() {
    _searchController.clear();
    context.read<HomeProvider>().clearSearch();
  }

  // Otevře detail receptu přes celou obrazovku (zakryje i spodní lištu)
  void _openDetail(Recipe recipe) {
    Navigator.push(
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
  }

  //Co se ukáže pod filtry
  // Kontroluje se postupně shora dolů, platí první splněná podmínka.
  Widget _buildContent(HomeProvider provider) {
    // Něco se načítá -> kolečko
    if (provider.isLoading) return const LoadingView();

    // Nastala chyba -> zpráva a tlačítko "Zkusit znovu"
    final error = provider.errorMessage;
    if (error != null) {
      return ErrorView(message: error, onRetry: provider.retry);
    }
    // Nic se nenašlo -> "Zatím tu nic není"
    if (provider.isEmpty) return const EmptyView();

    // Všechno v pořádku -> seznam receptů (skrolovani)
    return ListView(
      children: [
        // Nadpis jen když uživatel nehledá a nefiltruje (jsou vidět doporučené)
        if (!provider.hasActiveSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Doporučené',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        // Jedna karta pro každý recept; po klepnutí se zavolá _openDetail
        for (final recipe in provider.recipes)
          RecipeCard(recipe: recipe, onTap: () => _openDetail(recipe)),
      ],
    );
  }

  //Sestavení celé obrazovky
  @override
  Widget build(BuildContext context) {
    // Vezmeme provider a "přihlásíme se k odběru": kdykoli se v provideru
    // něco změní, tato metoda se zavolá znovu a obrazovka se překreslí
    final provider = context.watch<HomeProvider>();

    // Tři bloky pod sebou: pole, filtry, obsah
    return Column(
      children: [
        //Vyhledávací pole
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _searchController,
            // Při každém napsaném písmenu řekneme provideru nový text
            onChanged: provider.setQuery,
            decoration: InputDecoration(
              hintText: 'Hledat recept podle názvu',
              prefixIcon: const Icon(Icons.search), // lupa vlevo
              // "x" vpravo, ale jen když se hledá nebo je vybraný filtr
              suffixIcon: provider.hasActiveSearch
                  ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSearch,
              )
                  : null,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(28)),
              ),
            ),
          ),
        ),

        //Filtry: kategorie a kuchyně
        FilterBar(
          categories: provider.categories,
          areas: provider.areas,
          selectedCategory: provider.selectedCategory,
          selectedArea: provider.selectedArea,
          onCategorySelected: _selectCategory,
          onAreaSelected: _selectArea,
        ),

        //Obsah zabere všechno zbývající místo
        Expanded(child: _buildContent(provider)),
      ],
    );
  }
}