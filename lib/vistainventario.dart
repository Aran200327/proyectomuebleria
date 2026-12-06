import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

class VistaInventario extends StatefulWidget {
  final String nombre;
  final bool verReportes;
  final void Function(int) irA;
  const VistaInventario({
    super.key,
    required this.nombre,
    required this.verReportes,
    required this.irA,
  });
  @override
  State<VistaInventario> createState() => _VistaInventarioState();
}

class _VistaInventarioState extends State<VistaInventario> {
  bool entrada = true; // true = Entrada, false = Salida
  int materialId = 0;
  Insumo get material =>
      insumos.firstWhere((i) => i.id == materialId, orElse: () => insumos.first);
  int cantidad = 1;
  final nota = TextEditingController();

  @override
  void initState() {
    super.initState();
    // El material inicial es uno que esta cuenta pueda mover
    final editables = insumos.where((i) => puedeEditarArea(widget.nombre, i.area));
    final base = editables.isNotEmpty
        ? editables.first
        : (insumos.isNotEmpty ? insumos.first : null);
    materialId = base?.id ?? 0;
  }

  @override
  void dispose() {
    nota.dispose();
    super.dispose();
  }

  Future<void> guardar() async {
    final m = material;
    if (!entrada && cantidad > m.cantidad) {
      aviso(context,
          'No alcanza: de ${m.nombre} quedan ${m.cantidad} ${m.unidad}');
      return;
    }
    final delta = entrada ? cantidad : -cantidad;
    final ok = await intentarOk(
        context, () => Api.movimientoInventario(m, delta, nota.text.trim()));
    if (!ok || !mounted) return;
    setState(() {
      cantidad = 1;
      nota.clear();
    });
    aviso(context,
        '${entrada ? 'Entrada' : 'Salida'} guardada: ${delta.abs()} ${m.unidad} de ${m.nombre}');
  }

  // Anula un movimiento por equivocación y regresa la cantidad
  Future<void> anular(Movimiento m) async {
    final nueva = m.insumo.cantidad - m.cantidad;
    if (nueva < 0) {
      aviso(context, 'No se puede anular: ya se usó parte de ese material');
      return;
    }
    final si = await confirmar(
      context,
      '¿Anular este movimiento?',
      '${m.cantidad > 0 ? 'Entrada' : 'Salida'} de ${m.cantidad.abs()} ${m.insumo.unidad} de ${m.insumo.nombre}. '
          'La cantidad en inventario se corrige.',
      si: 'Anular',
      no: 'Dejarlo',
    );
    if (!si || !mounted) return;
    final ok = await intentarOk(context, () => Api.anularMovimiento(m));
    if (ok && mounted) setState(() {});
  }

