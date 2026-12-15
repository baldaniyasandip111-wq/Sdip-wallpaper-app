#!/usr/bin/env bash
set -euo pipefail

# Generate branded artwork used by the Flutter UI and Android launcher icon.
python3 - <<'PY'
from pathlib import Path
import math
from PIL import Image, ImageDraw

size = 512
image = Image.new("RGBA", (size, size))
pixels = image.load()
for y in range(size):
    t = y / (size - 1)
    for x in range(size):
        glow = max(0, 1 - math.sqrt((x - 245) ** 2 + (y - 285) ** 2) / 390)
        pixels[x, y] = (
            int(5 + 11 * t + 20 * glow),
            int(8 + 4 * t + 5 * glow),
            int(29 + 14 * t + 38 * glow),
            255,
        )

draw = ImageDraw.Draw(image, "RGBA")
draw.rounded_rectangle((95, 150, 395, 445), radius=64,
                       fill=(110, 25, 225, 35), outline=(202, 73, 255, 230), width=12)
draw.rounded_rectangle((150, 112, 430, 425), radius=60,
                       fill=(36, 47, 190, 55), outline=(136, 105, 255, 240), width=12)
draw.rounded_rectangle((210, 75, 455, 395), radius=54,
                       fill=(13, 114, 210, 35), outline=(79, 219, 255, 250), width=11)
draw.ellipse((300, 218, 396, 314), fill=(255, 215, 111, 255))
draw.polygon([(210, 300), (262, 270), (304, 292), (350, 267),
              (455, 300), (455, 395), (210, 395)], fill=(30, 23, 114, 255))
draw.polygon([(210, 333), (274, 306), (328, 328), (390, 300),
              (455, 325), (455, 395), (210, 395)], fill=(10, 58, 153, 255))
draw.line([(220, 295), (263, 270), (305, 291), (351, 267), (449, 299)],
          fill=(244, 123, 255, 220), width=7)
brand = Path("assets/brand")
brand.mkdir(parents=True, exist_ok=True)
image.convert("RGB").save(brand / "lumora_icon.webp", "WEBP", quality=91, method=6)
PY

flutter create --no-pub --platforms=android --org com.lumora --project-name lumorawalls .

# Remove Flutter's generated sample test if it was added to an existing test folder.
if [[ -f test/widget_test.dart ]] && grep -q 'MyApp' test/widget_test.dart; then
  rm -f test/widget_test.dart
fi

MAIN_DIR="android/app/src/main/kotlin/com/lumora/lumorawalls"
mkdir -p "$MAIN_DIR"
cp tool/android/MainActivity.kt "$MAIN_DIR/MainActivity.kt"
cp tool/android/LumoraLiveWallpaperService.kt "$MAIN_DIR/LumoraLiveWallpaperService.kt"

python3 - <<'PY'
from pathlib import Path
import re
from PIL import Image

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
manifest = manifest_path.read_text()
manifest = manifest.replace('android:label="lumorawalls"', 'android:label="Lumora Walls"')
if 'android.permission.INTERNET' not in manifest:
    manifest = manifest.replace(
        '<application',
        '    <uses-permission android:name="android.permission.INTERNET" />\n    <application',
        1,
    )
if 'android.permission.SET_WALLPAPER' not in manifest:
    manifest = manifest.replace(
        '<application',
        '    <uses-permission android:name="android.permission.SET_WALLPAPER" />\n    <application',
        1,
    )
if 'com.google.android.gms.ads.APPLICATION_ID' not in manifest:
    manifest = re.sub(
        r'(<application\b[^>]*>)',
        r'\1\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}" />',
        manifest,
        count=1,
    )
live_service = """
        <service
            android:name=".LumoraLiveWallpaperService"
            android:label="Lumora Live Wallpaper"
            android:permission="android.permission.BIND_WALLPAPER"
            android:exported="true">
            <intent-filter>
                <action android:name="android.service.wallpaper.WallpaperService" />
            </intent-filter>
            <meta-data
                android:name="android.service.wallpaper"
                android:resource="@xml/lumora_live_wallpaper" />
        </service>
"""
if "LumoraLiveWallpaperService" not in manifest:
    manifest = manifest.replace("</application>", live_service + "\n    </application>")
manifest_path.write_text(manifest)

xml_dir = Path("android/app/src/main/res/xml")
xml_dir.mkdir(parents=True, exist_ok=True)
(xml_dir / "lumora_live_wallpaper.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<wallpaper xmlns:android="http://schemas.android.com/apk/res/android"
    android:description="@string/app_name"
    android:thumbnail="@mipmap/ic_launcher" />
""")

# Flutter's generated Android template does not guarantee an app_name string.
# Create it explicitly because the live-wallpaper metadata references it.
values_dir = Path("android/app/src/main/res/values")
values_dir.mkdir(parents=True, exist_ok=True)
(values_dir / "strings.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Lumora Walls</string>
</resources>
""")

gradle_path = Path("android/app/build.gradle.kts")
if gradle_path.exists():
    gradle = gradle_path.read_text()
    gradle = re.sub(
        r'minSdk\s*=\s*flutter\.minSdkVersion',
        'minSdk = maxOf(flutter.minSdkVersion, 24)',
        gradle,
    )
    gradle += """
\nandroid {
    defaultConfig {
        manifestPlaceholders["admobAppId"] =
            System.getenv("ADMOB_APP_ID") ?: "ca-app-pub-3940256099942544~3347511713"
    }
}
"""
    gradle_path.write_text(gradle)
else:
    gradle_path = Path("android/app/build.gradle")
    gradle = gradle_path.read_text()
    gradle = re.sub(r'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 24', gradle)
    gradle = gradle.replace(
        'defaultConfig {',
        'defaultConfig {\n        manifestPlaceholders = [admobAppId: System.getenv("ADMOB_APP_ID") ?: "ca-app-pub-3940256099942544~3347511713"]',
        1,
    )
    gradle_path.write_text(gradle)

source = Image.open("assets/brand/lumora_icon.webp").convert("RGBA")
res_root = Path("android/app/src/main/res")
densities = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
for folder, size in densities.items():
    target = res_root / folder
    target.mkdir(parents=True, exist_ok=True)
    icon = source.resize((size, size), Image.Resampling.LANCZOS)
    icon.save(target / "ic_launcher.png", format="PNG", optimize=True)
    icon.save(target / "ic_launcher_round.png", format="PNG", optimize=True)
    icon.save(target / "ic_launcher_foreground.png", format="PNG", optimize=True)
PY

echo "Android host project prepared."
