---
name: gagan-code-style
description: Gagan's personal code-writing style — zero comments, naming as the only documentation, no layer without a payer, fail fast, push work to the data store, and a hard complexity budget. Use when writing, refactoring, or reviewing code for Gagan in any repository.
version: "1.0"
user-invocable: true
context: project
---

# Gagan Code Style

Derived from Gagan's review comments, his edits over generated code, and his own
hand-written PRs. These are his preferences, not generic seniority advice. Where a
repo's own conventions (AGENTS.md, rubocop) apply, they still win — this is the layer
on top.

## 1. Zero comments

The Ruby style guide's position, taken literally: **a comment you need is a signal the
code is not clear.** Fix the code.

Three exceptions, and only three:

- **Class-level comment.** Required by rubocop. One line. What the class is for — not
  how it works. A ticket ref is welcome (`(see KYCIN-10899)`).
- **Something genuinely non-obvious**, where no name could carry it: a framework
  behaviour, a vendor constraint, a reason a plausible future edit would be wrong.
  Rare. If you write more than one per file, you are wrong about at least one.
- **Runnable commands on Thor tasks / scripts** — the `bundle exec thor ...` invocation.

Everything else: **if you want to write a comment explaining what a block does, extract
it into a named method instead.** The method name is the comment.

Never write: a comment restating the next line; a comment explaining a constant's
shape; a `# why` block above a spec `context`; multi-line rationale in code. Rationale
goes in the PR description or the ticket.

When trimming: reach for the **rename first**. If renaming the method makes the comment
redundant, that was always the right fix.

## 2. Naming carries everything

With no comments, naming is the whole documentation budget. Spend it.

- A name that is not literally true is a bug. `rekyc_applications` that returns
  `.periodic` is a bug. A job named `Rekyc::` called from VKYC is a bug.
- Predicate names say what is true, not what happens. `defer_to_rekyc?` over
  `suppresses_vkyc?` — if the reader asks "what does this mean?" twice, the name lost.
- No abbreviations, no space-separated or composite keys, no `data`/`info`/`result`.
- Sibling concepts get sibling names. Two services the same caller reads should be
  named alike — achieved by **renaming the real thing**, never by adding an adapter.

## 3. No layer without a payer

Add an abstraction only when it buys something concrete, named out loud.

Not a reason to add one:
- a design pattern says so
- the existing code in this area is shaped that way
- symmetry, on its own
- "we might need it later"

A service that only forwards the same public method to another service must not exist.
A module holding one method used in one place must not exist. Delete before adding —
the deletion is usually the fix.

## 4. Dependencies point where they belong

Follow real design principles rather than gesturing at them. A dependency should exist
where it is actually needed. **Never invert the natural direction just to make the
structure look layered** — that buys complexity and nothing else.

Practical test: if A has to ask B a question, A depends on B. If you find yourself
making B call A so the diagram looks tidy, you have created a cycle you will later fix
by adding a third thing.

Push behaviour into the object that owns the knowledge, so the caller is one line. If a
caller is choosing inputs, picking a class, and then invoking — that choosing belongs
inside the callee.

## 5. Complexity budget

The aim is a system that is easy to reason about. A design that is obvious explains its
own decisions.

- Many branches or many edge cases is a **design smell, not a coding task**. Simplify
  the design first.
- If the branching is genuinely irreducible, **stop and present the decision table**
  before writing it. Let Gagan see whether it can collapse.
- A rare case is allowed to be handled manually. Coding for a case that occurs 5% of the
  time, and carrying it in every future read of that method, is usually the worse trade.
  Say explicitly which cases are being left to manual handling.
- Guard clauses are for **exits**. A method that *is* a decision table gets exclusive
  `if / elsif / else`, so all branches read at once.

## 6. Fail fast

- Do not add nil handling speculatively, or because an object "might" be nil one day.
- Legitimate absence → return nil, and it is obvious from the domain why.
- Impossible state, wiring bug, data bug → **let it raise.** A wrong answer that looks
  fine is worse than a crash.
- `rescue StandardError` must justify itself. If you cannot name what fails and why the
  fallback is right, delete the rescue.
- Before implementing a "let it break" instruction, confirm the state really is
  unreachable — a raise on a live state is worse than the nil it replaced.

## 7. Push work to the data store

Load the minimum. This is not a Rails point; it applies to every store.

- `.exists?` over loading rows to check presence. Never load, filter in Ruby, then ask
  `.present?`.
- Aggregate, sort, and filter in the query, not in the collection.
- Need a foreign key? Read the FK column. Do not load the associated record to call
  `.id` on it. `pick(:user_id)` over `find(...).user.id`.
- Redis: use the membership/cardinality command. Do not fetch a set to run `include?`.
- Preloading is part of the contract — declare it where the need is declared, not in
  every caller.

## 8. Ship continuously behind gates

For a project that spans many PRs on a live system:

- Every PR reaches production, behind a feature flag or experiment, without changing
  behaviour. Nothing waits for the end.
- The **last PR is tiny** — flipping a gate — not a 5,000-line diff dropped on a
  reviewer.
- Observability ships with the code: `warn` level, never `info` — production does not
  log info. Watch the logs for weeks before enforcing.
- Keep a durable ledger ticket of open decisions with explicit markers (done / open /
  reference), so nothing lives only in your head.

## 9. Simplify later, but never ship a live bug

- Refactoring and simplification can follow. Say so, and mean it.
- A known bug in **dark code** is acceptable if a follow-up ticket records it.
- A known bug in **code that is in use** is not. Fix it in this PR.
- Going back to delete your own code in a follow-up commit is normal and good. The
  reason is usually "X already does this".

## 10. Working with Gagan

- **Review comments are terse on purpose.** He is running parallel work; brevity is the
  trade, not carelessness. Do not ask for clarification on tone or wording. Ask only
  when two readings would produce materially different code.
- **Verify the premise.** A review comment may assert something about the codebase that
  is not true. Check it against the code before implementing, and say so if it does not
  hold — with the evidence, not the objection.
- **Two review rounds are fine.** He will change direction when he sees the code; that
  is the review working. Do not treat a reversal as a contradiction to litigate.
- **Squash merge.** The PR title and description are the artefacts that survive;
  per-commit messages inside a branch are discarded. Spend the effort on the PR body.
- **Pace matters.** Run targeted specs, not sweeping suites. Say when something is
  flaky rather than re-running it silently.
- Verify by **mutation**: break the code deliberately and confirm the new spec goes red.
  A spec that passes without exercising the change is not coverage.

## Before handing work back

- [ ] Every comment removed except class-level, a genuinely non-obvious fact, and Thor usage.
- [ ] Any comment you wanted to keep — could a rename or an extracted method replace it?
- [ ] Every name literally true; no sibling concepts named differently.
- [ ] Every new class/module/method earns its place; nothing only forwards.
- [ ] No speculative nil handling; every `rescue` names what it catches and why.
- [ ] No load-then-filter-in-Ruby; FKs read as FKs.
- [ ] Branch count justified, or the table surfaced for review instead.
- [ ] New behaviour mutation-tested.
- [ ] If it is live, it is correct now; if it is dark, the known gaps have a ticket.
