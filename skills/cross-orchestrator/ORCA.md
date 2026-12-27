# Orca worker lifecycle

Prefer native subagents when they support the selected role and provider. For another provider, use the version-matched orchestration skill and start a supervised worker with `orca orchestration worker-start --worktree current --agent <runner>`. Pass the resolved model when supported and authorized. Include the role prompt and acceptance criteria in the task spec. Create a workspace only on explicit user request.

Save each worker-start receipt privately per task. Report the worker identity immediately and give the user the platform-provided navigation link if present. Otherwise report its dispatch ID and terminal or session handle with `orca orchestration worker-show --dispatch <id>` and, for a terminal, `orca terminal switch --terminal <handle>` as an explicit open action. Report that a clickable link is unavailable rather than fabricating one.

Orca orchestration workers close on their own after they finish unless kept open. Inspect worker-list for `terminalState` and any `autoReleaseAt`. Report the state accurately. Follow the installed orchestration guide for completion, wakeups and cleanup. For a terminal launched directly outside worker-start, use `idle.rb` only after its result is collected and ownership and inactivity are confirmed. Structured chats without a close API remain open; report that limitation.
