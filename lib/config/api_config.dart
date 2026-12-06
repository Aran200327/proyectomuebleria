import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:proyectomuebleria/datos.dart';
import 'package:proyectomuebleria/features/inicio/pagina_inicio.dart';
import 'package:proyectomuebleria/tema.dart';

// ─────────────────────────────────────────────────────────────
// DIRECCIÓN DEL SERVIDOR (XAMPP en tu computadora)
//
//  • Emulador de Android Studio ........ http://10.0.2.2/api_flutterDiana
//  • Celular real (mismo wifi que la compu) ... http://IP_DE_TU_MAC/api_flutterDiana
//    (en la Mac: Ajustes del Sistema → Wi-Fi → Detalles → Dirección IP)
//  • Chrome / web en la misma compu .... http://localhost/api_flutterDiana
// ─────────────────────────────────────────────────────────────
// Ahora corre en Chrome (web) en la misma compu: localhost.
// Si usas el emulador cambia a 10.0.2.2; si usas un celular real, a la IP de tu Mac.
const String urlApi = 'http://localhost/api_flutterDiana';

class ApiError implements Exception {
  final String mensaje;
  ApiError(this.mensaje);
  @override
  String toString() => mensaje;
}

// La sesión ya no sirve (se venció o la base de datos se reinició)
class SesionVencida extends ApiError {
  SesionVencida() : super('Tu sesión se venció. Vuelve a entrar con tu PIN.');
}

class ResultadoMover {
  final int partidaId; // dónde quedaron las piezas que se movieron
  final int salidaId; // 0 si no fue una salida hacia adelante
  const ResultadoMover(this.partidaId, this.salidaId);
}

class Api {
  static String? _token;

  static Future<Map<String, dynamic>> _llamar(
      String archivo, {
        Map<String, dynamic>? cuerpo,
        Map<String, String>? consulta,
      }) async {
    var uri = Uri.parse('$urlApi/$archivo');
    if (consulta != null) uri = uri.replace(queryParameters: consulta);
    final cabeceras = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      if (_token != null) 'X-Token': _token!,
    };

    http.Response r;
    try {
      r = cuerpo == null
          ? await http
          .get(uri, headers: cabeceras)
          .timeout(const Duration(seconds: 12))
          : await http
          .post(uri, headers: cabeceras, body: jsonEncode(cuerpo))
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw ApiError(
          'No hay conexión con el servidor. Revisa que Apache y MySQL estén encendidos en XAMPP y la dirección en api.dart.');
    }

