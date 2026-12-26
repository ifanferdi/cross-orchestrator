---
name: cross-orchestrator
description: Delegate across providers, run a multi-role workflow, or smoke-test dispatch.
disable-model-invocation: true
---

# Cross-platform orchestration

Reuse the workspace. Create a worktree or workspace only on explicit request. For Orca tabs follow [lifecycle](ORCA.md) through cleanup. For route checks use [smoke tests](SMOKE-TEST.md). Honor explicit assignments and per-run overrides.

1. Choose the smallest sufficient path. Direct handles questions, typos and trivial edits in the parent with focused verification. Stop there for Direct. For delegated work load [Dispatch](DISPATCH.md) once and define scope, owned files and checks.
   - Light: worker-small, parent verifies.
   - Standard: simple-planner then worker. Add independent tester for significant behavior changes.
   - Complex: explorer for unknown flows, planner, worker(s), tester and reviewer. Escalate here for architecture, security, migration or cross-module risk.
2. Wait for planning when assigned. Use designer for unresolved UI decisions, documentation for dedicated docs work. Parallelize disjoint work with independent state. Preserve shared edits. Inspect and integrate assigned changes or apply validated proposals.
3. Verify every criterion using [Evidence](EVIDENCE.md). Give reviewers the diff and verification summary. Fix findings and rerun affected checks. For unexplained failures use one debugger pass, then require new evidence before repeating diagnosis.
4. Return outcomes, evidence links, blockers, route deviations and measured usage. Required failed or blocked checks keep the task incomplete.
