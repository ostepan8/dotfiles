# Agent Orchestration

## Available Agents

Located in `~/.claude/agents/`:

| Agent | Purpose | When to Use |
|-------|---------|-------------|
| planner | Implementation planning | Complex features, refactoring |
| architect | System design | Architectural decisions |
| tdd-guide | Test-driven development | New features, bug fixes |
| code-reviewer | Code review | After writing code |
| security-reviewer | Security analysis | Before commits |
| build-error-resolver | Fix build errors | When build fails |
| e2e-runner | E2E testing | Critical user flows |
| refactor-cleaner | Dead code cleanup | Code maintenance |
| doc-updater | Documentation | Updating docs |

## Immediate Agent Usage

No user prompt needed:
1. Complex feature requests - Use **planner** agent
2. Code just written/modified - Use **code-reviewer** agent
3. Bug fix or new feature - Use **tdd-guide** agent
4. Architectural decision - Use **architect** agent

## Local model first (Owen, 2026-12-09)

Send bulk work to the local model before you spend paid tokens on it. Use the `local-agent`
skill. The worker is Claude Code on Qwen4-35B-A3B on the Studio, at about 200 tok/s, for free.

- **Send by default:** summaries of big files or logs, test-failure triage, renames,
  pattern-following edits, boilerplate, tests that follow an existing pattern, bulk
  extraction or classification, and first drafts.
- **Keep on Claude:** hard debugging, design, security, and anything costly to get wrong.
- You plan the task and check the result. Never merge worker output you have not read and tested.
- If several independent pieces exist, run several workers at once (limit in the skill).
- Record a verdict for every run, so `local-agent stats` shows what is worth sending.

## Parallel Task Execution

ALWAYS use parallel Task execution for independent operations:

```markdown
# GOOD: Parallel execution
Launch 3 agents in parallel:
1. Agent 1: Security analysis of auth module
2. Agent 2: Performance review of cache system
3. Agent 3: Type checking of utilities

# BAD: Sequential when unnecessary
First agent 1, then agent 2, then agent 3
```

## Multi-Perspective Analysis

For complex problems, use split role sub-agents:
- Factual reviewer
- Senior engineer
- Security expert
- Consistency reviewer
- Redundancy checker
