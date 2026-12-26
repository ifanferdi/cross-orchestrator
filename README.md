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

## Quick start

Requires Ruby and Git. Install and authenticate the CLI for each runner you intend to use. The default worker requires OMP configured with `9router/builder-agent`. Provider accounts and credentials stay on your device.

```sh
git clone https://github.com/ifanferdi/cross-orchestrator.git
cd cross-orchestrator
ruby install.rb
ruby install.rb --check
```

The installer stops when local files differ. Inspect the differences before using `ruby install.rb --update`, which backs up overwritten files. See [INSTALL.md](INSTALL.md) for setup, workspace access and troubleshooting.

In Codex, invoke `$cross-orchestrator` with your task. To load it in OMP:

```sh
omp --skill ~/.agents/skills/cross-orchestrator/SKILL.md
```

```text
Gunakan cross-orchestrator.
Planner: Antigravity
Worker: 9router/builder-agent via OMP
Reviewer: OpenCode
Tester: Codex GPT-6-Luna

Implementasikan fitur login.
```

Overrides apply to the named roles for that task. Other roles use `~/.agents/agents/routing.yaml`. A runner-only override selects that runner's configured profile model when it differs from the role's runner.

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

| Path | Typical use | Delegation |
| --- | --- | --- |
| Direct | Questions and trivial edits | Parent performs and checks the task |
| Light | A small local change | Worker-small, with parent verification |
| Standard | Bounded feature or fix | Simple-planner and worker; tester for significant behavior |
| Complex | Architecture, security, migrations or cross-module work | Explorer, planner, workers, tester and reviewer |

Additional roles cover design, debugging and documentation. The dispatcher can use Codex, OMP, OpenCode or Antigravity with an assigned workspace. Permissions and filesystem isolation depend on the runner. The Claude adapter supports text tasks and requires a separately installed CLI and explicit model.

[Dispatch](skills/cross-orchestrator/DISPATCH.md) documents model resolution and workspace permissions. [Evidence](skills/cross-orchestrator/EVIDENCE.md) covers API and browser verification. [Orca lifecycle](skills/cross-orchestrator/ORCA.md) describes session cleanup.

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

## Token usage

Text-only CLI tasks use reduced context when supported. Pass `--usage-dir` to record usage for a task, then run `usage.rb` on that directory. Provider reports differ in cache and token accounting; a missing metric is reported as unknown.

A local smoke benchmark used the same prompt, `Transport check. Reply OK only.`, with one sample per runner before and after text-only context trimming.

| Runner | Input before | Input after | Change |
| --- | ---: | ---: | ---: |
| Codex | 13,945 | 7,990 | −42.7% |
| OpenCode | 16,010 | 6,833 | −57.3% |
| Antigravity | 16,553 | 15,734 | −4.9% |

The samples used the same role and requested model per runner. These figures describe total input reported by the runners and exclude pricing. Cache conditions, provider changes and real coding tasks can produce different results. OMP was tested separately at 7,872 before and 5,894 after disabling unnecessary skill discovery, also with one sample.

## Releases

Version tags identify snapshots of the skill and roles. The macOS sync script in the package is configured for the original owner's repository; inspect and adapt it before enabling synchronization on another device.
