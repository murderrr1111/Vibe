#!/usr/bin/env python3
"""
Піднімає compileSdk до 36 у Android-частині всіх плагінів проєкту.

Чому: деякі плагіни (наприклад file_picker) зібрані проти android-34, а їхня залежність
flutter_plugin_android_lifecycle вимагає 36+. Gradle перевіряє це і зупиняє збірку.

Запускати ПІСЛЯ `flutter pub get` з кореня проєкту.
"""
import json
import pathlib
import re
import sys
from urllib.parse import unquote, urlparse

TARGET = 36
ROOT = pathlib.Path(".")
PKG_CONFIG = ROOT / ".dart_tool" / "package_config.json"

# compileSdk 34 | compileSdk = 34 | compileSdkVersion 34 | compileSdkVersion = 34
PATTERN = re.compile(r"(compileSdk(?:Version)?)(\s*=\s*|\s+)(\d+)")


def package_dirs():
    cfg = json.loads(PKG_CONFIG.read_text(encoding="utf-8"))
    base = PKG_CONFIG.parent
    for pkg in cfg["packages"]:
        uri = pkg["rootUri"]
        if uri.startswith("file:"):
            path = pathlib.Path(unquote(urlparse(uri).path))
        else:
            path = (base / unquote(uri)).resolve()
        yield pkg["name"], path


def patch_file(path: pathlib.Path) -> bool:
    text = path.read_text(encoding="utf-8")

    def repl(m):
        return m.group(0) if int(m.group(3)) >= TARGET else f"{m.group(1)}{m.group(2)}{TARGET}"

    new = PATTERN.sub(repl, text)
    if new != text:
        path.write_text(new, encoding="utf-8")
        return True
    return False


def main() -> None:
    if not PKG_CONFIG.exists():
        sys.exit("Немає .dart_tool/package_config.json. Спершу виконай: flutter pub get")
    changed = 0
    for name, pkg_dir in package_dirs():
        for fname in ("build.gradle", "build.gradle.kts"):
            f = pkg_dir / "android" / fname
            if f.exists() and patch_file(f):
                print(f"OK  {name}: compileSdk -> {TARGET}")
                changed += 1
    print(f"Готово, змінено плагінів: {changed}")


if __name__ == "__main__":
    main()
