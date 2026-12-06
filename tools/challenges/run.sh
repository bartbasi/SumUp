#!/bin/sh
# Compiles and runs the challenge tools (plain Java 17, no libraries) from the repo root.
#   tools/challenges/run.sh check                     the solver on CHX (AT-205), prints ok lines
#   tools/challenges/run.sh fixture [SEED COUNT]      writes tests/core/fixtures/challenge_cross_check.json
#   tools/challenges/run.sh gen STOPS MINUTES SEED    searches the stops (comma list), at most 4 threads
#   tools/challenges/run.sh refresh                   re-measures every saved stop in full and rewrites its report files
#   tools/challenges/run.sh report                    merges the stops into report.json, report.md and src/core/challenge_data.gd
set -e
mkdir -p build/challenges
javac -d build/challenges tools/challenges/java/*.java
case "$1" in
  check) java -cp build/challenges Check ;;
  fixture) java -cp build/challenges Fixture "${2:-7}" "${3:-1000}" tests/core/fixtures/challenge_cross_check.json ;;
  gen) timeout 12000 java -Xmx3g -cp build/challenges Gen --stops="$2" --minutes="$3" --seed="$4" --threads=4 ;;
  refresh) timeout 12000 java -Xmx3g -cp build/challenges Gen --refresh --threads=4 --stops=1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30 ;;
  report) java -cp build/challenges Report ;;
  *) echo "usage: run.sh check|fixture|gen|refresh|report" ; exit 1 ;;
esac
