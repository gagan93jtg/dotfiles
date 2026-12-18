---
name: gagan-application-task-progress
description: Report live progress of BranchServer application-task Kubernetes jobs (application-task-<id>) from Datadog logs - latest batch, % done, speed, ETA, errors grouped by kind, completion summary and pod memory against its limit. Use when the user gives application-task ids / pod ids and asks for progress, an update, status, "update now", errors, or memory.
---

# Application task progress

Input: one or more job ids, as `1796266257` or `application-task-1796266257`. Normalise to `application-task-<id>`.

Datadog tools: `search_datadog_logs` and `get_datadog_metric` from the datadops plugin (`mcp__plugin_datadops_datadog__*`; load with ToolSearch if deferred). Every query filters on the tag `kube_job:application-task-<id>`. Use `from: now-7d` (or older if the job is older).

## 1. Range (once per job per session)

% done needs the command's `--start_user_id` / `--end_user_id` (either spelling, `_` or `-`). Get them, in this order:

1. Already known in this session (the user gave the command, or `gagan-queue-gha-application-task` queued it).
2. `bash ~/.claude/skills/gagan-application-task-progress/find_commands.sh <id>... [--runs N]` prints `job, run url, size, command` for each job found in the newest N (default 50) GHA runs. About 4s per run scanned, so run it once and remember the result.
3. If not found: ask the user for the end ID. Until then show progress without % or ETA, never a guessed end.

## 2. Logs, in parallel for all jobs

- **Latest**: `kube_job:application-task-<id>`, limit 3, `extra_fields: ["payload*"]`. If the newest message ends in `complete` (`Backfill complete`, `Backfill current addresses complete`, `Validate and clear legacy complete`), the job is done: report its `extras` counts (`total_users`, `counts` / `backfill` / `validation`, `cleared`, `accounted`). `[FILTERED]` counts are scrubbed by Datadog; derive them as total minus the known ones and say so.
- **Latest batch**: if the newest line is not `Processing batch` (e.g. `Cleared legacy value for batch`), query `kube_job:<job> "Processing batch"`, limit 1. `extras.last_id` is the progress marker.
- **Start**: `kube_job:<job> "Processing batch"`, `sort: timestamp`, limit 1 → start time and first id.
- **Errors**: `kube_job:<job> status:error`, `use_log_patterns: true`, `clustering_pattern_field: "@payload.extras.error"` → count per error kind, first/last seen. Do not rely on `pattern_group_by: ["kube_job"]`: it comes back empty; query one job at a time instead.
- **Warnings**: same with `status:warn -"Bunny" -"datadog" -"ConfigMapWatcher" -"image_processing"` (drops boot noise). `Fact/legacy value mismatch` is the one that matters.

Datadog prints ids in scientific notation (`4.1636948e+07`); write them out in full (41,636,948).

Datadog timestamps are UTC. Show every time to the user in IST (UTC+5:30), labelled IST; pass UTC to the tools.

**No logs at all** for a job older than about 3 days means its logs have aged out of the index (`kube_job:application-task-1796537473` had none 4 days later). Fall back to metrics: `max:kubernetes_state.job.succeeded{...} by {kube_job}` and `...job.failed` (scalar, `max`) give the outcome, and the last 10-minute bucket of `kubernetes.memory.usage` (timeseries, `.rollup(max, 600)`) gives the end time. Cleared counts are lost; say so.

## 3. Memory (one call for all jobs)

`get_datadog_metric`, `response_format: scalar`, from job start to now:
`max:kubernetes.memory.usage{kube_job:A OR kube_job:B} by {kube_job}` with `aggregator: last` and `max`, plus `max:kubernetes.memory.limits{...} by {kube_job}`. Report final/peak usage as % of limit. If the last value is the peak, memory is still growing: flag it and project usage at the end of the range at the current rate per id. The current-address backfill leaked about 13 KB per user (28 GB over 2.1M users) in December 2026.

## 4. Compute

- covered = latest `last_id` − start id; % done = covered / (end − start).
- speed: ids/min since the previous check in this session if there is one, otherwise since start. Say which.
- ETA = remaining ids / current speed, as an IST time.
- Progress is by user id, not user count: ids are sparse, so % is approximate.

## Output

Lead with one line: how many are running / done / failed, and the timestamp of the newest log.

| Job | Command (short) | Latest batch (IST) | Latest id | % done | Speed | ETA (IST) | Errors | Memory (% of limit) |
|---|---|---|---|---|---|---|---|---|

Then, only where there is something: per job, errors grouped by kind with counts, mismatch warnings, a completion summary, or a memory warning. When the user asks again ("update now"), re-run steps 2–4 and show the change since the last check. Once a job is reported done, drop it from later updates unless the user asks for it again. Keep user ids in counts; list at most 50 ids.
