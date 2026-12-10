#!/usr/bin/env python3
"""Apply repeatable ANIO security hardening before Flutter analysis/build."""
from pathlib import Path
import re

PROJECT = Path(__file__).resolve().parents[1]


def replace_once(text: str, old: str, new: str, label: str) -> str:
    if new in text:
        return text
    if old not in text:
        raise SystemExit(f"Security patch could not locate expected {label} source block")
    return text.replace(old, new, 1)


def main() -> None:
    pubspec = PROJECT / "pubspec.yaml"
    manifest = pubspec.read_text(encoding="utf-8")
    if "flutter_secure_storage:" not in manifest:
        manifest = replace_once(
            manifest,
            "  shared_preferences: ^2.3.2\n",
            "  shared_preferences: ^2.3.2\n  flutter_secure_storage: ^9.2.4\n",
            "pubspec dependencies",
        )
        pubspec.write_text(manifest, encoding="utf-8")

    store = PROJECT / "lib/core/store.dart"
    source = store.read_text(encoding="utf-8")
    if "package:flutter_secure_storage/flutter_secure_storage.dart" not in source:
        source = replace_once(
            source,
            "import 'package:shared_preferences/shared_preferences.dart';",
            "import 'package:shared_preferences/shared_preferences.dart';\nimport 'package:flutter_secure_storage/flutter_secure_storage.dart';",
            "secure storage import",
        )
    if "static Future<void> remove(String k)" not in source:
        source = replace_once(
            source,
            "  static Future<void> setList(String k, List<String> v) async {\n    await (await _s).setStringList(k, v);\n  }",
            "  static Future<void> setList(String k, List<String> v) async {\n    await (await _s).setStringList(k, v);\n  }\n\n  static Future<void> remove(String k) async {\n    await (await _s).remove(k);\n  }",
            "preference removal helper",
        )
    if "class SecureJsonStore" not in source:
        source += """\n\n/// Encrypted app-private JSON storage backed by Android Keystore.\n/// Use only for secrets/credentials; public news caches remain in JsonStore.\nclass SecureJsonStore {\n  SecureJsonStore(this.key);\n\n  final String key;\n  static const FlutterSecureStorage _storage = FlutterSecureStorage();\n\n  Future<dynamic> read() async {\n    try {\n      final raw = await _storage.read(key: key);\n      return raw == null ? null : jsonDecode(raw);\n    } catch (_) {\n      return null;\n    }\n  }\n\n  Future<void> write(dynamic value) async {\n    await _storage.write(key: key, value: jsonEncode(value));\n  }\n\n  Future<void> delete() async {\n    await _storage.delete(key: key);\n  }\n}\n"""
    store.write_text(source, encoding="utf-8")

    proxy = PROJECT / "lib/features/connect/proxy_service.dart"
    source = proxy.read_text(encoding="utf-8")
    if "package:flutter_secure_storage/flutter_secure_storage.dart" not in source:
        source = replace_once(
            source,
            "import 'package:url_launcher/url_launcher.dart';",
            "import 'package:url_launcher/url_launcher.dart';\nimport 'package:flutter_secure_storage/flutter_secure_storage.dart';",
            "proxy secure storage import",
        )
    source = replace_once(
        source,
        "  final _store = JsonStore('proxies.json');",
        "  final _store = SecureJsonStore('anio.proxy.cache.v1');\n  final _legacyStore = JsonStore('proxies.json');\n  static const _secureStorage = FlutterSecureStorage();\n  static const _sourcesKey = 'anio.proxy.sources.v1';",
        "proxy encrypted store",
    )
    new_load = """  Future<void> load() async {\n    final encryptedSources = await _secureStorage.read(key: _sourcesKey);\n    if (encryptedSources != null) {\n      try {\n        final decoded = jsonDecode(encryptedSources);\n        sources = decoded is List\n            ? decoded.whereType<String>().where(_isSecureSource).toList()\n            : <String>[];\n      } catch (_) {\n        sources = <String>[];\n      }\n    } else {\n      // One-time migration from plaintext SharedPreferences.\n      final legacy = await Prefs.getList('proxy_sources');\n      sources = (legacy ?? List<String>.of(kDefaultProxySources))\n          .where(_isSecureSource).toList();\n      await _saveSources();\n    }\n    // Remove any leftover plaintext source list after encrypted persistence.\n    await Prefs.remove('proxy_sources');\n\n    // One-time migration from the old plaintext proxies.json file.\n    final encryptedCache = await _store.read();\n    if (encryptedCache == null) {\n      final legacyCache = await _legacyStore.read();\n      if (legacyCache != null) await _store.write(legacyCache);\n    }\n    // Delete the old plaintext copy only after encrypted storage is readable.\n    if (await _store.read() != null) await _legacyStore.delete();\n  }\n\n  bool _isSecureSource(String value) {\n    final uri = Uri.tryParse(value);\n    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty &&\n        uri.userInfo.isEmpty;\n  }\n\n  Future<void> _saveSources() async {\n    await _secureStorage.write(key: _sourcesKey, value: jsonEncode(sources));\n  }"""
    if "await _legacyStore.delete()" not in source:
        source, count = re.subn(
            r"  Future<void> load\(\) async \{[\s\S]*?\n  \}",
            new_load,
            source,
            count=1,
        )
        if count != 1:
            raise SystemExit("Security patch could not locate ProxyService.load() for secure migration")
    secure_add = """  Future<void> addSource(String url) async {
    final u = url.trim();
    if (!_isSecureSource(u) || sources.contains(u)) return;
    sources.add(u);
    await _saveSources();
    notifyListeners();
  }"""
    source, count = re.subn(
        r"  Future<void> addSource\(String url\) async \{[\s\S]*?\n  \}",
        secure_add,
        source,
        count=1,
    )
    if count != 1:
        raise SystemExit("Security patch could not locate ProxyService.addSource()")
    if "bool _isSecureSource(String value)" not in source:
        helper = """  bool _isSecureSource(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

"""
        source = source.replace("  Future<void> addSource(String url) async {", helper + "  Future<void> addSource(String url) async {", 1)
    if "if (!_isSecureSource(src)) continue;" not in source:
        source = source.replace(
            "    for (final src in sources) {",
            "    for (final src in sources) {\n      if (!_isSecureSource(src)) continue;",
            1,
        )
    source = source.replace("    await Prefs.setList('proxy_sources', sources);", "    await _saveSources();")
    if "if (!_isSecureSource(src)) continue;" not in source:
        source = source.replace(
            "    for (final src in sources) {",
            "    for (final src in sources) {\n      if (!_isSecureSource(src)) continue;",
            1,
        )
    proxy.write_text(source, encoding="utf-8")

    # This stage runs twice: before pub get, then after flutter create.
    manifest_path = PROJECT / "android/app/src/main/AndroidManifest.xml"
    if manifest_path.exists():
        source = manifest_path.read_text(encoding="utf-8")
        if 'android:allowBackup="false"' not in source:
            source = replace_once(
                source,
                "    <application\n",
                '    <application\n        android:allowBackup="false"\n        android:usesCleartextTraffic="false"\n        android:networkSecurityConfig="@xml/network_security_config"\n',
                "Android application security attributes",
            )
        manifest_path.write_text(source, encoding="utf-8")
        config = PROJECT / "android/app/src/main/res/xml/network_security_config.xml"
        config.parent.mkdir(parents=True, exist_ok=True)
        config.write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<network-security-config>\n'
            '    <base-config cleartextTrafficPermitted="false">\n'
            '        <trust-anchors><certificates src="system" /></trust-anchors>\n'
            '    </base-config>\n'
            '</network-security-config>\n',
            encoding="utf-8",
        )

    print("ANIO security hardening applied (idempotent).")


if __name__ == "__main__":
    main()
