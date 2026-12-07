import 'package:flutter_test/flutter_test.dart';
import 'package:lumora_walls/models/experience_config.dart';
void main(){
 test('parses themes fonts and app styles',(){
  const s='''{"defaultThemeId":"ocean","defaultFontId":"manrope","defaultStyleId":"glass","themes":[{"id":"ocean","name":"Deep Ocean","primary":"#46C5C5","accent":"#9DE6DA","background":"#06151C","surface":"#0D2530","surfaceVariant":"#173743"}],"fonts":[{"id":"manrope","name":"Manrope","family":"Manrope","sourceUrl":"https://example.com/manrope.ttf"}],"styles":[{"id":"glass","name":"Glass Panels","cardRadius":28,"tileStyle":"glass"}]}''';
  final c=ExperienceConfig.fromRawJson(s);
  expect(c.defaultThemeId,'ocean'); expect(c.themeById('ocean').name,'Deep Ocean');
  expect(c.fontById('manrope').sourceUrl,'https://example.com/manrope.ttf');
  expect(c.styleById('glass').tileStyle,'glass'); expect(c.styleById('glass').cardRadius,28);
 });
 test('defaults missing config lists safely',(){
  final c=ExperienceConfig.fromRawJson('{}');
  expect(c.themes,isNotEmpty); expect(c.fonts,isNotEmpty); expect(c.styles,isNotEmpty);
 });
}
