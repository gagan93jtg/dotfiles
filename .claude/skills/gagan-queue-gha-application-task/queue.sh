#!/usr/bin/env bash
# Queue BranchServer "Application task" runs one at a time and print the
# Kubernetes job name each run started.
#
# usage: queue.sh <commands_file> [default_job_size|-] [environment=prod] [ref=master]
#   commands_file: one line per run, "<job_size> <thor command>" or just
#   "<thor command>" (then default_job_size is used). Blank and # lines skipped.
#
# One at a time because the workflow's concurrency group keeps a single
# pending run: queueing n at once cancels n-1 of them.
set -uo pipefail

REPO=BranchIntl/BranchServer
WORKFLOW=application-task.yml
SIZES=" micro small medium large xlarge "
commands_file=$1
default_size=${2:--}
environment=${3:-prod}
ref=${4:-master}

case $environment in prod|staging) ;; *) echo "bad environment: $environment" >&2; exit 2 ;; esac
if [ "$environment" = prod ] && [ "$ref" != master ]; then echo "prod runs only from master" >&2; exit 2; fi
if [ "$environment" = staging ] && [ "$ref" = master ]; then echo "staging cannot run from master" >&2; exit 2; fi
if [ "$default_size" != - ] && [[ "$SIZES" != *" $default_size "* ]]; then echo "bad default job_size: $default_size" >&2; exit 2; fi

# Parse and validate every line before queueing anything.
sizes=()
commands=()
while IFS= read -r line || [ -n "$line" ]; do
  line=$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
  if [ -z "$line" ] || [ "${line:0:1}" = "#" ]; then continue; fi

  first=${line%%[[:space:]]*}
  if [ "$first" = "$line" ] && [[ "$SIZES" == *" $first "* ]]; then
    echo "size with no command: $line" >&2
    exit 2
  elif [[ "$SIZES" == *" $first "* ]]; then
    size=$first
    command=$(printf '%s' "${line#"$first"}" | sed -e 's/^[[:space:]]*//')
  elif [ "$default_size" != - ]; then
    size=$default_size
    command=$line
  else
    echo "no job size for: $line" >&2
    exit 2
  fi
  sizes+=("$size")
  commands+=("$command")
done < "$commands_file"

if [ ${#commands[@]} -eq 0 ]; then echo "no commands in $commands_file" >&2; exit 2; fi
if [ "${DRY_RUN:-}" = 1 ]; then
  for i in "${!commands[@]}"; do echo "${sizes[$i]} | ${commands[$i]}"; done
  exit 0
fi

results=()
status=0
for i in "${!commands[@]}"; do
  command=${commands[$i]}
  size=${sizes[$i]}

  echo "==> queueing ($size): $command"
  url=$(jq -n --arg e "$environment" --arg c "$command" --arg s "$size" \
          '{environment: $e, command: $c, job_size: $s}' \
        | gh workflow run "$WORKFLOW" -R "$REPO" --ref "$ref" --json 2>&1 | grep -oE 'https://github.com/[^ ]+/actions/runs/[0-9]+' | head -1)
  run_id=${url##*/}
  if [ -z "$run_id" ]; then
    echo "could not read the run id for: $command; stopping" >&2
    results+=("| \`$command\` | $size | NOT QUEUED |")
    status=1
    break
  fi
  echo "    run: $url"

  # A just-dispatched run can 404 for a few seconds; wait until the API sees it.
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
    gh run view "$run_id" -R "$REPO" --json status > /dev/null 2>&1 && break
    sleep 5
  done
  until gh run watch "$run_id" -R "$REPO" --interval 10 > /dev/null 2>&1; do
    [ "$(gh run view "$run_id" -R "$REPO" --json status -q .status 2>/dev/null)" = completed ] && break
    sleep 10
  done
  conclusion=$(gh run view "$run_id" -R "$REPO" --json conclusion -q .conclusion)
  job=$(gh run view "$run_id" -R "$REPO" --log 2>/dev/null | grep -oE 'application-task-[0-9]{9,}' | head -1)
  echo "    $conclusion: ${job:-no job name in log}"

  if [ "$conclusion" != success ]; then
    results+=("| \`$command\` | $size | FAILED ($conclusion) ${job} $url |")
    status=1
    break
  fi
  results+=("| \`$command\` | $size | \`$job\` |")
done

echo
echo "| Command | Size | Job |"
echo "|---|---|---|"
printf '%s\n' "${results[@]}"
for ((j = ${#results[@]}; j < ${#commands[@]}; j++)); do
  echo "| \`${commands[$j]}\` | ${sizes[$j]} | not run |"
done
exit $status
