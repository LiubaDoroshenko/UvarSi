// Soubor s konstantami: hodnoty, které se používají na více místech.

// Základní adresa TheMealDB; "1" na konci je veřejný testovací klíč.
// K ní api_service.dart doplní konkrétní dotaz, např. /search.php?s=...
const String apiBaseUrl = 'https://www.themealdb.com/api/json/v1/1';

// Názvy tabulek v lokální databázi (sqflite)
const String tableFavorites = 'favorites'; // jen ID oblíbených receptů
const String tableDownloads = 'downloads'; // celé stažené recepty

// Prázdný seznam (nic nenalezeno nebo nic uloženo)
const String textEmpty = 'Zatím tu nic není';

// Chyby a offline stav
const String textRetry = 'Zkusit znovu'; // tlačítko v chybové hlášce
const String textNoInternet = 'Bez připojení k internetu';
const String textFavoritesNeedInternet = 'Pro oblíbené je potřeba internet';
const String textApiError = 'Něco se nepovedlo, zkuste to prosím znovu';

// Oznámení po stažení receptu
const String textRecipeDownloaded = 'Recept stažen';

const String textAddFavorite = 'Do oblíbených';
const String textRemoveFavorite = 'Odebrat z oblíbených';
const String textDownload = 'Stáhnout';
const String textRemoveDownload = 'Odstranit ze stažených';

// ---- Doplnené pre backend (služby) ----

// Názov súboru databázy a jej verzia (pri zmene tabuliek verziu zvýšiť)
const String dbName = 'recipes.db';
const int dbVersion = 1;

// Ako dlho čakáme na odpoveď servera, kým vyhlásime chybu
const Duration apiTimeout = Duration(seconds: 10);

// Koľko náhodných receptov ukázať v bloku "Doporučené"
const int randomRecipesCount = 6;

// Priečinok v zariadení, kam sa ukladajú fotky stiahnutých receptov
const String imagesFolder = 'recipe_images';

// Kanál oznámení na Androide
const String notificationChannelId = 'downloads';
const String notificationChannelName = 'Stažené recepty';
