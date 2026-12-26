# Smoke tests

Use [Dispatch](DISPATCH.md) with inline synthetic data. Ask for one line per role. Use a temporary directory. Record transport and behavior separately. A role passes when its response satisfies the criterion. Report unavailable runners as blocked.

Use fixture add(a,b)=a-b, expected add(2,1)=3. Explorer traces caller → add. Simple-planner names a change and check. Planner assigns ownership and orders implementation before verification. Designer describes accessible failure feedback. Worker proposes the corrected expression. Worker-small preserves the signature. Debugger explains the actual result. Tester compares actual with expected. Reviewer flags the regression with location. Documentation gives a correct example. Exercise default in a simulated fallback with a verification result.

For integration, pass the plan to worker, apply only the validated expression to a temporary fixture, run the check, and give the actual output to tester and reviewer. Save evidence per [Evidence](EVIDENCE.md). Never execute arbitrary model output.

For cross-parent checks, use one short Codex → OMP and one OMP → Codex assignment. Verify child output independently of the parent summary. Compare dry-run defaults before and after one temporary override. Use a disposable workspace for file checks.

Default to local --dry-run for configuration checks. Live checks target only requested routes. Use the full matrix only for an explicit all-role test. For token checks use one short reply per changed adapter and inspect the task usage summary.
