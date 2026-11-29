// Vlastné výnimky služieb. Podľa nich providery zobrazia správnu hlášku
// a rozhodnú, či ukázať tlačidlo "Zkusit znovu".

import 'constants.dart';

// Spoločný základ: providery môžu chytať jednoducho "on AppException"
abstract class AppException implements Exception {
  // Text vhodný na zobrazenie používateľovi
  String get message;
}

// Zariadenie nemá internet (alebo sa nedá pripojiť k serveru)
class NoInternetException extends AppException {
  @override
  String get message => textNoInternet;

  @override
  String toString() => 'NoInternetException';
}

// Server neodpovedal, vrátil chybu alebo nezmyselné dáta
class ApiException extends AppException {
  // Technický detail pre ladenie (používateľovi sa neukazuje)
  final String detail;

  ApiException([this.detail = '']);

  @override
  String get message => textApiError;

  @override
  String toString() => detail.isEmpty ? 'ApiException' : 'ApiException: $detail';
}
