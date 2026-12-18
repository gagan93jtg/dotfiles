---
name: gagan-queue-gha-application-task
description: Queue one or more BranchServer Thor commands on the GitHub Actions "Application task" workflow (application-task.yml), strictly one after another, and return the Kubernetes job name (application-task-<id>) each run started. Use when the user asks to run, queue or kick off a Thor / one-off / application task on prod or staging via GHA.
---

# Queue GHA application tasks

Workflow: https://github.com/BranchIntl/BranchServer/actions/workflows/application-task.yml

## Inputs → workflow form

| Ask | Workflow field | Default |
|---|---|---|
| Branch ("Use workflow from") | `--ref` | `master` |
| Target env | `environment` (`prod` / `staging`) | `prod` |
| Thor command | `command` | required, from the user |
| Job size | `job_size` (`medium` / `large` / `xlarge`; workflow also takes `micro`, `small`) | required, from the user: one size for the batch, per command, or both (per command wins) |

`image_tag` is never set: prod rejects it, and empty means "the image running now".

Workflow rules the script enforces: prod runs only from `master`; staging cannot run from `master`. If the user picks staging without a branch, ask for the branch.

Ask only for what is missing: the commands and the job size. Don't confirm the defaults.

## Run

1. Write the commands to a file in the scratchpad, one per line. Put the size first when that command has its own size; leave it off to use the batch default:

   ```
   large one_off_tasks:kyc:backfill_current_addresses --start_user_id=42500000 --end_user_id=45000000
   one_off_tasks:kyc:backfill_facts --kind=dob_on_pan ...
   ```

2. Check the parse first; it prints `size | command` per line and queues nothing:

   ```bash
   DRY_RUN=1 bash ~/.claude/skills/gagan-queue-gha-application-task/queue.sh <commands_file> <default_size or ->
   ```

   Pass `-` as the default when every line carries its own size; a line with no size then fails the whole batch before anything is queued.

3. Run it in the background (each run can take a few minutes and the batch can exceed the shell timeout):

   ```bash
   bash ~/.claude/skills/gagan-queue-gha-application-task/queue.sh <commands_file> <default_size or -> [environment] [ref]
   ```

   It dispatches one run, follows it with `gh run watch` until it finishes, reads the job name from the run log, then queues the next command. Never queue them in parallel: the workflow's concurrency group keeps one pending run, so the others get cancelled.
4. The script stops at the first run that fails or can't be queued and leaves the rest unqueued (marked `not run` in the table). Report which command failed and its run URL.

A green run means the pod started, not that the task finished.

## Output

End with only the table the script prints:

| Command | Size | Job |
|---|---|---|
| `<command_1>` | large | `application-task-<id1>` |
| `<command_2>` | medium | `application-task-<id2>` |
