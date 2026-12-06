import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/features/inicio/pagina_inicio.dart';
import 'package:proyectomuebleria/tema.dart';
import 'package:proyectomuebleria/vistaareas.dart';
import 'package:proyectomuebleria/vistacuentas.dart';
import 'package:proyectomuebleria/vistainventario.dart';
import 'package:proyectomuebleria/vistapanel.dart';
import 'package:proyectomuebleria/vistapedidos.dart';
import 'package:proyectomuebleria/vistareportes.dart';

class Menu extends StatefulWidget {
  final String nombre; // quién entró
  const Menu({super.key, required this.nombre});

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  int vistaSeleccionada = 0;

  final List<int> historial = [0];

  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 20), (_) => refrescar());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> refrescar() async {
    try {
      await Api.cargar();
      if (mounted) setState(() {});
    } on SesionVencida catch (e) {
      _reloj?.cancel();
      if (mounted) volverAlLogin(context, e.mensaje);
    } catch (_) {
      // sin conexión: se queda con lo último que se vio
    }
  }

  // Pestañas por número fijo: 0 Inicio, 1 Pedidos, 2 Áreas, 3 Inventario,
  // 4 Reporte, 5 Cuenta. Las encargadas de área no ven Pedidos (trabajan por lote).
  List<int> get pestanas => [
    0,
    if (puedeCrearPedidos(widget.nombre)) 1,
    2,
    3,
    if (puedeReportes(widget.nombre)) 4,
    5,
  ];

  void cambiarVista(int pedido) {
    // si esta cuenta no tiene esa pestaña, la lleva a Áreas
    final index = pestanas.contains(pedido) ? pedido : 2;
    if (index == vistaSeleccionada) return;
    setState(() {
      historial.remove(index);
      historial.add(index);
      vistaSeleccionada = index;
    });
  }

  // Flecha de regreso del celular (o la flecha del encabezado)
  void atras() {
    if (historial.length > 1) {
      setState(() {
        historial.removeLast();
        vistaSeleccionada = historial.last;
      });
    } else if (vistaSeleccionada != 0) {
      setState(() {
        historial
          ..clear()
          ..add(0);
        vistaSeleccionada = 0;
      });
    } else {
      preguntarSalir();
    }
  }

  Future<void> preguntarSalir() async {
    final salir = await confirmar(
      context,
      '¿Cerrar sesión?',
      'Volverás a la pantalla para elegir quién eres.',
      si: 'Cerrar sesión',
      no: 'Quedarme',
    );
    if (!salir || !mounted) return;
    Api.cerrarSesion();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PaginaInicio()),
          (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    //permisos
    final bool reportes = puedeReportes(widget.nombre);

    final int indiceCuenta = 5;

    final int alertas = insumos.where((i) => i.bajo).length;
    final int enCamino = avisosPendientes(widget.nombre);
    Widget vistaDe(int v) => switch (v) {
      0 => VistaPanel(
          nombre: widget.nombre, verReportes: reportes, irA: cambiarVista),
      1 => VistaPedidos(nombre: widget.nombre, irA: cambiarVista),
      2 => VistaAreas(nombre: widget.nombre),
      3 => VistaInventario(
          nombre: widget.nombre, verReportes: reportes, irA: cambiarVista),
      4 => VistaReportes(irA: cambiarVista),
      _ => VistaCuentas(nombre: widget.nombre),
    };

    //parte de arriba
    PreferredSizeWidget encabezado() {
      return AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: kBeige,
        surfaceTintColor: kBeige,
        toolbarHeight: 60,
        titleSpacing: vistaSeleccionada != 0 ? 0 : 20,
        leading: vistaSeleccionada != 0
            ? IconButton(
          icon: const Icon(Icons.arrow_back, color: kCafe),
          tooltip: 'Regresar',
          onPressed: atras,
        )
            : null,
        title: Text('Mueblería Diana', style: titulo(20, color: kCafe)),
        actions: [
          // Tu nombre lleva a tu cuenta
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => cambiarVista(indiceCuenta),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  Text(widget.nombre, style: texto(14, peso: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: kCafe,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(widget.nombre[0],
                        style: texto(14,
                            color: Colors.white, peso: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: kTexto),
            tooltip: 'Cerrar sesión',
            onPressed: preguntarSalir,
          ),
          const SizedBox(width: 4),
        ],
      );
    }

    //menú inferior
    Widget menuInferior() {
      return Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: kBorde)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: pestanas.indexOf(vistaSeleccionada),
          onTap: (i) => cambiarVista(pestanas[i]),
          backgroundColor: kTarjeta,
          elevation: 0,
          selectedItemColor: kCafe,
          unselectedItemColor: kTextoSuave,
          selectedLabelStyle: texto(11, peso: FontWeight.w800),
          unselectedLabelStyle: texto(11, peso: FontWeight.w600),
          items: [
            for (final p in pestanas)
              switch (p) {
                0 => const BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Inicio',
                ),
                1 => const BottomNavigationBarItem(
                  icon: Icon(Icons.assignment_outlined),
                  activeIcon: Icon(Icons.assignment),
                  label: 'Pedidos',
                ),
                2 => BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: enCamino > 0,
                    label: Text('$enCamino'),
                    backgroundColor: kCafe,
                    child: const Icon(Icons.factory_outlined),
                  ),
                  activeIcon: const Icon(Icons.factory),
                  label: 'Áreas',
                ),
                3 => BottomNavigationBarItem(
                  icon: Badge(
                    isLabelVisible: alertas > 0,
                    label: Text('$alertas'),
                    backgroundColor: kRojo,
                    child: const Icon(Icons.inventory_2_outlined),
                  ),
                  label: 'Inventario',
                ),
                4 => const BottomNavigationBarItem(
                  icon: Icon(Icons.insert_chart_outlined),
                  activeIcon: Icon(Icons.insert_chart),
                  label: 'Reporte',
                ),
                _ => const BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Cuenta',
                ),
              },
          ],
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, resultado) {
        if (didPop) return;
        atras();
      },
      child: Scaffold(
        appBar: encabezado(),
        body: centrado(
          RefreshIndicator(
            color: kCafe,
            onRefresh: refrescar,
            child: vistaDe(vistaSeleccionada),
          ),
        ),
        bottomNavigationBar: menuInferior(),
      ),
    );
  }
}