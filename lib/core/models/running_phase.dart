// Modelo y analizador de las instrucciones de una sesion de carrera.
//
// Las sesiones se describen en texto, con el formato:
//
//   "Anda 5 min. Corre 1.5 min - anda 2 min (x6). Anda 2 min. TOTAL: 22 min"
//
// El analizador lo convierte en una lista de bloques (calentamiento, series
// repetidas y enfriamiento) y en la secuencia plana de fases que consume el
// cronometro durante la carrera.

/// Tipo de actividad de una fase.
enum TipoActividad { andar, correr }

extension TipoActividadX on TipoActividad {
  String get etiqueta => this == TipoActividad.correr ? 'CARRERA' : 'ANDAR';
  String get verbo => this == TipoActividad.correr ? 'corre' : 'anda';
}

/// Papel de un bloque dentro de la sesion.
enum TipoBloque { calentamiento, principal, enfriamiento }

extension TipoBloqueX on TipoBloque {
  String get titulo => switch (this) {
        TipoBloque.calentamiento => 'Calentamiento',
        TipoBloque.principal => 'Bloque principal',
        TipoBloque.enfriamiento => 'Enfriamiento',
      };
}

/// Una fase concreta: andar o correr durante un tiempo determinado.
class RunningPhase {
  final TipoActividad tipo;
  final int durationSeconds;

  const RunningPhase({required this.tipo, required this.durationSeconds});

  /// Compatibilidad con el codigo que espera la actividad como texto.
  String get activity => tipo.verbo;

  int get totalSeconds => durationSeconds;

  /// "5 min" o "1:30" cuando no son minutos enteros.
  String get formattedTime {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return s == 0 ? '$m min' : '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Texto que se lee por voz y se muestra en pantalla.
  String get description => '${tipo.verbo == 'corre' ? 'Corre' : 'Anda'} '
      '$formattedTime';

  @override
  String toString() => description;
}

/// Un bloque de la sesion. Si [repeticiones] es mayor que uno, las fases se
/// repiten ese numero de veces seguidas.
class BloqueSesion {
  final TipoBloque tipo;
  final int repeticiones;
  final List<RunningPhase> fases;

  const BloqueSesion({
    required this.tipo,
    required this.fases,
    this.repeticiones = 1,
  });

  int get duracionSegundos =>
      fases.fold<int>(0, (t, f) => t + f.durationSeconds) * repeticiones;
}

/// Sesion completa ya analizada.
class RunningInstructions {
  final List<BloqueSesion> bloques;
  final List<RunningPhase> phases;
  final int totalDurationSeconds;
  final String rawInstructions;

  const RunningInstructions({
    required this.bloques,
    required this.phases,
    required this.totalDurationSeconds,
    required this.rawInstructions,
  });

  bool get vacia => phases.isEmpty;

  /// Resumen de una linea: "5 min andando · 6x (1 min + 2 min) · 2 min andando".
  String get resumenCorto {
    if (bloques.isEmpty) return rawInstructions;
    return bloques.map((b) {
      final fases = b.fases
          .map((f) => '${f.formattedTime} '
              '${f.tipo == TipoActividad.correr ? "corriendo" : "andando"}')
          .join(' + ');
      return b.repeticiones > 1 ? '${b.repeticiones}x ($fases)' : fases;
    }).join(' · ');
  }

  /// Minutos totales redondeados, para mostrarlos junto al titulo.
  int get minutosTotales => (totalDurationSeconds / 60).round();

  /// Fase que corresponde al segundo indicado desde el inicio.
  RunningPhase? getPhaseAtTime(int elapsedSeconds) {
    var inicio = 0;
    for (final f in phases) {
      if (elapsedSeconds >= inicio &&
          elapsedSeconds < inicio + f.durationSeconds) {
        return f;
      }
      inicio += f.durationSeconds;
    }
    return null;
  }

  /// Indice de la fase en curso, o -1 si la sesion ya ha terminado.
  int indiceEnTiempo(int elapsedSeconds) {
    var inicio = 0;
    for (var i = 0; i < phases.length; i++) {
      if (elapsedSeconds >= inicio &&
          elapsedSeconds < inicio + phases[i].durationSeconds) {
        return i;
      }
      inicio += phases[i].durationSeconds;
    }
    return -1;
  }

