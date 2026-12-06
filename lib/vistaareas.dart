import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

// Las áreas trabajan por MUEBLE: "hay 12 Hidalgos, salieron 12 Hidalgos".
// No saben de qué pedido ni de qué color son; el sistema reparte las piezas entre
// los pedidos (urgentes primero) y se separan por pedido hasta llegar a Almacén.
class VistaAreas extends StatefulWidget {
  final String nombre; // quién está capturando
  const VistaAreas({super.key, required this.nombre});
  @override
  State<VistaAreas> createState() => _VistaAreasState();
}

class _VistaAreasState extends State<VistaAreas> {
  late int area;
  String? muebleElegido;
  int? trabajadorId;
  int salen = 0;
  final material = TextEditingController();
  final nota = TextEditingController();
  final nuevo = TextEditingController();
  bool guardando = false;

  @override
  void initState() {
    super.initState();
    // Cada encargada abre directo en su área (y solo ve la suya)
    area = areasVisibles(widget.nombre).first;
  }

  @override
  void dispose() {
    material.dispose();
    nota.dispose();
    nuevo.dispose();
    super.dispose();
  }

  void cambiarArea(int i) {
    setState(() {
      area = i;
      muebleElegido = null;
      trabajadorId = null;
      salen = 0;
    });
  }

  Future<void> guardar(Area a, Lote? mueble) async {
    if (!puedeEditarArea(widget.nombre, a.nombre)) return;
    if (mueble == null) {
      aviso(context, 'Elige el mueble que sale');
      return;
    }
    if (salen < 1) {
      aviso(context, 'Anota cuántas piezas salen');
      return;
    }
    if (salen > mueble.piezas) {
      aviso(context, 'Solo hay ${mueble.piezas} piezas de ese mueble');
      return;
    }
    final piezas = salen;
    final texto_ = '$piezas × ${mueble.mueble.nombre}';
    setState(() => guardando = true);
    final id = await intentar<int>(
      context,
          () => Api.moverLote(mueble, piezas,
          trabajadorId: trabajadorId,
          material: material.text.trim(),
          nota: nota.text.trim()),
    );
    if (!mounted) return;
    setState(() => guardando = false);
    if (id == null) return;
    setState(() {
      salen = 0;
      muebleElegido = null;
      material.clear();
      nota.clear();
    });
    aviso(
      context,
      '$texto_ va en camino a ${etapas[area + 1]}',
      accion: 'Deshacer',
      alAccion: () async {
        final ok = await intentarOk(context, () => Api.deshacerSalida(id));
        if (ok && mounted) setState(() {});
      },
    );
  }

  Future<void> preguntarQuitar(Salida s) async {
    final si = await confirmar(
      context,
      '¿Deshacer esta salida?',
      '${s.piezas} × ${s.mueble} regresan a ${s.area}.',
      si: 'Deshacer salida',
      no: 'Dejarla',
    );
    if (!si || !mounted) return;
    final ok = await intentarOk(context, () => Api.deshacerSalida(s.id));
    if (ok && mounted) setState(() {});
  }

  Future<void> recibido(Aviso x) async {
    final ok = await intentarOk(context, () => Api.avisoRecibido(x));
    if (ok && mounted) setState(() {});
  }

  Future<void> agregarTrabajador(Area a) async {
    final n = nuevo.text.trim();
    if (n.isEmpty) return;
    final ok = await intentarOk(context, () => Api.crearTrabajador(n, a.nombre));
    if (ok && mounted) setState(() => nuevo.clear());
  }

