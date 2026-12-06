import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:proyectomuebleria/datos.dart';

// Paleta
const kFondo = Color(0xFFFAF3EE);
const kBeige = Color(0xFFE8D5C4);
const kBorde = Color(0xFFE2D4C7);
const kCafe = Color(0xFF7C5438);
const kTexto = Color(0xFF4A3626);
const kTextoSuave = Color(0xFF7A6555);
const kTarjeta = Color(0xFFFFFCF9);
const kRojo = Color(0xFFC8382B);
const kRojoFondo = Color(0xFFF5E1DC);
const kRojoBorde = Color(0xFFE8A59B);
const kVerde = Color(0xFF3E8E4F);

// Números: más oscuros y más gruesos para que se lean rápido en el taller
const kNumero = Color(0xFF4A2C17);
const kRojoNumero = Color(0xFFB3261A);
const kVerdeNumero = Color(0xFF2F7A42);

// Esquinas poco redondeadas: se ve más a herramienta de taller que a plantilla
const kRadio = 10.0;

// Color de cada mueble
Color colorDe(String nombre) => switch (nombre) {
  'Chocolate' => const Color(0xFF4B2E22),
  'Nogal' => const Color(0xFF8A5A2B),
  'Blanco' => const Color(0xFFFFFFFF),
  'Vino' => const Color(0xFF6F1D2B),
  'Rosa' => const Color(0xFFF08DB5),
  'Azul' => const Color(0xFF4DB3DA),
  _ => kCafe,
};

// Tipografías: una sola familia, sin serif decorativa
TextStyle titulo(double size, {Color color = kTexto}) => GoogleFonts.workSans(
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
  height: 1.15,
);

// Estilo para cifras y cantidades
TextStyle numero(double size, {Color color = kNumero}) => GoogleFonts.workSans(
  fontSize: size,
  fontWeight: FontWeight.w800,
  color: color,
  height: 1.1,
);

TextStyle texto(double size,
    {Color color = kTexto, FontWeight peso = FontWeight.w400}) =>
    GoogleFonts.workSans(fontSize: size, fontWeight: peso, color: color);

ThemeData temaApp() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: kFondo,
  colorScheme: ColorScheme.fromSeed(seedColor: kCafe, surface: kFondo),
  dividerColor: kBorde,
);

// Ancho máximo para que en la versión web no se estire todo
Widget centrado(Widget hijo, {double ancho = 720}) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: ancho),
    child: hijo,
  ),
);

BoxDecoration cuadro({Color color = kTarjeta, Color borde = kBorde}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(kRadio),
      border: Border.all(color: borde),
    );

Widget tarjeta(Widget hijo,
    {Color color = kTarjeta, double relleno = 16, Color borde = kBorde}) {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(relleno),
    decoration: cuadro(color: color, borde: borde),
    child: hijo,
  );
}

// Título de página + línea de apoyo
Widget encabezadoPagina(String t, String apoyo) => Padding(
  padding: const EdgeInsets.only(bottom: 18),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(t, style: titulo(26)),
      const SizedBox(height: 4),
      Text(apoyo, style: texto(14, color: kTextoSuave)),
    ],
  ),
);

// Título de sección con línea
Widget seccion(String titulo_) => Padding(
  padding: const EdgeInsets.only(top: 26, bottom: 12),
  child: Row(
    children: [
      Text(titulo_, style: texto(16, color: kCafe, peso: FontWeight.w800)),
      const SizedBox(width: 12),
      const Expanded(child: Divider(color: kBorde, height: 1, thickness: 1)),
    ],
  ),
);

InputDecoration decoracion(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: texto(15, color: kTextoSuave),
  counterText: '',
  filled: true,
  fillColor: kTarjeta,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: kBorde),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: kBorde),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: kCafe, width: 2),
  ),
);

Widget etiqueta(String txt, Widget campo_) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(txt, style: texto(13, color: kTextoSuave, peso: FontWeight.w700)),
    const SizedBox(height: 6),
    campo_,
  ],
);

Widget campo(String nombre,
    {String hint = '',
      TextEditingController? controlador,
      bool oculto = false,
      bool numerico = false,
      int? maximo}) {
  return etiqueta(
    nombre,
    TextField(
      controller: controlador,
      obscureText: oculto,
      maxLength: maximo,
      keyboardType: numerico ? TextInputType.number : TextInputType.text,
      style: texto(16, peso: FontWeight.w600),
      decoration: decoracion(hint),
    ),
  );
}

Widget campoFijo(String nombre, String valor) => etiqueta(
  nombre,
  Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: kBeige.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: kBorde),
    ),
    child: Text(valor, style: texto(16, peso: FontWeight.w600)),
  ),
);

Widget lista(String nombre, List<String> opciones, String valor,
    void Function(String) alCambiar) {
  return etiqueta(
    nombre,
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: kTarjeta,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kBorde),
      ),
      child: DropdownButton<String>(
        value: valor,
        isExpanded: true,
        underline: const SizedBox(),
        dropdownColor: kTarjeta,
        borderRadius: BorderRadius.circular(8),
        icon: const Icon(Icons.expand_more, color: kTextoSuave),
        style: texto(16, peso: FontWeight.w600),
        items: [
          for (final o in opciones)
            DropdownMenuItem(
                value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) {
          if (v != null) alCambiar(v);
        },
      ),
    ),
  );
}

