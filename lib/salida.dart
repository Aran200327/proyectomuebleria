import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

// Hoja para registrar la salida de un mueble (o solo de una parte de sus
// piezas) hacia la siguiente área. Se usa en Pedidos y en Áreas.
// Lo usan Esthefany y Karyme: no piden material ni trabajador, eso lo captura cada área.
Future<void> registrarSalida(
    BuildContext context, {
      required String nombre,
      required Pedido pedido,
      required Partida partida,
      required VoidCallback alCambiar,
    }) async {
  final origen = partida.etapa;
  final resultado = await showModalBottomSheet<(ResultadoMover, int)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kFondo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) => _HojaSalida(pedido: pedido, partida: partida),
  );
  if (resultado == null || !context.mounted) return;
  alCambiar();
  final (res, piezas) = resultado;
  aviso(
    context,
    '$piezas × ${partida.mueble.nombre} va en camino a ${etapas[origen + 1]}',
    accion: 'Deshacer',
    alAccion: () async {
      final ok = await intentarOk(context, () => Api.deshacerSalida(res.salidaId));
      if (ok) alCambiar();
    },
  );
}

class _HojaSalida extends StatefulWidget {
  final Pedido pedido;
  final Partida partida;
  const _HojaSalida({required this.pedido, required this.partida});

  @override
  State<_HojaSalida> createState() => _HojaSalidaState();
}

class _HojaSalidaState extends State<_HojaSalida> {
  late int piezas = widget.partida.piezas;
  final nota = TextEditingController();
  bool guardando = false;

  @override
  void dispose() {
    nota.dispose();
    super.dispose();
  }

  Future<void> guardar() async {
    setState(() => guardando = true);
    final res = await intentar<ResultadoMover>(
      context,
          () => Api.moverPartida(
        widget.partida,
        widget.partida.etapa + 1,
        piezas: piezas,
        nota: nota.text.trim(),
      ),
    );
    if (!mounted) return;
    if (res == null) {
      setState(() => guardando = false);
      return;
    }
    Navigator.of(context).pop((res, piezas));
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.partida;
    final total = x.piezas;
    final areaOrigen = etapas[x.etapa];
    final destino = etapas[x.etapa + 1];

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registrar salida', style: titulo(22)),
            const SizedBox(height: 4),
            Text(
              '${x.mueble.nombre} · ${x.color} · ${widget.pedido.folio}'
                  '${widget.pedido.lote.isEmpty ? '' : ' · ${widget.pedido.lote}'}',
              style: texto(14, color: kTextoSuave),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                etiquetaEtapa(x.etapa),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 18, color: kCafe),
                ),
                etiquetaEtapa(x.etapa + 1),
              ],
            ),
            const SizedBox(height: 16),
            contador('Piezas que salen (hay $total)', piezas,
                    (v) => setState(() => piezas = v.clamp(1, total).toInt()),
                minimo: 1),
            if (total > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  chip('Todas ($total)', piezas == total,
                          () => setState(() => piezas = total)),
                  if (total >= 2)
                    chip('La mitad (${(total / 2).ceil()})',
                        piezas == (total / 2).ceil(),
                            () => setState(() => piezas = (total / 2).ceil())),
                ],
              ),
              if (piezas < total)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Las otras ${total - piezas} se quedan en $areaOrigen.',
                    style: texto(13, color: kTextoSuave),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            campo('Nota (opcional)', hint: 'Nota', controlador: nota),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: cuadro(color: kBeige.withValues(alpha: 0.4)),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined, color: kCafe),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      x.etapa + 1 == etapaListo
                          ? 'Entra al inventario de producto terminado (almacén).'
                          : 'Se le avisa a $destino que ya va en camino.',
                      style: texto(14, peso: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            boton(guardando ? 'Guardando…' : 'Registrar salida',
                guardando ? null : guardar,
                icono: Icons.check),
            const SizedBox(height: 8),
            boton('Cancelar',
                guardando ? null : () => Navigator.of(context).pop(),
                relleno: false),
          ],
        ),
      ),
    );
  }
}