# Godot 4.7.2 Android export templates (split for GitHub)

## What this is

These are the **official Godot 4.7.2 Android export templates** — public,
general-use files from godotengine.org. They are what Godot needs to build an
Android APK. They live in the repo because each whole file is over GitHub's
100 MB per-file limit, so they are stored here in 50 MB pieces.

Files (original sizes):

- `android_source.zip` — 214,418,211 bytes (Android build template sources)
- `android_debug.apk` — 127,260,725 bytes (debug template)
- `android_release.apk` — 104,803,333 bytes (release template)

## How to put a file back together

Download all the `.part-*` pieces for the file you need into one folder, then
join them in order:

```sh
cd export-templates
cat android_source.zip.part-* > android_source.zip
cat android_debug.apk.part-* > android_debug.apk
cat android_release.apk.part-* > android_release.apk
```

The numeric suffixes (`part-00`, `part-01`, ...) make the shell glob expand in
the correct order. Only run the `cat` line for the file(s) you need.

## How to verify the result

Check the rebuilt file against its SHA-256 hash (also saved in
`SHA256SUMS.txt`):

```sh
sha256sum -c SHA256SUMS.txt
```

Expected output is `OK` for each file. The hashes are:

```
a15416b528efb0a19a7d187e4d9f4e5336d0689144b111329fb4bd12c4447ad3  android_source.zip
59e0073f0fa59f552684a861d8f4266b0b34b488a140d6657eac7dd70d1a0a0d  android_debug.apk
6d1bb2cfa126a1b1c87e064a35b3cbd181bef0ec784dec1efd1d64dffa8be6cb  android_release.apk
```

If a hash does not match, re-download the pieces for that file and try again —
do not use a file that fails verification.

## Where the reassembled files go

Put the rebuilt files in Godot's export-templates folder for version 4.7.2:

```
~/.local/share/godot/export_templates/4.7.2.stable/
```

On Linux that is the default location Godot looks when exporting to Android.
