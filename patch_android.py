#!/usr/bin/env python3
"""
Налаштовує Android-проєкт, який створила `flutter create`, під фонове відтворення:
  - дозволи в AndroidManifest.xml;
  - сервіс і ресивер just_audio_background;
  - MainActivity -> AudioServiceActivity;
  - назва застосунку;
  - прибирає стандартний тест, який посилається на неіснуючий MyApp.

Запускати з кореня проєкту (де лежить pubspec.yaml):  python3 patch_android.py
Скрипт можна запускати повторно: вже внесені зміни він пропускає.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(".")
MANIFEST = ROOT / "android/app/src/main/AndroidManifest.xml"

PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.WAKE_LOCK",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
    "android.permission.POST_NOTIFICATIONS",
]

SERVICE_BLOCK = """
        <service
            android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>

        <receiver
            android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
"""


def patch_manifest() -> None:
    if not MANIFEST.exists():
        sys.exit("Не знайдено android/app/src/main/AndroidManifest.xml. "
                 "Спершу виконай: flutter create --org com.vibe --project-name vibe_player .")
    text = MANIFEST.read_text(encoding="utf-8")

    # 1. дозволи
    missing = [p for p in PERMISSIONS if p not in text]
    if missing:
        perms = "".join(f'    <uses-permission android:name="{p}" />\n' for p in missing)
        text = text.replace("<application", perms + "    <application", 1)

    # 2. сервіс і ресивер
    if "com.ryanheise.audioservice.AudioService" not in text:
        text = text.replace("</application>", SERVICE_BLOCK + "    </application>", 1)

    # 3. назва застосунку
    text = re.sub(r'android:label="[^"]*"', 'android:label="Vibe Player"', text, count=1)

    MANIFEST.write_text(text, encoding="utf-8")
    print("OK  AndroidManifest.xml")


def patch_main_activity() -> None:
    candidates = list(ROOT.glob("android/app/src/main/kotlin/**/MainActivity.kt")) + \
        list(ROOT.glob("android/app/src/main/java/**/MainActivity.kt"))
    if not candidates:
        sys.exit("Не знайдено MainActivity.kt")
    path = candidates[0]
    src = path.read_text(encoding="utf-8")
    m = re.search(r"^package\s+([\w.]+)", src, re.MULTILINE)
    if not m:
        sys.exit("Не вдалося визначити package у MainActivity.kt")
    path.write_text(
        f"package {m.group(1)}\n\n"
        "import com.ryanheise.audioservice.AudioServiceActivity\n\n"
        "class MainActivity : AudioServiceActivity()\n",
        encoding="utf-8",
    )
    print(f"OK  {path}")


def patch_compile_sdk() -> None:
    """Плагіни (file_picker та ін.) вимагають compileSdk 36+. Піднімаємо його в застосунку."""
    for name in ("build.gradle.kts", "build.gradle"):
        path = ROOT / "android/app" / name
        if not path.exists():
            continue
        src = path.read_text(encoding="utf-8")
        new = re.sub(
            r"compileSdk(Version)?(\s*=\s*|\s+)flutter\.compileSdkVersion",
            lambda m: ("compileSdk = 36" if name.endswith(".kts") else "compileSdk 36"),
            src,
        )
        if new == src and "compileSdk" not in src:
            sys.exit(f"Не знайшов compileSdk у {path}")
        path.write_text(new, encoding="utf-8")
        print(f"OK  {path}: compileSdk 36")
        return
    sys.exit("Не знайдено android/app/build.gradle(.kts)")


def remove_default_test() -> None:
    t = ROOT / "test/widget_test.dart"
    if t.exists():
        t.unlink()
        print("OK  видалено test/widget_test.dart")


if __name__ == "__main__":
    patch_manifest()
    patch_main_activity()
    patch_compile_sdk()
    remove_default_test()
    print("\nГотово. Далі: flutter pub get && flutter run")
