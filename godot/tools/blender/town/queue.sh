#!/bin/bash
# renders each name given (name or name:rows) one after another
for q in "$@"; do n=${q%%:*}; r=${q#*:}; [ "$r" = "$q" ] && r=3; rm -f ${n}_[0-2][0-3]* ${n}.done; python3 ${n}_ground.py; python3 $n.py > $n.log 2>&1; python3 kstitch.py $n $r > $n.slog 2>&1; touch $n.done; done
