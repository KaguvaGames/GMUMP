#!/bin/bash
# Runs the autotest of an unpacked HTML5 export in headless Edge on the Windows PC (ssh windowspc); the page is served from
# this machine through the same tunnel:  bash tools/web/remote_run.sh <site folder> <output folder>
WORK="${GM_WIN_WORK:-C:\\gmwork}"; WORK_FWD="${WORK//\\//}"   # work folder on the Windows PC (C:\gmwork unless GM_WIN_WORK is set)
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; PORT=$((20000 + RANDOM % 10000)); DP=$((PORT + 10000)); D="$WORK\\ump_edge_$PORT"
# serve.py comes from a GameNetworkingSockets checkout beside this repo ($ROOT/../GameNetworkingSockets).
mkdir -p "$2"
python "$ROOT/../GameNetworkingSockets/tools/html5_check/serve.py" "$1" $PORT > "$2/serve.log" 2>&1 &
SERVER=$!
# a busy laptop needs a while to start the server
for i in $(seq 120); do curl -s -o /dev/null "http://127.0.0.1:$PORT/index.html" && break; sleep 1; done
ssh -o BatchMode=yes -L $DP:127.0.0.1:$DP -R $PORT:127.0.0.1:$PORT windowspc "\"C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe\" --headless=new --remote-debugging-port=$DP --user-data-dir=$D --no-first-run --use-angle=swiftshader --enable-unsafe-swiftshader --mute-audio --window-size=1280,720 about:blank & ping -n 600 127.0.0.1 >nul" > "$2/edge.log" 2>&1 </dev/null &
TUNNEL=$!
EDGE_PORT=$DP node "$ROOT/tools/web/ump_cdp.mjs" "http://127.0.0.1:$PORT/index.html?autotest=1" "$2" "${PLAN:-$ROOT/tools/web/plan_autotest.json}"
kill $SERVER $TUNNEL 2>/dev/null
# stops only the Edge with this run's own profile folder, then removes that folder
ssh -o BatchMode=yes windowspc "powershell -NoProfile -Command \"Get-CimInstance Win32_Process -Filter \\\"Name='msedge.exe'\\\" | Where-Object { \$_.CommandLine -like '*ump_edge_$PORT*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep 2; Remove-Item -Recurse -Force $D -ErrorAction SilentlyContinue; 'profile left: ' + (Test-Path $D)\"" 2>/dev/null
grep -E "\[GMUMP autotest\] (FAIL|start|done|checks)|\[exception\]|\[timeout\]|Unhandled|\[cdp-error\]" "$2/console.txt"
