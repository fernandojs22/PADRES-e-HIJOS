# LLM Module Tracker

Use one row per module. Assign either {agent.claude-code-or-codex}or Codex to each module and record the exact model ID and reasoning effort when available. Count implementation runs, fixes, and retries from that agent.

Agent time is the sum of run durations. Elapsed time is the time from the first run start to the final run finish. Leave unknown measurements blank, use `0` for a measured zero, and mark token or cost totals as `partial` when some run data is missing.

| # | Module | Key deliverables | Done when | Agent | Agent Plan | Model / effort | Runs | Agent time | Elapsed time | Input tokens | Output tokens | Est. cost | Status | Evidence / notes |
|---|---|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---|---|
| M0 | Foundation docs | Foundation documents listed in the roadmap | Docs reviewed and committed | {agent.claude-code-or-codex}| Pro ($20/month) | {model.name}  / {reasoning} | 1 | 13.0 min | 13.0 min | 3,472,796 (3,286,334 cache reads) | 49,093 | $2.57 | Done | Commit 7ace990. Planning plus foundation docs in one run. |
| M1 | Workspace & toolchain | Cargo workspace, pinned stable Rust, formatting, lints, license and advisory policies, empty crates | | {agent.claude-code-or-codex}| Pro ($20/month) | {model.name} / {reasoning} | 2 | 24.5 min | 25.2 min | 12,582,745 (12,523,313 cache reads) | 39,546 | $4.26 | Done | Commit bf93280. Second run answered a tool-install question. |


Status values are Planned, In progress, Blocked, In review, and Done. Record the PR, commit, or test result in Evidence / notes before marking a module Done.

## How the figures are measured

- Source: the {agent.claude-code-or-codex} session transcript {session.sources}.
  Each module runs from its "start implementing Mx" prompt to the last assistant message before
  the next module's prompt.
- Runs: user prompts inside the module, including runs resumed after a context compaction.
- Agent time: sum of each run's time from prompt to last assistant message. Elapsed time: first
  prompt to last assistant message of the module.
- Input tokens: uncached input plus cache writes plus cache reads, with cache reads shown in
  brackets. Output tokens include thinking. Assistant messages are counted once per message id.
- Est. cost: tokens weighted as input 1, output 5, cache read 0.1 and cache write 2, scaled so the
  weights reproduce the cost the client recorded for M0 and M1 together ($7.22). Treat it as an
  estimate, not an invoice.
- Agent Plan: the subscription the work ran under. On the Pro plan ($20/month) usage is covered
  by the subscription, so Est. cost is the equivalent API price, not money spent per module.
- Times are UTC.