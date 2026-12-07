#!/usr/bin/env bash
set -euo pipefail

flutter create --no-pub --platforms=android --org com.lumora --project-name lumorawalls .

MAIN_DIR="android/app/src/main/kotlin/com/lumora/lumorawalls"
mkdir -p "$MAIN_DIR"
cp tool/android/MainActivity.kt "$MAIN_DIR/MainActivity.kt"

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
        '    <uses-permission android:name="android.permission.INTERNET" />\n'
        '    <uses-permission android:name="android.permission.SET_WALLPAPER" />\n'
        '    <application',
        1,
    )
if 'com.google.android.gms.ads.APPLICATION_ID' not in manifest:
    manifest = re.sub(
        r'(<application\b[^>]*>)',
        r'\1\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}" />',
        manifest,
        count=1,
    )
manifest_path.write_text(manifest)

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
    gradle = re.sub(
        r'minSdkVersion\s+flutter\.minSdkVersion',
        'minSdkVersion 24',
        gradle,
    )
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
