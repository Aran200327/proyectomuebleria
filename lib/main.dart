import 'package:flutter/material.dart';
import 'package:proyectomuebleria/config/api_config.dart';
import 'package:proyectomuebleria/features/inicio/pagina_inicio.dart';
import 'package:proyectomuebleria/tema.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mueblería Diana',
      theme: temaApp(),
      home: const Splash(),
    );
  }
}

// carganding
class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  String? error;

  @override
  void initState() {
    super.initState();
    conectar();
  }

  // Lee las cuentas desde la base de datos antes de mostrar "¿Quién eres?"
  Future<void> conectar() async {
    setState(() => error = null);
    try {
      // mínimo 2 segundos de logo, como antes
      await Future.wait([
        Api.cargarCuentas(),
        Future<void>.delayed(const Duration(seconds: 2)),
      ]);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PaginaInicio()),
      );
    } on ApiError catch (e) {
      if (mounted) setState(() => error = e.mensaje);
    } catch (_) {
      if (mounted) setState(() => error = 'No se pudo conectar con el servidor');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kFondo,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              //logo
              Image.asset('assets/img/logo.jpeg', height: 96),
              const SizedBox(height: 20),
              Text('Mueblería Diana', style: titulo(30, color: kCafe)),
              const SizedBox(height: 4),
              Text('Control de producción', style: texto(15, color: kTextoSuave)),
              const SizedBox(height: 40),
              if (error == null)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(color: kCafe, strokeWidth: 3),
                )
              else ...[
                Text(error!,
                    textAlign: TextAlign.center,
                    style: texto(14, color: kRojo, peso: FontWeight.w700)),
                const SizedBox(height: 16),
                boton('Reintentar', conectar, icono: Icons.refresh),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
