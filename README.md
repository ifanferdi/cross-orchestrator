# Cross-orchestrator

Coordinate agent roles across Codex, OMP, OpenCode and Antigravity. Define each role's default model in one routing file and override individual roles for a task.

## How it works

```mermaid
flowchart LR
    Parent["Parent: Codex or OMP"] --> Routing["Role prompt + routing.yaml"]
    Routing --> Native["Native subagent"]
    Routing --> External["External runner via Orca or CLI"]
    Native --> Result["Result and evidence"]
    External --> Result
```

The parent chooses a workflow based on task complexity. It uses a compatible native subagent when available. In Orca, a worker can run another provider in the current workspace. Finished Orca orchestration workers close automatically when their tasks settle. Terminal and structured-chat cleanup can differ by Orca version.

The [blueprint diagram](docs/architecture.html) shows the same routing flow as a standalone HTML document.

## Install with skills CLI

Install the skill globally, then initialize the shared role definitions. Node.js and Ruby are required. Setup preserves existing role files and routing.

    npx skills add ifanferdi/cross-orchestrator --skill cross-orchestrator -g -a codex -y
    ruby ~/.agents/skills/cross-orchestrator/setup.rb

Choose the harness with the `-a` option. Multiple agents can be listed after the flag.

| Harness | Installation target | Status |
| --- | --- | --- |
| Codex | `-a codex` | CLI dispatch and native subagents tested locally |
| Claude Code | `-a claude-code` | CLI adapter provided; live test pending |
| Cursor | `-a cursor` | Skill target; workflow untested |
| Antigravity | `-a antigravity` or `-a antigravity-cli` | CLI and Orca worker tested locally |
| OpenCode | `-a opencode` | CLI dispatch tested locally |
| Orca | `-a codex` for Codex chats | Uses the selected agent harness |
| OMP | `-a universal` | Load the skill by path below |
| T3 Code | `-a universal` | Discovery and delegation unverified; read `SKILL.md` by path |

The canonical skill is installed at `~/.agents/skills/cross-orchestrator/`. Run `setup.rb` after installation. Install and authenticate each selected runner separately, including 9router for the default worker. Review `~/.agents/cross-orchestrator-repo/agents/routing.yaml` on the destination device. On Windows, run the shell examples in WSL with runners configured inside WSL. See [INSTALL.md](INSTALL.md) for clone-based installation and troubleshooting.

In Codex, invoke `$cross-orchestrator`. To load the skill in OMP:

    omp --skill ~/.agents/skills/cross-orchestrator/SKILL.md

Example:

    Gunakan cross-orchestrator.
    Planner: Antigravity
    Worker: 9router/builder-agent via OMP
    Reviewer: OpenCode
    Tester: Codex GPT-6-Luna
    Implementasikan fitur login.

Overrides apply to named roles for that task. Other roles use their configured defaults. A runner-only override selects its profile model when it differs from the role's runner.

## Updates

GitHub is the source used by `npx skills add`. New installations use the published repository. On a device with an existing installation, check and update that skill with:

```sh
npx skills check cross-orchestrator -g
npx skills update cross-orchestrator -g -y
```

Review local changes before updating. The skill files can be replaced by the update. The separate role files and `routing.yaml` under `~/.agents/cross-orchestrator-repo/agents/` are not automatically replaced. `setup.rb` installs missing files and preserves existing ones. Update role configuration deliberately after reviewing upstream changes.

The repository runs an isolated installation check on pushes to `main`. A GitHub push makes the new source available to future installations. Devices that already installed the skill need their own update command; there is no automatic push into other devices.

## Usage examples

### Use the default routing

Run a task with the configured models. The parent selects the workflow based on the scope.

```text
Gunakan $cross-orchestrator untuk memperbaiki validasi email
di halaman pendaftaran. Jalankan pengujian yang relevan.
```

### Override one role

Only the reviewer uses the OpenCode profile. Planner, worker and tester retain their defaults.

