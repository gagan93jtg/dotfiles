#!/usr/bin/env bash
# Map application-task job names to the Thor command and GHA run that started them.
#
# usage: find_commands.sh <id or application-task-id>... [--runs N]
# prints: job<TAB>run_url<TAB>job_size<TAB>command   (one line per job found)
#
# Scans the newest N (default 50) "Application task" runs, newest first, and
# stops once every job is found.
set -uo pipefail

REPO=BranchIntl/BranchServer
limit=50
jobs=()
while [ $# -gt 0 ]; do
  case $1 in
    --runs) limit=$2; shift 2 ;;
    *) jobs+=("application-task-${1#application-task-}"); shift ;;
  esac
done
[ ${#jobs[@]} -eq 0 ] && { echo "usage: $0 <job id>... [--runs N]" >&2; exit 2; }

remaining=" ${jobs[*]} "
for run_id in $(gh run list -R "$REPO" --workflow=application-task.yml --limit "$limit" --json databaseId -q '.[].databaseId'); do
  [ -z "${remaining// /}" ] && break
  log=$(gh run view "$run_id" -R "$REPO" --log 2>/dev/null)
  job=$(grep -oE 'application-task-[0-9]{9,}' <<<"$log" | head -1)
  [ -n "$job" ] && [[ "$remaining" == *" $job "* ]] || continue
  command=$(grep -m1 -E '^.*\bcommand: ' <<<"$log" | sed -E 's/.*command: //')
  size=$(grep -m1 -E '\bjob-size: ' <<<"$log" | sed -E 's/.*job-size: //')
  printf '%s\t%s\t%s\t%s\n' "$job" "https://github.com/$REPO/actions/runs/$run_id" "$size" "$command"
  remaining=${remaining/ $job / }
done

for job in $remaining; do echo "$job	not found in the last $limit runs" >&2; done