    Map<String, dynamic> datos;
    try {
      datos = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiError('El servidor respondió algo raro (código ${r.statusCode}). Revisa los archivos PHP.');
    }
    if (r.statusCode == 401 && archivo != 'login.php') {
      throw SesionVencida();
    }
    if (datos['ok'] != true) {
      throw ApiError(datos['error']?.toString() ?? 'Error desconocido');
    }
    return datos;
  }

  // ───── Cuentas y sesión ─────
  static Future<void> cargarCuentas() async {
    final d = await _llamar('cuentas.php');
    cuentas
      ..clear()
      ..addAll([
        for (final c in d['cuentas'] as List)
          Cuenta(c['nombre'] as String, c['rol'] as String,
              area: c['area'] as String?),
      ]);
  }

  static Future<void> login(String nombre, String pin) async {
    final d = await _llamar('login.php', cuerpo: {'nombre': nombre, 'pin': pin});
    _token = d['token'] as String;
  }

  static void cerrarSesion() => _token = null;

  // ───── Todo el estado de la app ─────
  static Future<void> cargar() async {
    final d = await _llamar('estado.php');
    semanaActual = d['semana'] as int;

    insumos
      ..clear()
      ..addAll([
        for (final i in d['inventarios'] as List)
          Insumo(i['id'] as int, i['nombre'] as String, i['area'] as String,
              i['cantidad'] as int, i['unidad'] as String, i['minimo'] as int),
      ]);

    movimientos
      ..clear()
      ..addAll([
        for (final m in d['movimientos'] as List)
          if (insumos.any((i) => i.id == m['inventario_id']))
            Movimiento(
              m['id'] as int,
              m['fecha'] as String,
              insumos.firstWhere((i) => i.id == m['inventario_id']),
              m['cantidad'] as int,
              m['quien'] as String,
              m['nota'] as String,
            ),
      ]);

    terminados
      ..clear()
      ..addAll([
        for (final t in d['terminados'] as List)
          Terminado(t['mueble'] as String, t['piezas'] as int, t['minimo'] as int),
      ]);

    trabajadores
      ..clear()
      ..addAll([
        for (final t in d['trabajadores'] as List)
          Trabajador(t['id'] as int, t['nombre'] as String, t['area'] as String),
      ]);

    salidas
      ..clear()
      ..addAll([
        for (final s in d['salidas'] as List)
          Salida(
            id: s['id'] as int,
            hora: s['hora'] as String,
            semana: s['semana'] as int,
            area: s['area'] as String,
            destino: s['destino'] as String,
            folio: s['folio'] as String,
            mueble: s['mueble'] as String,
            color: s['color'] as String,
            piezas: s['piezas'] as int,
            trabajador: s['trabajador'] as String,
            material: s['material'] as String,
            nota: s['nota'] as String,
            quien: s['quien'] as String,
          ),
      ]);

    avisos
      ..clear()
      ..addAll([
        for (final a in d['avisos'] as List)
          Aviso(a['id'] as int, a['hora'] as String, a['area'] as String,
              a['texto'] as String, a['recibido'] as bool),
      ]);

    pedidos
      ..clear()
      ..addAll([
        for (final p in d['pedidos'] as List)
          Pedido(
            p['folio'] as String,
            p['fecha'] as String,
            p['cliente'] as String,
            [
              for (final x in p['partidas'] as List)
                Partida(
                  buscarMueble(x['mueble'] as String),
                  x['color'] as String,
                  x['piezas'] as int,
                  etapa: x['etapa'] as int,
                  id: x['id'] as int,
                  urgente: x['urgente'] as bool,
                ),
            ],
            id: p['id'] as int,
            lote: p['lote'] as String,
            semana: p['semana'] as int,
            entrega: (p['entrega'] ?? 'Pendiente') as String,
            historial: [
              for (final h in p['historial'] as List)
                Cambio(h['hora'] as String, h['quien'] as String,
                    h['texto'] as String),
            ],
          ),
      ]);
  }

  // ───── Pedidos y muebles ─────
  static Future<String> crearPedido(
      String cliente, List<Partida> partidas) async {
    final d = await _llamar('pedido_crear.php', cuerpo: {
      'cliente': cliente,
      'partidas': [
        for (final x in partidas)
          {'mueble': x.mueble.nombre, 'color': x.color, 'piezas': x.piezas},
      ],
    });
    await cargar();
    return d['folio'] as String;
  }

  // Mueve un mueble (o solo una parte de sus piezas) a otra etapa.
  // Hacia adelante cuenta como salida y avisa al área que recibe.
  static Future<ResultadoMover> moverPartida(
      Partida x,
      int destino, {
        int? piezas,
        int? trabajadorId,
        String material = '',
        String nota = '',
      }) async {
    final d = await _llamar('partida_mover.php', cuerpo: {
      'partida_id': x.id,
      'destino': destino,
      if (piezas != null) 'piezas': piezas,
      if (trabajadorId != null) 'trabajador_id': trabajadorId,
      'material': material,
      'nota': nota,
    });
    await cargar();
    return ResultadoMover(d['partida_id'] as int, d['salida_id'] as int);
  }

  // Salida de un LOTE (mismo mueble y color) de un área a la siguiente.
  // El servidor reparte las piezas entre los pedidos; la encargada no los ve.
  static Future<int> moverLote(
      Lote l,
      int piezas, {
        int? trabajadorId,
        String material = '',
        String nota = '',
      }) async {
    final d = await _llamar('lote_mover.php', cuerpo: {
      'mueble': l.mueble.nombre,
      'color': l.color,
      'etapa': l.etapa,
      'piezas': piezas,
      if (trabajadorId != null) 'trabajador_id': trabajadorId,
      'material': material,
      'nota': nota,
    });
    await cargar();
    return d['salida_id'] as int;
  }

  // Deshace una salida: las piezas regresan al área de donde salieron
  static Future<void> deshacerSalida(int salidaId) async {
    await _llamar('salida_deshacer.php', cuerpo: {'salida_id': salidaId});
    await cargar();
  }

  // Busca una partida por id (después de recargar, los números cambian)
  static Partida? partidaPorId(int id) {
    for (final p in pedidos) {
      for (final x in p.partidas) {
        if (x.id == id) return x;
      }
    }
    return null;
  }

  // Pedido terminado: Pendiente -> En camino -> Entregado
  static Future<void> entregaPedido(Pedido p, String estado) async {
    await _llamar('pedido_entrega.php',
        cuerpo: {'pedido_id': p.id, 'estado': estado});
    await cargar();
  }

  // Solo la Administradora
  static Future<void> eliminarPedido(Pedido p) async {
    await _llamar('pedido_eliminar.php', cuerpo: {'pedido_id': p.id});
    await cargar();
  }

  // La lista es el pedido final: id 0 = mueble nuevo; los que faltan se quitan.
  static Future<void> editarPedido(Pedido p, String cliente,
      List<({int id, String mueble, String color, int piezas})> muebles) async {
    await _llamar('pedido_editar.php', cuerpo: {
      'pedido_id': p.id,
      'cliente': cliente,
      'partidas': [
        for (final m in muebles)
          {'id': m.id, 'mueble': m.mueble, 'color': m.color, 'piezas': m.piezas}
      ],
    });
    await cargar();
  }

  static Future<void> marcarUrgente(Partida x, bool urgente) async {
    await _llamar('partida_urgente.php',
        cuerpo: {'partida_id': x.id, 'urgente': urgente});
    await cargar();
  }

  static Future<void> avisoRecibido(Aviso a) async {
    await _llamar('aviso_recibido.php', cuerpo: {'aviso_id': a.id});
    await cargar();
  }

  static Future<void> crearTrabajador(String nombre, String area) async {
    await _llamar('trabajador_crear.php',
        cuerpo: {'nombre': nombre, 'area': area});
    await cargar();
  }

  // ───── Inventarios ─────
  static Future<void> movimientoInventario(
      Insumo i, int cantidad, String nota) async {
    await _llamar('inventario_mov.php', cuerpo: {
      'inventario_id': i.id,
      'cantidad': cantidad,
      'nota': nota,
    });
    await cargar();
  }

  static Future<void> anularMovimiento(Movimiento m) async {
    await _llamar('movimiento_anular.php', cuerpo: {'movimiento_id': m.id});
    await cargar();
  }

  static Future<void> ajustarTerminado(String mueble, int cantidad) async {
    await _llamar('terminado_ajustar.php',
        cuerpo: {'mueble': mueble, 'cantidad': cantidad});
    await cargar();
  }

  // ───── Cuentas ─────
  static Future<void> cambiarPin(String cuenta, String pin) async {
    await _llamar('pin_cambiar.php', cuerpo: {'cuenta': cuenta, 'pin': pin});
  }

  // ───── Reporte ─────
  static Future<Map<String, dynamic>> reporte(
      String desde, String hasta, String area) {
    return _llamar('reporte.php',
        consulta: {'desde': desde, 'hasta': hasta, 'area': area});
  }
}

// Corre una acción contra la API; si falla, muestra el motivo en un aviso
// y regresa null. Así las pantallas no repiten el try/catch.
Future<T?> intentar<T>(BuildContext context, Future<T> Function() accion) async {
  try {
    return await accion();
  } on SesionVencida catch (e) {
    if (context.mounted) volverAlLogin(context, e.mensaje);
  } on ApiError catch (e) {
    if (context.mounted) aviso(context, e.mensaje);
  } catch (_) {
    if (context.mounted) aviso(context, 'Algo salió mal. Intenta de nuevo.');
  }
  return null;
}

// Igual que intentar, pero para acciones que no regresan nada: true si salió bien
Future<bool> intentarOk(BuildContext context, Future<void> Function() accion) async {
  final r = await intentar<bool>(context, () async {
    await accion();
    return true;
  });
  return r ?? false;
}

// Regresa a "¿Quién eres?" cuando la sesión ya no es válida
void volverAlLogin(BuildContext context, String mensaje) {
  Api.cerrarSesion();
  aviso(context, mensaje);
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const PaginaInicio()),
        (_) => false,
  );
}