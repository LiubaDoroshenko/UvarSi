# Recepty

Mobilní aplikace pro Android napsaná ve Flutteru. Umožňuje vyhledávat recepty, prohlížet jejich detail, ukládat si oblíbené a stahovat recepty pro čtení bez internetu. Data pocházejí z veřejného API [TheMealDB](https://www.themealdb.com/api.php).

## Funkce

**Domů**
- vyhledávání receptů podle názvu (hledá slova začínající zadaným textem)
- filtr podle kategorie nebo podle kuchyně (vždy jen jeden filtr najednou)
- blok „Doporučené“ s náhodnými recepty

**Detail receptu**
- fotka, název, kategorie, kuchyně, ingredience s množstvím a postup po krocích
- tlačítko „Do oblíbených“ / „Odebrat z oblíbených“
- tlačítko „Stáhnout“ / „Odstranit ze stažených“: uloží text receptu do databáze a fotku do zařízení
- po stažení přijde oznámení „Recept stažen“ (na Androidu 13+ aplikace žádá o povolení oznámení)

**Moje**
- přepínač **Oblíbené** (vyžaduje internet) / **Stažené** (funguje offline)
- lokální vyhledávání podle názvu a filtr podle kategorie

**Chování aplikace**
- spodní lišta Domů / Moje; detail se otevírá přes ně
- bez internetu se zobrazí srozumitelná hláška a tlačítko „Zkusit znovu“
- stažené recepty fungují bez internetu, na záložce Oblíbené se zobrazí „Pro oblíbené je potřeba internet“
- při chybě API se zobrazí hláška, při prázdném výsledku „Zatím tu nic není“
- při načítání se zobrazuje indikátor, opakované klikání nevytváří duplicity

## Použité technologie

| Technologie | K čemu slouží |
|---|---|
| Flutter / Dart | tvorba aplikace |
| `provider` | správa stavu (ChangeNotifier) |
| `http` | komunikace s API TheMealDB |
| `sqflite` | lokální databáze (oblíbené a stažené recepty) |
| `path_provider` | cesta k úložišti pro stažené fotky |
| `flutter_local_notifications` | oznámení „Recept stažen“ |
| TheMealDB API | zdroj receptů |

## Struktura projektu

```
lib/
├── main.dart                 # vstupní bod, vytvoření služeb a providerů
├── models/
│   └── recipe.dart           # model receptu a ingredience
├── services/
│   ├── api_service.dart      # dotazy na TheMealDB
│   ├── database_service.dart # práce s lokální databází
│   ├── image_storage_service.dart  # ukládání fotek do zařízení
│   └── notification_service.dart   # oznámení
├── providers/
│   ├── home_provider.dart    # stav obrazovky Domů
│   ├── library_provider.dart # stav obrazovky Moje
│   └── recipe_provider.dart  # stav detailu receptu
├── screens/
│   ├── main_shell.dart       # spodní lišta Domů / Moje
│   ├── home_screen.dart
│   ├── library_screen.dart
│   └── recipe_detail_screen.dart
├── widgets/                  # opakovaně použité prvky
│   ├── recipe_card.dart
│   ├── filter_bar.dart
│   ├── loading_view.dart
│   ├── empty_view.dart
│   └── error_view.dart
└── utils/
    ├── constants.dart        # texty a konstanty
    └── exceptions.dart       # vlastní chyby
```

Databáze obsahuje dvě tabulky: `favorites` (pouze ID receptu) a `downloads` (celá data receptu a cesta k fotce).

## Sestavení a spuštění

**Požadavky:** nainstalovaný Flutter SDK, Android Studio (Android SDK) a emulátor nebo telefon s Androidem. Ke stažení dat je potřeba připojení k internetu.

1. Stáhnout projekt:
   ```
   git clone https://github.com/LiubaDoroshenko/UvarSi.git
   cd UvarSi
   ```
2. Stáhnout závislosti:
   ```
   flutter pub get
   ```
3. Spustit na připojeném zařízení nebo emulátoru:
   ```
   flutter run
   ```
4. Sestavit APK pro instalaci do telefonu:
   ```
   flutter build apk
   ```
   Soubor se vytvoří v `build/app/outputs/flutter-apk/app-release.apk`. Stačí ho přenést do telefonu a nainstalovat.

**Poznámky k nastavení Androidu**
- v `AndroidManifest.xml` jsou povolení `INTERNET` a `POST_NOTIFICATIONS`
- v `android/app/build.gradle.kts` je zapnutá core library desugaring (potřebuje ji `flutter_local_notifications`) a `compileSdk = 37`

## Rozdělení práce v týmu

| Člen týmu | Část | Soubory |
|---|---|---|
| **Liubov Doroshenko** (frontend) | uživatelské rozhraní: obrazovky a widgety, navigace, spodní lišta, stavy načítání, chyby a prázdný stav, propojení s providery | `main_shell.dart`, `home_screen.dart`, `library_screen.dart`, `recipe_detail_screen.dart`, `recipe_card.dart`, `filter_bar.dart`, `loading_view.dart`, `empty_view.dart`, `error_view.dart` a nastavení Androidu (manifest, desugaring) |
| **Ema Oslancová** (backend) | logika aplikace: komunikace s API, lokální databáze, ukládání fotek, oznámení, správa stavu (providery), `pubspec.yaml`, ikona aplikace, `.gitignore`, README | `api_service.dart`, `database_service.dart`, `image_storage_service.dart`, `notification_service.dart`, `home_provider.dart`, `library_provider.dart`, `recipe_provider.dart`, `recipe.dart`, `constants.dart`, `exceptions.dart` |

Práci jsme sdíleli přes GitHub, každá změna je v historii commitů.

## Autoři

- Liubov Doroshenko
- Ema Oslancová

## Zdroje a licence

- Recepty a fotky: [TheMealDB](https://www.themealdb.com/) (veřejné API)
- Ikona aplikace: 
