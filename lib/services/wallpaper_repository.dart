import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wallpaper.dart';
import '../models/experience_config.dart';

class WallpaperRepository {
  static const String _manifestUrl =
      'https://raw.githubusercontent.com/baldaniyasandip111-wq/Sdip-wallpaper-app/main/content/wallpapers.json';
  static const String _cacheKey = 'lumora_wallpaper_manifest_v1';
  static const String _experienceUrl = 'https://raw.githubusercontent.com/baldaniyasandip111-wq/Sdip-wallpaper-app/main/content/experience.json';
  static const String _experienceCacheKey = 'lumora_experience_manifest_v1';

  Future<WallpaperCatalog> fetchCatalog() async {
    final uri = Uri.parse(_manifestUrl).replace(
      queryParameters: {
        'refresh': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );
    final response = await http.get(
      uri,
      headers: const {
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Catalogue request returned ${response.statusCode}.');
    }

    final body = response.body;
    final catalog = WallpaperCatalog.fromRawJson(body);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cacheKey, body);
    return catalog;
  }

  Future<WallpaperCatalog?> readCachedCatalog() async {
    final preferences = await SharedPreferences.getInstance();
    final body = preferences.getString(_cacheKey);
    if (body == null || body.isEmpty) return null;
    try {
      return WallpaperCatalog.fromRawJson(body);
    } catch (_) {
      return null;
    }
  }

  Future<ExperienceConfig> fetchExperienceConfig() async {
    final uri=Uri.parse(_experienceUrl).replace(queryParameters:{'refresh':DateTime.now().millisecondsSinceEpoch.toString()});
    final response=await http.get(uri,headers:const {'Cache-Control':'no-cache','Pragma':'no-cache'}).timeout(const Duration(seconds:20));
    if(response.statusCode!=200)throw Exception('Appearance request returned '+response.statusCode.toString()+'.');
    final config=ExperienceConfig.fromRawJson(response.body);
    final prefs=await SharedPreferences.getInstance(); await prefs.setString(_experienceCacheKey,response.body); return config;
  }
  Future<ExperienceConfig?> readCachedExperienceConfig() async {
    final prefs=await SharedPreferences.getInstance(); final body=prefs.getString(_experienceCacheKey);
    if(body==null||body.isEmpty)return null;
    try{return ExperienceConfig.fromRawJson(body);}catch(_){return null;}
  }
}

