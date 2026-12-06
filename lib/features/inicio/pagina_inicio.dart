import 'package:flutter/material.dart';
import 'package:proyectomuebleria/common/widgets/marco.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/features/inicio/widgets/cuenta_list_item.dart';
import 'package:proyectomuebleria/tema.dart';

class PaginaInicio extends StatelessWidget {
  const PaginaInicio({super.key});

  @override
  Widget build(BuildContext context) {
    return Marco(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/img/logo.jpeg', height: 64),
          const SizedBox(height: 16),
          Text('Mueblería Diana', style: titulo(28, color: kCafe)),
          const SizedBox(height: 4),
          Text('Control de producción', style: texto(15, color: kTextoSuave)),
          const SizedBox(height: 28),
          Text('¿Quién eres?', style: texto(16, peso: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final cuenta in cuentas) CuentaListItem(cuenta: cuenta),
        ],
      ),
    );
  }
}