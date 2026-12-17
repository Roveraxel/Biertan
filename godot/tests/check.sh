#!/bin/bash
# The whole safety net (audit 2026-12-17). Run from godot/ before every push:  tests/check.sh [--sweep]
#   1. validate: every level built headless, LayoutCheck + the ground-layer table
#   2. story:    one bot plays the game from the stână to the wedding, no script errors allowed
#   3. --sweep:  screenshots of every level (needs the web build served on :8765), into /home/claude/sweep_<date>
cd "$(dirname "$0")/.." || exit 2
GODOT=/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64
fail=0
timeout 1800 "$GODOT" --headless -s tests/validate.gd > /tmp/validate.txt 2>&1
grep -E "^LAYOUT|^LAYERS" /tmp/validate.txt | grep -v " done:"
grep -E "SCRIPT ERROR" -A1 /tmp/validate.txt | head -6
grep "^VALIDATE" /tmp/validate.txt || { echo "VALIDATE did not finish"; fail=1; }
grep -q "^VALIDATE: 0 issues" /tmp/validate.txt || fail=1
grep -q "SCRIPT ERROR" /tmp/validate.txt && fail=1
tests/story.sh /tmp/story.txt || fail=1
if [ "$1" == "--sweep" ]; then python3 tests/sweep/sweep.py "/home/claude/sweep_$(date +%Y%m%d_%H%M)"; fi
[ $fail -eq 0 ] && echo "CHECK PASS" || echo "CHECK FAIL"
exit $fail
