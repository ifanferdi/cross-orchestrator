---
name: cross-orchestrator
description: Delegate across providers, run a multi-role workflow, or smoke-test dispatch.
disable-model-invocation: true
---

# Cross-platform orchestration

If ~/.agents/cross-orchestrator-repo/agents/routing.yaml is missing, run `ruby ~/.agents/skills/cross-orchestrator/setup.rb` once before resolving roles.

Reuse the workspace. Create a worktree or workspace only on explicit request. For Orca tabs follow [lifecycle](ORCA.md) through cleanup. For route checks use [smoke tests](SMOKE-TEST.md). Honor explicit assignments and per-run overrides.

1. For implementation tasks, select `simple-planner` for bounded work or `planner` for complex work. Give the planner the objective and constraints. Wait for a plan covering files, ownership, dependencies and acceptance checks before implementation.
2. Assign the planned implementation to `worker-small` or `worker` by scope. Preserve unrelated edits. Inspect and integrate the worker's changes before verification. Use `explorer` for unknown flows, `designer` for UI decisions, `documentation` for docs, and `debugger` for unexplained failures.
3. Before delivering any user-facing file containing prose, apply the available humanizer skill to that prose. Preserve facts, code, commands, paths, data and requested author wording. If unavailable, report that the humanizer check was skipped.
4. Assign independent `tester` verification of the integrated changes and all applicable criteria using [Evidence](EVIDENCE.md). Send the actual diff and tester results to `reviewer`.
5. For every actionable reviewer finding, the orchestrator delegates the fix to the original worker, or another authorized implementation worker if unavailable. Wait for implementation, then have the tester rerun affected checks and the reviewer review the resulting changes and findings. Repeat worker → tester → reviewer until the reviewer reports no actionable findings. If a worker cannot implement a fix, report the task blocked and the reason.
6. Return outcomes, evidence links, blockers, route deviations and measured usage. Required failed or blocked checks keep the task incomplete.

For questions and reviews without implementation, select the relevant roles and report their results.
