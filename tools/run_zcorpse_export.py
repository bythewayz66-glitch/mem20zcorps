#!/usr/bin/env python3
"""Run the Godot Android debug export for ZCorpse (portable repo copy).

This is the repo copy of Playto's local ~/workspace/tools/run_zcorpse_export.py.
All machine-specific paths come from the environment, with repo-relative
defaults — so another AI cloning this repo can run it on its own machine.

Environment (all optional):
  GODOT_BIN            Godot 4.7.2 binary (default: `godot4` on PATH, then `godot`)
  JAVA_HOME            JDK (ZCORPSE_JDK also works)
  ANDROID_SDK_ROOT     Android SDK (ANDROID_HOME also works)
  ZCORPSE_OUT_APK      where the APK lands (default: zcorpse-debug.apk next to the checkout)
  ZCORPSE_TMP_APK_DIR  Gradle/apksigner tmpdir — must be on a filesystem with
                       ~1GB free, NOT a small tmpfs (default: .tmp-apk next to the checkout)
  GRADLE_USER_HOME     (default: ~/.gradle)

If no JDK or no Android SDK is found, the script exits with a clear message:
the export step is BLOCKED — write a BLOCKED handoff report, do not fake an APK.

Reads the egress proxy from the environment at runtime and passes proxy
settings to every JVM in the export's process tree via JAVA_TOOL_OPTIONS
(in-memory only — nothing is written to disk, nothing is printed).
"""
import os
import shutil
import subprocess
import sys
import urllib.parse

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARENT = os.path.dirname(REPO_ROOT)

GODOT = os.environ.get("GODOT_BIN") or shutil.which("godot4") or shutil.which("godot")
if not GODOT:
    sys.exit("No Godot binary found: set GODOT_BIN or put godot4 on PATH (need 4.7.2 stable).")
PROJECT = REPO_ROOT
OUT_APK = os.environ.get("ZCORPSE_OUT_APK") or os.path.join(PARENT, "zcorpse-debug.apk")
JDK = (os.environ.get("JAVA_HOME") or os.environ.get("ZCORPSE_JDK")
       or "/home/hatch/workspace/tools/jdk")
SDK = (os.environ.get("ANDROID_SDK_ROOT") or os.environ.get("ANDROID_HOME")
       or "/home/hatch/workspace/tools/android-sdk")
if not os.path.isdir(JDK):
    sys.exit("No JDK found: set JAVA_HOME to a JDK. Export is BLOCKED without one — "
             "write a BLOCKED report, do not fake an APK.")
if not os.path.isdir(SDK):
    sys.exit("No Android SDK found: set ANDROID_SDK_ROOT. Export is BLOCKED without one — "
             "write a BLOCKED report, do not fake an APK.")

proxy = urllib.parse.urlparse(os.environ.get("https_proxy", ""))
proxy_props = []
if proxy.hostname:
    for scheme in ("http", "https"):
        proxy_props += [
            f"-D{scheme}.proxyHost={proxy.hostname}",
            f"-D{scheme}.proxyPort={proxy.port or 3128}",
        ]
        if proxy.username:
            proxy_props += [
                f"-D{scheme}.proxyUser={proxy.username}",
                f"-D{scheme}.proxyPassword={proxy.password or ''}",
            ]
    # NOTE: no nonProxyHosts here — the '|' in "localhost|127.0.0.1" breaks
    # the gradlew shell script's eval. Nothing in this build talks to
    # localhost over HTTP anyway.

env = dict(os.environ)
env["JAVA_HOME"] = JDK
env["ANDROID_SDK_ROOT"] = SDK
env["ANDROID_HOME"] = SDK
env["PATH"] = JDK + "/bin:" + env.get("PATH", "")
env["GRADLE_USER_HOME"] = os.environ.get("GRADLE_USER_HOME") or os.path.expanduser("~/.gradle")
# apksigner/Gradle temp files must NOT live on a small tmpfs: on Playto's
# machine /tmp is 512M and the signed APK alone is ~470MB, so apksigner dies
# with "No space left on device". Point every JVM at a tmpdir with ~1GB free.
# _JAVA_OPTIONS carries no secret, so the JVM echoing it
# ("Picked up _JAVA_OPTIONS: ...") is harmless — unlike JAVA_TOOL_OPTIONS,
# which would leak the proxy password.
TMP_APK_DIR = os.environ.get("ZCORPSE_TMP_APK_DIR") or os.path.join(PARENT, ".tmp-apk")
os.makedirs(TMP_APK_DIR, exist_ok=True)
env["GRADLE_OPTS"] = " ".join(proxy_props) + " -Xmx2g -Djava.io.tmpdir=" + TMP_APK_DIR
existing_jopts = env.get("_JAVA_OPTIONS", "")
env["_JAVA_OPTIONS"] = (existing_jopts + " " if existing_jopts else "") + "-Djava.io.tmpdir=" + TMP_APK_DIR
# Godot itself writes the unaligned temp APK to TMPDIR (default /tmp) —
# with the APK now ~480MB and /tmp only 512M total, the export dies with
# fseeko errors and "Could not unzip temporary unaligned APK" (Dec 8,
# 2026: this killed the first v1.16.0 export). Point Godot at the same
# overlay tmpdir.
env["TMPDIR"] = TMP_APK_DIR

