import 'package:flutter/material.dart';

//CATALOGO
class Mueble {
  final String nombre;
  final String linea;
  final String foto;
  final bool infantil;
  const Mueble(this.nombre, this.linea, this.foto, {this.infantil = false});

  String get ruta => 'assets/img/$foto.jpg';
}

const catalogo = [
  Mueble('Hidalgo Normal', 'Diana', 'hidalgo_normal'),
  Mueble('Cómoda Diana', 'Diana', 'comoda_diana'),
  Mueble('Gemelo Diana', 'Diana', 'gemelo_diana'),
  Mueble('Alacena Mayleth', 'Diana', 'alacena_mayleth'),
  Mueble('Zapatero Diana', 'Diana', 'zapatero_diana'),
  Mueble('Ropero AVI con maleta', 'Diana', 'ropero_avi'),
  Mueble('Centro de entretenimiento', 'Diana', 'centro_entretenimiento'),
  Mueble('King Kong 3P con maleta', 'Diana', 'king_kong_3p'),
  Mueble('Cajonera 5 cajones', 'Diana', 'cajonera_5'),
  Mueble('Cajonera 10 cajones', 'Diana', 'cajonera_10'),
  Mueble('Tocador Vanity Diana', 'Diana', 'tocador_vanity'),
  Mueble('Tocador Luna Larga', 'Diana', 'tocador_luna_larga'),
  Mueble('Zapatero Diana infantil', 'Diana', 'zapatero_infantil', infantil: true),
  Mueble('Cómoda infantil', 'Diana', 'comoda_infantil', infantil: true),
  Mueble('Cómoda cajonera infantil', 'Diana', 'comoda_cajonera_infantil', infantil: true),
  Mueble('Juvenil infantil', 'Diana', 'juvenil_infantil', infantil: true),
  Mueble('Hidalgo Luna Oculta', 'Tradicional', 'hidalgo_luna_oculta'),
  Mueble('Sabanero', 'Tradicional', 'sabanero'),
  Mueble('Maletero 6 cajones', 'Tradicional', 'maletero_6'),
  Mueble('Buró', 'Tradicional', 'buro'),
  Mueble('Comedor silla tapizada', 'Tradicional', 'comedor'),
  Mueble('Cocina integral', 'Tradicional', 'cocina_integral'),
];

const coloresAdulto = ['Chocolate', 'Nogal', 'Blanco', 'Vino'];
const coloresInfantil = ['Rosa', 'Azul'];

// Si en la base de datos hay un mueble que no está en el catálogo, no truena
Mueble buscarMueble(String nombre) => catalogo.firstWhere(
      (m) => m.nombre == nombre,
  orElse: () => Mueble(nombre, 'Otro', 'sin_foto'),
);

// Fecha de hoy tomada del teléfono (ya no está escrita a mano)
String get hoy {
  final n = DateTime.now();
  String d(int v) => v.toString().padLeft(2, '0');
  return '${d(n.day)}/${d(n.month)}/${n.year}';
}

String get hoyLargo {
  const meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
  ];
  final n = DateTime.now();
  return '${n.day} de ${meses[n.month - 1]} de ${n.year}';
}

// Hora para el historial (dd/mm hh:mm)
String ahora() {
  final n = DateTime.now();
  String d(int v) => v.toString().padLeft(2, '0');
  return '${d(n.day)}/${d(n.month)} ${d(n.hour)}:${d(n.minute)}';
}

// AREAS (las del pizarrón: qué reciben y qué sacan)
class Area {
  final String nombre;
  final String recibe; // lo que le llega
  final String sale; // lo que entrega
  final String unidadEntra;
  final String unidadSale;
  final String nota;
  final IconData icono;
  final Color color;
  final int paso; // de cuánto en cuánto sube el contador
  const Area({
    required this.nombre,
    required this.recibe,
    required this.sale,
    required this.unidadEntra,
    required this.unidadSale,
    required this.nota,
    required this.icono,
    required this.color,
    this.paso = 1,
  });