  @override
  Widget build(BuildContext context) {
    final a = listaAreas[area];
    final lista_ = trabajadoresDe(a.nombre);
    final puede = puedeEditarArea(widget.nombre, a.nombre);
    final esArea = esEncargado(widget.nombre);
    // Solo las áreas que llevan inventario de material piden "Material que se usó"
    final usaMaterial = insumos.any((i) => i.area == a.nombre);
    final enArea = lotesEn(area);
    final porLlegar = area == 0 ? <Lote>[] : lotesEn(area - 1);
    final enCamino = avisos.where((x) => x.area == a.nombre && !x.recibido).toList();
    final visibles = areasVisibles(widget.nombre);

    Lote? mueble;
    for (final l in enArea) {
      if (l.mueble.nombre == muebleElegido) mueble = l;
    }

    Widget selectorArea() {
      return filaChips([
        for (final i in visibles)
          chip(listaAreas[i].nombre, area == i, () => cambiarArea(i),
              color: listaAreas[i].color),
      ]);
    }

    // Qué recibe y qué entrega el área (como en el pizarrón)
    Widget infoArea() {
      Widget dato(String etiqueta_, String valor) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta_, style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 2),
            Text(valor, style: texto(16, peso: FontWeight.w800)),
          ],
        ),
      );
      return Container(
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: a.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(a.icono, color: kCafe, size: 22),
                          const SizedBox(width: 8),
                          Text(a.nombre, style: titulo(20)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          dato('Recibe', a.recibe),
                          const SizedBox(width: 12),
                          dato('Sale', a.sale),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text.rich(TextSpan(
                        style: texto(13, peso: FontWeight.w700),
                        children: [
                          const TextSpan(text: 'Esta semana: entran '),
                          TextSpan(
                              text: '${recibidasSemana(a.nombre)}',
                              style: numero(16)),
                          const TextSpan(text: ' · salen '),
                          TextSpan(
                              text: '${entregadasSemana(a.nombre)}',
                              style: numero(16)),
                          const TextSpan(text: ' · en el área '),
                          TextSpan(text: '${piezasEn(area)}', style: numero(16)),
                        ],
                      )),
                      if (a.nota.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(a.nota, style: texto(13, color: kTextoSuave)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Una línea por mueble
    Widget filaMueble(Lote l) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            foto(l.mueble.ruta, 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.mueble.nombre, style: texto(15, peso: FontWeight.w800)),
                  if (l.urgente)
                    Text('URGENTE',
                        style: texto(11, color: kRojo, peso: FontWeight.w900)),
                ],
              ),
            ),
            Text('${l.piezas}', style: numero(26)),
          ],
        ),
      );
    }

    // Lo que le llega: avisos de "va en camino" y lo que sigue en el área anterior
    Widget entradas() {
      if (enCamino.isEmpty && porLlegar.isEmpty) return const SizedBox();
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Entradas', style: titulo(20)),
            const SizedBox(height: 4),
            Text(
                area == 0
                    ? 'Lo que llega a ${a.nombre}'
                    : 'Lo que viene de ${areas[area - 1]}',
                style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 10),
            for (final x in enCamino)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(Icons.local_shipping_outlined, color: kCafe, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(x.texto, style: texto(14, peso: FontWeight.w700)),
                          Text(x.hora, style: texto(12, color: kTextoSuave)),
                        ],
                      ),
                    ),
                    if (puede)
                      TextButton(
                        onPressed: () => recibido(x),
                        child: Text('Recibido',
                            style: texto(14, color: kCafe, peso: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
            if (porLlegar.isNotEmpty) ...[
              if (enCamino.isNotEmpty) const Divider(height: 18, color: kBorde),
              Text('Todavía en ${areas[area - 1]} (por llegar)',
                  style: texto(13, color: kTextoSuave, peso: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final l in porLlegar)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(l.mueble.nombre,
                              style: texto(14, peso: FontWeight.w600))),
                      if (l.urgente)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text('URGENTE',
                              style: texto(11, color: kRojo, peso: FontWeight.w900)),
                        ),
                      Text('${l.piezas}', style: numero(20)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      );
    }

    // Registrar la salida de un mueble a la siguiente área
    Widget formulario() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registrar salida', style: titulo(20)),
            const SizedBox(height: 4),
            Text('Sale a ${etapas[area + 1]}', style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 14),
            campoFijo('Fecha', hoy),
            const SizedBox(height: 14),
            etiqueta(
              'Mueble',
              enArea.isEmpty
                  ? Text('No hay muebles en ${a.nombre}',
                  style: texto(14, color: kTextoSuave))
                  : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in enArea)
                    chip('${l.mueble.nombre} (${l.piezas})',
                        muebleElegido == l.mueble.nombre, () {
                          setState(() {
                            muebleElegido = l.mueble.nombre;
                            salen = l.piezas;
                          });
                        }),
                ],
              ),
            ),
            if (esArea && lista_.isNotEmpty) ...[
              const SizedBox(height: 14),
              etiqueta(
                'Trabajador (opcional)',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    chip('Sin asignar', trabajadorId == null,
                            () => setState(() => trabajadorId = null)),
                    for (final t in lista_)
                      chip(t.nombre, trabajadorId == t.id,
                              () => setState(() => trabajadorId = t.id)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            contador(
                'Salen (${a.unidadSale})',
                salen,
                    (v) => setState(() {
                  final tope = mueble?.piezas ?? v;
                  salen = v > tope ? tope : v;
                })),
            if (esArea && usaMaterial) ...[
              const SizedBox(height: 14),
              campo('Material que se usó',
                  hint: 'Ej. 50 pies de madera', controlador: material),
            ],
            const SizedBox(height: 14),
            campo('Nota (opcional)', hint: 'Nota', controlador: nota),
            const SizedBox(height: 16),
            boton(guardando ? 'Guardando…' : 'Guardar',
                (guardando || enArea.isEmpty) ? null : () => guardar(a, mueble)),
            if (esArea) ...[
              const Divider(height: 30, color: kBorde),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nuevo,
                      style: texto(16, peso: FontWeight.w600),
                      decoration: decoracion('Agregar trabajador a ${a.nombre}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    width: 50,
                    child: OutlinedButton(
                      onPressed: () => agregarTrabajador(a),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: kCafe,
                        side: const BorderSide(color: kCafe),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Icon(Icons.add),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    // Lo que hay ahora en el área
    Widget resumen() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Muebles en ${a.nombre}', style: titulo(20)),
            const SizedBox(height: 8),
            if (enArea.isEmpty)
              Text('Por ahora no hay muebles en esta área',
                  style: texto(14, color: kTextoSuave)),
            for (int i = 0; i < enArea.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              filaMueble(enArea[i]),
            ],
          ],
        ),
      );
    }

    // Salidas del área, con opción de deshacer
    Widget listaSalidas() {
      final deLaArea = salidasDe(a.nombre).take(15).toList();
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Salidas registradas', style: titulo(20)),
            const SizedBox(height: 4),
            Text('Aquí queda todo lo que entrega el área. Si te equivocas, toca deshacer',
                style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 8),
            if (deLaArea.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text('Todavía no hay salidas de ${a.nombre}',
                    style: texto(14, color: kTextoSuave)),
              ),
            for (final s in deLaArea)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: cuadro(color: kBeige.withValues(alpha: 0.35)),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 6, color: kCafe),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('SALIDA · ${s.hora}',
                                  style: texto(12, color: kCafe, peso: FontWeight.w900)),
                              const SizedBox(height: 4),
                              Text.rich(TextSpan(
                                style: texto(15, peso: FontWeight.w800),
                                children: [
                                  TextSpan(text: '${s.piezas}', style: numero(26)),
                                  TextSpan(text: ' × ${s.mueble}'),
                                ],
                              )),
                              Text('${s.area} → ${s.destino}',
                                  style: texto(13, peso: FontWeight.w600)),
                              Text(
                                  '${s.quien}'
                                      '${s.trabajador.isEmpty ? '' : ' · Trabajador: ${s.trabajador}'}'
                                      '${esArea || s.folio.isEmpty ? '' : ' · ${s.folio}'}',
                                  style: texto(12, color: kTextoSuave)),
                              if (s.material.isNotEmpty)
                                Text('Material: ${s.material}',
                                    style: texto(12, color: kTextoSuave)),
                              if (s.nota.isNotEmpty)
                                Text('Nota: ${s.nota}',
                                    style: texto(12, color: kTextoSuave)),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Deshacer salida',
                        icon: const Icon(Icons.undo, color: kCafe),
                        onPressed: puede ? () => preguntarQuitar(s) : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina(visibles.length == 1 ? 'Mi área' : 'Áreas',
            'Cada área registra lo que entrega a la siguiente'),
        if (visibles.length > 1) ...[
          selectorArea(),
          const SizedBox(height: 14),
        ],
        infoArea(),
        const SizedBox(height: 16),
        entradas(),
        if (enCamino.isNotEmpty || porLlegar.isNotEmpty) const SizedBox(height: 16),
        if (puede) formulario(),
        const SizedBox(height: 16),
        resumen(),
        const SizedBox(height: 16),
        listaSalidas(),
        const SizedBox(height: 12),
      ],
    );
  }
}