```text
Gunakan $cross-orchestrator.
Reviewer: OpenCode

Tinjau perubahan pada branch ini dan laporkan bug yang ditemukan.
```

### Request an independent test

Give the tester the scenario and expected result. The parent reports the result and any missing evidence.

```text
Gunakan $cross-orchestrator untuk menguji alur login.
Periksa login berhasil dan password salah, lalu catat hasilnya.
```

### Inspect a route before calling a model

Dry runs resolve configuration locally and consume no model tokens.

```sh
dispatch="$HOME/.agents/skills/cross-orchestrator/dispatch.rb"
ruby "$dispatch" worker --dry-run
ruby "$dispatch" planner antigravity --dry-run
ruby "$dispatch" tester codex gpt-6-luna --dry-run
```

### Run a short CLI assignment

```sh
skill="$HOME/.agents/skills/cross-orchestrator"
report=$(mktemp -d)
printf '%s' 'Reply OK only.' | ruby "$skill/dispatch.rb" worker --usage-dir "$report"
ruby "$skill/usage.rb" "$report"
```

This sends a model request through the configured worker and records available usage metrics. For an authorized workspace assignment, pass `--workspace "$PWD"` and describe the files and checks in the assignment.

## Workflow and roles

```mermaid
flowchart LR
    Explorer["Explorer / designer as needed"] -.-> Planner
    Planner --> Worker --> Tester --> Reviewer
    Reviewer -- "actionable findings" --> Parent["Orchestrator"]
    Parent --> Worker
    Reviewer -- "no actionable findings" --> Result["Results and evidence"]
    Debugger["Debugger as needed"] -.-> Worker
```

The planner defines scope and acceptance checks. The worker implements the assignment. The tester verifies the integrated changes and the reviewer inspects the diff and evidence. The orchestrator sends actionable findings to a worker, then requests another test and review. Explorer, designer, debugger and documentation roles join when needed.

Additional roles cover design, debugging and documentation. The dispatcher can use Codex, OMP, OpenCode or Antigravity with an assigned workspace. Permissions and filesystem isolation depend on the runner. The Claude adapter supports text tasks and requires a separately installed CLI and explicit model.

[Dispatch](skills/cross-orchestrator/DISPATCH.md) documents model resolution and workspace permissions. [Evidence](skills/cross-orchestrator/EVIDENCE.md) covers API and browser verification. [Orca lifecycle](skills/cross-orchestrator/ORCA.md) describes session cleanup.

### Planning and verification

For complex work, the explorer traces relevant code and the planner defines implementation steps, file ownership, dependencies, risks and acceptance scenarios. Workers implement the assigned changes. The tester independently checks the integrated result, and the reviewer inspects the diff and verification gaps. The orchestrator resolves actionable findings and reruns affected checks.

For standard work, the simple-planner and worker handle the assignment. An independent tester is added for significant behavior changes. Light work uses a worker-small, with the parent performing verification. Direct tasks are handled and checked by the parent.

### Evidence

The tester reports each assigned scenario as `pass`, `fail`, `blocked` or `not applicable`. The report includes the command or steps, expected and actual results, and an evidence link or a reason when a check could not run.

- **API:** Save the observed request and response, including method, URL, headers, bodies, status and assertion. Redact secrets and sensitive data before saving or sharing.
- **Browser:** Record the URL, steps, expected result and actual result. The orchestrator asks whether you want screenshots. If you choose screenshots, it asks where to save them.
- **Tests:** Save relevant logs and link them from the scenario summary.

Evidence goes in `.agents/evidence/<unique-task-id>/` or an assigned artifact directory. The `summary.md` file links to sanitized API traces in `api/`, browser notes and approved screenshots in `browser/`, and test logs in `tests/`. Private artifacts stay out of commits. The orchestrator checks that linked files exist, contain evidence and support the reported outcome.