  /// Segundos que quedan de la fase en curso.
  int getRemainingTimeInPhase(int elapsedSeconds) {
    var inicio = 0;
    for (final f in phases) {
      if (elapsedSeconds >= inicio &&
          elapsedSeconds < inicio + f.durationSeconds) {
        return inicio + f.durationSeconds - elapsedSeconds;
      }
      inicio += f.durationSeconds;
    }
    return 0;
  }

  /// Segundos transcurridos dentro de la fase en curso.
  int transcurridoEnFase(int elapsedSeconds) {
    var inicio = 0;
    for (final f in phases) {
      if (elapsedSeconds >= inicio &&
          elapsedSeconds < inicio + f.durationSeconds) {
        return elapsedSeconds - inicio;
      }
      inicio += f.durationSeconds;
    }
    return 0;
  }

  /// Fase siguiente a la que se esta ejecutando, o null si es la ultima.
  RunningPhase? siguienteFase(int elapsedSeconds) {
    final i = indiceEnTiempo(elapsedSeconds);
    if (i < 0 || i + 1 >= phases.length) return null;
    return phases[i + 1];
  }
}

/// Convierte el texto de una sesion en bloques y fases.
///
/// El texto se separa por puntos, pero solo por los que actuan como
/// separador de frase: un punto entre digitos, como en "1.5 min", forma
/// parte del numero y no debe partir nada. Ese era el motivo de que las
/// sesiones con minutos decimales se analizaran mal.
class RunningInstructionsParser {
  static final _separadorFrase = RegExp(r'\.(?!\d)');
  static final _repeticiones = RegExp(r'[(\[]\s*[x×]\s*(\d+)\s*[)\]]');
  static final _actividad =
      RegExp(r'(anda|corre)\s+(\d+(?:[.,]\d+)?)\s*min', caseSensitive: false);

  static RunningInstructions parse(String instructions) {
    final bloques = <BloqueSesion>[];

    final frases = instructions
        .split(_separadorFrase)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && !s.toUpperCase().startsWith('TOTAL'))
        .toList();

    for (var i = 0; i < frases.length; i++) {
      final frase = frases[i];

      final rep = _repeticiones.firstMatch(frase);
      final veces = rep != null ? int.parse(rep.group(1)!) : 1;

      final fases = _fasesDe(frase);
      if (fases.isEmpty) continue;

      bloques.add(BloqueSesion(
        tipo: _tipoDe(i, frases.length, fases, veces),
        repeticiones: veces,
        fases: fases,
      ));
    }

    // Secuencia plana que consume el cronometro.
    final phases = <RunningPhase>[];
    for (final b in bloques) {
      for (var r = 0; r < b.repeticiones; r++) {
        phases.addAll(b.fases);
      }
    }

    return RunningInstructions(
      bloques: bloques,
      phases: phases,
      totalDurationSeconds:
          phases.fold<int>(0, (t, f) => t + f.durationSeconds),
      rawInstructions: instructions,
    );
  }

  /// El primer bloque es calentamiento y el ultimo enfriamiento, siempre que
  /// sean de andar; el resto es trabajo principal.
  static TipoBloque _tipoDe(
      int indice, int total, List<RunningPhase> fases, int veces) {
    final soloAndar =
        veces == 1 && fases.every((f) => f.tipo == TipoActividad.andar);
    if (indice == 0 && soloAndar) return TipoBloque.calentamiento;
    if (indice == total - 1 && soloAndar) return TipoBloque.enfriamiento;
    return TipoBloque.principal;
  }

  static List<RunningPhase> _fasesDe(String frase) {
    final limpia = frase.replaceAll(_repeticiones, ' ');
    return _actividad.allMatches(limpia).map((m) {
      final tipo = m.group(1)!.toLowerCase() == 'corre'
          ? TipoActividad.correr
          : TipoActividad.andar;
      final minutos = double.parse(m.group(2)!.replaceAll(',', '.'));
      return RunningPhase(
        tipo: tipo,
        durationSeconds: (minutos * 60).round(),
      );
    }).toList();
  }
}
