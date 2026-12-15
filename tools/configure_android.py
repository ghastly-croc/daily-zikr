#!/usr/bin/env python3
"""Patches generated AndroidManifest.xml and installs native AppWidget files.

Run once after `flutter create --platforms=android --project-name daily_zikr .`
on a Flutter build host.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import shutil
import sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[1]
ANDROID_MAIN = ROOT / "android" / "app" / "src" / "main"
MANIFEST = ANDROID_MAIN / "AndroidManifest.xml"
APP_GRADLE_KTS = ROOT / "android" / "app" / "build.gradle.kts"
APP_GRADLE_GROOVY = ROOT / "android" / "app" / "build.gradle"
WIDGET_TEMPLATE_DIR = ROOT / "tools" / "android_widget_template"
ANDROID_NS = "http://schemas.android.com/apk/res/android"
TOOLS_NS = "http://schemas.android.com/tools"
DEFAULT_TEST_ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"

REQUIRED_PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
    "android.permission.WAKE_LOCK",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
]


def install_widget_files() -> None:
    kotlin_root = ANDROID_MAIN / "kotlin"
    main_activities = list(kotlin_root.rglob("MainActivity.kt"))
    if main_activities:
        ma_path = main_activities[0]
        content = ma_path.read_text(encoding="utf-8")
        match = re.search(r"^\s*package\s+([a-zA-Z0-9_.]+)", content, re.MULTILINE)
        package_name = match.group(1) if match else "com.example.daily_zikr"
        target_pkg_dir = ma_path.parent
    else:
        package_name = "com.example.daily_zikr"
        target_pkg_dir = kotlin_root / "com" / "example" / "daily_zikr"
        target_pkg_dir.mkdir(parents=True, exist_ok=True)

    kt_src = (WIDGET_TEMPLATE_DIR / "PrayerWidgetProvider.kt").read_text(
        encoding="utf-8"
    )
    (target_pkg_dir / "PrayerWidgetProvider.kt").write_text(
        kt_src.replace("__PACKAGE_NAME__", package_name),
        encoding="utf-8",
    )

    res_dir = ANDROID_MAIN / "res"
    for folder, filename in (
        ("layout", "prayer_widget_layout.xml"),
        ("drawable", "prayer_widget_bg.xml"),
        ("xml", "prayer_widget_info.xml"),
    ):
        dest_dir = res_dir / folder
        dest_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(WIDGET_TEMPLATE_DIR / filename, dest_dir / filename)


def configure_app_gradle() -> None:
    """Enables Java 8+ desugaring, multiDex, and minSdk>=24 / compileSdk>=36."""
    if APP_GRADLE_KTS.exists():
        text = APP_GRADLE_KTS.read_text(encoding="utf-8")
        text = re.sub(
            r"compileSdk\s*=\s*flutter\.compileSdkVersion",
            "compileSdk = if (flutter.compileSdkVersion < 36) 36 else flutter.compileSdkVersion",
            text,
        )
        text = re.sub(
            r"minSdk\s*=\s*flutter\.minSdkVersion",
            "minSdk = if (flutter.minSdkVersion < 24) 24 else flutter.minSdkVersion",
            text,
        )
        if "isCoreLibraryDesugaringEnabled" not in text:
            text = re.sub(
                r"(compileOptions\s*\{)",
                r"\1\n        isCoreLibraryDesugaringEnabled = true",
                text,
                count=1,
            )
        if "multiDexEnabled" not in text:
            text = re.sub(
                r"(defaultConfig\s*\{)",
                r"\1\n        multiDexEnabled = true",
                text,
                count=1,
            )
        if "desugar_jdk_libs" not in text:
            if re.search(r"^\s*dependencies\s*\{", text, re.MULTILINE):
                text = re.sub(
                    r"(dependencies\s*\{)",
                    r'\1\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")',
                    text,
                    count=1,
                )
            else:
                text = text.rstrip() + (
                    '\n\ndependencies {\n'
                    '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")\n'
                    '}\n'
                )
        APP_GRADLE_KTS.write_text(text, encoding="utf-8")
        print(f"Configured desugaring, minSdk>=24, compileSdk>=36 in {APP_GRADLE_KTS}")
    elif APP_GRADLE_GROOVY.exists():
        text = APP_GRADLE_GROOVY.read_text(encoding="utf-8")
        text = re.sub(
            r"compileSdk(?:Version)?\s*=?\s*flutter\.compileSdkVersion",
            "compileSdkVersion Math.max(flutter.compileSdkVersion, 36)",
            text,
        )
        text = re.sub(
            r"minSdk(?:Version)?\s*=?\s*flutter\.minSdkVersion",
            "minSdkVersion Math.max(flutter.minSdkVersion, 24)",
            text,
        )
        if "coreLibraryDesugaringEnabled" not in text:
            text = re.sub(
                r"(compileOptions\s*\{)",
                r"\1\n        coreLibraryDesugaringEnabled true",
                text,
                count=1,
            )
        if "multiDexEnabled" not in text:
            text = re.sub(
                r"(defaultConfig\s*\{)",
                r"\1\n        multiDexEnabled true",
                text,
                count=1,
            )
        if "desugar_jdk_libs" not in text:
            if re.search(r"^\s*dependencies\s*\{", text, re.MULTILINE):
                text = re.sub(
                    r"(dependencies\s*\{)",
                    r'\1\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.5"',
                    text,
                    count=1,
                )
            else:
                text = text.rstrip() + (
                    '\n\ndependencies {\n'
                    '    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.5"\n'
                    '}\n'
                )
        APP_GRADLE_GROOVY.write_text(text, encoding="utf-8")
        print(f"Configured desugaring, minSdk>=24, compileSdk>=36 in {APP_GRADLE_GROOVY}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Configure AndroidManifest & AppWidget.")
    parser.add_argument(
        "--admob-app-id",
        default=DEFAULT_TEST_ADMOB_APP_ID,
        help="AdMob Android App ID (defaults to Google test App ID).",
    )
    args = parser.parse_args()

    if not MANIFEST.exists():
        print(
            f"AndroidManifest.xml not found at {MANIFEST}. "
            "Run `flutter create --platforms=android --project-name daily_zikr .` first.",
            file=sys.stderr,
        )
        return 1

    install_widget_files()
    configure_app_gradle()

    ET.register_namespace("android", ANDROID_NS)
    ET.register_namespace("tools", TOOLS_NS)
    tree = ET.parse(MANIFEST)
    root = tree.getroot()

    existing_perms = {
        el.attrib.get(f"{{{ANDROID_NS}}}name")
        for el in root.findall("uses-permission")
    }
    for perm in REQUIRED_PERMISSIONS:
        if perm not in existing_perms:
            el = ET.Element("uses-permission")
            el.set(f"{{{ANDROID_NS}}}name", perm)
            root.insert(0, el)

    app_el = root.find("application")
    if app_el is not None:
        existing_meta = {
            el.attrib.get(f"{{{ANDROID_NS}}}name"): el
            for el in app_el.findall("meta-data")
        }
        admob_meta_name = "com.google.android.gms.ads.APPLICATION_ID"
        if admob_meta_name not in existing_meta:
            meta = ET.SubElement(app_el, "meta-data")
            meta.set(f"{{{ANDROID_NS}}}name", admob_meta_name)
            meta.set(f"{{{ANDROID_NS}}}value", args.admob_app_id)
        else:
            existing_meta[admob_meta_name].set(
                f"{{{ANDROID_NS}}}value",
                args.admob_app_id,
            )

        for act in app_el.findall("activity"):
            name = act.attrib.get(f"{{{ANDROID_NS}}}name", "")
            if name.endswith("MainActivity"):
                act.set(
                    f"{{{ANDROID_NS}}}name",
                    "com.ryanheise.audioservice.AudioServiceActivity",
                )

        existing_services = {
            el.attrib.get(f"{{{ANDROID_NS}}}name")
            for el in app_el.findall("service")
        }
        audio_service = "com.ryanheise.audioservice.AudioService"
        if audio_service not in existing_services:
            svc = ET.SubElement(app_el, "service")
            svc.set(f"{{{ANDROID_NS}}}name", audio_service)
            svc.set(f"{{{ANDROID_NS}}}foregroundServiceType", "mediaPlayback")
            svc.set(f"{{{ANDROID_NS}}}exported", "true")
            svc.set(f"{{{TOOLS_NS}}}ignore", "Instantiatable")
            intent_filter = ET.SubElement(svc, "intent-filter")
            act = ET.SubElement(intent_filter, "action")
            act.set(
                f"{{{ANDROID_NS}}}name",
                "android.media.browse.MediaBrowserService",
            )

        existing_receivers = {
            el.attrib.get(f"{{{ANDROID_NS}}}name")
            for el in app_el.findall("receiver")
        }

        widget_receiver = ".PrayerWidgetProvider"
        if widget_receiver not in existing_receivers:
            rec = ET.SubElement(app_el, "receiver")
            rec.set(f"{{{ANDROID_NS}}}name", widget_receiver)
            rec.set(f"{{{ANDROID_NS}}}exported", "true")
            intent_filter = ET.SubElement(rec, "intent-filter")
            act = ET.SubElement(intent_filter, "action")
            act.set(
                f"{{{ANDROID_NS}}}name",
                "android.appwidget.action.APPWIDGET_UPDATE",
            )
            meta = ET.SubElement(rec, "meta-data")
            meta.set(f"{{{ANDROID_NS}}}name", "android.appwidget.provider")
            meta.set(f"{{{ANDROID_NS}}}resource", "@xml/prayer_widget_info")

        media_receiver = "com.ryanheise.audioservice.MediaButtonReceiver"
        if media_receiver not in existing_receivers:
            rec = ET.SubElement(app_el, "receiver")
            rec.set(f"{{{ANDROID_NS}}}name", media_receiver)
            rec.set(f"{{{ANDROID_NS}}}exported", "true")
            rec.set(f"{{{TOOLS_NS}}}ignore", "Instantiatable")
            intent_filter = ET.SubElement(rec, "intent-filter")
            act = ET.SubElement(intent_filter, "action")
            act.set(
                f"{{{ANDROID_NS}}}name",
                "android.intent.action.MEDIA_BUTTON",
            )

        scheduled_receiver = (
            "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"
        )
        boot_receiver = (
            "com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
        )
        if scheduled_receiver not in existing_receivers:
            rec = ET.SubElement(app_el, "receiver")
            rec.set(f"{{{ANDROID_NS}}}name", scheduled_receiver)
            rec.set(f"{{{ANDROID_NS}}}exported", "false")

        if boot_receiver not in existing_receivers:
            rec = ET.SubElement(app_el, "receiver")
            rec.set(f"{{{ANDROID_NS}}}name", boot_receiver)
            rec.set(f"{{{ANDROID_NS}}}exported", "false")
            intent_filter = ET.SubElement(rec, "intent-filter")
            for action_name in (
                "android.intent.action.BOOT_COMPLETED",
                "android.intent.action.MY_PACKAGE_REPLACED",
                "android.intent.action.QUICKBOOT_POWERON",
                "com.htc.intent.action.QUICKBOOT_POWERON",
            ):
                act = ET.SubElement(intent_filter, "action")
                act.set(f"{{{ANDROID_NS}}}name", action_name)

    ET.indent(tree, space="    ")
    tree.write(MANIFEST, encoding="utf-8", xml_declaration=True)
    print(f"Configured Android permissions, audio_service, AppWidget, and receivers in {MANIFEST}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
