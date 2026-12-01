// Indikátor načítání: jednoduchý widget, který ukáže točící se kolečko.
// Obrazovky ho zobrazí, dokud se načítají data
import 'package:flutter/material.dart';

//StatelessWidget = widget bez stavu: nic si nepamatuje, jen se vykreslí podle toho, co dostane
class LoadingView extends StatelessWidget {
  // "super.key" je klíč, podle kterého Flutter rozeznává widgety.
  const LoadingView({super.key});

  // Přepisujeme metodu build() od rodičovské třídy StatelessWidget
  @override
  // build() popisuje, jak widget vypadá; musí vrátit jiný widget.
  Widget build(BuildContext context) {
    // Center = widget, který svůj obsah umístí doprostřed dostupného místa
    return const Center(
      // CircularProgressIndicator = hotové točící se kolečko z Material Designu.
      child: CircularProgressIndicator(),
    );
  }
}