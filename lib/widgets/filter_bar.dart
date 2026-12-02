// Lišta filtrů: vodorovně posuvné řádky s "čipy" (malými tlačítky) pro výběr
// kategorie nebo kuchyně. TheMealDB dovolí vždy jen jeden filtr najednou;
// druhý filtr při výběru zruší provider (HomeProvider), ne tento widget.
//
// Použití na domovské obrazovce (kategorie i kuchyně):
//   FilterBar(
//     categories: provider.categories,
//     areas: provider.areas,
//     selectedCategory: provider.selectedCategory,
//     selectedArea: provider.selectedArea,
//     onCategorySelected: provider.selectCategory,
//     onAreaSelected: provider.selectArea,
//   )
// Použití v "Moje" (jen kategorie): areas a onAreaSelected se vynechají.

import 'package:flutter/material.dart';

class FilterBar extends StatelessWidget {
  // Seznam kategorií, ze kterých jde vybírat
  final List<String> categories;

  // Seznam kuchyní; když je prázdný (nebo nezadaný), řádek kuchyní se nezobrazí
  final List<String> areas;

  // Která kategorie / kuchyně je právě vybraná (null = žádná)
  final String? selectedCategory;
  final String? selectedArea;

  // Funkce, které se zavolají po klepnutí na čip. ValueChanged<String> =
  // funkce, která dostane jeden text (název kategorie nebo kuchyně).
  // Opětovné klepnutí na vybraný čip filtr zruší: to řeší provider.
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<String>? onAreaSelected; // není povinná, muze byt null(v "Moje" ji nepotřebujeme)

  // Konstruktor: říká, jaké údaje je nutné (nebo možné) widgetu předat.
  // FilterBar(categories: ..., areas: ...), na pořadí nezáleží.
  const FilterBar({
    // Klíč widgetu, kterým se Flutter orientuje; vždy ho jen předáme dál
    super.key,
    required this.categories,
    // Nepovinné: seznam kuchyní pro druhý řádek.
    this.areas = const [],

    // Nepovinné: která kategorie je právě vybraná (zvýrazněný čip).
    this.selectedCategory,
    this.selectedArea,

    // POVINNÉ: co se stane po klepnutí na čip kategorie
    // (obrazovka sem dá provider.selectCategory)
    required this.onCategorySelected,
    // Když ji nezadáme, je null a řádek kuchyní se nezobrazí
    this.onAreaSelected,
  });

  // Pomocná metoda: vytvoří jeden vodorovný řádek se jmenovkou a čipy (design)
  Widget _buildRow(
      BuildContext context, {
        required String label, // Nadpis řádku, např. "Kategorie"
        required List<String> items, // Názvy, ze kterých se tvoří čipy
        required String? selected, // Který z nich je vybraný
        required ValueChanged<String> onSelected,
      }) {
    // SizedBox: pevná výška řádku
    return SizedBox(
      height: 48,
      // ListView s vodorovným směrem = řádek, který jde posouvat do stran
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          // Jmenovka řádku (tučně)
          Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          const SizedBox(width: 8),
          // "for" uvnitř seznamu: pro každý název vytvoří jeden čip
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                // ChoiceChip = čip, který jde "vybrat" (zvýrazní se)
                child: ChoiceChip(
                  label: Text(item),
                  selected: item == selected,
                  // Po klepnutí zavoláme funkci s názvem tohoto čipu
                  onSelected: (_) => onSelected(item),
                ),
              ),
            ),
        ],
      ),
    );
  }


  // build() je hlavní metoda widgetu: Flutter ji zavolá sám, když potřebuje
  // lištu vykreslit. Sama řádky nekreslí, jen rozhoduje, které řádky
  // se zobrazí, a pro každý z nich zavolá pomocnou metodu _buildRow(),
  @override
  Widget build(BuildContext context) {
    // Když není z čeho vybírat, lišta se vůbec nezobrazí (nezabere místo)
    if (categories.isEmpty && areas.isEmpty) return const SizedBox.shrink();

    // Zkopírujeme do proměnné, aby Dart věděl, že hodnota není null
    final onArea = onAreaSelected;

    // Column: řádky pod sebou (kategorie nahoře, kuchyně pod nimi)
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (categories.isNotEmpty)
          _buildRow(
            context,
            label: 'Kategorie',
            items: categories,
            selected: selectedCategory,
            onSelected: onCategorySelected,
          ),
        if (areas.isNotEmpty && onArea != null)
          _buildRow(
            context,
            label: 'Kuchyně',
            items: areas,
            selected: selectedArea,
            onSelected: onArea,
          ),
      ],
    );
  }
}