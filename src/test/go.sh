#!/bin/bash
# go.sh SCRIPT|test : run the translated game under Wine; screenshots on request
cd run || exit 1
export WINEDEBUG=-all WINEPREFIX=${WINEPREFIX:-$HOME/.wine} DISPLAY=:77
pgrep -f "Xvfb :77" >/dev/null || (Xvfb :77 -screen 0 1280x960x24 >/dev/null 2>&1 & sleep 2)
rm -f shot.req run.log
( while true; do if [ -f shot.req ]; then n=$(cat shot.req); import -window root "$n.png"; rm -f shot.req; fi; sleep 0.05; done ) & W=$!
env -i HOME=$HOME PATH=$PATH WINEPREFIX=$WINEPREFIX DISPLAY=:77 WINEDEBUG=-all timeout ${T:-200} wine ../bin/Debug/net8.0/win-x64/v3.exe ../book.tsv $1 >wine.out 2>&1
kill $W; cat run.log | head -${N:-60}
