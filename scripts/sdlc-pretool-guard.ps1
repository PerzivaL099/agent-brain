Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Emit-Decision {
    param(
        [string]$Decision,
        [string]$Reason = ""
    )
    if ([string]::IsNullOrWhiteSpace($Reason)) {
        @{ decision = $Decision } | ConvertTo-Json -Compress
    } else {
        @{ decision = $Decision; reason = $Reason } | ConvertTo-Json -Compress
    }
    exit 0
}

function Test-InvisibleUnicode {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $false }
    # Zero-width / bidi override chars (U+200B..U+200D, U+202A..U+202E, U+2060, U+2066..U+2069)
    if ($Text -match '[\u200B-\u200D\u202A-\u202E\u2060\u2066-\u2069]') {
        return $true
    }
    # Unicode TAG smuggling block U+E0000..U+E007F (UTF-16 surrogate pair: \uDB40 followed by \uDC00..\uDC7F)
    if ($Text -match '\uDB40[\uDC00-\uDC7F]') {
        return $true
    }
    return $false
}

try {
    $rawInput = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($rawInput)) {
        Emit-Decision -Decision "allow"
    }
    $payload = $rawInput | ConvertFrom-Json
} catch {
    Emit-Decision -Decision "allow"
}

$toolName = ""
if ($payload.PSObject.Properties.Name -contains "toolCall" -and $payload.toolCall) {
    $toolName = [string]$payload.toolCall.name
}
$argsObj = if ($payload.toolCall -and ($payload.toolCall.PSObject.Properties.Name -contains "args")) { $payload.toolCall.args } else { $null }
$cwd = if ($payload.PSObject.Properties.Name -contains "cwd" -and $payload.cwd) { [string]$payload.cwd } else { "" }

# ---------------------------------------------------------------------------
# 1. File Edit / Write Checks - HARD DENY on Live Secrets & Unicode Smuggling
# ---------------------------------------------------------------------------
if ($toolName -in @("edit_file", "write_file") -and $argsObj) {
    $filePath = ""
    foreach ($k in @("Path", "TargetFile", "path")) {
        if ($argsObj.PSObject.Properties.Name -contains $k -and $argsObj.$k) {
            $filePath = [string]$argsObj.$k
            break
        }
    }

    $content = ""
    foreach ($k in @("Content", "Replacement", "content")) {
        if ($argsObj.PSObject.Properties.Name -contains $k -and $argsObj.$k) {
            $content = [string]$argsObj.$k
            break
        }
    }

    # Skip .env.example/.env.sample/.env.template and guard scripts themselves
    $isExempt = ($filePath -match '\.env\.(example|sample|template)$') -or ($filePath -match 'guard.*\.ps1$')
    if (-not $isExempt -and -not [string]::IsNullOrWhiteSpace($content)) {
        if (Test-InvisibleUnicode -Text $content) {
            Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Detected hidden/bidi or Unicode TAG smuggling characters in '$filePath'. Strip invisible control characters before writing."
        }

        $secretPatterns = @(
            @{ Label = "Resend live API key (re_...)"; Regex = '\bre_[A-Za-z0-9]{20,}\b' },
            @{ Label = "Supabase personal access token (sbp_...)"; Regex = '\bsbp_[A-Za-z0-9]{20,}\b' },
            @{ Label = "GitHub personal access token (ghp_/gho_...)"; Regex = '\bgh[po]_[A-Za-z0-9]{20,}\b' },
            @{ Label = "OpenAI API key (sk-...)"; Regex = '\bsk-(?:proj-)?[A-Za-z0-9_-]{20,}\b' },
            @{ Label = "Anthropic API key (sk-ant-...)"; Regex = '\bsk-ant-[A-Za-z0-9_-]{20,}\b' },
            @{ Label = "AWS Access Key ID (AKIA...)"; Regex = '\bAKIA[0-9A-Z]{16}\b' },
            @{ Label = "Google API key (AIza...)"; Regex = '\bAIza[0-9A-Za-z_-]{35}\b' },
            @{ Label = "Stripe live secret key (sk_live_...)"; Regex = '\bsk_live_[A-Za-z0-9]{20,}\b' },
            @{ Label = "Private key block"; Regex = '-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----' },
            @{ Label = "Hardcoded JWT / Supabase key"; Regex = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}' }
        )

        foreach ($sp in $secretPatterns) {
            if ($content -match $sp.Regex) {
                Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Detected $($sp.Label) in '$filePath'. Never hardcode live secrets - use environment variables and .env.example placeholders."
            }
        }
    }

    Emit-Decision -Decision "allow"
}