  // Solo tiene sentido restar "salen" a "entran" si cuentan lo mismo
  bool get comparable => unidadEntra == unidadSale;
}

const listaAreas = [
  Area(
    nombre: 'Maquilado',
    recibe: 'Pies de madera',
    sale: 'Maquilas',
    unidadEntra: 'pies',
    unidadSale: 'maquilas',
    nota: 'Aquí se maquila la madera',
    icono: Icons.carpenter,
    color: Color(0xFFD9B58A),
    paso: 10,
  ),
  Area(
    nombre: 'Triplay y MDF',
    recibe: 'Hojas',
    sale: 'Mueble',
    unidadEntra: 'hojas',
    unidadSale: 'muebles',
    nota: 'Logística avisa cuando se recogen las hojas',
    icono: Icons.layers_outlined,
    color: Color(0xFFDCCFA6),
  ),
  Area(
    nombre: 'Armado',
    recibe: 'Maquila, triplay y MDF',
    sale: 'Muebles',
    unidadEntra: 'muebles',
    unidadSale: 'muebles',
    nota: 'Se asigna el lote al área, no a una persona',
    icono: Icons.construction,
    color: Color(0xFFEFCB9B),
  ),
  Area(
    nombre: 'Entintado',
    recibe: 'Muebles',
    sale: 'Muebles base agua',
    unidadEntra: 'muebles',
    unidadSale: 'muebles',
    nota: 'Base agua',
    icono: Icons.water_drop_outlined,
    color: Color(0xFFB0DAEB),
  ),
  Area(
    nombre: 'Pintado',
    recibe: 'Muebles base agua',
    sale: 'Muebles de tono',
    unidadEntra: 'muebles',
    unidadSale: 'muebles',
    nota: 'Tono blanco o laca',
    icono: Icons.format_paint_outlined,
    color: Color(0xFFB5DBBD),
  ),
  Area(
    nombre: 'Acabados',
    recibe: 'Muebles de tono',
    sale: 'Listos para entregar',
    unidadEntra: 'muebles',
    unidadSale: 'muebles',
    nota: 'Cerrajes, lunas y embalaje',
    icono: Icons.handyman_outlined,
    color: Color(0xFFF4C6DB),
  ),
];

final areas = [for (final a in listaAreas) a.nombre];

// Etapas de un mueble: una por área y al final el almacén (producto terminado)
final etapas = [...areas, 'Almacén'];
int get etapaListo => etapas.length - 1;

Color colorEtapa(int e) =>
    e < listaAreas.length ? listaAreas[e].color : const Color(0xFFBFDDBF);

Area areaPorNombre(String nombre) =>
    listaAreas.firstWhere((a) => a.nombre == nombre);

// CUENTAS
// Los nombres de rol son los que se guardan en la base de datos.
const rolAdmin = 'Administradora';
const rolSupervisora = 'Supervisora';
const rolEncargado = 'Encargado de área';

class Cuenta {
  final String nombre;
  final String rol;
  final String? area; // solo las encargadas de área
  Cuenta(this.nombre, this.rol, {this.area});
}

// Se llena desde la base de datos (Api.cargarCuentas)
final cuentas = <Cuenta>[];

Cuenta cuentaDe(String nombre) => cuentas.firstWhere((c) => c.nombre == nombre);

bool esDuena(String n) => cuentaDe(n).rol == rolAdmin;
bool esLogistica(String n) => cuentaDe(n).rol == rolSupervisora;

// Permisos (la API los vuelve a revisar, esto solo esconde botones)
bool puedeReportes(String n) => esDuena(n) || esLogistica(n);
bool puedeCambiarPines(String n) => esDuena(n);
// Editar y eliminar pedidos: solo Esthefany (la dueña)
bool puedeEditarPedidos(String n) => esDuena(n);
bool puedeCrearPedidos(String n) => esDuena(n) || esLogistica(n);

