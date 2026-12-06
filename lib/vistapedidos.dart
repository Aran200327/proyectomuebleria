import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/editarpedido.dart';
import 'package:proyectomuebleria/nuevopedido.dart';
import 'package:proyectomuebleria/salida.dart';
import 'package:proyectomuebleria/tema.dart';

class VistaPedidos extends StatefulWidget {
  final String nombre;
  final void Function(int) irA;
  const VistaPedidos({super.key, required this.nombre, required this.irA});

  @override
  State<VistaPedidos> createState() => _VistaPedidosState();
}

class _VistaPedidosState extends State<VistaPedidos> {
  String filtro = 'Todos';

  Future<void> nuevoPedido() async {
    final registrado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PaginaNuevoPedido(nombre: widget.nombre),
      ),
    );
    if (registrado == true && mounted) {
      setState(() => filtro = 'Todos');
      aviso(context, 'Pedido registrado: entra a ${etapas[0]}');
    }
  }

  Future<void> editar(Pedido p) async {
    final guardado = await editarPedido(context, p);
    if (guardado && mounted) {
      setState(() {});
      aviso(context, '${p.folio} actualizado');
    }
  }

  Future<void> eliminar(Pedido p) async {
    final si = await confirmar(
      context,
      '¿Eliminar ${p.folio}?',
      'Se borra el pedido de ${p.cliente} con todos sus muebles y su historial. No se puede deshacer.',
      si: 'Eliminar pedido',
      no: 'Conservarlo',
    );
    if (!si || !mounted) return;
    final folio = p.folio;
    final ok = await intentarOk(context, () => Api.eliminarPedido(p));
    if (ok && mounted) {
      setState(() {});
      aviso(context, '$folio eliminado');
    }
  }

  void refrescar() {
    if (mounted) setState(() {});
  }

  // Mueve un mueble completo a cualquier etapa (para corregir equivocaciones)
  // y deja la opción de deshacer.
  Future<void> mover(Pedido p, Partida x, int destino) async {
    final origen = x.etapa;
    if (origen == destino) return;
    final piezas = x.piezas;
    final nombreMueble = x.mueble.nombre;
    final color = x.color;
    final res = await intentar<ResultadoMover>(
        context, () => Api.moverPartida(x, destino));
    if (res == null || !mounted) return;
    refrescar();
    aviso(
      context,
      '$nombreMueble ($color): ${etapas[destino]}',
      accion: 'Deshacer',
      alAccion: () async {
        // Salida hacia adelante: se deshace la salida. Corrección hacia atrás: se regresa.
        final ok = await intentarOk(context, () async {
          if (res.salidaId > 0) {
            await Api.deshacerSalida(res.salidaId);
          } else {
            final nueva = Api.partidaPorId(res.partidaId);
            if (nueva == null) return;
            await Api.moverPartida(nueva, origen, piezas: piezas);
          }
        });
        if (ok) refrescar();
      },
    );
  }

  Future<void> alternarUrgente(Partida x) async {
    final ok = await intentarOk(context, () => Api.marcarUrgente(x, !x.urgente));
    if (ok) refrescar();
  }

  // Regresar una etapa (pregunta antes para no hacerlo por accidente)
  Future<void> regresar(Pedido p, Partida x) async {
    if (x.etapa == 0) return;
    final si = await confirmar(
      context,
      '¿Regresar a ${etapas[x.etapa - 1]}?',
      '${x.piezas} × ${x.mueble.nombre} (${x.color}) está en ${etapas[x.etapa]}. '
          'El cambio queda anotado en el historial.',
      si: 'Regresar',
    );
    if (si && mounted) mover(p, x, x.etapa - 1);
  }

  // Elegir cualquier etapa, por si la equivocación fue de más de un paso
  void elegirEtapa(Pedido p, Partida x) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kFondo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Corregir etapa', style: titulo(20)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text('${x.piezas} × ${x.mueble.nombre} (${x.color})',
                    style: texto(14, color: kTextoSuave)),
              ),
              for (int i = 0; i < etapas.length; i++)
                ListTile(
                  selected: i == x.etapa,
                  selectedColor: kCafe,
                  selectedTileColor: kBeige.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  leading: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: colorEtapa(i),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  title: Text(etapas[i],
                      style: texto(16,
                          peso: i == x.etapa
                              ? FontWeight.w800
                              : FontWeight.w600)),
                  trailing: i == x.etapa
                      ? Text('Aquí está',
                      style: texto(13, color: kCafe, peso: FontWeight.w700))
                      : null,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    mover(p, x, i);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    //filtros
    Widget filtros() {
      return filaChips([
        for (final f in ['Todos', ...etapas])
          chip(f, filtro == f, () => setState(() => filtro = f)),
      ]);
    }

    // barra de avance: un segmento por etapa
    Widget avance(Partida x) {
      return Row(
        children: [
          for (int i = 0; i < etapas.length; i++)
            Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: i == etapas.length - 1 ? 0 : 4),
                decoration: BoxDecoration(
                  color: i <= x.etapa ? kCafe : kBeige,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      );
    }

    // Un mueble del pedido, con sus propios botones de etapa
    Widget lineaPartida(Pedido p, Partida x) {
      final ultima = x.etapa == etapaListo;
      // Solo quien tiene esa área puede mover el mueble
      final puede = puedeMoverPartida(widget.nombre, x);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                foto(x.mueble.ruta, 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: '${x.piezas}', style: numero(24)),
                          TextSpan(
                              text: ' × ${x.mueble.nombre}',
                              style: texto(16, peso: FontWeight.w800)),
                        ]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          puntoColor(x.color),
                          const SizedBox(width: 6),
                          Text(x.color,
                              style: texto(14,
                                  color: kCafe, peso: FontWeight.w700)),
                          if (x.urgente) ...[
                            const SizedBox(width: 10),
                            Text('URGENTE',
                                style: texto(11,
                                    color: kRojo, peso: FontWeight.w900)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            avance(x),
            const SizedBox(height: 6),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 0,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: 'Etapa ${x.etapa + 1} de ${etapas.length}: ',
                      style: texto(13, color: kTextoSuave)),
                  TextSpan(
                      text: etapas[x.etapa],
                      style: texto(13, color: kTexto, peso: FontWeight.w800)),
                ])),
                if (puedeCrearPedidos(widget.nombre) && !ultima)
                  InkWell(
                    onTap: () => alternarUrgente(x),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(x.urgente ? 'Quitar urgente' : 'Marcar urgente',
                          style: texto(13, color: kRojo, peso: FontWeight.w800)
                              .copyWith(decoration: TextDecoration.underline)),
                    ),
                  ),
                if (puede)
                  InkWell(
                    onTap: () => elegirEtapa(p, x),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('Corregir etapa',
                          style: texto(13, color: kCafe, peso: FontWeight.w800)
                              .copyWith(decoration: TextDecoration.underline)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 46,
                  child: OutlinedButton(
                    onPressed:
                    (puede && x.etapa > 0) ? () => regresar(p, x) : null,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: kCafe,
                      side: BorderSide(
                          color: (puede && x.etapa > 0) ? kCafe : kBorde),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Icon(Icons.arrow_back, size: 20),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ultima
                      ? Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorEtapa(etapaListo).withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle,
                            color: kVerde, size: 20),
                        const SizedBox(width: 8),
                        Text('En almacén · listo para embarque',
                            style: texto(15, peso: FontWeight.w800)),
                      ],
                    ),
                  )
                      : SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: puede
                          ? () => registrarSalida(
                        context,
                        nombre: widget.nombre,
                        pedido: p,
                        partida: x,
                        alCambiar: refrescar,
                      )
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: kCafe,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: kBeige,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'Salida a ${etapas[x.etapa + 1]}',
                        overflow: TextOverflow.ellipsis,
                        style: texto(15,
                            color: puede ? Colors.white : kTextoSuave,
                            peso: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!puede && !ultima)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Lo mueve la encargada de ${etapas[x.etapa]}',
                    style: texto(12, color: kTextoSuave)),
              ),
          ],
        ),
      );
    }

    Widget historial(Pedido p) {
      if (p.historial.isEmpty) return const SizedBox();
      return ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        dense: true,
        iconColor: kCafe,
        collapsedIconColor: kTextoSuave,
        title: Text('Historial de cambios (${p.historial.length})',
            style: texto(13, color: kTextoSuave, peso: FontWeight.w700)),
        children: [
          for (final c in p.historial.take(10))
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${c.hora} · ${c.quien}: ${c.texto}',
                    style: texto(13, color: kTexto)),
              ),
            ),
        ],
      );
    }

    Widget tarjetaPedido(Pedido p) {
      return Padding(
        key: ValueKey(p.folio),
        padding: const EdgeInsets.only(bottom: 14),
        child: tarjeta(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(p.folio,
                      style: texto(15, color: kCafe, peso: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(p.cliente,
                        overflow: TextOverflow.ellipsis,
                        style: texto(16, peso: FontWeight.w800)),
                  ),
                  Text(p.fecha, style: texto(13, color: kTextoSuave)),
                ],
              ),
              const SizedBox(height: 2),
              Text.rich(TextSpan(style: texto(13, color: kTextoSuave), children: [
                TextSpan(text: '${p.piezas}', style: numero(15)),
                TextSpan(
                    text:
                    ' muebles en total${p.partidas.length > 1 ? ' · ${p.partidas.length} partidas' : ''}'
                        ' · Semana ${p.semana}'),
              ])),
              const Divider(height: 18, color: kBorde),
              for (int i = 0; i < p.partidas.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: kBorde),
                lineaPartida(p, p.partidas[i]),
              ],
              if (p.historial.isNotEmpty) const Divider(height: 1, color: kBorde),
              historial(p),
              if (puedeEditarPedidos(widget.nombre)) ...[
                const Divider(height: 1, color: kBorde),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => editar(p),
                        icon: const Icon(Icons.edit_outlined, size: 18, color: kCafe),
                        label: Text('Editar pedido',
                            style: texto(14, color: kCafe, peso: FontWeight.w800)),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => eliminar(p),
                        icon: const Icon(Icons.delete_outline, size: 18, color: kRojo),
                        label: Text('Eliminar',
                            style: texto(14, color: kRojo, peso: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          relleno: 16,
        ),
      );
    }

    final visibles = pedidos
        .where((p) =>
    filtro == 'Todos' ||
        p.partidas.any((x) => etapas[x.etapa] == filtro))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina('Pedidos',
            'Cada mueble del pedido avanza por las áreas por separado'),
        // Solo la dueña y logística crean pedidos
        if (puedeCrearPedidos(widget.nombre)) ...[
          boton('Nuevo pedido', nuevoPedido, icono: Icons.add),
          const SizedBox(height: 18),
        ],
        filtros(),
        const SizedBox(height: 16),
        if (visibles.isEmpty)
          tarjeta(Text('No hay pedidos en esta etapa',
              textAlign: TextAlign.center,
              style: texto(15, color: kTextoSuave)))
        else
          for (final p in visibles) tarjetaPedido(p),
        const SizedBox(height: 4),
        boton('Ver áreas y trabajadores', () => widget.irA(2),
            relleno: false, icono: Icons.factory_outlined),
        const SizedBox(height: 12),
      ],
    );
  }
}