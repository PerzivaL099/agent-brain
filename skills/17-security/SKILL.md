---
name: 17-security
description: Lean, adaptive cybersecurity skill using L0–L3 project risk tiers and modular flags. Covers Threat Model Lite, secrets hygiene, CVE patching SLAs, AI/agentic prompt-injection guardrails, and the First-30-Minutes security incident runbook. Activates during project kickoff (00-agent-setup), architecture (03), implementation touching auth/DB/APIs/emails/redirects/backups/uploads/LLMs (07), PR review (08), deployment (15), CVE advisories, and security incidents.
---

# Security (Adaptive `L0`–`L3` Risk Tiering)

> **Core rule:** Every control must live at an enforceable layer — a **hook**, a **CI job**, or a **checklist gate**. Prose-only security reminders do not count.

## 1. Project Security Profile (Declared in Root `GEMINI.md`)

During `00-agent-setup`, declare:

```text
SECURITY_TIER: L1
SECURITY_FLAGS: []
COMPLIANCE: none
```

Default when unspecified: **`L1`** (upgrade to `L2` as soon as auth, database rows, or client data exist).

## 2. Adaptive Risk Tiers (`L0`–`L3`)

Each tier is cumulative (includes all controls from lower tiers):

| Tier | Project Shape | Examples | Required Controls |
| :--- | :--- | :--- | :--- |
| **L0 — Static / Local** | CLI, docs, prototype, static site, no secrets | Local script, static page | Secret guard hook, `.env` gitignored, CI `permissions: contents: read`, dependency audit (`npm audit` / `pip-audit`), Gitleaks on PR diff |
| **L1 — Public Web / API** | Contact form, CMS, 3rd-party APIs, no user accounts | Marketing site + email form | Input validation (schema), security headers/CSP, rate limiting, Dependabot, MFA on all provider accounts |
| **L2 — Auth + User Data** | Login, DB, client data, backups | Full-stack portal (e.g., Kass) | **Threat Model Lite required** (`templates/threat-model-lite.md`), server-side authz + negative/IDOR tests, SAST (`github-actions-codeql.yml`), encrypted backups + restore test, First-30-Minutes incident runbook, SHA-pinned CI actions |
| **L3 — Regulated / Payments** | Payments, PHI, financial data, multi-tenant enterprise SaaS | Stripe SaaS, HIPAA/SOC2 app | ADR-backed compliance review, data classification & retention policy, audit logs, stricter CVE SLAs, DAST / external security review |

## 3. Modular Security Flags

Only load and enforce the checklists matching this project's declared flags in [`references/flag-checklists.md`](./references/flag-checklists.md):

- `HAS_AUTH` — MFA, server-side session verification, secure cookies, brute-force rate limiting
- `HAS_DB` — Row Level Security (RLS) on every table, negative cross-tenant/IDOR tests, parameterized queries
- `HAS_EMAIL` — SPF, DKIM, DMARC DNS records; rate limit / Turnstile or honeypot on public forms
- `HAS_REDIRECTS` — Strict DB/config allowlist for redirect destinations (blocks open-redirect phishing)
- `HAS_BACKUPS` — Mandatory encryption (e.g., GPG AES-256), retention limit, periodic restore dry-run
- `HAS_PAYMENTS` — Webhook HMAC signature verification, idempotency keys, never store card data
- `HAS_LLM` — Prompt-injection trust boundaries, output sanitization, least-privilege tool access
- `HAS_UPLOADS` — MIME/extension/size validation, randomized storage keys, never execute uploaded files

## 4. CVE Patching SLAs

| Severity | Target Remediation | Notes |
| :--- | :--- | :--- |
| **Critical** | 72 hours | Immediate `fix/` PR or temporary mitigation/feature flag |
| **High** | 7 days | Track in GitHub Issue with `type: security` |
| **Medium** | 30 days | Batch with Dependabot / maintenance PR |
| **Low** | Next maintenance window | Review during dependency refresh |

Any temporary suppression or ignore rule requires an **inline justification comment** and a **linked GitHub Issue**.

## 5. Activation Sequences

- **New Project / Tier Change:** Fill [`templates/security-md-template.md`](./templates/security-md-template.md) and (for `L2+`) [`templates/threat-model-lite.md`](./templates/threat-model-lite.md) before launch.
- **Security Incident:** Mitigate/contain immediately using [`templates/security-incident-runbook.md`](./templates/security-incident-runbook.md) (revoke & rotate keys first!) → follow with `checklists/post-mortem-template.md` (Security Incident section).
- **CVE Advisory:** Triage against §4 SLA → open `type: security` Issue → `fix/<N>-cve-<pkg>` branch → verify CI passes → close Issue.

## 6. Templates & References

- [`templates/threat-model-lite.md`](./templates/threat-model-lite.md) — 1-page STRIDE-lite template (`L2+` required)
- [`templates/security-md-template.md`](./templates/security-md-template.md) — Repo `docs/security.md` / `SECURITY.md`
- [`templates/security-incident-runbook.md`](./templates/security-incident-runbook.md) — First-30-Minutes playbook
- [`references/flag-checklists.md`](./references/flag-checklists.md) — Concrete enforceable checklists per flag