If the tester cannot access the browser but the parent can, the parent runs the assigned scenarios. If neither can access it, the browser check is reported as blocked.

Choose the screenshot location after opting in:

1. **Temporary folder** (recommended for disposable images). A unique task directory is created under the operating system's temporary directory. The OS may clear it, and the report includes its actual path.
2. **Project folder** at `.agents/evidence/<unique-task-id>/browser/` for images you want to keep with the task evidence.

If you already requested screenshots, the orchestrator asks only for the location. It continues independent checks while waiting for your answer.

For example, with screenshots stored in the project:

```text
.agents/evidence/login-check/
├── summary.md
├── api/
│   └── login-response.txt
├── browser/
│   ├── login-flow.md
│   └── login-success.png
└── tests/
    └── unit-tests.log
```

For text-only checks, the tester uses a table in its report and `summary.md`:

| Check | Steps or command | Expected | Actual | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| Login API | Submit valid credentials | HTTP 200 | HTTP 200 | ✅ | [Trace](api/login-response.txt) |

For related API checks with the same outcome, use one row and link both the sanitized JSON and the generated HTML page.

| Check | Result | Status | JSON | Evidence |
| --- | --- | --- | --- | --- |
| POST /greet · GET /greet?greeting=Hello%20Raya | HTTP 200 for both | ✅ | [JSON](api/transactions.json) | [Evidence](api/index.html) |

The HTML page is generated locally by `api_evidence.py` from sanitized transactions and shows request and response headers, bodies, status and assertions. Generation needs Python and makes no model call.

For checks with screenshots, the tester uses one bullet per visual scenario:

- **Login with valid credentials.** Open /login, enter valid credentials and submit. Expected: the dashboard appears. Actual: the dashboard appeared. ✅ [Screenshot](browser/login-success.png) · [Browser notes](browser/login-flow.md)

If a visual check is blocked or a screenshot is missing, the bullet states why. A report with both kinds uses bullets for visual checks and a table for the remaining checks.

When screenshots are stored in the temporary folder, the summary links to their actual absolute paths. The orchestrator verifies that evidence files exist and are nonempty before reporting the result.


## Examples for each role

Use these prompts in a chat where `$cross-orchestrator` is available. The examples request a role for a specific assignment. The orchestrator may coordinate additional roles when the task calls for them.

| Role | Example prompt |
| --- | --- |
| `explorer` | `Gunakan $cross-orchestrator. Minta explorer menelusuri alur login dari form sampai API dan laporkan file terkait.` |
| `simple-planner` | `Gunakan $cross-orchestrator. Minta simple-planner merencanakan perubahan pesan error pada form login.` |
| `planner` | `Gunakan $cross-orchestrator. Minta planner menyusun rencana migrasi autentikasi lintas aplikasi, termasuk dependensi dan pengujian.` |
| `designer` | `Gunakan $cross-orchestrator. Minta designer membuat spesifikasi alur reset password yang responsif dan aksesibel.` |
| `worker-small` | `Gunakan $cross-orchestrator. Minta worker-small memperbaiki label tombol login dan jalankan pemeriksaan terkait.` |
| `worker` | `Gunakan $cross-orchestrator. Minta worker mengimplementasikan endpoint reset password sesuai acceptance criteria yang saya berikan.` |
| `tester` | `Gunakan $cross-orchestrator. Minta tester memverifikasi login berhasil dan password salah, lalu laporkan bukti tiap skenario.` |
| `reviewer` | `Gunakan $cross-orchestrator. Minta reviewer memeriksa diff autentikasi untuk bug dan regresi.` |
| `debugger` | `Gunakan $cross-orchestrator. Minta debugger mereproduksi error login 500 dan laporkan penyebab yang terbukti.` |
| `documentation` | `Gunakan $cross-orchestrator. Minta documentation memperbarui panduan setup setelah perubahan konfigurasi login.` |
| `default` | `Gunakan $cross-orchestrator. Jika worker tidak tersedia, izinkan default mengerjakan perubahan validasi email yang ditugaskan.` |

