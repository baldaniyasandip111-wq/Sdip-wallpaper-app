import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/experience_config.dart';

class FontLoaderService {
 static final Set<String> _loaded=<String>{};
 static final Map<String,Future<void>> _pending={};
 static Future<void> ensureLoaded(FontPreset font) {
  if(font.sourceUrl==null||font.sourceUrl!.isEmpty||_loaded.contains(font.family))return Future<void>.value();
  return _pending.putIfAbsent(font.family,()=>_load(font).whenComplete(()=>_pending.remove(font.family)));
 }
 static Future<void> _load(FontPreset font) async {
  if(!RegExp(r'^[A-Za-z0-9 _-]{1,48}$').hasMatch(font.family))throw const FormatException('Invalid font family.');
  final uri=Uri.tryParse(font.sourceUrl??'');
  if(uri==null||uri.scheme!='https'||uri.host.isEmpty)throw const FormatException('Font URLs must use HTTPS.');
  final prefs=await SharedPreferences.getInstance(), key='lumora_font_cache_${font.id}';
  Uint8List? bytes;
  final cached=prefs.getString(key);
  if(cached!=null){try{bytes=base64Decode(cached);}catch(_){bytes=null;}}
  if(bytes==null||bytes.isEmpty){
   final response=await http.get(uri,headers:const {'Cache-Control':'no-cache'}).timeout(const Duration(seconds:25));
   if(response.statusCode!=200||response.bodyBytes.isEmpty)throw Exception('Font download failed (${response.statusCode}).');
   if(response.bodyBytes.lengthInBytes>600000)throw Exception('Font file exceeds 600 KB.');
   bytes=Uint8List.fromList(response.bodyBytes);
   await prefs.setString(key,base64Encode(bytes));
  }
  final loader=FontLoader(font.family)..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load(); _loaded.add(font.family);
 }
}
