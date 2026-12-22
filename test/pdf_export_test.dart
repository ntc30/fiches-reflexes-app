import 'dart:convert';
import 'package:fiches_reflexes/fiche_service.dart';
import 'package:fiches_reflexes/pdf_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildFichePdfBytes generates a valid non-empty PDF document', () async {
    const md = '''
# 🛑 Harcèlement : Le silence protège les harceleurs

> 💡 **La parole protège les victimes.**

---

## 📽️ Vidéo de sensibilisation

[▶️ Visionner la vidéo](videos/harcelement.mp4)

## 🚨 En parler, c'est déjà agir !

| Contact | Rôle |
|---|---|
| **3018** | Harcèlement et cyberharcèlement<br>Gratuit 7j/7 |
| **119** | Enfance en danger |
''';
    final bytes = await buildFichePdfBytes(
      fiche: const Fiche('fiches/Harcelement.md'),
      title: 'Harcèlement',
      markdown: md,
      updatedDate: '22/12/2026',
    );
    expect(bytes.length, greaterThan(1000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}
