---
name: gagan-pr-description
description: Create a draft GitHub PR with a short sectioned body, auto-commit/push if needed, and return only the PR link. Use when the user asks to create or raise a PR, open a pull request, or write a PR description for submission.
version: "3.0"
user-invocable: true
context: project
---

# Gagan PR Description

Deliverable is a **draft PR URL**, not markdown in chat. Never paste the body in the response.

The body answers **what changed, what breaks, how to check**. Nothing else. Design rationale
goes in a separate comment, and only when a reviewer would otherwise challenge the choice.

## Hard rules

1. Base branch `development`. PR is created as a **draft**.
2. Title: `TICKET-ID: Sentence case imperative summary` — e.g. `KYCIN-10607: Prefill PAN from partner lead soft offer`. Capital after the colon. ~8 words max.
3. Existing PR on this branch → **do not create**. Show the URL, say what you'd change in the body, ask before running `gh pr edit`. Same for "rewrite my PR description".
4. Manual testing boxes always unchecked: `- [ ]`.
5. Uncommitted changes → stage and commit (repo style from `git log`); never `.env`, keys, credentials. Unpushed → `git push -u origin HEAD`.
6. `ticket_id` from branch name, commits, or Linear context. Not inferable → ask once, don't invent.

## Length budget — same at every diff size

A 40-file PR gets the same body as a 2-file PR. Large diff → summarise themes, never add bullets.

| Section | Exact heading | Budget |
|---|---|---|
| 1 | `## 1. Pull request overview` | **≤4 bullets, ≤35 words each** |
| 2 | `## 2. Release & monitoring plan` | **0–2 plain bullets**, or `none` |
| 3 | `## 3. Manual testing` | **≤3** `- [ ]` items |
| 4 | `## 4. Unit testing` | **1 line**, or `none` |
| 5 | `## 5. Migration testing` | **1 line**, or `none` |

Use `none`, not `N/A`. Sections 1–5 only — no CI Pipeline block, no template placeholders, no agent boilerplate.

## Per-section rules

**§1 Overview.** Bullet 1 = why (symptom, or user/business impact). Bullets 2–3 = what changed,
behaviour-level. Optional last bullet = risk or fallback, when the change touches behaviour,
permissions, money, eligibility, or admin. Plain bullets — no bold labels, no `Why:`/`What:`
prefixes, no sub-headings, no nested clauses stacked with semicolons. No file inventories.

**§2 Release & monitoring plan.** One rollout note and/or one thing to watch, with a dashboard
link if it exists. Keep the template heading exactly — do not rename it to "what could break".
No bold sub-points. Nothing to watch → `none`.

**Never in the body:** stacking notes ("stacked on #35994, retarget after merge"), out-of-scope
lists, ticket-splitting commentary, alternatives considered. Cut them. That's what the ticket is for.

**§3 Manual testing.** Concrete paths a reviewer or you can actually run — user journey or admin
URL. Not "verify specs pass". Max 3. If the change is UI-, copy-, or screen-visible, put
`<!-- paste screenshots -->` on the first line of §3, and tell the user in the chat reply to paste one or two.

**§4 Unit testing.** One line naming a real spec path from the diff:
``Added `spec/services/kyc/vkyc/creation_service_spec.rb`: <scenarios in one phrase>.`` Group the
scenarios; never one bullet per example, never mirror §3. No spec files in the diff → `none`.

**§5 Migration testing.** `none` when no `db/migrate/` or structure change. Otherwise one line on
what was validated, or the [migration checklist](https://github.com/BranchIntl/BranchServer/raw/development/.github/pr_templates/migration_tests.md).

## Rationale comment

Post **only** when the diff contains a choice a reviewer could reasonably challenge — placement,
ordering, a rejected simpler approach, a deliberate non-change. Mechanical or obvious PRs get no
comment.

`gh pr comment <url> --body ...`, **≤3 plain bullets**, no headings, no bold. One decision per
bullet: what was chosen, what was rejected, why. Everything cut from §1 that still matters lands here.

## Workflow

1. **Preflight** (parallel): `git status`, `git diff development...HEAD`, `git log development..HEAD --oneline`, `git branch --show-current`, `gh pr list --head "$(git branch --show-current)" --base development --json url,number`.
   - PR exists → rule 3. No commits and no changes → stop, nothing to PR.
2. Commit and push if needed.
3. Derive `ticket_id` + summary.
4. Write the body, run the self-check, `gh pr create --base development --draft --title ... --body ...`.
5. Post the rationale comment if it earns one.
6. Reply: **the PR URL**, plus at most one line ("paste a screenshot in §3" / "posted design notes as a comment").

## Self-check before `gh pr create`

- [ ] §1 ≤4 bullets, every bullet ≤35 words, none of them a rewording of another.
- [ ] Every claim is backed by the diff — no invented files, behaviour, or numbers.
- [ ] §4 names a spec path that exists in the diff, or says `none`.
- [ ] No scenario appears in both §3 and §4.
- [ ] §2 uses the exact template heading, ≤2 bullets or `none`, no bold.
- [ ] No stacking note, out-of-scope list, or alternatives-considered text anywhere in the body.
- [ ] Title is `TICKET-ID: Sentence case`, scope matches §1, no claim the body doesn't make.
- [ ] Tone factual — not "improves", "enhances", "refactors for clarity" without the user-visible effect.
- [ ] Whole body readable in under 30 seconds.

## Example

**Title**: `KYCIN-10682: Exclude deleted loans from VKYC 21-month check`

```markdown
## 1. Pull request overview
- VKYC 21-month eligibility counted deleted loans, so some users qualified before the real 21-month mark.
- Branch age now uses the earliest non-deleted loan only.
- Intended: users with only deleted loans stop qualifying.

## 2. Release & monitoring plan
- Watch VKYC eligibility volume post-deploy.

## 3. Manual testing
- [ ] User with only deleted loans does not qualify for VKYC.
- [ ] User whose oldest active loan is ≥21 months still qualifies.

## 4. Unit testing
Updated `user_branch_age_in_months` spec: no loans, threshold edges, deleted-only, mixed.

## 5. Migration testing
none
```
