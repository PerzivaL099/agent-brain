# [PROJECT_NAME] — Project Agent Rules (`GEMINI.md`)

> **Always-on workspace rules for [PROJECT_NAME].** These rules layer project-specific architecture, guardrails, and verification gates on top of the global `agent-sdlc-brain` SDLC policies.

---

## 1. AI SDLC & Knowledge Base

- Follow the mandatory SDLC workflow and 18 skills (`00`–`17`) documented in [`knowledge/README.md`](./knowledge/README.md).
- Full SDLC policies and checklists are stored locally in [`knowledge/policies/`](./knowledge/policies/) and [`knowledge/checklists/`](./knowledge/checklists/).
- Every change follows: **GitHub Issue → Implementation Plan (`06-implementation-planning`) → Feature Branch (`<type>/<issue>-<slug>`) → Code (`07-code-implementation`) + Tests (`09`–`12`) → PR (`13-git-workflow`, `08-code-review`)**.

---

## 2. Architecture & Stack

- **Stack:** [STACK_SUMMARY]
- **Canonical Docs:** Link your PRD, architecture diagrams, and ADRs (`docs/adr/`) here.

## 2.1 Security Profile (`17-security`)

```text
SECURITY_TIER: L1
SECURITY_FLAGS: []
COMPLIANCE: none
```

- Default tier is `L1` (upgrade to `L2` when auth, DB rows, or client data exist; `L3` for payments/regulated).
- Active flags (`HAS_AUTH`, `HAS_DB`, `HAS_EMAIL`, `HAS_REDIRECTS`, `HAS_BACKUPS`, `HAS_PAYMENTS`, `HAS_LLM`, `HAS_UPLOADS`) activate the matching checklist in `knowledge/skills/17-security/references/flag-checklists.md`.
- `L2+` requires `docs/security/threat-model-lite.md` and `docs/security/incident-runbook.md` before launch.

---

## 3. Hard Operational Guardrails

List non-negotiable architectural, security, and cost invariants here:
1. Never commit secrets, credentials, or `.env` files (only `.env.example` with placeholders).
2. *(Add project-specific guardrails here.)*

---

## 4. Verification Gate (Definition of Done)

Before declaring any task or PR complete:
- [ ] Typecheck / build passes cleanly.
- [ ] Linter and formatter pass with zero errors.
- [ ] Unit, integration, and E2E tests covering the change pass locally.
- [ ] Documentation / ADRs updated if behavior or architecture changed.
