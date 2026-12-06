import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/reporte.dart';
import 'package:proyectomuebleria/tema.dart';

class VistaReportes extends StatefulWidget {
  final void Function(int) irA;
  const VistaReportes({super.key, required this.irA});

  @override
  State<VistaReportes> createState() => _VistaReportesState();
}

class _VistaReportesState extends State<VistaReportes> {
  static const rangos = [
    'Hoy',
    'Últimos 7 días',
    'Últimos 30 días',
    'Este año',
    'Todo',
    'Elegir fechas',
  ];

  int rango = 2;
  DateTimeRange? elegido; // fechas escogidas en el calendario
  String area = 'Todas';
  Reporte? datos;
  bool cargando = true;
  bool generandoPdf = false;
  String? error;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  (DateTime, DateTime) fechas() {
    final h = DateTime.now();
    return switch (rango) {
      0 => (h, h),
      1 => (h.subtract(const Duration(days: 6)), h),
      2 => (h.subtract(const Duration(days: 29)), h),
      3 => (DateTime(h.year, 1, 1), h),
      4 => (DateTime(2000, 1, 1), h),
      _ => (elegido?.start ?? h, elegido?.end ?? h),
    };
  }

  String _bonita(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> elegirFechas() async {
    final h = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(h.year + 1, 12, 31),
      initialDateRange: elegido ??
          DateTimeRange(start: h.subtract(const Duration(days: 6)), end: h),
      helpText: 'Elige desde y hasta',
      saveText: 'Aplicar',
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: Theme.of(c).colorScheme.copyWith(primary: kCafe),
        ),
        child: child!,
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      elegido = r;
      rango = 5;
    });
    cargar();
  }

  Future<void> cargar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    final (desde, hasta) = fechas();
    try {
      final d = await Api.reporte(_iso(desde), _iso(hasta), area);
      if (!mounted) return;
      setState(() {
        datos = Reporte.desdeJson(d);
        cargando = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.mensaje;
        cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'No se pudo leer el reporte';
        cargando = false;
      });
    }
  }

  Future<void> descargarPdf() async {
    final r = datos;
    if (r == null) return;
    setState(() => generandoPdf = true);
    try {
      final bytes = await armarPdf(r);
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'reporte-diana-${r.desde}-a-${r.hasta}.pdf',
      );
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo generar el PDF');
    }
    if (mounted) setState(() => generandoPdf = false);
  }

  @override
  Widget build(BuildContext context) {
    Widget filtros() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            filaChips([
              for (int i = 0; i < rangos.length; i++)
                chip(
                    i == 5 && elegido != null && rango == 5
                        ? '${_bonita(elegido!.start)} – ${_bonita(elegido!.end)}'
                        : rangos[i],
                    rango == i, () {
                  if (i == 5) {
                    elegirFechas();
                    return;
                  }
                  setState(() => rango = i);
                  cargar();
                }),
            ]),
            const SizedBox(height: 16),
            filaChips([
              chip('Todas', area == 'Todas', () {
                setState(() => area = 'Todas');
                cargar();
              }),
              for (final a in listaAreas)
                chip(a.nombre, area == a.nombre, () {
                  setState(() => area = a.nombre);
                  cargar();
                }, color: a.color),
            ]),
            const SizedBox(height: 18),
            boton(
              generandoPdf ? 'Generando PDF…' : 'Descargar PDF',
              (datos == null || generandoPdf) ? null : descargarPdf,
              icono: Icons.picture_as_pdf_outlined,
            ),
          ],
        ),
      );
    }

    Widget cifra(String etiqueta_, String valor, {Color color = kNumero}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Text(valor, style: numero(28, color: color)),
              const SizedBox(height: 4),
              Text(etiqueta_,
                  textAlign: TextAlign.center,
                  style: texto(12, color: kTexto, peso: FontWeight.w700)),
            ],
          ),
        ),
      );
    }

    Widget encabezadoLista(String nombre) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: kBeige.withValues(alpha: 0.6),
      child: Text(nombre, style: titulo(16)),
    );

    Widget listaRanking(String nombreLista, List<FilaRanking> filas) {
      final total = filas.fold<int>(0, (s, e) => s + e.piezas);
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            encabezadoLista(nombreLista),
            if (filas.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text('Sin datos', style: texto(14, color: kTextoSuave)),
              ),
            for (int i = 0; i < filas.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text('${i + 1}',
                          style: texto(14,
                              peso: FontWeight.w800,
                              color: i == 0 ? kCafe : kTextoSuave)),
                    ),
                    Expanded(
                      child: Text(filas[i].nombre,
                          overflow: TextOverflow.ellipsis,
                          style: texto(14,
                              peso: i == 0 ? FontWeight.w800 : FontWeight.w500)),
                    ),
                    Text('${filas[i].piezas}', style: numero(18)),
                    Text(' pzs', style: texto(12, color: kTextoSuave)),
                    SizedBox(
                      width: 48,
                      child: Text(
                        total == 0 ? '0%' : '${(filas[i].piezas * 100 / total).round()}%',
                        textAlign: TextAlign.right,
                        style: texto(13, color: kTexto, peso: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget produccionPorArea(Reporte r) {
      return Column(
        children: [
          for (final f in r.porArea)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: cuadro(),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 6, color: areaPorNombre(f.area).color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.area, style: texto(15, peso: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                _dato('${f.recibio}', 'recibió'),
                                _dato('${f.entrego}', 'entregó'),
                                _dato('${f.enArea}', 'en el área hoy'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    Widget semanal(Reporte r) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            encabezadoLista('Piezas que salieron por semana y trabajador'),
            if (r.semanal.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text('Sin salidas en este periodo',
                    style: texto(14, color: kTextoSuave)),
              ),
            for (int i = 0; i < r.semanal.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text('Sem. ${r.semanal[i].semana}',
                          style: texto(13, color: kCafe, peso: FontWeight.w800)),
                    ),
                    Expanded(
                      child: Text('${r.semanal[i].trabajador} · ${r.semanal[i].area}',
                          overflow: TextOverflow.ellipsis,
                          style: texto(14, peso: FontWeight.w600)),
                    ),
                    Text('${r.semanal[i].piezas}', style: numero(20)),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget notas(Reporte r) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: cuadro(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            encabezadoLista('Material usado y notas de las salidas'),
            if (r.notas.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text('Sin notas', style: texto(14, color: kTextoSuave)),
              ),
            for (int i = 0; i < r.notas.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorde),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.notas[i].fecha} · ${r.notas[i].area} · ${r.notas[i].detalle}',
                        style: texto(13, peso: FontWeight.w700)),
                    if (r.notas[i].material.isNotEmpty)
                      Text('Material: ${r.notas[i].material}', style: texto(13)),
                    if (r.notas[i].nota.isNotEmpty)
                      Text('Nota: ${r.notas[i].nota}', style: texto(13)),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget hoja(Reporte r) {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kBeige.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mueblería Diana · Reporte',
                      style: texto(13, color: kTextoSuave, peso: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(r.titulo, style: titulo(22)),
                  const SizedBox(height: 2),
                  Text(r.rango, style: texto(14)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: cuadro(),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cifra('Pedidos', '${r.pedidos}'),
                    const VerticalDivider(width: 1, color: kBorde),
                    cifra('Muebles pedidos', '${r.pedidas}'),
                    const VerticalDivider(width: 1, color: kBorde),
                    cifra('En proceso', '${r.enProceso}'),
                    const VerticalDivider(width: 1, color: kBorde),
                    cifra('En almacén', '${r.terminadas}', color: kVerdeNumero),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Producción por área', style: titulo(18)),
            const SizedBox(height: 10),
            produccionPorArea(r),
            const SizedBox(height: 14),
            semanal(r),
            listaRanking('Colores más vendidos', r.colores),
            listaRanking('Clientes con más venta', r.clientes),
            listaRanking('Muebles', r.muebles),
            notas(r),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Generado por ${r.generadoPor} el ${r.generado}',
                  style: texto(13, color: kTextoSuave)),
            ),
          ],
        ),
      );
    }

    Widget contenido() {
      if (cargando && datos == null) {
        return const Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: CircularProgressIndicator(color: kCafe)),
        );
      }
      if (error != null) {
        return tarjeta(Column(
          children: [
            Text(error!, style: texto(14, color: kRojo, peso: FontWeight.w700)),
            const SizedBox(height: 12),
            boton('Reintentar', cargar, relleno: false),
          ],
        ));
      }
      if (datos == null) return const SizedBox();
      return Opacity(opacity: cargando ? 0.5 : 1, child: hoja(datos!));
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        encabezadoPagina('Reportes', 'Elige las fechas y el área'),
        filtros(),
        const SizedBox(height: 16),
        contenido(),
        const SizedBox(height: 16),
        boton('Ver inventario', () => widget.irA(3),
            relleno: false, icono: Icons.inventory_2_outlined),
        const SizedBox(height: 12),
      ],
    );
  }

  static Widget _dato(String valor, String texto_) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valor, style: numero(22)),
        Text(texto_, style: texto(12, color: kTexto, peso: FontWeight.w600)),
      ],
    ),
  );
}