# Evidence

- HTTP: Save the observed method, URL, request and response headers and bodies, status, and assertion. Redact secrets and sensitive data before saving or sharing.
- Browser: Save URL, steps, expected result, and actual result. Use the current harness browser and consult `orca-cli` for Orca. Save screenshots when requested or approved. If only the parent has browser access, relay the scenarios to the parent. Otherwise record the missing capability if the browser check is blocked.

Use .agents/evidence/<unique-task-id>/ or the assigned artifact directory. Keep private artifacts out of commits. Write summary.md with scenario, command or steps, expected, actual, status and relative artifact link. Use pass, fail, blocked or not applicable. Explain missing checks. Store sanitized transactions in api/, UI notes and approved screenshots in browser/, and test logs in tests/. Verify files exist, are nonempty and support the outcome.
