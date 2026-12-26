# Orca tab lifecycle

Use the current workspace and prefer native subagents when they support the selected role and provider. For an unsupported provider, launch a dedicated Orca session in the current workspace and supervise it to completion. Create a workspace or worktree only on explicit user request. If a visible tab is needed, use orca-cli to launch in the current workspace with an exact selector. Prefer a dedicated terminal unless chat is requested. Save the successful launch JSON privately per task.

Once the final reply and evidence are collected, check that the session belongs to this run and has no pending approvals, user activity, follow-up work or handoff. For a local, dedicated, unattended tab run `ruby ~/.agents/skills/cross-orchestrator/idle.rb < launch.json` and wait for its result. Skip retained tabs and user-owned sessions. Never target a workspace, active tab or shared pane for closure.

The timer checks for 30 seconds of inactivity. Activity or uncertainty cancels cleanup. Recheck ownership before restarting. Terminal cleanup targets only the launched handle. Structured chats emit an idle notice because the installed CLI lacks chat close. Relay that notice to the user. Report any unconfirmed cleanup.
