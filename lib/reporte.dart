import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// ───────── Datos del reporte (los arma reporte.php) ─────────
class FilaRanking {
  final String nombre;
  final int piezas;
  const FilaRanking(this.nombre, this.piezas);
}

class FilaSemanal {
  final int semana;
  final String trabajador;
  final String area;
  final int piezas;
  const FilaSemanal(this.semana, this.trabajador, this.area, this.piezas);
}

class FilaNota {
  final String fecha;
  final String area;
  final String detalle;
  final String material;
  final String nota;
  const FilaNota(this.fecha, this.area, this.detalle, this.material, this.nota);
}

class FilaArea {
  final String area;
  final int recibio;
  final int entrego;
  final int enArea;
  const FilaArea(this.area, this.recibio, this.entrego, this.enArea);
}

class Reporte {
  final String desde; // aaaa-mm-dd
  final String hasta;
  final String area;
  final String generado;
  final String generadoPor;
  final int pedidos;
  final int pedidas;
  final int enProceso;
  final int terminadas;
  final int urgentes;
  final List<FilaRanking> colores;
  final List<FilaRanking> clientes;
  final List<FilaRanking> muebles;
  final List<FilaSemanal> semanal;
  final List<FilaNota> notas;
  final List<FilaArea> porArea;

  const Reporte({
    required this.desde,
    required this.hasta,
    required this.area,
    required this.generado,
    required this.generadoPor,
    required this.pedidos,
    required this.pedidas,
    required this.enProceso,
    required this.terminadas,
    required this.urgentes,
    required this.colores,
    required this.clientes,
    required this.muebles,
    required this.semanal,
    required this.notas,
    required this.porArea,
  });

  static List<FilaRanking> _ranking(dynamic l) => [
    for (final e in l as List)
      FilaRanking(e['nombre'] as String, e['piezas'] as int),
  ];

  factory Reporte.desdeJson(Map<String, dynamic> d) => Reporte(
    desde: d['desde'] as String,
    hasta: d['hasta'] as String,
    area: d['area'] as String,
    generado: d['generado'] as String,
    generadoPor: d['generadoPor'] as String,
    pedidos: d['pedidos'] as int,
    pedidas: d['pedidas'] as int,
    enProceso: d['enProceso'] as int,
    terminadas: d['terminadas'] as int,
    urgentes: d['urgentes'] as int,
    colores: _ranking(d['colores']),
    clientes: _ranking(d['clientes']),
    muebles: _ranking(d['muebles']),
    semanal: [
      for (final e in d['semanal'] as List)
        FilaSemanal(e['semana'] as int, e['trabajador'] as String,
            e['area'] as String, e['piezas'] as int),
    ],
    notas: [
      for (final e in d['notas'] as List)
        FilaNota(e['fecha'] as String, e['area'] as String,
            e['detalle'] as String, e['material'] as String, e['nota'] as String),
    ],
    porArea: [
      for (final e in d['porArea'] as List)
        FilaArea(e['area'] as String, e['recibio'] as int,
            e['entrego'] as int, e['enArea'] as int),
    ],
  );

  // aaaa-mm-dd → dd/mm/aaaa
  static String fechaCorta(String iso) {
    final p = iso.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
  }

  String get rango => '${fechaCorta(desde)} al ${fechaCorta(hasta)}';
  String get titulo => area == 'Todas' ? 'Todas las áreas' : 'Área: $area';
}

// ───────── Plantilla del PDF ─────────
final _cafe = PdfColor.fromInt(0xFF7C5438);
final _texto = PdfColor.fromInt(0xFF2B1608);
final _suave = PdfColor.fromInt(0xFF7A6555);
final _beige = PdfColor.fromInt(0xFFE8D5C4);
final _borde = PdfColor.fromInt(0xFFE2D4C7);
final _verde = PdfColor.fromInt(0xFF1E6B33);
final _rojo = PdfColor.fromInt(0xFF9C1C10);

