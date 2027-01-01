# Security Policy — [PROJECT_NAME]

## Security Profile

- **SECURITY_TIER:** `[L0 | L1 | L2 | L3]`
- **SECURITY_FLAGS:** `[e.g., HAS_AUTH, HAS_DB, HAS_EMAIL]`
- **COMPLIANCE:** `[none | SOC2 | HIPAA | PCI-DSS]`
- **Threat Model:** [`docs/security/threat-model-lite.md`](./security/threat-model-lite.md) *(required for `L2+`)*
- **Incident Runbook:** [`docs/security/incident-runbook.md`](./security/incident-runbook.md) *(required for `L2+`)*

## Reporting a Vulnerability

Do **not** open a public GitHub Issue for security vulnerabilities.
Report privately to: `[SECURITY_CONTACT_EMAIL]` (or via GitHub Private Vulnerability Reporting).
Expected initial response: within `[48 hours]`.

## Patching SLAs

| Severity | Target Remediation |
| :--- | :--- |
| Critical | 72 hours |
| High | 7 days |
| Medium | 30 days |
| Low | Next maintenance window |

## Secrets & Access Baseline

- Never commit `.env` files, API keys, private keys, or database URIs with passwords.
- All production secrets live in `[Vercel / GitHub Actions Secrets / Vault]`.
- MFA (2FA) is enabled on all critical provider accounts (`GitHub`, `[hosting]`, `[database]`, `[CMS]`, `[email]`, `[DNS]`).
