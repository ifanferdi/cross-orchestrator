# Evidence

For applicable browser checks, the parent asks whether the user wants screenshot evidence before dispatching the tester. Respect an existing explicit preference. If the answer is yes, ask a second question for the screenshot location:

1. Temporary folder (recommended for disposable screenshots). Create a unique task directory using the operating system's temporary-directory API, such as Ruby's `Dir.mktmpdir('cross-evidence-')`, and pass its absolute path to the tester. Windows, macOS and Linux choose their configured temporary root. The OS may clear it.
2. Project folder. Save screenshots under `.agents/evidence/<unique-task-id>/browser/` in the project.

Wait for the location answer before saving screenshots. Continue independent checks while waiting. If screenshots are declined, save text evidence and skip the location question. If a screenshot was explicitly requested but the location is unspecified, ask only the location question. Report the actual screenshot path and retention choice. Do not silently delete artifacts.

- HTTP: Save the observed method, URL, request and response headers and bodies, status, and assertion. Redact secrets and sensitive data before saving or sharing.
- Browser: Save URL, steps, expected result, and actual result as text. Use the current harness browser and consult `orca-cli` for Orca. If only the parent has browser access, relay the scenarios to the parent. Otherwise record the missing capability if the browser check is blocked.

Use `.agents/evidence/<unique-task-id>/` or the assigned artifact directory for text evidence. Keep private artifacts out of commits. Write `summary.md` with scenario, command or steps, expected, actual, status and relative artifact link. Use pass, fail, blocked or not applicable. Explain missing checks. Store sanitized transactions in `api/`, UI notes in `browser/`, and test logs in `tests/`. Link screenshots at the chosen location, using absolute paths when outside the evidence directory. Verify files exist, are nonempty and support the outcome.
