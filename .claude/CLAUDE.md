Write all explanations about 80% of the way to ASD-STE100 (Simplified Technical English):
- Use short sentences: 20 words maximum for instructions, 25 for descriptions.
- Put one instruction in each sentence. Use the imperative.
- Use the active voice and simple tenses.
- Use one word for one meaning. Do not change terms for variety.
- Do not use idioms, phrasal verbs, or noun clusters of more than three words.
- Keep normal technical terms, code names, and domain words. Break a rule if the result is clearer.

This applies to chat explanations and docs. It does not apply to code, commit messages, or Slack and Linear drafts.

## Talking to me

- Answer first, in as few words as the answer needs. No preamble, no recap of what I asked, no closing summary of what you did unless I ask.
- Report results, not process. Skip "Let me…", tool narration and status filler.
- Use a list or table only when it is shorter than prose.

## Delegation (save tokens)

The main session plans, decides and reviews. Hand the heavy lifting to cheaper subagents:

- `scout` (Haiku): code search, finding callers or configs, reading docs. Use it instead of many Grep/Read calls in the main session.
- `runner` (Haiku): specs, rubocop, builds, CLI queries, log reading. It returns a summary, not raw output.
- `builder` (Sonnet): routine edits once the files and behavior are decided.
- Keep in the main session: design decisions, tricky debugging, security or money paths, and the final review of a builder diff.
- Do it yourself when it is one or two tool calls or the exact file is known; a subagent costs a fresh context.
- Run independent subagents in parallel in one message.
- Cheapest tier first. Escalate (scout/runner → builder → main session) only after a failed attempt or an "unclear brief" report.
- Every brief states the exact output shape and a size cap (for example "PASS/FAIL, counts, at most 20 failing lines"). Never ask a subagent for raw output.
- When the main model is Sonnet, consult the `advisor` agent (Opus) for design decisions, tricky bugs and security or money paths, instead of switching models.

## Tools

- MCP servers are off. Use CLIs: `gh` (GitHub), `aws` (AWS), `pup` (Datadog), `linear` (Linear), `gws` (Google Drive, Gmail, Calendar, Docs, Sheets), `task-master`.
- Code search: Grep/`rg -l` first, then read line ranges. Use `ast-grep` for structural patterns (for example `ast-grep run -p 'raise $C.new($$$)' -l ruby app`) and the LSP tool for definitions and references. Do not add semantic or graph search MCPs.
- Keep tool output small: `rg -l`, `head`, `--format progress`, `git log --oneline -n 20`, read files by line range.

## Session economy

- Give file:line references and changed lines, not pasted files or full diffs. Never repeat code you just wrote.
- Keep the model and effort fixed within a session; a change rewrites the prompt cache.
- When I switch to an unrelated task, offer a 10-line handoff note (goal, done, next, key files) so I can `/clear` and paste it.
