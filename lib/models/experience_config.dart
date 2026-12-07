import 'dart:convert';
import 'package:flutter/material.dart';
class ExperienceConfig {
 const ExperienceConfig({required this.themes,required this.fonts,required this.styles,required this.defaultThemeId,required this.defaultFontId,required this.defaultStyleId,this.updatedAt});
 final List<ThemePreset> themes; final List<FontPreset> fonts; final List<AppStylePreset> styles;
 final String defaultThemeId,defaultFontId,defaultStyleId; final String? updatedAt;
 factory ExperienceConfig.defaults()=>const ExperienceConfig(
  defaultThemeId:'midnight',defaultFontId:'system',defaultStyleId:'rounded',
  themes:[
   ThemePreset(id:'midnight',name:'Midnight',primary:Color(0xFF9B7CFF),accent:Color(0xFF78D8CE),background:Color(0xFF090B16),surface:Color(0xFF15182A),surfaceVariant:Color(0xFF24213B)),
   ThemePreset(id:'ocean',name:'Deep Ocean',primary:Color(0xFF46C5C5),accent:Color(0xFF9DE6DA),background:Color(0xFF06151C),surface:Color(0xFF0D2530),surfaceVariant:Color(0xFF173743)),
   ThemePreset(id:'ember',name:'Ember Glow',primary:Color(0xFFFF9A70),accent:Color(0xFFF5C87D),background:Color(0xFF170E15),surface:Color(0xFF291922),surfaceVariant:Color(0xFF3A2430)),
  ],
  fonts:[FontPreset(id:'system',name:'System Sans',family:'Roboto')],
  styles:[
   AppStylePreset(id:'rounded',name:'Soft Rounded',cardRadius:22,tileStyle:'solid'),
   AppStylePreset(id:'glass',name:'Glass Panels',cardRadius:28,tileStyle:'glass'),
   AppStylePreset(id:'minimal',name:'Clean Minimal',cardRadius:10,tileStyle:'minimal'),
  ],
 );
 factory ExperienceConfig.fromRawJson(String source) {
  final decoded=jsonDecode(source);
  if(decoded is! Map<String,dynamic>)throw const FormatException('Experience configuration must be a JSON object.');
  final defaults=ExperienceConfig.defaults();
  final themes=(decoded['themes'] as List<dynamic>? ?? const []).whereType<Map<String,dynamic>>().map(ThemePreset.fromJson).where((e)=>e.id.isNotEmpty).toList();
  final fonts=(decoded['fonts'] as List<dynamic>? ?? const []).whereType<Map<String,dynamic>>().map(FontPreset.fromJson).where((e)=>e.id.isNotEmpty&&e.family.isNotEmpty).toList();
  final styles=(decoded['styles'] as List<dynamic>? ?? const []).whereType<Map<String,dynamic>>().map(AppStylePreset.fromJson).where((e)=>e.id.isNotEmpty).toList();
  final ts=themes.isEmpty?defaults.themes:themes, fs=fonts.isEmpty?defaults.fonts:fonts, ss=styles.isEmpty?defaults.styles:styles;
  return ExperienceConfig(
   themes:ts,fonts:fs,styles:ss,
   defaultThemeId:_validId(decoded['defaultThemeId']?.toString(),ts.map((e)=>e.id).toList()),
   defaultFontId:_validId(decoded['defaultFontId']?.toString(),fs.map((e)=>e.id).toList()),
   defaultStyleId:_validId(decoded['defaultStyleId']?.toString(),ss.map((e)=>e.id).toList()),
   updatedAt:decoded['updatedAt']?.toString(),
  );
 }
 ThemePreset themeById(String? id)=>themes.firstWhere((e)=>e.id==id,orElse:()=>themes.first);
 FontPreset fontById(String? id)=>fonts.firstWhere((e)=>e.id==id,orElse:()=>fonts.first);
 AppStylePreset styleById(String? id)=>styles.firstWhere((e)=>e.id==id,orElse:()=>styles.first);
 static String _validId(String? id,List<String> ids)=>id!=null&&ids.contains(id)?id:ids.first;
}
class ThemePreset {
 const ThemePreset({required this.id,required this.name,required this.primary,required this.accent,required this.background,required this.surface,required this.surfaceVariant});
 final String id,name; final Color primary,accent,background,surface,surfaceVariant;
 factory ThemePreset.fromJson(Map<String,dynamic> j)=>ThemePreset(
  id:(j['id']??'').toString().trim(),name:(j['name']??'Theme').toString(),
  primary:_parseColor(j['primary'],const Color(0xFF9B7CFF)),accent:_parseColor(j['accent'],const Color(0xFF78D8CE)),
  background:_parseColor(j['background'],const Color(0xFF090B16)),surface:_parseColor(j['surface'],const Color(0xFF15182A)),
  surfaceVariant:_parseColor(j['surfaceVariant'],const Color(0xFF24213B)),
 );
}
class FontPreset {
 const FontPreset({required this.id,required this.name,required this.family,this.sourceUrl});
 final String id,name,family; final String? sourceUrl;
 factory FontPreset.fromJson(Map<String,dynamic> j)=>FontPreset(
  id:(j['id']??'').toString().trim(),name:(j['name']??'Font').toString(),family:(j['family']??'').toString().trim(),
  sourceUrl:(j['sourceUrl']??'').toString().trim().isEmpty?null:j['sourceUrl'].toString().trim(),
 );
}
class AppStylePreset {
 const AppStylePreset({required this.id,required this.name,required this.cardRadius,required this.tileStyle});
 final String id,name,tileStyle; final double cardRadius;
 factory AppStylePreset.fromJson(Map<String,dynamic> j) {
  final r=(j['cardRadius'] as num?)?.toDouble()??22, t=(j['tileStyle']??'solid').toString();
  return AppStylePreset(id:(j['id']??'').toString().trim(),name:(j['name']??'Style').toString(),cardRadius:r.clamp(6,36).toDouble(),tileStyle:const {'solid','glass','minimal'}.contains(t)?t:'solid');
 }
}
class AppStyleTokens extends ThemeExtension<AppStyleTokens> {
 const AppStyleTokens({required this.cardRadius,required this.tileStyle});
 final double cardRadius; final String tileStyle;
 @override AppStyleTokens copyWith({double? cardRadius,String? tileStyle})=>AppStyleTokens(cardRadius:cardRadius??this.cardRadius,tileStyle:tileStyle??this.tileStyle);
 @override AppStyleTokens lerp(covariant AppStyleTokens? other,double t) {
  if(other==null)return this;
  return AppStyleTokens(cardRadius:cardRadius+(other.cardRadius-cardRadius)*t,tileStyle:t<.5?tileStyle:other.tileStyle);
 }
}
ThemeData buildLumoraTheme({required ThemePreset theme,required FontPreset font,required AppStylePreset style}) {
 final c=ColorScheme.fromSeed(seedColor:theme.primary,brightness:Brightness.dark,surface:theme.surface).copyWith(primary:theme.primary,secondary:theme.accent,surface:theme.surface,surfaceContainerHighest:theme.surfaceVariant);
 return ThemeData(useMaterial3:true,brightness:Brightness.dark,colorScheme:c,scaffoldBackgroundColor:theme.background,fontFamily:font.family,
  navigationBarTheme:NavigationBarThemeData(backgroundColor:theme.surface,indicatorColor:theme.primary.withValues(alpha:.22)),
  snackBarTheme:SnackBarThemeData(backgroundColor:theme.surfaceVariant,behavior:SnackBarBehavior.floating),
  extensions:[AppStyleTokens(cardRadius:style.cardRadius,tileStyle:style.tileStyle)]);
}
Color _parseColor(Object? v,Color fallback) {
 final raw=(v??'').toString().replaceFirst('#','').trim(); if(raw.isEmpty)return fallback;
 final x=raw.length==6?'FF$raw':raw, n=int.tryParse(x,radix:16); return n==null?fallback:Color(n);
}
