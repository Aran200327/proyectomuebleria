import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

class VistaPanel extends StatefulWidget {
  final String nombre;
  final bool verReportes;
  final void Function(int) irA;

  const VistaPanel({
    super.key,
    required this.nombre,
    required this.verReportes,
    required this.irA,
  });

  @override
  State<VistaPanel> createState() => _VistaPanelState();
}

class _VistaPanelState extends State<VistaPanel> {
  String get nombre => widget.nombre;
  bool get verReportes => widget.verReportes;
  void Function(int) get irA => widget.irA;

  Future<void> recibido(Aviso a) async {
    final ok = await intentarOk(context, () => Api.avisoRecibido(a));
    if (ok && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bajos = insumos.where((i) => i.bajo).toList();
    final enProceso = pedidos.where((p) => !p.terminado).toList();
    final porEntregar =
    pedidos.where((p) => p.terminado && p.entrega != 'Entregado').toList();
    // La encargada de área solo ve lo suyo: su área y lo que le llega de la anterior
    final soloMiArea = esEncargado(nombre);
    final misAreas = areasVisibles(nombre);
    final miEtapa = soloMiArea ? misAreas.first : 0;
    final lotesMios = soloMiArea ? lotesEn(miEtapa) : <Lote>[];
    final pendientes = avisosPara(nombre).where((a) => !a.recibido).toList();

    int mueblesEnProduccion = 0;
    int mueblesListos = 0;
    for (final p in pedidos) {
      for (final x in p.partidas) {
        if (x.etapa == etapaListo) {
          mueblesListos += x.piezas;
        } else {
          mueblesEnProduccion += x.piezas;
        }
      }
    }

    // Mensajes de "ya va en camino"
    Widget avisosEnCamino() {
      if (pendientes.isEmpty) return const SizedBox();
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: cuadro(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined, color: kCafe, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Va en camino (${pendientes.length})',
                      style: texto(16, color: kCafe, peso: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final a in pendientes.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.texto, style: texto(14)),
                          Text(a.hora, style: texto(12, color: kTextoSuave)),
                        ],
                      ),
                    ),
                    if (puedeEditarArea(nombre, a.area))
                      TextButton(
                        onPressed: () => recibido(a),
                        child: Text('Recibido',
                            style: texto(14, color: kCafe, peso: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
            TextButton(
              onPressed: () => irA(2),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('Ver en Áreas →',
                  style: texto(14, color: kCafe, peso: FontWeight.w800)),
            ),
          ],
        ),
      );
    }

