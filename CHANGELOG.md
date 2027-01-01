# Agent SDLC Brain — System Upgrade & Modification Log

> Tracks all upgrades, rule refinements, hook additions, and skill modifications to the global **`agent-sdlc-brain`** framework (`OneDrive\Desktop\agent_brain` → `~/.gemini/config/plugins/agent-sdlc-brain` → repository `knowledge/`).
> Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

---

## [1.3.0] - 2027-01-01

### Added
- **Adaptive Cybersecurity Skill (`skills/17-security/`)** using `L0`–`L3` project risk tiers and modular flags (`HAS_AUTH`, `HAS_DB`, `HAS_EMAIL`, `HAS_REDIRECTS`, `HAS_BACKUPS`, `HAS_PAYMENTS`, `HAS_LLM`, `HAS_UPLOADS`):
  - `SKILL.md` — tier matrix, CVE patching SLAs (Critical 72h / High 7d / Medium 30d / Low next window), activation sequences.
  - `templates/threat-model-lite.md` — 1-page STRIDE-lite template (required for `L2+`).
  - `templates/security-md-template.md` — repo `SECURITY.md` / `docs/security.md` template.
  - `templates/security-incident-runbook.md` — First-30-Minutes containment & credential-rotation playbook.
  - `references/flag-checklists.md` — concrete enforceable checklists per flag (including `HAS_LLM` prompt-injection guardrails and `HAS_UPLOADS`).
- **Pretool Guard Test Suite (`scripts/test-pretool-guard.ps1`)**: 19 PowerShell 5.1 assertions using dynamically constructed synthetic tokens (19/19 passing).
- **CI Security Templates (`skills/14-cicd-pipelines/templates/`)**: `github-actions-codeql.yml` (required `L2+`) and `dependabot.yml` (`L1+`).

### Changed
- **`scripts/sdlc-pretool-guard.ps1`** (now tracked in upstream repo and synced to plugin): fixed overly broad `guard.*\.ps1$` exemption bug (narrowed strictly to the guard script path), added AWS/Google/OpenAI/Anthropic/Stripe/Slack/GitHub fine-grained PAT/DB URI/JWT regexes, blocked literal secrets in shell commands, and added `force_ask` warnings for remote script piping, reading `.env` / dumping env vars, `git add -f` on secret files, and `chmod 777` / `icacls Everyone:F`.
- **`skills/14-cicd-pipelines/templates/github-actions-ci.yml`**: added `permissions: contents: read`, `concurrency`, Gitleaks secret scanning, and `npm audit --audit-level=high`.
- **`skills/00-agent-setup/scripts/bootstrap-project.ps1`**: added optional `gitleaks protect --staged` step in `.githooks/pre-commit` (warns without blocking if `gitleaks` is not installed).
- **`skills/00-agent-setup/templates/project-gemini-template.md`**: added `## 2.1 Security Profile` (`SECURITY_TIER: L1`, `SECURITY_FLAGS`, `COMPLIANCE`) and updated skill count to 18 (`00`–`17`).
- **`AGENTS.md`, `rules/AGENTS.md`, `checklists/` (`new-project-kickoff.md`, `pre-merge-checklist.md`, `pre-deployment-checklist.md`, `post-mortem-template.md`), `skills/08-code-review/` (`review-checklist.md`, `adversarial-code-reviewer.md`)**: wired `17-security` into the canonical catalog, activation sequences (Security Incident + CVE Advisory), and review/deploy gates.

---

## [1.2.0] - 2026-12-31