# ---------------------------------------------------------------------------
# 2. Shell Command Checks - HARD DENY on Catastrophic / Exfil, FORCE_ASK on SDLC Rules
# ---------------------------------------------------------------------------
if ($toolName -eq "run_command" -and $argsObj) {
    $cmd = ""
    foreach ($k in @("CommandLine", "commandLine", "command")) {
        if ($argsObj.PSObject.Properties.Name -contains $k -and $argsObj.$k) {
            $cmd = [string]$argsObj.$k
            break
        }
    }

    if ([string]::IsNullOrWhiteSpace($cmd)) {
        Emit-Decision -Decision "allow"
    }

    # Check 0A: Catastrophic filesystem wipes (hard deny)
    if ($cmd -match '(?i)\brm\s+-[a-z]*r[a-z]*f[a-z]*\s+(?:--no-preserve-root\s+)?(?:/(?:\s|$|\*)|~(?:\s|$|/)|\$HOME(?:\s|$|/))' -or
        $cmd -match '(?i)\b(?:Remove-Item|ri|del|rd)\b[^\r\n]*-Recurse[^\r\n]*-Force[^\r\n]*(?:C:\\(?:\s|$|["''])|\$HOME(?:\s|$|\\|["''])|\$env:USERPROFILE(?:\s|$|\\|["''])|~(?:\s|$|\\|["'']))') {
        Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Catastrophic recursive delete targeting root or home directory ('$cmd')."
    }

    # Check 0B: Remote pipe-to-shell execution (force_ask)
    if ($cmd -match '(?i)\b(?:curl|wget)\b[^\r\n]*\|\s*(?:sudo\s+)?(?:bash|sh|zsh|pwsh|powershell)\b' -or
        $cmd -match '(?i)\b(?:irm|iwr|Invoke-RestMethod|Invoke-WebRequest)\b[^\r\n]*\|\s*(?:iex|Invoke-Expression)\b') {
        Emit-Decision -Decision "force_ask" -Reason "SECURITY WARNING (agent-sdlc-brain): Remote pipe-to-shell execution detected ('$cmd'). Download and inspect scripts before executing."
    }

    # Check 0C: Secret environment variable exfiltration to non-localhost URLs (deny)
    $hasNetworkClient = $cmd -match '(?i)\b(?:curl|wget|Invoke-RestMethod|Invoke-WebRequest|irm|iwr)\b'
    $isLoopbackOnly = $cmd -match '(?i)https?://(?:localhost|127\.0\.0\.1|\[::1\])(?::\d+)?(?:/|\s|$|["''])'
    $referencesSecretVar = $cmd -match '(?i)(?:\$env:|\$\{?)[A-Za-z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD|CREDENTIAL)S?\b'
    if ($hasNetworkClient -and $referencesSecretVar -and -not $isLoopbackOnly) {
        Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Network command appears to interpolate a secret environment variable to a non-localhost destination."
    }

    # Check A: Destructive Git history operations
    if ($cmd -match '(?i)\bgit\b.*\bpush\b.*(--force\b|--force-with-lease\b|\s-f\b)' -or
        $cmd -match '(?i)\bgit\b.*\breset\b.*--hard\b' -or
        $cmd -match '(?i)\bgit\b.*\bclean\b.*-[a-z]*f') {
        Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): Destructive Git command detected ('$cmd'). Approve explicitly only if you intend to override SDLC safety guards."
    }

    # Check B: git commit rules (protected branch + Conventional Commits)
    if ($cmd -match '(?i)\bgit\b(?:\s+-C\s+(?:"([^"]+)"|''([^'']+)''|(\S+)))?.*\bcommit\b') {
        $targetRepo = $cwd
        if ($Matches[1]) { $targetRepo = $Matches[1] }
        elseif ($Matches[2]) { $targetRepo = $Matches[2] }
        elseif ($Matches[3]) { $targetRepo = $Matches[3] }

        # B1: Protected branch check (main / master)
        if (-not [string]::IsNullOrWhiteSpace($targetRepo) -and (Test-Path (Join-Path $targetRepo ".git"))) {
            $branch = (& git -C $targetRepo symbolic-ref --short HEAD 2>$null)
            if ($branch) {
                $branch = $branch.Trim()
                if ($branch -in @("main", "master")) {
                    Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): Attempting to commit directly to protected branch '$branch'. SDLC policy requires a feature/fix branch (<type>/<issue-number>-<short-description>). Approve explicitly only if you want to override."
                }
            }
        }

        # B2: Conventional Commits check when -m / --message is supplied inline
        if ($cmd -match '(?i)(?:\s-m|\s--message)(?:=|\s+)(?:"([^"]+)"|''([^'']+)''|(\S+))') {
            $commitMsg = if ($Matches[1]) { $Matches[1] } elseif ($Matches[2]) { $Matches[2] } else { $Matches[3] }
            $firstLine = ($commitMsg -split "`r?`n")[0].Trim()
            $convPattern = '^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9._-]+\))?!?: .{3,}'
            $isMergeOrRevert = ($firstLine -match '^(Merge |Revert ")')
            if (-not $isMergeOrRevert -and ($firstLine -notmatch $convPattern)) {
                Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): Commit message '$firstLine' violates Conventional Commits (<type>(<scope>): <description>). Approve explicitly only if you want to override."
            }
        }
    }

    # Check C: gh pr create rules (Conventional Commit title + linked GitHub Issue)
    if ($cmd -match '(?i)(?:\bgh(?:\.exe)?|gh\.exe")\s+pr\s+create\b') {
        $convPattern = '^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9._-]+\))?!?: .{3,}'
        $issueRefPattern = '(?i)(closes|fixes|resolves|refs)\s+#[0-9]+'

        if ($cmd -match '(?i)(?:\s-t|\s--title)(?:=|\s+)(?:"([^"]+)"|''([^'']+)''|(\S+))') {
            $prTitle = if ($Matches[1]) { $Matches[1] } elseif ($Matches[2]) { $Matches[2] } else { $Matches[3] }
            if ($prTitle.Trim() -notmatch $convPattern) {
                Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): PR title '$($prTitle.Trim())' violates Conventional Commits (<type>(<scope>): <description>). Approve explicitly only if you want to override."
            }
        }

        $bodyText = $null
        if ($cmd -match '(?i)(?:\s-b|\s--body)(?:=|\s+)(?:"([^"]*)"|''([^'']*)''|(\S+))') {
            $bodyText = if ($null -ne $Matches[1]) { $Matches[1] } elseif ($null -ne $Matches[2]) { $Matches[2] } else { $Matches[3] }
        } elseif ($cmd -match '(?i)(?:\s-F|\s--body-file)(?:=|\s+)(?:"([^"]+)"|''([^'']+)''|(\S+))') {
            $bodyFile = if ($Matches[1]) { $Matches[1] } elseif ($Matches[2]) { $Matches[2] } else { $Matches[3] }
            $resolvedBodyFile = if ([System.IO.Path]::IsPathRooted($bodyFile) -or [string]::IsNullOrWhiteSpace($cwd)) { $bodyFile } else { Join-Path $cwd $bodyFile }
            if (Test-Path $resolvedBodyFile) {
                $bodyText = Get-Content -Path $resolvedBodyFile -Raw
            }
        }

        if ($null -eq $bodyText) {
            Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): 'gh pr create' invoked without --body or --body-file containing a linked GitHub Issue (e.g., 'Closes #12'). Create/verify the Issue first (Skill 05) and fill .github/pull_request_template.md."
        } elseif ($bodyText -notmatch $issueRefPattern) {
            Emit-Decision -Decision "force_ask" -Reason "POLICY WARNING (agent-sdlc-brain): PR body is missing a linked GitHub Issue reference ('Closes #N', 'Fixes #N', 'Resolves #N', or 'Refs #N'), which will fail pr-policy.yml. Approve explicitly only if overriding."
        }
    }

    Emit-Decision -Decision "allow"
}

Emit-Decision -Decision "allow"
