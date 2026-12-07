import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wallpaper.dart';

class WallpaperRepository {
  static const String _manifestUrl =
      'https://raw.githubusercontent.com/baldaniyasandip111-wq/Sdip-wallpaper-app/main/content/wallpapers.json';
  static const String _cacheKey = 'lumora_wallpaper_manifest_v1';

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
}
