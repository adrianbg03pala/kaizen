// Estado editable de una serie mientras se entrena: los controladores de
// peso y repeticiones y la marca de completada.

import 'package:flutter/material.dart';

class SerieEnCurso {
  final TextEditingController peso;
  final TextEditingController reps;
  bool hecha;

  SerieEnCurso({String peso = '', String reps = ''})
      : peso = TextEditingController(text: peso),
        reps = TextEditingController(text: reps),
        hecha = false;

  double get pesoNum =>
      double.tryParse(peso.text.replaceAll(',', '.')) ?? 0;
  int get repsNum => int.tryParse(reps.text) ?? 0;
  bool get valida => repsNum > 0;

  void dispose() {
    peso.dispose();
    reps.dispose();
  }
}