### Added
- **5-Tier Multi-Model Routing & Escalation Policy** in `rules/AGENTS.md` and `policies/AGENTS.md`: maps SDLC phases (`01`–`03` Carbon/Opus high, `06`–`07` Orchestrator Neon→Helium, `09`–`12` Helium medium triage, `>2`-loop `/fork` escalation to Carbon/Opus max, `08` independent adversarial review with Gemini fallback).
- **Skill-Embedded Subagent Templates** (runtime-verified for `agy` CLI `define_subagent` / `invoke_subagent` using `read_file` and `run_command`):
  - `skills/08-code-review/subagents/adversarial-code-reviewer.md` — read-only adversarial reviewer aligned to `Blocking`/`Suggestion`/`Question`/`Nit`, ADR/PRD/Issue checks, and `file:line` citations.
  - `skills/12-test-strategy/subagents/test-triager.md` — read-only PowerShell 5.1-safe test triager (`<40` lines, failure clustering, root cause isolation).
- **Optional Multi-Model Access Surfaces Reference** in `policies/README.md` (IDE extensions, `agy --hub`, Mobile, Python SDK, BYOK, Vertex AI).

### Changed
- **`skills/00-agent-setup/templates/sdlc-lifecycle-template.md`**: Added **Recommended Model / Effort** column to the Phase Execution Matrix.
- **`skills/08-code-review/SKILL.md`** and **`skills/12-test-strategy/SKILL.md`**: Linked the new subagent templates for isolated execution.
- **`README.md`**: Updated version metadata to `v1.2.0`.

### Skipped (Compatibility Decisions)
- Skipped `.agents/agents/*.md` auto-discovery folder (not a documented `agy-customizations` path), invalid tool names (`run_terminal_command`, `grep_search`), and hard-coded `claude-opus-5-5` inside `invoke_subagent` definitions (retained as optional IDE/BYOK choice with `Gemini Carbon (High)` fallback).

---

## [1.1.0] - 2026-11-28

### Added
- **Unified Lifecycle Playbook Template** (`skills/00-agent-setup/templates/sdlc-lifecycle-template.md`) scaffolded into `knowledge/SDLC-LIFECYCLE.md` on every bootstrapped repository, documenting the end-to-end flow (Mermaid diagram + Phase → Skill `00`–`16` → Checklist → `git`/`gh` CLI commands → Gate).
- **System Upgrade Logs**: Added global `CHANGELOG.md` (synced to `knowledge/SDLC-CHANGELOG.md`) and automatic scaffolding of repo root `CHANGELOG.md` in `bootstrap-project.ps1`.
- **Pre-PR Issue Guardrail (`PreToolUse` Hook)** in `sdlc-pretool-guard.ps1`: intercepts `gh pr create` commands missing a linked GitHub Issue (`Closes|Fixes|Resolves|Refs #<N>`) or using a non-Conventional PR title (`force_ask`).
- **GitHub CLI (`gh`) Execution Guide** in `05-ticket-management/SKILL.md` (auth check, label taxonomy seeding, capturing returned `#<N>` before branch creation).
- **Bootstrap Issue & Label Seeding Step (Step 6)** in `00-agent-setup/SKILL.md` so bootstrap PRs never fail `pr-policy.yml`.

### Changed
- **`13-git-workflow/SKILL.md`**: Removed the contradictory `(if no issue linked)` exception for `chore/` and `docs/` branches so every branch requires a verified `#<N>`, and added mandatory pre-PR issue verification + `gh pr create --body-file` steps.
- **`checklists/feature-lifecycle.md`**: Cross-referenced every phase header (Phases 1–16) with its corresponding canonical SDLC skill (`01`–`16`).
- **`skills/00-agent-setup/templates/knowledge-readme-template.md`**: Added prominent links to `SDLC-LIFECYCLE.md`, `SDLC-CHANGELOG.md`, and the *"Issue → Branch → PR"* golden rule.

---

## [1.0.0] - 2026-11-28

### Added
- Initial `agent-sdlc-brain` global plugin and bootstrapper (`00-agent-setup` through `16-documentation`, 5 gate checklists, master policies `GEMINI.md` and `AGENTS.md`).
- Deterministic Antigravity `PreToolUse` / `Stop` hooks (`sdlc-pretool-guard.ps1`, `sdlc-stop-guard.ps1`), local `.githooks/` (`pre-commit`, `commit-msg`), and GitHub Actions `pr-policy.yml`.