  // Almacén: sacar producto terminado para embarque
  Future<void> sacarEmbarque(Terminado t) async {
    final controlador = TextEditingController();
    final texto_ = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kTarjeta,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Sacar para embarque', style: titulo(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${t.mueble} · en almacén hay ${t.piezas}',
                style: texto(14, color: kTextoSuave)),
            const SizedBox(height: 12),
            TextField(
              controller: controlador,
              autofocus: true,
              keyboardType: TextInputType.number,
              style: texto(16, peso: FontWeight.w600),
              decoration: decoracion('¿Cuántas piezas salen?'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text('Cancelar',
                style: texto(15, color: kTextoSuave, peso: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controlador.text),
            child: Text('Sacar',
                style: texto(15, color: kCafe, peso: FontWeight.w800)),
          ),
        ],
      ),
    );
    controlador.dispose();
    if (texto_ == null || !mounted) return;
    final n = int.tryParse(texto_.trim()) ?? 0;
    if (n < 1 || n > t.piezas) {
      aviso(context, 'Anota un número entre 1 y ${t.piezas}');
      return;
    }
    final ok = await intentarOk(context, () => Api.ajustarTerminado(t.mueble, -n));
    if (ok && mounted) aviso(context, '$n × ${t.mueble} salen de almacén');
  }

  @override
  Widget build(BuildContext context) {
    // Materiales que esta cuenta puede mover
    final editables =
    insumos.where((i) => puedeEditarArea(widget.nombre, i.area)).toList();

    //material
    Widget filaInsumo(Insumo i) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: cuadro(
          color: i.bajo ? kRojoFondo : kTarjeta,
          borde: i.bajo ? kRojoBorde : kBorde,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(i.nombre, style: texto(16, peso: FontWeight.w800)),
                ),
                Text(i.area, style: texto(13, color: kTextoSuave)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('${i.cantidad}',
                    style: numero(34, color: i.bajo ? kRojoNumero : kNumero)),
                const SizedBox(width: 6),
                Text(i.unidad, style: texto(14, color: kTextoSuave)),
                const Spacer(),
                Text('mínimo ${i.minimo}', style: texto(13, color: kTextoSuave)),
              ],
            ),
            if (i.bajo) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: kRojo, size: 18),
                  const SizedBox(width: 6),
                  Text('Pedir material para ${i.area}',
                      style: texto(13, color: kRojo, peso: FontWeight.w800)),
                ],
              ),
            ],
          ],
        ),
      );
    }

    //form movimiento
    Widget formulario() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anotar movimiento', style: titulo(20)),
            const SizedBox(height: 14),
            Row(
              children: [
                chip('Entrada', entrada, () => setState(() => entrada = true)),
                const SizedBox(width: 8),
                chip('Salida', !entrada, () => setState(() => entrada = false)),
              ],
            ),
            const SizedBox(height: 14),
            lista('Material', [for (final i in editables) i.nombre],
                material.nombre, (v) {
                  setState(() {
                    materialId = insumos.firstWhere((i) => i.nombre == v).id;
                    cantidad = 1;
                  });
                }),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: contador('Cantidad (${material.unidad})', cantidad,
                          (v) => setState(() => cantidad = v),
                      minimo: 1, paso: material.paso),
                ),
                const SizedBox(width: 12),
                Expanded(child: campoFijo('Fecha', hoy)),
              ],
            ),
            const SizedBox(height: 14),
            campo('Nota o proveedor', hint: 'Nota / proveedor', controlador: nota),
            const SizedBox(height: 16),
            boton('Guardar en libro', guardar),
          ],
        ),
      );
    }

    //mueble ya listo
    Widget muebleTerminado(Terminado t) {
      final m = buscarMueble(t.mueble);
      final bajo = t.piezas < t.minimo;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: tarjeta(
          Row(
            children: [
              foto(m.ruta, 60),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.mueble,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texto(16, peso: FontWeight.w800)),
                    Text('Línea ${m.linea}', style: texto(13, color: kTextoSuave)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${t.piezas}',
                      style: numero(32, color: bajo ? kRojoNumero : kNumero)),
                  Text('mín. ${t.minimo}', style: texto(12, color: kTextoSuave)),
                  if (puedeCrearPedidos(widget.nombre) && t.piezas > 0)
                    InkWell(
                      onTap: () => sacarEmbarque(t),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Sacar embarque',
                            style: texto(12, color: kCafe, peso: FontWeight.w800)
                                .copyWith(decoration: TextDecoration.underline)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          relleno: 12,
        ),
      );
    }

    // Almacén separado por pedido (los urgentes primero)
    Widget almacenPorPedido() {
      final lista_ = partidasEn(etapaListo);
      if (lista_.isEmpty) {
        return Text('Todavía no hay muebles en almacén por pedido',
            style: texto(14, color: kTextoSuave));
      }
      return Column(
        children: [
          for (final par in lista_)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: tarjeta(
                Row(
                  children: [
                    puntoColor(par.$2.color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${par.$2.mueble.nombre} · ${par.$2.color}',
                              style: texto(14, peso: FontWeight.w800)),
                          Text('${par.$1.folio} · ${par.$1.cliente}',
                              style: texto(12, color: kTextoSuave)),
                        ],
                      ),
                    ),
                    if (par.$2.urgente)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text('URGENTE',
                            style: texto(11, color: kRojo, peso: FontWeight.w900)),
                      ),
                    Text('${par.$2.piezas}', style: numero(24)),
                  ],
                ),
                relleno: 12,
              ),
            ),
        ],
      );
    }

    //muebles en cada etapa (incluye los que ya están en almacén)
    Widget mueblesPorArea() {
      final filas = <Widget>[];
      for (int i = 0; i < etapas.length; i++) {
        for (final p in pedidos) {
          for (final x in p.partidas.where((x) => x.etapa == i)) {
            filas.add(
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: cuadro(),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 6, color: colorEtapa(i)),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(etapas[i],
                                        style: texto(14,
                                            color: kCafe, peso: FontWeight.w800)),
                                    Text('${x.mueble.nombre} · ${x.color}',
                                        overflow: TextOverflow.ellipsis,
                                        style: texto(14)),
                                  ],
                                ),
                              ),
                              Text('${x.piezas}', style: numero(22)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }
      }
      return Column(children: filas);
    }

    //libro de entradas y salidas
    Widget libro() {
      Widget encabezado(String txt, int flex,
          {TextAlign alinear = TextAlign.left}) {
        return Expanded(
          flex: flex,
          child: Text(txt,
              textAlign: alinear,
              style: texto(12, color: kCafe, peso: FontWeight.w800)),
        );
      }

      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Libro de inventario', style: titulo(20)),
            const SizedBox(height: 14),
            Row(
              children: [
                encabezado('Fecha / material', 5),
                encabezado('Cant.', 2, alinear: TextAlign.center),
                encabezado('Encargada', 3),
                const SizedBox(width: 40),
              ],
            ),
            for (final m in movimientos) ...[
              const Divider(height: 20, color: kBorde),
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.fecha, style: texto(12, color: kTextoSuave)),
                        Text(m.insumo.nombre,
                            style: texto(14, peso: FontWeight.w700)),
                        if (m.nota.isNotEmpty)
                          Text(m.nota, style: texto(12, color: kTextoSuave)),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                        m.cantidad > 0 ? '+${m.cantidad}' : '${m.cantidad}',
                        textAlign: TextAlign.center,
                        style: numero(18,
                            color: m.cantidad > 0 ? kVerdeNumero : kRojoNumero)),
                  ),
                  Expanded(flex: 3, child: Text(m.encargada, style: texto(14))),
                  SizedBox(
                    width: 40,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      tooltip: 'Anular movimiento',
                      icon: const Icon(Icons.undo, color: kCafe, size: 20),
                      onPressed: puedeEditarArea(widget.nombre, m.insumo.area)
                          ? () => anular(m)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    final esAdminOSuper = puedeCrearPedidos(widget.nombre);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina(
            'Inventario',
            esAdminOSuper
                ? '5 inventarios: madera, triplay, MDF, acabados y almacén'
                : 'El material de tu área'),
        if (esAdminOSuper) ...[
          Text('Materiales (inventarios 1 a 4)',
              style: texto(14, color: kTexto, peso: FontWeight.w800)),
          const SizedBox(height: 10),
        ],
        for (final i in insumos) filaInsumo(i),
        const SizedBox(height: 6),
        editables.isEmpty
            ? tarjeta(Text(
            insumos.isEmpty
                ? 'Tu área no maneja material en inventario.'
                : 'Tu cuenta solo puede consultar el inventario.',
            style: texto(14, color: kTextoSuave)))
            : formulario(),
        // El almacén y las demás áreas solo las ven Administradora y Supervisora
        if (esAdminOSuper) ...[
          seccion('Almacén: producto terminado (inventario 5)'),
          for (final t in terminados) muebleTerminado(t),
          seccion('Almacén separado por pedido'),
          almacenPorPedido(),
          seccion('Muebles en cada etapa'),
          mueblesPorArea(),
        ],
        const SizedBox(height: 16),
        libro(),
        if (widget.verReportes) ...[
          const SizedBox(height: 20),
          boton('Ver reporte de producción', () => widget.irA(4),
              relleno: false, icono: Icons.insert_chart_outlined),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}