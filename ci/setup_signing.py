#!/usr/bin/env python3
"""Sets up release signing from environment variables (GitHub Secrets).
Skips quietly when no keystore secret is given (release APK then uses the debug key and is
installable but not Play-Store ready). When secrets ARE given, any failure stops the build.
Env: KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD"""
import base64, os, re, sys, pathlib

b64 = os.environ.get("KEYSTORE_BASE64", "").strip()
if not b64:
    print("No KEYSTORE_BASE64 secret: release will be debug-signed.")
    sys.exit(0)
for k in ("KEYSTORE_PASSWORD", "KEY_ALIAS", "KEY_PASSWORD"):
    if not os.environ.get(k):
        sys.exit(f"Missing secret {k}")

android = pathlib.Path("android")
(android / "app" / "upload-keystore.jks").write_bytes(base64.b64decode(b64))
(android / "key.properties").write_text(
    f"storePassword={os.environ['KEYSTORE_PASSWORD']}\n"
    f"keyPassword={os.environ['KEY_PASSWORD']}\n"
    f"keyAlias={os.environ['KEY_ALIAS']}\n"
    "storeFile=upload-keystore.jks\n")

kts, groovy = android / "app" / "build.gradle.kts", android / "app" / "build.gradle"
if kts.exists():
    f, s = kts, kts.read_text()
    header = "import java.util.Properties\nimport java.io.FileInputStream\n\n"
    load = 'val keystoreProps = Properties().apply { load(FileInputStream(rootProject.file("key.properties"))) }\n\n'
    sign = ('    signingConfigs {\n        create("release") {\n'
            '            keyAlias = keystoreProps["keyAlias"] as String\n'
            '            keyPassword = keystoreProps["keyPassword"] as String\n'
            '            storeFile = file(keystoreProps["storeFile"] as String)\n'
            '            storePassword = keystoreProps["storePassword"] as String\n        }\n    }\n\n')
    s2 = s.replace("\nandroid {\n", "\n" + load + "android {\n" + sign, 1)
    s2 = re.sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)', 'signingConfig = signingConfigs.getByName("release")', s2)
    s2 = header + s2
elif groovy.exists():
    f, s = groovy, groovy.read_text()
    load = "def keystoreProps = new Properties()\nkeystoreProps.load(new FileInputStream(rootProject.file('key.properties')))\n\n"
    sign = ("    signingConfigs {\n        release {\n"
            "            keyAlias keystoreProps['keyAlias']\n            keyPassword keystoreProps['keyPassword']\n"
            "            storeFile file(keystoreProps['storeFile'])\n            storePassword keystoreProps['storePassword']\n        }\n    }\n\n")
    s2 = s.replace("\nandroid {\n", "\n" + load + "android {\n" + sign, 1)
    s2 = re.sub(r'signingConfig\s+signingConfigs\.debug', 'signingConfig signingConfigs.release', s2)
    s2 = "import java.io.FileInputStream\n\n" + s2
else:
    sys.exit("android/app/build.gradle(.kts) not found")

if "keystoreProps" not in s2 or ('getByName("release")' not in s2 and 'signingConfigs.release' not in s2):
    sys.exit("Could not patch the Gradle file for release signing; check the template manually.")
f.write_text(s2)
print("Release signing configured in", f)
