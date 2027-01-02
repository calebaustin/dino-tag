#!/bin/bash
# Online play for real: runs the server on this Mac, puts a bad connection in front of it, and plays whole games through it. About a minute.
# LIVE=wss://... plays the same games through the real one.
cd "$(dirname "$0")/.."; T=$(mktemp -d); G=/Applications/Godot.app/Contents/MacOS/Godot; KIDS=()
trap 'kill -CONT "${KIDS[@]}" 2>/dev/null; kill "${KIDS[@]}" 2>/dev/null' EXIT
if [ -n "$LIVE" ]; then AT=$LIVE; DOOR=$LIVE; else AT=ws://127.0.0.1:8788; DOOR=ws://127.0.0.1:8787
cp online/worker.js online/wrangler.toml "$T/"
(cd "$T" && WRANGLER_SEND_METRICS=false exec ${WRANGLER:-npx wrangler} dev --port 8787 --local > "$T/server" 2>&1) & KIDS+=($!)
node tests/lag.js 8788 8787 & KIDS+=($!)
for i in {1..60}; do curl -s -m 1 http://127.0.0.1:8787/ | grep -q "meeting place" && break; sleep .5; done
fi
play() { local log=$1; shift; "$G" --headless --max-fps 60 --xr-mode off --path . -- --relay=$AT --log --auto "$@" > "$T/$log" 2>&1 & LAST=$!; KIDS+=($LAST); }
code() { for i in {1..60}; do local c=$(sed -n 's/^ONLINE CODE //p' "$T/$1" | head -1); [ -n "$c" ] && { echo "$c"; return; }; sleep .25; done; }
node tests/doors.js $DOOR &
# 1: a private game. Two friends vote, a round, then the host switches game from the scores
play a1 --name="MIGHTY HORN" --meet=host --dome=3 --start=9 --hide=3 --round=8 --switch=2 --speak
# 2: an open game found in the list by two strangers, one with a rude name. It starts itself when full
play b1 --meet=open --dome=3 --hide=3 --round=60 --speak
# 3: one headset goes to sleep, then the host vanishes
play c1 --meet=host --dome=4
A=$(code a1); C=$(code c1)
play a2 --name="TINY FANG" --meet=$A --want=2 --speak; play a3 --name="SWIFT EGG" --meet=$A --want=1
play b2 --name="5H1T" --meet=find; play b3 --meet=find
play c2 --name="SLEEPY REX" --meet=$C; C2=$LAST; play c3 --name="WILD CLAW" --meet=$C
play d1 --meet=BCDFG        # a code nobody has
( sleep 9; kill -STOP $C2; sleep 16; kill -CONT $C2; kill -9 $(pgrep -f -- "--meet=host --dome=4" | head -1) ) 2>/dev/null &
sleep ${LAST_FOR:-48}
for l in a1 a2 a3 b1 b2 b3 c1 c2 c3 d1; do echo "-- $l"; grep -E "votes for|SWITCH|LISTED|HIDE seekers|GRID seekers|RESULTS|left,|back to menu|join failed|hello|SCRIPT ERROR|ERROR:" "$T/$l" | grep -vE "leaked|still in use|RID" | cut -c1-200 | uniq | head -9; grep "rate=" "$T/$l" | tail -1 | cut -c1-260; done
grep -iE "error|exception" "$T/server" 2>/dev/null | head; echo "logs: $T"
