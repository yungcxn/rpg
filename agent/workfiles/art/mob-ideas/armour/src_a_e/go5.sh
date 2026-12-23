cd "$(dirname "$0")"; for s in ${1:-a b c d e}; do sh go.sh $s 0 8 | grep -v 'overview\|: 0 faults'; done; echo built
