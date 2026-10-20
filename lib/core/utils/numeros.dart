// Formato de numeros para mostrar en pantalla.
//
// Dart escribe los decimales con punto, que es la convencion inglesa. La
// aplicacion esta en espanol, donde el separador decimal es la coma, asi que
// todo numero que llegue a la interfaz pasa por aqui.
//
// IMPORTANTE: esto es solo para mostrar. Los campos de texto donde el usuario
// escribe un peso o unos gramos siguen rellenandose con punto, porque su
// contenido se vuelve a leer con double.parse, que no entiende la coma. Si
// algun dia se admite la coma en la entrada, hara falta normalizarla antes de
// parsear, no cambiar el formato de salida.

class Numeros {
  /// Numero con [decimales] cifras decimales y coma como separador.
  ///
  ///   Numeros.dec(80.0, 1)   -> "80,0"
  ///   Numeros.dec(-0.345, 2) -> "-0,35"
  static String dec(num valor, int decimales) =>
      valor.toStringAsFixed(decimales).replaceAll('.', ',');

  /// Como [dec], pero quita los decimales cuando el numero es entero.
  ///
  ///   Numeros.limpio(60.0, 1) -> "60"
  ///   Numeros.limpio(62.5, 1) -> "62,5"
  static String limpio(num valor, int decimales) =>
      valor == valor.roundToDouble()
          ? valor.toStringAsFixed(0)
          : dec(valor, decimales);
}
