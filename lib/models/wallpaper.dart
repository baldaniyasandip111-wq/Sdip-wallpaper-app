import 'dart:convert';

class Wallpaper {
  const Wallpaper({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.category,
    this.thumbnailUrl,
    this.description,
  });

  final String id;
  final String title;
  final String imageUrl;
  final String category;
  final String? thumbnailUrl;
  final String? description;

  factory Wallpaper.fromJson(Map<String, dynamic> json) {
    final imageUrl = (json['imageUrl'] ?? '').toString().trim();
    if (imageUrl.isEmpty) {
      throw const FormatException('Wallpaper imageUrl is missing.');
    }
    return Wallpaper(
      id: (json['id'] ?? imageUrl).toString(),
      title: (json['title'] ?? 'Untitled wallpaper').toString(),
      imageUrl: imageUrl,
      category: (json['category'] ?? 'Unsorted').toString(),
      thumbnailUrl: (json['thumbnailUrl'] ?? '').toString().trim().isEmpty
          ? null
          : json['thumbnailUrl'].toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class WallpaperCatalog {
  const WallpaperCatalog({
    required this.categories,
    required this.wallpapers,
    this.updatedAt,
  });

  final List<String> categories;
  final List<Wallpaper> wallpapers;
  final String? updatedAt;

  factory WallpaperCatalog.fromJson(Map<String, dynamic> json) {
    final categories = (json['categories'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .where((item) => item.trim().isNotEmpty)
        .toList();
    final wallpapers = (json['wallpapers'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Wallpaper.fromJson)
        .toList();
    return WallpaperCatalog(
      categories: categories,
      wallpapers: wallpapers,
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  factory WallpaperCatalog.empty() => const WallpaperCatalog(
        categories: [],
        wallpapers: [],
      );

  factory WallpaperCatalog.fromRawJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Wallpaper catalogue must be a JSON object.');
    }
    return WallpaperCatalog.fromJson(decoded);
  }
}
