---
name: gagan-debug-in-worktree
description: Read a Linear ticket (and optionally a Slack thread or PR review comment), reproduce and fix the bug in a dedicated git worktree, verify with specs, raise a PR via gagan-pr-description, clean up the worktree, and return the PR link. Use when the user hands over a ticket/bug to debug and fix end-to-end, especially when the target branch differs from the branch currently checked out.
version: "1.0"
user-invocable: true
context: project
---

# Gagan Debug in Worktree

End-to-end bug fix loop: understand → isolate in a worktree → fix → verify → PR → clean up.
Deliverable is a **PR link**, not a narrated walkthrough.

## Inputs

- Required: a Linear ticket ID (e.g. `KYCIN-10665`), or a branch/PR the user names directly.
- Optional: a Slack message/thread link, or a PR review-comment link (e.g. a
  `github.com/.../pull/NNNNN#discussion_rNNNN` URL). Pull both in when given — the ticket for
  the "what/why", the thread/comment for the specific symptom or reviewer complaint.

## Workflow

1. **Gather context** (parallel where possible).
   - `mcp__linear-server__get_issue` for the ticket; `list_comments` if the description alone
     doesn't explain the bug.
   - If a Slack link was given: `slack_read_thread` (or `slack_read_channel` for a permalink)
     to pull the surrounding discussion.
   - If a PR review-comment URL was given: `gh api repos/<org>/<repo>/pulls/comments/<id>` to
     get the exact comment body, diff hunk, and commit it's anchored to — this is often the
     most precise description of the bug.
   - Read the linked commit/diff before forming a theory. Don't start editing on the ticket
     title alone.

2. **Identify the target branch.**
   - `git branch -a | grep -i <ticket-id>` (local and `remotes/origin/`) to see if work already
     exists for this ticket.
   - Branch exists → that's the target. Note whether it's already checked out somewhere with
     `git worktree list` — a branch can't be checked out twice.
   - No branch exists → this is a fresh fix. Always branch from `development`, without asking
     (this skill is for standalone bug fixes, not for stacking on an in-progress ticket sequence —
     that stacking convention is a separate concern, not this skill's default).

3. **Set up an isolated worktree** — never work in a branch that's already checked out elsewhere.
   - Sibling directory convention: `../<repo>-<ticket-slug>` (e.g. `../BranchServer-kycin-10665`),
     matching whatever convention already exists in `git worktree list`.
   - `git worktree add ../<repo>-<ticket-slug> <branch>` (existing branch) or
     `git worktree add -b <branch> ../<repo>-<ticket-slug> development` (new branch — always
     cut from `development`, no exceptions, no asking).

4. **Copy required local-only files into the new worktree before doing anything else** — do this
   without asking, it's just copying the user's own already-trusted local secrets to a sibling
   directory, not exposing them anywhere new.
   - From the *source* worktree the ticket work is based on (usually the main checkout), find
     gitignored files the app needs to boot: `git status --ignored=matching --porcelain -- config/`
     (this repo's known one is `config/master.key`; also check `.ssl/` if present).
   - Copy each one to the same relative path in the new worktree, creating parent dirs as needed.
   - Verify with `bundle check` and a throwaway `bundle exec rspec` load (any spec) before
     trusting the environment — a missing secret shows up as a cryptic `NameError`/`NoMethodError`
     during Rails boot, not a clear "file not found".

5. **Reproduce, then root-cause.** Run the failing spec(s)/repro steps first, unmodified, to
   confirm the failure. Then find the actual cause — read the commit that introduced the bug
   (`git log -p`, `git blame`), grep every caller of what you're about to touch, don't just patch
   the symptom the ticket names. If the bug is a spec regression from a prior commit, diff that
   commit against what it *should* have touched.

6. **Fix, scoped.** Smallest change that fixes the root cause. Match existing patterns in the
   file (e.g. how sibling cases in the same file already handle the "dead code" or "excluded"
   case) rather than inventing a new shape.

7. **Verify.**
   - Run the specific spec(s) named in the bug/ticket first.
   - If the fix touches shared spec setup/helpers (not just one spec file), also run the
     containing directory's full suite — a shared-context change can silently break unrelated
     specs.
   - `./bin/rubocop <changed files> -a` from the project directory being changed.

8. **Raise the PR.** Invoke the `gagan-pr-description` skill — don't duplicate its logic here.
   It handles commit/push, title, and body. Confirm with the user before invoking if they haven't
   already signaled they want a PR raised (they usually have, since that's this skill's point).

9. **Close the loop on the trigger, if there was one.**
   - Given a PR review-comment URL: reply on that thread (`gh api .../pulls/comments -F in_reply_to=<id> -f body=...`)
     confirming what was fixed and in which commit. Keep it factual — one or two sentences.
   - Given a Slack thread: only reply there if the user asks; don't post to Slack unprompted.

10. **Clean up the worktree** — only after confirming `git status --short` is clean and the
    branch is pushed (the PR step's push counts). Then `git worktree remove ../<repo>-<ticket-slug>`.
    Never remove a worktree with uncommitted or unpushed work without asking first.

11. **Reply**: the PR URL, plus one line on anything non-obvious found during root-causing (e.g.
    "the earlier cleanup commit also swept up an unrelated active subtype — restored it"). Nothing else.

## Guardrails

- Never silently discard changes in a worktree you're about to remove — check `git status`
  first, every time, no exceptions even under time pressure.
- Never touch the branch/worktree the user is currently sitting in for a *different* ticket than
  the one they handed you — that's what step 3 is for.
- Secrets copied in step 4 are local-machine convenience only — never commit them, never echo
  their contents into chat, logs, or the PR body.
- If `gagan-pr-description` reports a PR already exists on this branch, don't create a second one
  — follow its own rule (show the URL, ask before editing).