    //alerta de material
    Widget alerta() {
      if (bajos.isEmpty) return const SizedBox();
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: cuadro(color: kRojoFondo, borde: kRojoBorde),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: kRojo, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Hay que pedir material',
                      style: texto(16, color: kRojo, peso: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final i in bajos)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text.rich(TextSpan(style: texto(14), children: [
                  TextSpan(text: '${i.nombre}: quedan '),
                  TextSpan(
                      text: '${i.cantidad}',
                      style: numero(16, color: kRojoNumero)),
                  TextSpan(text: ' ${i.unidad} (mínimo ${i.minimo})'),
                ])),
              ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => irA(3), // Inicio → Inventario
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('Ver inventario →',
                  style: texto(14, color: kRojo, peso: FontWeight.w800)),
            ),
          ],
        ),
      );
    }

    // Resumen en una sola tira
    Widget dato(String etiqueta_, String valor, int vista,
        {Color color = kNumero}) {
      return Expanded(
        child: InkWell(
          onTap: () => irA(vista),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                Text(valor, style: numero(28, color: color)),
                const SizedBox(height: 4),
                Text(etiqueta_,
                    textAlign: TextAlign.center,
                    style: texto(12, color: kTextoSuave, peso: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }

    Widget resumen() {
      return Container(
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (soloMiArea) ...[
                dato('Muebles en mi área', '${lotesMios.fold<int>(0, (t, l) => t + l.piezas)}', 2),
                const VerticalDivider(width: 1, color: kBorde),
                dato('Muebles en mi área', '${piezasEn(miEtapa)}', 2),
                const VerticalDivider(width: 1, color: kBorde),
                dato('Por llegar', '${miEtapa == 0 ? 0 : piezasEn(miEtapa - 1)}', 2),
              ] else ...[
                dato('Pedidos en proceso', '${enProceso.length}', 1),
                const VerticalDivider(width: 1, color: kBorde),
                dato('Muebles en producción', '$mueblesEnProduccion', 1),
                const VerticalDivider(width: 1, color: kBorde),
                dato('Muebles listos', '$mueblesListos', 1, color: kVerdeNumero),
              ],
              const VerticalDivider(width: 1, color: kBorde),
              dato('Alertas de material', '${bajos.length}', 3,
                  color: bajos.isEmpty ? kNumero : kRojoNumero),
            ],
          ),
        ),
      );
    }

    // Una fila por área, en el orden del recorrido
    Widget filaArea(Area a) {
      final entran = recibidasSemana(a.nombre);
      final salen = entregadasSemana(a.nombre);
      final enEtapa = piezasEn(areas.indexOf(a.nombre));
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => irA(2),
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
                            Icon(a.icono, size: 20, color: kCafe),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(a.nombre,
                                  style: texto(17, peso: FontWeight.w800)),
                            ),
                            if (enEtapa > 0)
                              Text.rich(TextSpan(
                                  style: texto(12, color: kCafe, peso: FontWeight.w700),
                                  children: [
                                    TextSpan(
                                        text: '$enEtapa',
                                        style: numero(16)),
                                    const TextSpan(text: ' en el área'),
                                  ])),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Recibe: ${a.recibe}',
                            style: texto(13, color: kTextoSuave)),
                        Text('Sale: ${a.sale}',
                            style: texto(13, color: kTextoSuave)),
                        const SizedBox(height: 8),
                        Text.rich(TextSpan(
                          style: texto(13, peso: FontWeight.w700),
                          children: [
                            const TextSpan(text: 'Esta semana: entran '),
                            TextSpan(text: '$entran', style: numero(15)),
                            const TextSpan(text: ' · salen '),
                            TextSpan(text: '$salen', style: numero(15)),
                          ],
                        )),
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

    // Muebles que hay en mi área (la encargada no sabe de qué pedido ni color son)
    Widget filaLote(Lote l) {
      return InkWell(
        onTap: () => irA(2),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              foto(l.mueble.ruta, 52),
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
        ),
      );
    }

    // Pedidos que siguen en producción
    // Pedidos completos en Almacén: listos -> en camino -> entregado
    Widget filaEntrega(Pedido p) {
      final siguiente = p.entrega == 'Pendiente' ? 'En camino' : 'Entregado';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${p.folio} · ${p.cliente}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texto(15, peso: FontWeight.w800)),
                  Text.rich(TextSpan(style: texto(13, color: kTextoSuave), children: [
                    TextSpan(text: '${p.piezas}', style: numero(15)),
                    TextSpan(
                        text:
                        ' muebles · ${p.entrega == 'Pendiente' ? 'Listo para entregar' : 'En camino'}'),
                  ])),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: () async {
                final ok = await intentarOk(
                    context, () => Api.entregaPedido(p, siguiente));
                if (!mounted || !ok) return;
                setState(() {});
                aviso(
                  context,
                  siguiente == 'Entregado'
                      ? '${p.folio} ya fue entregado a ${p.cliente}'
                      : '${p.folio} va en camino con ${p.cliente}',
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: kCafe,
                side: const BorderSide(color: kCafe),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(siguiente == 'Entregado' ? 'Marcar entregado' : 'Marcar en camino',
                  style: texto(13, color: kCafe, peso: FontWeight.w800)),
            ),
          ],
        ),
      );
    }

    Widget filaPedido(Pedido p) {
      return InkWell(
        onTap: () => irA(1),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              foto(p.partidas.first.mueble.ruta, 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p.folio} · ${p.cliente}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texto(15, peso: FontWeight.w800)),
                    Text.rich(TextSpan(style: texto(13, color: kTextoSuave), children: [
                      TextSpan(text: '${p.piezas}', style: numero(15)),
                      TextSpan(
                          text:
                          ' muebles · ${p.partidas.length} ${p.partidas.length == 1 ? 'partida' : 'partidas'}'
                              ' · Semana ${p.semana}'),
                    ])),
                  ],
                ),
              ),
              etiquetaEtapa(p.etapaMinima),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina(
          'Inicio',
          '$nombre · ${cuentaDe(nombre).rol} · $hoyLargo',
        ),
        avisosEnCamino(),
        alerta(),
        resumen(),
        seccion(soloMiArea ? 'Mi área' : 'Recorrido por las áreas'),
        for (final i in misAreas) filaArea(listaAreas[i]),
        if (soloMiArea) ...[
          seccion('Muebles en mi área'),
          if (lotesMios.isEmpty)
            Text('No hay muebles en tu área', style: texto(15, color: kTextoSuave))
          else
            for (int i = 0; i < lotesMios.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              filaLote(lotesMios[i]),
            ],
        ] else ...[
          if (porEntregar.isNotEmpty) ...[
            seccion('Listos para entregar'),
            for (int i = 0; i < porEntregar.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              filaEntrega(porEntregar[i]),
            ],
          ],
          seccion('Pedidos en producción'),
          if (enProceso.isEmpty)
            Text('No hay pedidos en producción',
                style: texto(15, color: kTextoSuave))
          else
            for (int i = 0; i < enProceso.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              filaPedido(enProceso[i]),
            ],
        ],
        // Solo la dueña y logística ven el reporte
        if (verReportes) ...[
          const SizedBox(height: 20),
          boton('Ver reporte completo', () => irA(4),
              relleno: false, icono: Icons.insert_chart_outlined),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}