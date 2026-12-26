# Cross-orchestrator

Cross-orchestrator delegates tasks to configured agent roles across Codex, OMP, OpenCode, and Antigravity. Each role has a default runner and model in `agents/routing.yaml`. A prompt can override a role for one task.

## Install

Clone this repository and run the installer from its root.

```sh
git clone https://github.com/ifanferdi/cross-orchestrator.git
cd cross-orchestrator
ruby install.rb
ruby install.rb --check
```

Ruby, Git, and the CLI for each selected runner must be installed separately. Authenticate each provider and configure 9router before using its model. The installer stops when local files differ. Review them before running `ruby install.rb --update`, which saves a backup.

See [INSTALL.md](INSTALL.md) for provider setup, workspace access, and troubleshooting.

## Use

In Codex, invoke `$cross-orchestrator` with a task. In OMP, load the skill at startup.

```sh
omp --skill ~/.agents/skills/cross-orchestrator/SKILL.md
```

For example, request an Antigravity planner and an OMP worker. Other roles keep their configured defaults.

```text
Gunakan cross-orchestrator.
Planner: Antigravity
Worker: 9router/builder-agent via OMP
Implementasikan fitur login.
```

The dispatcher supports workspace access for Codex, OMP, OpenCode, and Antigravity. Each runner applies its own permissions. The dispatcher also records token usage when supplied an artifact directory.

## Roles

The package includes explorer, planner, simple-planner, worker, worker-small, designer, reviewer, tester, debugger, documentation, and default roles. Edit `~/.agents/agents/routing.yaml` to change defaults.

## Releases

Git tags identify snapshots of the skill and role configuration. Credentials and provider login state are stored separately on each device.
