# Agent SDLC Brain

> **The operating system for professional software development.**
> A curated, living knowledge base that transforms an AI agent into a disciplined, senior-grade software engineer — one that follows process, respects quality gates, and ships with confidence.

---

## What Is This?

The **Agent SDLC Brain** is a structured collection of **17 SDLC skills** (`00-agent-setup` through `16-documentation`), templates, checklists, and references that encode the full **Software Development Lifecycle (SDLC)** into the agent's operating context.

When installed as the global Antigravity plugin (`~/.gemini/config/plugins/agent-sdlc-brain/`), these policies, skills, and deterministic lifecycle hooks activate automatically across every workspace. Running **Skill `00-agent-setup`** on any new or existing project scaffolds a self-contained `knowledge/` folder (policies, skills, checklists, and developer guide), root `GEMINI.md`, `.githooks/`, and `.github/` templates directly into that repository.

---

## Structure

```
agent_brain/
├── README.md                          ← You are here
├── GEMINI.md                          ← Master always-on rules (identity, quality bar, principles)
├── AGENTS.md                          ← Decision-making rules (reconciled to skills 00–16)
├── checklists/
│   ├── new-project-kickoff.md         ← Master checklist for starting any new project
│   ├── feature-lifecycle.md           ← End-to-end checklist: idea → production
│   ├── pre-merge-checklist.md         ← What to verify before creating/merging a PR
│   ├── pre-deployment-checklist.md    ← Final checks before deploying to production
│   └── post-mortem-template.md        ← Incident post-mortem template
└── skills/
    ├── 00-agent-setup/                ← Bootstrap knowledge/, GEMINI.md, .githooks/, .github/
    ├── 01-requirements-gathering/
    ├── 02-requirements-analysis/
    ├── 03-software-architecture/
    ├── 04-project-planning/
    ├── 05-ticket-management/
    ├── 06-implementation-planning/
    ├── 07-code-implementation/
    ├── 08-code-review/
    ├── 09-unit-testing/
    ├── 10-integration-testing/
    ├── 11-e2e-testing/
    ├── 12-test-strategy/
    ├── 13-git-workflow/
    ├── 14-cicd-pipelines/
    ├── 15-deployment/
    └── 16-documentation/
```

---

## The 17 Skills

### Phase 0 — Bootstrap
| # | Skill | Name | Purpose |
|---|-------|------|---------|
| 00 | **Agent Setup** | `agent-setup` | Bootstrap any project with `knowledge/` (skills, policies, checklists, guide), `GEMINI.md`, `.githooks/`, and `.github/` templates |

### Phase 1 — Define
| # | Skill | Name | Purpose |
|---|-------|------|---------|
| 01 | **Requirements Gathering** | `requirements-gathering` | Elicit stakeholders, user stories, functional & non-functional requirements |
| 02 | **Requirements Analysis** | `requirements-analysis` | Acceptance criteria, MoSCoW prioritization, traceability matrix |
| 03 | **Software Architecture** | `software-architecture` | System design, ADRs, API contracts, scalability & boundaries |
| 04 | **Project Planning** | `project-planning` | Roadmaps, milestones, sprint planning, estimation |
| 05 | **Ticket Management** | `ticket-management` | Feature, bug, spike, and tech-debt GitHub Issues & board hygiene |

### Phase 2 — Build
| # | Skill | Name | Purpose |
|---|-------|------|---------|
| 06 | **Implementation Planning** | `implementation-planning` | Technical plan, file breakdown, risks, and test plan before coding |
| 07 | **Code Implementation** | `code-implementation` | Clean code, SOLID, error handling, security-by-default, Conventional Commits |
| 08 | **Code Review** | `code-review` | Systematic self-review, PR quality, constructive review feedback |

### Phase 3 — Verify
| # | Skill | Name | Purpose |
|---|-------|------|---------|
| 09 | **Unit Testing** | `unit-testing` | Isolated unit tests (AAA pattern), mocks/stubs, anti-patterns |
| 10 | **Integration Testing** | `integration-testing` | API, database, and service boundary verification |
| 11 | **E2E Testing** | `e2e-testing` | Automated full-stack user journeys and test data management |
| 12 | **Test Strategy** | `test-strategy` | Testing pyramid, coverage guidelines, risk-based test planning |

### Phase 4 — Ship & Sustain
| # | Skill | Name | Purpose |
|---|-------|------|---------|
| 13 | **Git Workflow** | `git-workflow` | Trunk/GitHub Flow, worktrees, atomic commits, PRs, clean history |
| 14 | **CI/CD Pipelines** | `cicd-pipelines` | GitHub Actions CI/CD stages, caching, security, scheduled ops |
| 15 | **Deployment** | `deployment` | Deployment strategies, health checks, observability, rollback plans |
| 16 | **Documentation** | `documentation` | Living READMEs, API docs, CHANGELOGs, runbooks |

---

## How Skills Activate

```
New project / repo onboarding
  └─→ 00-agent-setup → 01-requirements-gathering → 02-requirements-analysis
      → 03-software-architecture → 04-project-planning → 05-ticket-management

New feature requested
  └─→ 05-ticket-management → 06-implementation-planning → 13-git-workflow
      → 07-code-implementation → 09/10/11/12 Testing → 08-code-review

Ready to merge
  └─→ pre-merge-checklist → 13-git-workflow → 08-code-review → 16-documentation

Ready to deploy
  └─→ pre-deployment-checklist → 15-deployment → 14-cicd-pipelines → 16-documentation

Production incident
  └─→ 15-deployment (mitigate/rollback) → post-mortem-template → 05-ticket-management → 16-documentation
```

The activation rules are formally defined in [`AGENTS.md`](./AGENTS.md).

---

## Multi-Model Access & Orchestration (Optional Reference)

Beyond `agy` CLI and the standalone Antigravity IDE, the 5-tier routing policy in [`AGENTS.md`](./AGENTS.md) can be used across:
- **IDE Extensions:** VS Code, JetBrains, Android Studio, Visual Studio, Zed, Xcode, Eclipse
- **Antigravity Web / Local Hub:** Cloud sessions or `agy --hub` (`localhost:4400`)
- **Remote / Mobile & Python SDK:** Trigger Orchestrator runs remotely or configure per-subagent targets programmatically
- **BYOK (Google AI Studio) & Vertex AI:** Access both Gemini 4 and Anthropic Claude models under custom API keys or cloud billing

---

## Quality Bar

- No feature without tests
- No merge without review
- No deploy without passing CI
- No work without a GitHub Issue
- No decision without an ADR / documentation
- No P1/P2 incident without a blameless post-mortem

---

*Updated: 2026-12-31 | Agent SDLC Brain v1.2.0 (17 Skills: `00-agent-setup` … `16-documentation` + Multi-Model Routing & Subagent Templates)*