// Contador con + y −. "paso" sirve para cantidades grandes (por ejemplo pies de madera)
Widget contador(String nombre, int valor, void Function(int) alCambiar,
    {int minimo = 0, int paso = 1}) {
  return etiqueta(
    nombre,
    Container(
      decoration: BoxDecoration(
        color: kTarjeta,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kBorde),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.remove, color: kCafe),
            onPressed: () =>
                alCambiar(valor - paso > minimo ? valor - paso : minimo),
          ),
          Expanded(
            child: Text('$valor',
                textAlign: TextAlign.center,
                style: numero(22)),
          ),
          IconButton(
            icon: const Icon(Icons.add, color: kCafe),
            onPressed: () => alCambiar(valor + paso),
          ),
        ],
      ),
    ),
  );
}

// Botón principal (relleno) o secundario (solo borde)
Widget boton(String txt, VoidCallback? alTocar,
    {bool relleno = true, IconData? icono}) {
  final contenido = Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (icono != null) ...[Icon(icono, size: 20), const SizedBox(width: 8)],
      Flexible(
        child: Text(txt,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
                fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    ],
  );
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const relleno_ = EdgeInsets.symmetric(vertical: 15, horizontal: 14);
  return SizedBox(
    width: double.infinity,
    child: relleno
        ? FilledButton(
      onPressed: alTocar,
      style: FilledButton.styleFrom(
        backgroundColor: kCafe,
        foregroundColor: Colors.white,
        disabledBackgroundColor: kBeige,
        disabledForegroundColor: kTextoSuave,
        padding: relleno_,
        shape: forma,
        textStyle: texto(16, peso: FontWeight.w700),
      ),
      child: contenido,
    )
        : OutlinedButton(
      onPressed: alTocar,
      style: OutlinedButton.styleFrom(
        foregroundColor: kCafe,
        side: BorderSide(color: alTocar == null ? kBorde : kCafe),
        padding: relleno_,
        shape: forma,
        textStyle: texto(16, peso: FontWeight.w700),
      ),
      child: contenido,
    ),
  );
}

// Etiqueta seleccionable. Con "color" muestra un cuadrito de ese color.
Widget chip(String txt, bool activo, VoidCallback alTocar, {Color? color}) {
  final conColor = color != null;
  return GestureDetector(
    onTap: alTocar,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: activo ? (conColor ? kTarjeta : kCafe) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: activo ? kCafe : kBorde,
          width: activo ? 1.8 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (conColor) ...[
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: kBorde),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            txt,
            style: texto(
              14,
              peso: activo ? FontWeight.w800 : FontWeight.w600,
              color: activo ? (conColor ? kTexto : Colors.white) : kTextoSuave,
            ),
          ),
        ],
      ),
    ),
  );
}

// Fila de chips con scroll horizontal
Widget filaChips(List<Widget> chips) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
    children: [
      for (final c in chips) Padding(padding: const EdgeInsets.only(right: 8), child: c),
    ],
  ),
);

// Etiqueta de la etapa en la que va un mueble
Widget etiquetaEtapa(int etapa) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: colorEtapa(etapa),
    borderRadius: BorderRadius.circular(6),
  ),
  child: Text(etapas[etapa], style: texto(12, peso: FontWeight.w800)),
);

// Fotos de los muebles
Widget foto(String ruta, double tam) => Container(
  width: tam,
  height: tam,
  padding: const EdgeInsets.all(4),
  decoration: BoxDecoration(
    color: kTarjeta,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: kBorde),
  ),
  child: Image.asset(
    ruta,
    fit: BoxFit.contain,
    errorBuilder: (_, __, ___) =>
    const Icon(Icons.chair_outlined, color: kTextoSuave),
  ),
);

Widget puntoColor(String nombre) => Container(
  width: 12,
  height: 12,
  decoration: BoxDecoration(
    color: colorDe(nombre),
    shape: BoxShape.circle,
    border: Border.all(color: kBorde),
  ),
);

Widget barra(double valor) => ClipRRect(
  borderRadius: BorderRadius.circular(4),
  child: LinearProgressIndicator(
    value: valor,
    minHeight: 6,
    backgroundColor: kBeige,
    color: kCafe,
  ),
);

void aviso(BuildContext context, String mensaje,
    {String? accion, VoidCallback? alAccion}) {
  final mensajero = ScaffoldMessenger.of(context);
  mensajero.hideCurrentSnackBar();
  mensajero.showSnackBar(
    SnackBar(
      content: Text(mensaje,
          style: texto(15, color: Colors.white, peso: FontWeight.w600)),
      backgroundColor: kCafe,
      behavior: SnackBarBehavior.floating,
      // Se quita sola a los 5 segundos (aunque tenga "Deshacer") o con la X
      duration: const Duration(seconds: 5),
      persist: false,
      showCloseIcon: true,
      closeIconColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      action: (accion != null && alAccion != null)
          ? SnackBarAction(
          label: accion, textColor: kBeige, onPressed: alAccion)
          : null,
    ),
  );
}

// Pregunta Sí / No. Regresa true si la persona confirma.
Future<bool> confirmar(BuildContext context, String titulo_, String mensaje,
    {String si = 'Sí', String no = 'Cancelar'}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kTarjeta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(titulo_, style: titulo(20)),
      content: Text(mensaje, style: texto(15, color: kTextoSuave)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(no, style: texto(15, color: kTextoSuave, peso: FontWeight.w700)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(si, style: texto(15, color: kCafe, peso: FontWeight.w800)),
        ),
      ],
    ),
  );
  return respuesta ?? false;
}