Each role uses its default route from `routing.yaml`. To select another provider for an assignment, add a role-specific line such as `Reviewer: OpenCode`. The `default` role is reserved for an authorized implementation fallback.

## Role skills and codebase memory

The orchestrator prepares task-relevant skills before delegation. The mapping and pinned GitHub sources are in [skill-dependencies.yml](skills/cross-orchestrator/skill-dependencies.yml). Existing local skills are preserved. A missing skill is installed using the skills CLI when its context applies. See [role skills](skills/cross-orchestrator/SKILL-USAGE.md) for triggers and fallback behavior.

For example, workers use Ponytail for coding, tester and worker use TDD when test-first work is requested, and the debugger uses diagnosing-bugs for diagnosis. The orchestrator resolves Humanizer for user-facing prose.

For codebase tasks, the orchestrator checks the Codebase Memory project and index before exploration. It indexes missing or stale projects and checks coverage before relying on graph results. When MCP tools are unavailable it can use the CLI. The Codebase Memory instructions are bundled; the server or CLI remains a separate dependency. If it cannot run, the orchestrator reports the failure and uses direct source search when possible.

| Role | Skills selected when applicable |
| --- | --- |
| Orchestrator | codebase-memory, humanizer |
| Explorer | codebase-memory, ponytail-debt |
| Simple-planner | ponytail, codebase-memory |
| Planner | ponytail, codebase-memory, codebase-design, domain-modeling |
| Designer | impeccable, frontend-design |
| Worker, worker-small, default | ponytail, codebase-memory, tdd |
| Tester | tdd, orca-cli |
| Reviewer | ponytail-review, ponytail-audit, ponytail-debt, code-review |
| Debugger | diagnosing-bugs, codebase-memory |
| Documentation | humanizer, writing-for-agents, perfect-docs |

Before each role dispatch, the orchestrator resolves the configured platform, provider, model, effort and sandbox. A native agent is used only when its actual settings match the route. An unavailable configured route is reported as blocked instead of silently substituting another model. Per-task user overrides still apply.

## Token usage

Text-only CLI tasks use reduced context when supported. Pass `--usage-dir` to record usage for a task, then run `usage.rb` on that directory. Provider reports differ in cache and token accounting; a missing metric is reported as unknown.

A local smoke benchmark used the same prompt, `Transport check. Reply OK only.`, with one sample per runner before and after text-only context trimming.

| Runner | Input before | Input after | Change |
| --- | ---: | ---: | ---: |
| Codex | 13,945 | 7,990 | −42.7% |
| OpenCode | 16,010 | 6,833 | −57.3% |
| Antigravity | 16,553 | 15,734 | −4.9% |

The samples used the same role and requested model per runner. These figures describe total input reported by the runners and exclude pricing. Cache conditions, provider changes and real coding tasks can produce different results. OMP was tested separately at 7,872 before and 5,894 after disabling unnecessary skill discovery, also with one sample.

## Native orchestration comparison

A controlled end-to-end benchmark against a harness's native orchestrator has not been run. A separate Codex native-subagent connectivity test launched 11 roles with a short reply prompt. The recorded total was 222,805 input tokens, including 160,965 cached input tokens, and 104 output tokens across 11 model calls. These are provider usage records, not a price quote.

The native connectivity test and the text-only dispatch test above used different tasks, call counts and cache conditions. They cannot establish that either workflow is cheaper for equivalent work.

The skill can reduce usage through minimal context, worker reuse, limited outputs and cache when available. Full planning, independent testing and review add model calls. Actual usage and cost depend on the harness, task, provider, cache and retries. Compare identical tasks, models, acceptance checks and evidence before drawing cost conclusions.

## Releases

Version tags identify snapshots of the skill and roles. The macOS sync script in the package is configured for the original owner's repository; inspect and adapt it before enabling synchronization on another device.
