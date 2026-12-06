import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/tema.dart';

// Solo Esthefany: cambiar todo de un pedido (cliente, modelo, color y piezas de cada
// mueble), agregar muebles nuevos y quitar los que sobran.
// Devuelve true si se guardó.
Future<bool> editarPedido(BuildContext context, Pedido pedido) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kFondo,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
    ),
    builder: (_) => _HojaEditar(pedido: pedido),
  );
  return r == true;
}

// Una fila del pedido mientras se edita (id 0 = mueble nuevo)
class _Fila {
  final int id;
  final int etapa;
  String mueble;
  String color;
  int piezas;
  _Fila(this.id, this.etapa, this.mueble, this.color, this.piezas);
}

class _HojaEditar extends StatefulWidget {
  final Pedido pedido;
  const _HojaEditar({required this.pedido});

  @override
  State<_HojaEditar> createState() => _HojaEditarState();
}

class _HojaEditarState extends State<_HojaEditar> {
  late final cliente = TextEditingController(text: widget.pedido.cliente);
  late final filas = [
    for (final x in widget.pedido.partidas)
      _Fila(x.id, x.etapa, x.mueble.nombre, x.color, x.piezas),
  ];
  bool guardando = false;

  @override
  void dispose() {
    cliente.dispose();
    super.dispose();
  }

  List<String> coloresDe(String mueble) =>
      buscarMueble(mueble).infantil ? coloresInfantil : coloresAdulto;

  void agregarMueble() {
    setState(() {
      final m = catalogo.first;
      filas.add(_Fila(0, 0, m.nombre, coloresDe(m.nombre).first, 1));
    });
  }

  Future<void> quitar(int i) async {
    final f = filas[i];
    if (filas.length == 1) {
      aviso(context, 'El pedido debe tener al menos un mueble. Para borrarlo usa Eliminar.');
      return;
    }
    final si = await confirmar(
      context,
      '¿Quitar este mueble?',
      '${f.piezas} × ${f.mueble} (${f.color}) se quita del pedido al guardar.',
      si: 'Quitar',
      no: 'Conservar',
    );
    if (si && mounted) setState(() => filas.removeAt(i));
  }

  Future<void> guardar() async {
    if (cliente.text.trim().isEmpty) {
      aviso(context, 'Escribe el nombre del cliente');
      return;
    }
    setState(() => guardando = true);
    final ok = await intentarOk(
      context,
          () => Api.editarPedido(widget.pedido, cliente.text.trim(), [
        for (final f in filas)
          (id: f.id, mueble: f.mueble, color: f.color, piezas: f.piezas),
      ]),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => guardando = false);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Editar pedido', style: titulo(22)),
            const SizedBox(height: 4),
            Text(widget.pedido.folio, style: texto(14, color: kTextoSuave)),
            const SizedBox(height: 16),
            campo('Cliente', hint: 'Nombre del cliente', controlador: cliente),
            for (int i = 0; i < filas.length; i++) ...[
              const Divider(height: 30, color: kBorde),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      filas[i].id == 0
                          ? 'Mueble nuevo · entra a ${etapas[0]}'
                          : 'Ahora está en ${etapas[filas[i].etapa]}',
                      style: texto(13, color: kTextoSuave, peso: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => quitar(i),
                    icon: const Icon(Icons.delete_outline, size: 18, color: kRojo),
                    label: Text('Quitar',
                        style: texto(13, color: kRojo, peso: FontWeight.w800)),
                  ),
                ],
              ),
              lista('Mueble', [for (final m in catalogo) m.nombre], filas[i].mueble,
                      (v) {
                    setState(() {
                      filas[i].mueble = v;
                      if (!coloresDe(v).contains(filas[i].color)) {
                        filas[i].color = coloresDe(v).first;
                      }
                    });
                  }),
              const SizedBox(height: 12),
              etiqueta(
                'Color',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in coloresDe(filas[i].mueble))
                      chip(c, filas[i].color == c,
                              () => setState(() => filas[i].color = c),
                          color: colorDe(c)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              contador('Piezas', filas[i].piezas,
                      (v) => setState(() => filas[i].piezas = v < 1 ? 1 : v),
                  minimo: 1),
            ],
            const SizedBox(height: 18),
            boton('Agregar otro mueble', agregarMueble,
                relleno: false, icono: Icons.add),
            const SizedBox(height: 10),
            boton(guardando ? 'Guardando…' : 'Guardar cambios',
                guardando ? null : guardar),
          ],
        ),
      ),
    );
  }
}