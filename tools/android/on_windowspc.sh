#!/bin/bash
# Builds APKs on the Windows PC: bash tools/android/on_windowspc.sh <output folder> <project folder>...
# $WORK\ump\droid (WORK: GM_WIN_WORK, C:\gmwork by default) must already hold jdk17, sdk and gm_user (see build_android.ps1), and a runtime folder
# with links to the installed one plus its "android" part, which is not installed there.
WORK="${GM_WIN_WORK:-C:\\gmwork}"; WORK_FWD="${WORK//\\//}"   # work folder on the Windows PC (C:\gmwork unless GM_WIN_WORK is set)
cd "$(dirname "$0")/../.." || exit 1
OUT="$1"; shift; mkdir -p "$OUT"
for P in "$@"; do
    N=$(basename "$P"); W="$WORK\\ump\\apk_$N"
    ssh windowspc "(if exist $W rmdir /s /q $W) & mkdir $W\\p $W\\tools\\android" >/dev/null 2>&1
    tar cf - -C "$P" --exclude=out --exclude=third_party . | ssh windowspc "cd /d $W\\p && tar xmf -" 2>/dev/null
    tar cf - tools/android | ssh windowspc "cd /d $W && tar xmf -" 2>/dev/null
    echo "== $N"
    ssh windowspc "powershell -NoProfile -ExecutionPolicy Bypass -File $W\\tools\\android\\build_android.ps1 -Config Autotest -Out $W\\out -Project $W\\p -Android $WORK\\ump\\droid -Runtime $WORK\\ump\\droid\\runtime-2024.14.4.268" 2>&1 | grep -v '^\*\*' | tail -5
    scp -q "windowspc:$WORK_FWD/ump/apk_$N/out/*.apk" "$OUT/$N.apk"
    scp -q "windowspc:$WORK_FWD/ump/apk_$N/out/*.log" "$OUT/$N.log"
    tr -d '\0' < "$OUT/$N.log" | grep -iE "went wrong|duplicate class|error:|BUILD " | tail -8
    ssh windowspc "rmdir /s /q $W" >/dev/null 2>&1
done
ls -la "$OUT"
