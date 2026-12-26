import 'package:diatar_app/src/services/zsolozsma_decode_breviar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final separator in ['_', '-']) {
    test('decodes prayer sections with tts$separator* classes', () {
      final slides = ZsolozsmaBreviarDecoder().decode('''
        <div class="nav"><p class="strong">Navigation</p></div>
        <div class="tts${separator}heading"><p>Prayer title</p></div>
        <div class="respons">
          <p class="respV">Opening <span class="tts${separator}pause">*</span></p>
          <p class="respF">Response</p>
        </div>
        <div class="hymn"><p class="first">Hymn line</p></div>
        <p class="section-title">KÖNYÖRGÉS</p>
        <div class="ending"><p class="strong">Prayer text</p></div>
        <div class="tts${separator}section"></div>
        <div class="psalm"><p class="verse start first">Psalm line</p></div>
        <p class="strong">Final text</p>
      ''');

      expect(slides.map((slide) => slide.title), [
        'Responsorium',
        'Himnusz/1',
        'Konyorges',
        'Zsoltar/1',
        'Ima',
      ]);
      expect(slides.expand((slide) => slide.lines), [
        'V: Opening',
        'F: Response',
        'Hymn line',
        'Prayer text',
        'Psalm line',
        'Final text',
      ]);
    });
  }
}
