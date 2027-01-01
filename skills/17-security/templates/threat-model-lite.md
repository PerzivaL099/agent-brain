# Threat Model Lite — [PROJECT_NAME]

> **Required for `L2+` projects before launch.** Keep to one page. Revisit whenever a new trust boundary, auth flow, external integration, or `SECURITY_FLAG` is added.

- **Security Tier:** `[L0 | L1 | L2 | L3]`
- **Active Flags:** `[e.g., HAS_AUTH, HAS_DB, HAS_EMAIL, HAS_REDIRECTS, HAS_BACKUPS]`
- **Last Reviewed:** `[YYYY-MM-DD]` by `[OWNER]`

---

## 1. Key Assets (What Must Be Protected?)

| Asset | Sensitivity | Where Stored | Who Should Access |
| :--- | :--- | :--- | :--- |
| `[e.g., Client portal records]` | `[Confidential]` | `[Supabase PostgreSQL]` | `[Owning client + admin only]` |
| `[e.g., Service role / API keys]` | `[Restricted]` | `[Vercel / GitHub Secrets]` | `[Server runtime / CI only]` |

---

## 2. Trust Boundaries & Entry Points

- **Public Internet → App / API:** `[e.g., Contact form POST, QR redirect GET, /api/health]`
- **Authenticated User → Server:** `[e.g., /portal session, /studio CMS]`
- **Server → Database / 3rd-Party APIs:** `[e.g., Supabase, Sanity, Resend, Stripe]`
- **CI / Backups:** `[e.g., GitHub Actions artifacts, cron jobs]`

---

## 3. Top 5 Threats (STRIDE-lite)

| # | Category | Concrete Threat | Likelihood / Impact | Mitigation | Enforcement Layer |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Information Disclosure | `[e.g., Secret key committed or exposed via NEXT_PUBLIC_]` | `[High / High]` | `[Server-only env vars; secret scanning]` | `[Hook + CI Gitleaks]` |
| 2 | Elevation of Privilege | `[e.g., Cross-tenant read (IDOR) via missing RLS]` | `[Med / High]` | `[RLS ON on every table; server session check]` | `[Integration test + PR review]` |
| 3 | Tampering / Injection | `[e.g., XSS in rich text / lightbox or SQLi]` | `[Med / High]` | `[Schema validation + HTML sanitization]` | `[Unit test + SAST]` |
| 4 | Spoofing / Phishing | `[e.g., Open redirect on QR slug or forged email]` | `[Med / Med]` | `[DB-allowlisted redirects; SPF/DKIM/DMARC]` | `[Unit test + Checklist]` |
| 5 | Denial of Service | `[e.g., Bot spam draining email quota / login brute force]` | `[Med / Med]` | `[Rate limit + honeypot/Turnstile]` | `[Integration test + Deploy check]` |

---

## 4. Residual Risks & Follow-Ups

- `[List any accepted risks with rationale and linked GitHub Issue #N]`
