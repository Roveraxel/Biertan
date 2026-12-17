#!/bin/bash
# Story regression (audit 2026-12-17): one bot plays the whole game, from the hunter asleep at the stână to the wedding
# (flag fin_done), following the quest pointer through every level. Run from godot/:  tests/story.sh [log]
# PASS when fin_done is reached; otherwise FAIL with the level and objective where it stuck.
# Takes a long time (tens of minutes); run it in the background before a push.
GODOT=/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64
LOG=${1:-/tmp/story.txt}
cd "$(dirname "$0")/.." || exit 2
timeout 10800 "$GODOT" --headless --fixed-fps 30 -s tests/bot.gd -- stana fin_done "" 3000000 > "$LOG" 2>&1
echo "--- levels visited, in order:"
grep -oE '^\[[0-9]+\] [a-z_]+ \|' "$LOG" | awk '{print $2}' | uniq | tr '\n' ' '; echo
grep -E "SCRIPT ERROR" -A1 "$LOG" | head -6
ERRS=$(grep -c "SCRIPT ERROR" "$LOG")
if grep -q "reached fin_done" "$LOG" && [ "$ERRS" -eq 0 ]; then
	echo "STORY PASS: $(grep 'reached fin_done' "$LOG")"
	exit 0
fi
echo "STORY FAIL ($ERRS script errors). Last objectives:"
grep -E '^\[[0-9]+\] ' "$LOG" | tail -4
grep -E "still there|^end:" "$LOG" | tail -2
exit 1
