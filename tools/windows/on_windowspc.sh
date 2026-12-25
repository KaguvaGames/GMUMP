#!/bin/bash
# From the laptop: copies the project to the Windows PC, compiles it there with Igor and runs the self-test in its desktop session.
#     bash tools/windows/on_windowspc.sh [folder for the log and pictures]
WORK="${GM_WIN_WORK:-C:\\gmwork}"; WORK_FWD="${WORK//\\//}"   # work folder on the Windows PC (C:\gmwork unless GM_WIN_WORK is set)
cd "$(dirname "$0")/../.." || exit 1
OUT="${1:-_work/windows}"; mkdir -p "$OUT"
W="$WORK\\ump"
ssh windowspc "(if exist $W\\GMUMP rmdir /s /q $W\\GMUMP) & mkdir $W\\GMUMP" >/dev/null 2>&1
tar cf - --exclude=out --exclude=third_party --exclude='*.zip' source/GMUMP_gml tools/windows | ssh windowspc "cd /d $W\\GMUMP && tar xmf -"
ssh windowspc "powershell -NoProfile -ExecutionPolicy Bypass -File $W\\GMUMP\\tools\\windows\\ump_task.ps1 -Root $W\\GMUMP -Work $W\\work" | tee "$OUT/windows.txt" | grep -vE "^PASS" | head -60
scp -q "windowspc:$WORK_FWD/ump/work/out/gmump_autotest_*" "$OUT/" 2>/dev/null
ls "$OUT"