bool puedeEditarArea(String n, String area) {
  final c = cuentaDe(n);
  return c.rol != rolEncargado || c.area == area;
}

// Un mueble lo mueve quien tiene el área donde está ahora
bool puedeMoverPartida(String n, Partida x) => x.etapa == etapaListo
    ? puedeCrearPedidos(n)
    : puedeEditarArea(n, etapas[x.etapa]);

// PEDIDOS Y LOTES
// Un pedido tiene varios muebles (partidas). Cada partida lleva su propio
// color y avanza por las áreas por separado. Un lote se puede partir:
// salen 20 de 50 y los otros 30 siguen en el área.
class Partida {
  final int id;
  final Mueble mueble;
  final String color;
  int piezas;
  int etapa;
  bool urgente;
  Partida(this.mueble, this.color, this.piezas,
      {this.etapa = 0, this.id = 0, this.urgente = false});
}

class Cambio {
  final String hora;
  final String quien;
  final String texto;
  const Cambio(this.hora, this.quien, this.texto);
}

class Pedido {
  final int id;
  final String folio;
  final String fecha; // aaaa-mm-dd
  final String cliente;
  final String lote;
  final int semana;
  final String entrega; // Pendiente, En camino o Entregado
  final List<Partida> partidas;
  final List<Cambio> historial;
  Pedido(this.folio, this.fecha, this.cliente, this.partidas,
      {this.id = 0,
        this.lote = '',
        this.semana = 0,
        this.entrega = 'Pendiente',
        List<Cambio>? historial})
      : historial = historial ?? [];

  int get piezas => partidas.fold(0, (s, p) => s + p.piezas);
  bool get terminado => partidas.every((p) => p.etapa == etapaListo);
  bool get urgente => partidas.any((p) => p.urgente && p.etapa != etapaListo);

  // La etapa más atrasada del pedido
  int get etapaMinima => partidas.isEmpty
      ? 0
      : partidas.map((p) => p.etapa).reduce((a, b) => a < b ? a : b);
}

// TRABAJADORES (opcionales al registrar una salida; sirven para el reporte)
class Trabajador {
  final int id;
  final String nombre;
  final String area;
  const Trabajador(this.id, this.nombre, this.area);
}

// SALIDAS DE ÁREA: lo que cada área entrega a la siguiente, con sus notas
class Salida {
  final int id;
  final String hora;
  final int semana;
  final String area;
  final String destino;
  final String folio;
  final String mueble;
  final String color;
  final int piezas;
  final String trabajador;
  final String material;
  final String nota;
  final String quien;
  const Salida({
    required this.id,
    required this.hora,
    required this.semana,
    required this.area,
    required this.destino,
    required this.folio,
    required this.mueble,
    required this.color,
    required this.piezas,
    required this.trabajador,
    required this.material,
    required this.nota,
    required this.quien,
  });
}

// AVISOS "ya va en camino"
class Aviso {
  final int id;
  final String hora;
  final String area; // área que recibe
  final String texto;
  bool recibido;
  Aviso(this.id, this.hora, this.area, this.texto, this.recibido);
}

//INVENTARIOS 1 a 4: materiales
class Insumo {
  final int id;
  final String nombre;
  final String area;
  int cantidad;
  final String unidad;
  final int minimo;
  Insumo(this.id, this.nombre, this.area, this.cantidad, this.unidad, this.minimo);
  bool get bajo => cantidad < minimo;
  int get paso => unidad == 'pies' ? 10 : 1;
}

//INVENTARIO 5: producto terminado en almacén
class Terminado {
  final String mueble;
  final int piezas;
  final int minimo;
  const Terminado(this.mueble, this.piezas, this.minimo);
}

