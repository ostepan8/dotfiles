---
name: local-agent
description: Hand a self-contained task to a worker agent running on Owen's local model (Claude Code on the nephos `qwen4-35b-a3b-nephos-uncensored` tier, Qwen4-35B-A3B on the Mac Studio) instead of doing it with paid Claude tokens. Use for bulk, mechanical or easy-to-check work, such as summarizing big files or logs, triaging test failures, pattern-following edits, renames, boilerplate, bulk extraction or classification, and first drafts you will review. Also use when Owen says "use the local agent", "offload this", "send it to qwen", "save tokens", or asks how well the local agent does (`local-agent stats`). Keep hard debugging, design and anything costly to get wrong on Claude.
---

# local-agent

Claude plans and checks. The local model does the bulk work for free. The worker is a full
Claude Code session on the local model, so it can read files, edit, and run commands.

```bash
LA=~/.agents/skills/local-agent/scripts/local-agent
$LA run --dir <repo> --label <kind> "<task>"     # or: -f task.md
$LA verdict <id> accept|partial|reject [--note "why"]
$LA stats                                        # accept rate per label
$LA clean <id>                                   # drop its worktree and branch
```

## How a run works

- In a git repo, the worker gets its own worktree on branch `la/<id>`, cut from HEAD.
  Your checkout is never touched. Its edits are committed on that branch.
- Outside a repo, or with `--no-worktree`, it runs in place. Use that only for read-only tasks.
- `run` blocks and prints one JSON object: `status` (ok, error or timeout), `result` (the
  worker's report), `branch`, `files_changed`, `diff_stat`, `duration_s`.
- The default timeout is 20 min (`--timeout MIN`). The worker can't ask questions.
- To run several at once, use Bash `run_in_background`. Run 12 or fewer. They share one
  server, so each turn slows as you add workers (measured 2026-12-10, 20-40K contexts, each
  worker's next turn reuses its cached prompt):
  - 8 workers: about 20 s to first token, about 45 tok/s in total.
  - 12 workers: about 29 s to first token, about 55 tok/s in total.
  - A worker's first turn (nothing cached) takes 1-2 min at 8-12 workers.
- Keep each worker's max_tokens modest. Each request reserves prompt + max_tokens of KV.

## Write the task so a smaller model can finish it

- Give the exact files, the goal, and how to verify it (the test command).
- One task per run. Split big work into pieces you can check one at a time.
- Say what not to touch.
- Its context is 131K tokens, so point it at files rather than pasting them.

## Always check the work

1. Read `result`, then `git -C <repo> diff HEAD...la/<id>`.
2. Run the tests yourself. Never trust its "tests pass" on its own.
3. If it's good, `git -C <repo> merge la/<id>` (or cherry-pick), then `clean <id>`.
   If it's partly good, fix it up yourself or rerun with a narrower task.
4. **Always record a verdict.** `stats` is how Owen learns which kinds of task are worth
   sending. Use a consistent `--label`: `bugfix`, `edit`, `tests`, `summarize`, `triage`,
   `extract`, `draft`.

## Traces

Every run saves `task.md`, `record.json`, `transcript.jsonl` (the worker's full Claude Code
session, plus `session/` for its subagents) and `diff.patch`. They go to
`~/.local/state/local-agent/traces/<id>` first, then move in the background to
`gpu3:/mnt/lacie/local-agent-traces/traces/<id>`, the 4 TB LaCie drive. Each sync also
copies `runs.jsonl` and every local-model Claude Code session (`~/.claude-local/projects`,
including plain `ccn` use) to `ccn-sessions/` there.

- If gpu3 is down, traces stay local and the next run or `local-agent sync` moves them.
  Failures are logged in `~/.local/state/local-agent/sync.log`.
- Never delete traces. They are the training and evaluation data for the local model.
- `LOCAL_AGENT_ARCHIVE` overrides the destination, and an empty value turns shipping off.

## When it fails

- `status: error` with a gateway message: check the tier (`nephos llm ls`) and the
  `nephos-admin` skill.
- Repeated rejects on one label: stop sending that kind of task, and tell Owen.

Tests: `scripts/test-local-agent` (fake worker, no model needed). Log:
`~/.local/state/local-agent/runs.jsonl`.