cmd = [GODOT, "--headless", "--path", PROJECT]
# Godot 4.7.2 writes the temp unaligned APK to the OS temp dir (/tmp) and
# IGNORES TMPDIR for it (Dec 10, 2026: binary has no TMPDIR string; the
# temp file is /tmp/tmpexport-unaligned.<n>.apk). /tmp on Playto's machine
# is a 512M tmpfs and the APK is now ~500MB, so a failed export's leftover
# temp APK poisons the next run — each failure leaves ~350MB squatting in
# /tmp and the next export dies earlier (fseeko errors while adding files).
# Clean stale temp APKs first, then refuse to start without enough free
# space for the temp unaligned APK. /tmp is only 512MB total, so the
# threshold MUST stay below that — 600MB (Dec 10) could never pass on
# this machine. v1.19.0 (~500MB APK) succeeded with ~500MB free. Since
# v1.24.0 (texture downscale) + v1.25.0 (tower/track packs) the core
# APK is ~398MB, so the temp file needs ~500MB; gate at 500MB.
# Leftover scratch from other tools also squats in /tmp (Dec 10, 2026:
# 430 stale kilnz-refine dirs, ~330MB) — clear scratch before exporting.
import glob as _glob
import tempfile as _tempfile
_tmpdir = _tempfile.gettempdir()
for _stale in _glob.glob(os.path.join(_tmpdir, "tmpexport-*.apk")):
    try:
        os.remove(_stale)
        print("Removed stale temp APK:", _stale, flush=True)
    except OSError:
        pass
_free = shutil.disk_usage(_tmpdir).free
# Gate at 430MB: core APK is ~398MB since v1.24.0 downscale + v1.25.0
# packs, so the temp unaligned APK needs ~400MB. (v1.26 builder raised
# this back to 500MB; on Playto's machine /tmp is 512MB TOTAL, so a
# 500MB-free gate can never pass there. 430MB it is.)
if _free < 430 * 1024 * 1024:
    sys.exit(
        "Not enough free space in %s (%d MB free, need ~430MB): Godot writes "
        "the ~400MB temp unaligned APK there and ignores TMPDIR. Free space "
        "in %s and re-run. Export is BLOCKED — write a BLOCKED report, do "
        "not fake an APK." % (_tmpdir, _free // (1024 * 1024), _tmpdir))
# --install-android-build-template re-copies the template into
# android/build/ on every run; the editor's file watcher sees those writes
# mid-export and aborts it (_fs_changed), and the file-adder can trip over
# files being rewritten (fseeko errors). Only install when the template
# isn't there yet (Dec 8, 2026: this was failing every v1.15.0 export).
if not os.path.isfile(os.path.join(PROJECT, "android", "build", "build.gradle")):
    cmd.append("--install-android-build-template")
# Export templates preflight (Dec 8, 2026): the Android export needs
# Godot's export templates on this machine. Without them Godot fails with
# a cryptic error — fail here instead, with the download instructions.
# They are too big for the repo (android_source.zip alone is 205 MB;
# GitHub caps files at 100 MB), so each builder downloads them once.
templates_dir = os.environ.get("GODOT_EXPORT_TEMPLATES_DIR") or os.path.join(
    os.path.expanduser("~"), ".local", "share", "godot", "export_templates", "4.7.2.stable")
if not os.path.isfile(os.path.join(templates_dir, "android_source.zip")):
    sys.exit(
        "Export templates missing: no android_source.zip in " + templates_dir + ". "
        "Download the official Godot 4.7.2 export templates (~1.2 GB, one time) from "
        "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz "
        "and extract it into " + templates_dir + ", then re-run. "
        "Export is BLOCKED without them — write a BLOCKED report, do not fake an APK.")
cmd += ["--export-debug", "Android", OUT_APK]
print("Running:", " ".join(cmd), flush=True)
proc = subprocess.run(cmd, env=env)
sys.exit(proc.returncode)
