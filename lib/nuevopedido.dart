import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

// Pantalla para registrar un pedido con varios muebles, cada uno con su color.
// Regresa true si el pedido se registró.
class PaginaNuevoPedido extends StatefulWidget {
  final String nombre; // quién lo registra
  const PaginaNuevoPedido({super.key, required this.nombre});

  @override
  State<PaginaNuevoPedido> createState() => _PaginaNuevoPedidoState();
}

class _PaginaNuevoPedidoState extends State<PaginaNuevoPedido> {
  final cliente = TextEditingController();
  bool guardando = false;
  String mueble = catalogo.first.nombre;
  String color = coloresAdulto.first;
  int piezas = 1;
  final List<Partida> partidas = [];

  @override
  void initState() {
    super.initState();
    // para que la flecha de regreso sepa si hay algo escrito
    cliente.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    cliente.dispose();
    super.dispose();
  }

  bool get hayCambios => partidas.isNotEmpty || cliente.text.trim().isNotEmpty;

  List<String> coloresDisponibles() =>
      buscarMueble(mueble).infantil ? coloresInfantil : coloresAdulto;

  int get totalMuebles => partidas.fold(0, (s, x) => s + x.piezas);

  void agregar() {
    final m = buscarMueble(mueble);
    final i = partidas.indexWhere((x) => x.mueble.nombre == m.nombre && x.color == color);
    setState(() {
      if (i >= 0) {
        partidas[i].piezas += piezas; // mismo mueble y mismo color: se suman
      } else {
        partidas.add(Partida(m, color, piezas));
      }
      piezas = 1;
    });
  }

  Future<void> registrar() async {
    if (partidas.isEmpty) {
      aviso(context, 'Agrega al menos un mueble al pedido');
      return;
    }
    setState(() => guardando = true);
    final n = cliente.text.trim().isEmpty ? 'Cliente nuevo' : cliente.text.trim();
    final folio = await intentar<String>(
      context,
          () => Api.crearPedido(n, partidas),
    );
    if (!mounted) return;
    if (folio == null) {
      setState(() => guardando = false);
      return;
    }
    Navigator.of(context).pop(true);
  }

  // Flecha de regreso: si hay algo capturado, pregunta antes de salir
  Future<void> intentarSalir() async {
    if (!hayCambios) {
      Navigator.of(context).pop(false);
      return;
    }
    final descartar = await confirmar(
      context,
      '¿Descartar el pedido?',
      'Lo que capturaste no se va a guardar.',
      si: 'Descartar',
      no: 'Seguir capturando',
    );
    if (descartar && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    Widget agregarMueble() {
      return tarjeta(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            lista('Mueble', [for (final m in catalogo) m.nombre], mueble, (v) {
              setState(() {
                mueble = v;
                if (!coloresDisponibles().contains(color)) {
                  color = coloresDisponibles().first;
                }
              });
            }),
            const SizedBox(height: 4),
            Text('Línea ${buscarMueble(mueble).linea}',
                style: texto(13, color: kTextoSuave)),
            const SizedBox(height: 14),
            etiqueta(
              'Color',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in coloresDisponibles())
                    chip(c, color == c, () => setState(() => color = c),
                        color: colorDe(c)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            contador('Piezas', piezas, (v) => setState(() => piezas = v),
                minimo: 1),
            const SizedBox(height: 16),
            boton('Agregar al pedido', agregar,
                relleno: false, icono: Icons.add),
          ],
        ),
      );
    }

    Widget filaPartida(int i) {
      final x = partidas[i];
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: tarjeta(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  foto(x.mueble.ruta, 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(x.mueble.nombre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: texto(15, peso: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            puntoColor(x.color),
                            const SizedBox(width: 6),
                            Text(x.color,
                                style: texto(14,
                                    color: kCafe, peso: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Quitar una pieza',
                    icon: const Icon(Icons.remove, color: kCafe),
                    onPressed: x.piezas > 1
                        ? () => setState(() => x.piezas--)
                        : null,
                  ),
                  Text('${x.piezas}', style: numero(22)),
                  IconButton(
                    tooltip: 'Agregar una pieza',
                    icon: const Icon(Icons.add, color: kCafe),
                    onPressed: () => setState(() => x.piezas++),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => partidas.removeAt(i)),
                    icon: const Icon(Icons.delete_outline, color: kRojo, size: 20),
                    label: Text('Quitar',
                        style: texto(14, color: kRojo, peso: FontWeight.w800)),
                  ),
                ],
              ),
            ],
          ),
          relleno: 12,
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, resultado) {
        if (didPop) return;
        intentarSalir();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: kBeige,
          surfaceTintColor: kBeige,
          iconTheme: const IconThemeData(color: kCafe),
          title: Text('Nuevo pedido', style: titulo(20, color: kCafe)),
        ),
        body: centrado(
          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              campo('Cliente', hint: 'Nombre del cliente', controlador: cliente),
              const SizedBox(height: 14),
              campoFijo('Fecha', hoy),
              seccion('Agregar mueble'),
              agregarMueble(),
              seccion('Muebles del pedido (${partidas.length})'),
              if (partidas.isEmpty)
                tarjeta(Text(
                  'Todavía no hay muebles. Puedes mezclar modelos y colores en el mismo pedido.',
                  style: texto(14, color: kTextoSuave),
                ))
              else
                for (int i = 0; i < partidas.length; i++) filaPartida(i),
              const SizedBox(height: 12),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: kFondo,
            border: Border(top: BorderSide(color: kBorde)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: SafeArea(
            top: false,
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: boton(
                  partidas.isEmpty
                      ? 'Registrar pedido'
                      : 'Registrar pedido · $totalMuebles ${totalMuebles == 1 ? 'mueble' : 'muebles'}',
                  (partidas.isEmpty || guardando) ? null : registrar,
                  icono: Icons.check,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}