//ENTRADAS Y SALIDAS DE MATERIAL (libro diario)
class Movimiento {
  final int id;
  final String fecha;
  final Insumo insumo;
  final int cantidad; // positivo = entrada, negativo = salida
  final String encargada;
  final String nota;
  const Movimiento(this.id, this.fecha, this.insumo, this.cantidad,
      this.encargada, [this.nota = '']);
}

// ───────── Datos que llegan de la base de datos (los llena api.dart) ─────────
final pedidos = <Pedido>[];
final trabajadores = <Trabajador>[];
final salidas = <Salida>[];
final avisos = <Aviso>[];
final insumos = <Insumo>[];
final movimientos = <Movimiento>[];
final terminados = <Terminado>[];
int semanaActual = 0;

List<Trabajador> trabajadoresDe(String area) =>
    trabajadores.where((t) => t.area == area).toList();

// EXISTENCIA de un mueble en un área: todas las piezas del mismo modelo que hay en esa
// etapa, sin importar de qué pedido ni de qué color son. Así trabajan las áreas:
// ellas solo saben "hay 12 Hidalgos". Los pedidos se separan hasta llegar a Almacén.
class Lote {
  final Mueble mueble;
  final String color; // siempre vacío en las áreas
  final int etapa;
  int piezas;
  bool urgente;
  Lote(this.mueble, this.color, this.etapa, this.piezas, this.urgente);
  String get nombre => mueble.nombre;
}

List<Lote> lotesEn(int etapa) {
  final mapa = <String, Lote>{};
  for (final p in pedidos) {
    for (final x in p.partidas.where((x) => x.etapa == etapa)) {
      final l = mapa.putIfAbsent(
          x.mueble.nombre, () => Lote(x.mueble, '', etapa, 0, false));
      l.piezas += x.piezas;
      if (x.urgente) l.urgente = true;
    }
  }
  final r = mapa.values.toList();
  r.sort((a, b) => (b.urgente ? 1 : 0).compareTo(a.urgente ? 1 : 0));
  return r;
}

bool esEncargado(String n) => cuentaDe(n).rol == rolEncargado;

// Áreas que puede ver una cuenta: la encargada solo ve la suya
List<int> areasVisibles(String n) {
  final c = cuentaDe(n);
  if (c.rol != rolEncargado) return [for (int i = 0; i < areas.length; i++) i];
  return [areas.indexOf(c.area!)];
}

// Muebles que están ahora en una etapa, los urgentes primero
List<(Pedido, Partida)> partidasEn(int etapa) {
  final r = <(Pedido, Partida)>[
    for (final p in pedidos)
      for (final x in p.partidas.where((x) => x.etapa == etapa)) (p, x),
  ];
  r.sort((a, b) => (b.$2.urgente ? 1 : 0).compareTo(a.$2.urgente ? 1 : 0));
  return r;
}

int piezasEn(int etapa) =>
    partidasEn(etapa).fold(0, (s, par) => s + par.$2.piezas);

// Salidas de un área (lo que ella mandó a la siguiente)
List<Salida> salidasDe(String area) =>
    salidas.where((s) => s.area == area).toList();

// Lo que recibió / entregó un área en la semana actual
int recibidasSemana(String area) => salidas
    .where((s) => s.destino == area && s.semana == semanaActual)
    .fold(0, (s, x) => s + x.piezas);

int entregadasSemana(String area) => salidas
    .where((s) => s.area == area && s.semana == semanaActual)
    .fold(0, (s, x) => s + x.piezas);

// Avisos que le tocan a una cuenta: cada área ve los suyos; la
// administradora y la supervisora ven todos
List<Aviso> avisosPara(String nombre) {
  final c = cuentaDe(nombre);
  if (c.rol != rolEncargado) return List.of(avisos);
  return avisos.where((a) => a.area == c.area).toList();
}

int avisosPendientes(String nombre) {
  final c = cuentaDe(nombre);
  if (c.rol == rolAdmin) return 0;
  return avisosPara(nombre).where((a) => !a.recibido).length;
}
