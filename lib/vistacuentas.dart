import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

class VistaCuentas extends StatefulWidget {
  final String nombre;
  const VistaCuentas({super.key, required this.nombre});
  @override
  State<VistaCuentas> createState() => _VistaCuentasState();
}

class _VistaCuentasState extends State<VistaCuentas> {
  String permisos(Cuenta c) {
    if (c.rol == rolAdmin) return 'Acceso completo: áreas, pedidos, reportes y PIN';
    if (c.rol == rolSupervisora) return 'Todas las áreas, pedidos nuevos y reportes';
    return 'Solo mueve y registra en ${c.area}';
  }

  // Solo la dueña llega aquí
  Future<void> cambiarPin(Cuenta c) async {
    final controlador = TextEditingController();
    final nuevo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kTarjeta,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('PIN de ${c.nombre}', style: titulo(20)),
        content: TextField(
          controller: controlador,
          autofocus: true,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          style: texto(16, peso: FontWeight.w600),
          decoration: decoracion('4 números'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text('Cancelar',
                style: texto(15, color: kTextoSuave, peso: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controlador.text),
            child: Text('Guardar',
                style: texto(15, color: kCafe, peso: FontWeight.w800)),
          ),
        ],
      ),
    );
    controlador.dispose();
    if (nuevo == null || !mounted) return;
    if (!RegExp(r'^\d{4}$').hasMatch(nuevo)) {
      aviso(context, 'El PIN debe tener 4 números');
      return;
    }
    final ok = await intentarOk(context, () => Api.cambiarPin(c.nombre, nuevo));
    if (ok && mounted) aviso(context, 'PIN de ${c.nombre} actualizado');
  }

  @override
  Widget build(BuildContext context) {
    final yo = cuentaDe(widget.nombre);
    final puedePines = puedeCambiarPines(widget.nombre);

    Widget miCuenta() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kCafe,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(yo.nombre[0],
                      style: titulo(20, color: Colors.white)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(yo.nombre, style: titulo(20)),
                      Text(yo.rol, style: texto(14, color: kTextoSuave)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Permisos', style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 2),
            Text(permisos(yo), style: texto(15, peso: FontWeight.w700)),
            if (!puedePines) ...[
              const Divider(height: 26, color: kBorde),
              Row(
                children: [
                  const Icon(Icons.lock_outline, color: kCafe),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Solo Esthefany (la dueña) puede cambiar los PIN. Pídele que cambie el tuyo.',
                      style: texto(14, color: kTextoSuave),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    Widget filaCuenta(Cuenta c) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kBeige,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(c.nombre[0], style: titulo(17, color: kCafe)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.nombre,
                      overflow: TextOverflow.ellipsis,
                      style: texto(16, peso: FontWeight.w800)),
                  Text(permisos(c), style: texto(12, color: kTextoSuave)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => cambiarPin(c),
              style: TextButton.styleFrom(
                backgroundColor: kBeige,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Cambiar PIN',
                  style: texto(13, color: kTexto, peso: FontWeight.w800)),
            ),
          ],
        ),
      );
    }

    Widget listaCuentas() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cuentas y PIN', style: titulo(20)),
            const SizedBox(height: 4),
            for (int i = 0; i < cuentas.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              filaCuenta(cuentas[i]),
            ],
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina('Cuenta', 'Tus datos y permisos'),
        miCuenta(),
        if (puedePines) ...[
          const SizedBox(height: 16),
          listaCuentas(),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}