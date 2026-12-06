import 'package:flutter/material.dart';
import 'package:proyectomuebleria/tema.dart';

// Fondo sencillo y centrado para las pantallas de entrada (elegir persona y PIN)
class Marco extends StatelessWidget {
  const Marco({super.key, required this.child, this.conFlecha = false});

  final Widget child;

  // Muestra la flecha de regreso arriba (además de la del celular)
  final bool conFlecha;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: conFlecha
          ? AppBar(
        backgroundColor: kFondo,
        surfaceTintColor: kFondo,
        iconTheme: const IconThemeData(color: kCafe),
      )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
