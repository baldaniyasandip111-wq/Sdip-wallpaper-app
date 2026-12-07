import 'package:flutter_test/flutter_test.dart';
import 'package:lumora_walls/models/wallpaper.dart';

void main() {
  test('parses a GitHub wallpaper manifest', () {
    const manifest = '''
{
  "schemaVersion": 1,
  "updatedAt": "2026-12-07T00:00:00Z",
  "categories": ["Nature", "Minimal"],
  "wallpapers": [
    {
      "id": "first",
      "title": "Quiet Horizon",
      "imageUrl": "https://example.com/quiet-horizon.webp",
      "thumbnailUrl": "https://example.com/quiet-horizon-small.webp",
      "category": "Nature"
    }
  ]
}
''';

    final catalog = WallpaperCatalog.fromRawJson(manifest);

    expect(catalog.categories, contains('Nature'));
    expect(catalog.wallpapers, hasLength(1));
    expect(catalog.wallpapers.single.id, 'first');
    expect(catalog.wallpapers.single.thumbnailUrl,
        'https://example.com/quiet-horizon-small.webp');
  });
}
