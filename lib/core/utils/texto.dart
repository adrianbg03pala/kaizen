// Utilidades de comparacion de texto en castellano.
//
// Se usan para emparejar lo que el usuario escribe, o el nombre de un
// ingrediente del catalogo, con los nombres de producto de Open Food Facts.
// Esos nombres los introducen personas distintas sin criterio comun: unos
// llevan tildes y otros no, unos van en singular y otros en plural.

/// Minusculas y sin tildes, para comparar sin depender de como se escribio.
///
///     normalizar('Aceite de Oliva Virgen') == 'aceite de oliva virgen'
///     normalizar('Melocotón')              == 'melocoton'
String normalizar(String s) {
  var t = s.toLowerCase();
  const acentos = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  acentos.forEach((a, b) => t = t.replaceAll(a, b));
  return t;
}

/// Palabras que no aportan nada al comparar nombres de alimentos.
const palabrasVacias = {
  'de', 'del', 'la', 'el', 'los', 'las', 'con', 'sin', 'y', 'a', 'al',
  'en', 'para', 'fresco', 'fresca', 'natural',
};

/// Singular aproximado del castellano.
///
/// No pretende ser correcto en todos los casos: basta con que "huevos" y
/// "huevo" se consideren la misma palabra al comparar.
String singular(String palabra) {
  if (palabra.length > 4 && palabra.endsWith('es')) {
    return palabra.substring(0, palabra.length - 2);
  }
  if (palabra.length > 3 && palabra.endsWith('s')) {
    return palabra.substring(0, palabra.length - 1);
  }
  return palabra;
}

/// Palabras con contenido de un texto, normalizadas y en singular.
///
///     palabrasClave('Copos de avena')  == ['copo', 'avena']
///     palabrasClave('Aceite de oliva') == ['aceite', 'oliva']
List<String> palabrasClave(String texto) {
  return normalizar(texto)
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.length > 2 && !palabrasVacias.contains(w))
      .map(singular)
      .toList();
}
