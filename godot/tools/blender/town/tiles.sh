#!/bin/bash
# tiles.sh name rows [tiles…]: renders only the named pieces ("-" = none, just repaints the ground), the others keep their buffers
cd /tmp/w/town; n=$1; r=$2; shift 2
[ -e ${n}_ground.py ] && python3 ${n}_ground.py; grep -q 'bridge((' $n.py && python3 bridgewater.py $n
[ "$1" = "-" ] || python3 $n.py $([ "$1" = all ] || echo "$@") > $n.log 2>&1
[ "$1" = "-" ] || ! grep -q "Traceback" $n.log || { echo "$n FAILED"; tail -3 $n.log; exit 1; }
grep -q 'bridge((' $n.py && python3 bridgewater.py $n
[ "$1" = all ] && true
python3 kstitch.py $n $r > $n.slog 2>&1; touch $n.done; echo "$n done $(date +%H:%M:%S)"
