# Security Incident Runbook — First 30 Minutes

> **When to use:** Leaked secret/API key, unauthorized access, suspicious traffic spike, compromised dependency, or suspected data exposure.
> **Rule:** **Contain and rotate credentials FIRST.** Do not push code fixes until compromised keys are revoked.

---

## Step 1 — Contain & Revoke (Minutes 0–10)

- [ ] **Revoke & rotate** any exposed/suspected credentials immediately (API keys, service-role keys, PATs, DB passwords, webhook secrets, GPG keys).
- [ ] **Stop the bleeding** (disable affected route/endpoint, toggle feature flag, revoke compromised user sessions, or block offending IP if applicable).
- [ ] **Do not delete logs** or force-push history before preserving evidence (you still need to remove secrets from Git history *after* rotating them).

## Step 2 — Assess Blast Radius (Minutes 10–20)

- [ ] Check audit/access logs for the compromised key or route: **who, what, when, and how many requests?**
- [ ] Check if **production user/client data** was accessed, modified, or exfiltrated.
- [ ] Verify whether the leak reached public Git history, build artifacts, client JS bundles (`NEXT_PUBLIC_`), or logs.

## Step 3 — Recover & Verify (Minutes 20–30)

- [ ] Update rotated secrets in hosting & CI secret managers (Vercel, GitHub Actions, etc.) and redeploy.
- [ ] Confirm old credentials return `401`/`403`.
- [ ] Confirm unaffected core flows still work (`/api/health` green).

## Step 4 — Notify & Follow Up (Same Day)

- [ ] If user/client data was exposed, determine notification obligations (clients, regulators, provider support).
- [ ] Open a `type: security` GitHub Issue for the permanent fix and root-cause hardening (e.g., missing hook regex, missing RLS test).
- [ ] Complete `checklists/post-mortem-template.md` (including the **Security Incident Details** section) within 48–72 hours.
