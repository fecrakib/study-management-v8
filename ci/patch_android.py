#!/usr/bin/env python3
"""Patches the generated android/ project for flutter_local_notifications (idempotent):
core-library desugaring in Gradle + notification permissions/receivers in AndroidManifest."""
import pathlib, re, sys

app = pathlib.Path("android/app")
kts, groovy = app / "build.gradle.kts", app / "build.gradle"
if kts.exists():
    f, s = kts, kts.read_text()
    if "isCoreLibraryDesugaringEnabled" not in s:
        if "compileOptions {" not in s:
            sys.exit("compileOptions block not found in build.gradle.kts")
        s = s.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    dep = '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n'
elif groovy.exists():
    f, s = groovy, groovy.read_text()
    if "coreLibraryDesugaringEnabled" not in s:
        if "compileOptions {" not in s:
            sys.exit("compileOptions block not found in build.gradle")
        s = s.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
    dep = "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n"
else:
    sys.exit("android/app/build.gradle(.kts) not found")
if "desugar_jdk_libs" not in s:
    if re.search(r"^dependencies\s*\{", s, re.M):
        s = re.sub(r"^(dependencies\s*\{\n)", lambda m: m.group(1) + dep, s, count=1, flags=re.M)
    else:
        s += "\ndependencies {\n" + dep + "}\n"
f.write_text(s)

mf = app / "src/main/AndroidManifest.xml"
m = mf.read_text()
perms = ['android.permission.POST_NOTIFICATIONS', 'android.permission.RECEIVE_BOOT_COMPLETED']
add = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in m)
if add:
    m = m.replace("<application", add + "    <application", 1)
if "ScheduledNotificationReceiver" not in m:
    rec = ('        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>\n'
           '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
           '            <intent-filter>\n'
           '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
           '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
           '            </intent-filter>\n'
           '        </receiver>\n')
    m = m.replace("</application>", rec + "    </application>", 1)
mf.write_text(m)
print("Android project patched for notifications.")

# Some plugins (e.g. flutter_timezone) compile Java as 11 but Kotlin as 1.8; make that a warning, not a build failure.
gp = pathlib.Path("android/gradle.properties")
props = gp.read_text() if gp.exists() else ""
if "kotlin.jvm.target.validation.mode" not in props:
    gp.write_text(props.rstrip("\n") + "\nkotlin.jvm.target.validation.mode=warning\n")
print("gradle.properties patched (kotlin jvm target validation = warning).")
