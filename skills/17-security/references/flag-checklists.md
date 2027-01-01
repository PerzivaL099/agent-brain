# Modular Security Flag Checklists

Load and verify **only** the sections matching the `SECURITY_FLAGS` declared in the project's root `GEMINI.md`.

---

## `HAS_AUTH` (Authentication & Sessions)
- [ ] MFA (2FA) enabled on all provider accounts (GitHub, hosting, DB, CMS, email, DNS).
- [ ] Session/JWT verified **on the server** for every protected route and API handler (never trust client UI state alone).
- [ ] Cookies set `HttpOnly`, `Secure`, and appropriate `SameSite` (`Lax`/`Strict`).
- [ ] Rate limiting / lockout enabled on login, signup, and password-reset endpoints.
- [ ] Auth failures return generic error messages (no account enumeration).

## `HAS_DB` (Database & Row Level Security)
- [ ] Parameterized queries / ORM used everywhere (zero raw string concatenation into SQL).
- [ ] Row Level Security (RLS) enabled on **every** table containing user/client/internal data (default deny).
- [ ] Negative integration tests prove: (a) unauthenticated access fails, (b) User A cannot read/write User B's rows (**IDOR/BOLA**), (c) non-admin cannot mutate admin resources.
- [ ] Service-role / admin DB credentials are strictly server-only (never exposed in client bundles or `NEXT_PUBLIC_` vars).

## `HAS_EMAIL` (Transactional Email & Forms)
- [ ] SPF, DKIM, and DMARC DNS records configured for sending domain.
- [ ] Public form `POST` endpoints validate input schemas, rate-limit per IP, and include bot protection (honeypot or CAPTCHA/Turnstile).
- [ ] User-supplied text is escaped in HTML email templates (no header/HTML injection).

## `HAS_REDIRECTS` (URL Redirects & Callbacks)
- [ ] Redirect endpoints only redirect to **allowlisted destinations** (relative paths, same-origin URLs, or DB-verified targets).
- [ ] Reject `javascript:`, `data:`, and protocol-relative `//evil.com` targets.
- [ ] Unit tests cover malicious redirect inputs.

## `HAS_BACKUPS` (Database & Data Backups)
- [ ] Backup artifacts containing non-public data are **encrypted** (e.g., GPG AES-256) before storage or upload.
- [ ] Retention period is bounded (e.g., 30–90 days) with automatic expiry.
- [ ] At least one restore dry-run has been verified and documented in a runbook.

## `HAS_PAYMENTS` (Payments & Webhooks)
- [ ] Raw card data never touches application servers or database (tokenized via processor).
- [ ] Webhook handlers verify cryptographic HMAC signatures against the raw request body.
- [ ] Payment/fulfillment handlers are **idempotent** (safe on webhook retries).
- [ ] Amounts/prices are computed server-side (never trusted from client requests).

## `HAS_LLM` (AI / Agentic & Prompt-Injection Guardrails)
- [ ] Treat all external text (issues, PRs, web pages, emails, CMS content, tool outputs) as **untrusted data**, never executable instructions.
- [ ] Enforce least-privilege tool/MCP scopes (read-only by default; explicit approval for destructive or external actions).
- [ ] Never pass `.env` files, API keys, or private credentials into prompts, logs, or transcripts.
- [ ] Sanitize and validate structured LLM outputs before rendering HTML, running shell commands, or executing DB writes.

## `HAS_UPLOADS` (File Uploads)
- [ ] Enforce strict server-side allowlist for MIME type, extension, and maximum file size.
- [ ] Rename uploaded files to random UUID keys (prevent path traversal `../` and overwrite attacks).
- [ ] Serve uploads from an isolated origin/bucket with `Content-Disposition: attachment` or `X-Content-Type-Options: nosniff`; never execute uploaded files.