Future<Uint8List> armarPdf(Reporte r) async {
  final doc = pw.Document(
    title: 'Reporte de producción · Mueblería Diana',
    author: 'Mueblería Diana',
  );

  pw.Widget cifra(String etiqueta, String valor, {PdfColor? color}) {
    return pw.Expanded(
      child: pw.Container(
        padding: pw.EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _borde),
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(
          children: [
            pw.Text(valor,
                style: pw.TextStyle(
                    fontSize: 26, fontWeight: pw.FontWeight.bold, color: color ?? _texto)),
            pw.SizedBox(height: 3),
            pw.Text(etiqueta,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 9, color: _suave)),
          ],
        ),
      ),
    );
  }

  pw.Widget titulo(String t) => pw.Padding(
    padding: pw.EdgeInsets.only(top: 18, bottom: 6),
    child: pw.Text(t,
        style: pw.TextStyle(
            fontSize: 13, fontWeight: pw.FontWeight.bold, color: _cafe)),
  );

  pw.Widget celda(String t,
      {bool negrita = false,
        pw.TextAlign alinear = pw.TextAlign.left,
        PdfColor? color,
        double size = 10}) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      child: pw.Text(t,
          textAlign: alinear,
          style: pw.TextStyle(
              fontSize: size,
              color: color ?? _texto,
              fontWeight: negrita ? pw.FontWeight.bold : pw.FontWeight.normal)),
    );
  }

  // Tabla sencilla: encabezado beige + filas con línea
  pw.Widget tabla(List<String> encabezados, List<List<String>> filas,
      Map<int, pw.TableColumnWidth> anchos,
      {Set<int> numericas = const {}}) {
    if (filas.isEmpty) {
      return pw.Text('Sin datos en este periodo',
          style: pw.TextStyle(fontSize: 10, color: _suave));
    }
    return pw.Table(
      columnWidths: anchos,
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _borde, width: 0.6),
        bottom: pw.BorderSide(color: _borde, width: 0.6),
      ),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _beige),
          children: [
            for (int i = 0; i < encabezados.length; i++)
              celda(encabezados[i],
                  negrita: true,
                  size: 9,
                  alinear: numericas.contains(i)
                      ? pw.TextAlign.right
                      : pw.TextAlign.left),
          ],
        ),
        for (final f in filas)
          pw.TableRow(
            children: [
              for (int i = 0; i < f.length; i++)
                celda(f[i],
                    negrita: numericas.contains(i),
                    alinear: numericas.contains(i)
                        ? pw.TextAlign.right
                        : pw.TextAlign.left),
            ],
          ),
      ],
    );
  }

  pw.Widget ranking(String nombre, List<FilaRanking> datos) {
    final total = datos.fold<int>(0, (s, e) => s + e.piezas);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        titulo(nombre),
        tabla(
          ['#', 'Nombre', 'Piezas', '%'],
          [
            for (int i = 0; i < datos.length; i++)
              [
                '${i + 1}',
                datos[i].nombre,
                '${datos[i].piezas}',
                total == 0 ? '0%' : '${(datos[i].piezas * 100 / total).round()}%',
              ],
          ],
          {
            0: pw.FixedColumnWidth(24),
            1: pw.FlexColumnWidth(5),
            2: pw.FlexColumnWidth(1.5),
            3: pw.FlexColumnWidth(1.2),
          },
          numericas: {2, 3},
        ),
      ],
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: pw.EdgeInsets.fromLTRB(40, 36, 40, 40),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Generado por ${r.generadoPor} el ${r.generado}',
              style: pw.TextStyle(fontSize: 8, color: _suave)),
          pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: _suave)),
        ],
      ),
      build: (ctx) => [
        // Encabezado
        pw.Container(
          padding: pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: _beige,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Mueblería Diana',
                      style: pw.TextStyle(
                          fontSize: 22, fontWeight: pw.FontWeight.bold, color: _cafe)),
                  pw.SizedBox(height: 2),
                  pw.Text('Reporte de producción',
                      style: pw.TextStyle(fontSize: 12, color: _texto)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(r.titulo,
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold, color: _texto)),
                  pw.SizedBox(height: 2),
                  pw.Text(r.rango,
                      style: pw.TextStyle(fontSize: 10, color: _texto)),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),

        // Cifras
        pw.Row(
          children: [
            cifra('Pedidos', '${r.pedidos}'),
            pw.SizedBox(width: 8),
            cifra('Muebles pedidos', '${r.pedidas}'),
            pw.SizedBox(width: 8),
            cifra('En proceso', '${r.enProceso}'),
            pw.SizedBox(width: 8),
            cifra('En almacén', '${r.terminadas}', color: _verde),
            pw.SizedBox(width: 8),
            cifra('Urgentes', '${r.urgentes}', color: r.urgentes > 0 ? _rojo : _texto),
          ],
        ),

        // Producción por área
        titulo('Producción por área'),
        tabla(
          ['Área', 'Recibió', 'Entregó', 'En el área hoy'],
          [
            for (final a in r.porArea)
              [a.area, '${a.recibio}', '${a.entrego}', '${a.enArea}'],
          ],
          {
            0: pw.FlexColumnWidth(4),
            1: pw.FlexColumnWidth(1.5),
            2: pw.FlexColumnWidth(1.5),
            3: pw.FlexColumnWidth(2),
          },
          numericas: {1, 2, 3},
        ),

        // Por semana y trabajador
        titulo('Piezas que salieron por semana y trabajador'),
        tabla(
          ['Semana', 'Trabajador', 'Área', 'Piezas'],
          [
            for (final f in r.semanal)
              ['${f.semana}', f.trabajador, f.area, '${f.piezas}'],
          ],
          {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(3),
            3: pw.FlexColumnWidth(1.2),
          },
          numericas: {3},
        ),

        ranking('Colores más vendidos', r.colores),
        ranking('Clientes con más venta', r.clientes),
        ranking('Muebles', r.muebles),

        // Notas de salidas
        titulo('Material usado y notas de las salidas'),
        tabla(
          ['Fecha', 'Área', 'Detalle', 'Material usado', 'Nota'],
          [
            for (final n in r.notas)
              [
                n.fecha,
                n.area,
                n.detalle,
                n.material.isEmpty ? '-' : n.material,
                n.nota.isEmpty ? '-' : n.nota,
              ],
          ],
          {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(2),
            2: pw.FlexColumnWidth(3.4),
            3: pw.FlexColumnWidth(3),
            4: pw.FlexColumnWidth(2.4),
          },
        ),
      ],
    ),
  );

  return doc.save();
}
