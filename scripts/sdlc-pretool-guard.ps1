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

function Find-SecretMatch {
    param(
        [string]$Text
    )
    if ([string]::IsNullOrWhiteSpace($Text)) {
        return $null
    }

    $secretPatterns = @(
        @{ Label = "Resend live API key (re_...)"; Regex = '\bre_[A-Za-z0-9]{20,}\b' },
        @{ Label = "Supabase personal access token (sbp_...)"; Regex = '\bsbp_[A-Za-z0-9]{20,}\b' },
        @{ Label = "GitHub personal access token (ghp_...)"; Regex = '\bghp_[A-Za-z0-9]{20,}\b' },
        @{ Label = "GitHub fine-grained PAT (github_pat_...)"; Regex = '\bgithub_pat_[A-Za-z0-9_]{50,}\b' },
        @{ Label = "AWS access key"; Regex = '\b(AKIA|ASIA)[0-9A-Z]{16}\b' },
        @{ Label = "Google API key"; Regex = '\bAIza[0-9A-Za-z_-]{35}\b' },
        @{ Label = "OpenAI/Anthropic API key"; Regex = '\bsk-(ant-|proj-)?[A-Za-z0-9_-]{32,}\b' },
        @{ Label = "Stripe live key"; Regex = '\b(sk|rk)_live_[A-Za-z0-9]{20,}\b' },
        @{ Label = "Slack token"; Regex = '\bxox[abprs]-[A-Za-z0-9-]{10,}\b' },
        @{ Label = "DB URI with embedded password"; Regex = '\b(postgres(ql)?|mysql|mongodb(\+srv)?)://[^:\s/]+:[^@\s]{3,}@' },
        @{ Label = "Private key block"; Regex = '-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----' },
        @{ Label = "Hardcoded JWT"; Regex = '\beyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}' }
    )

    foreach ($sp in $secretPatterns) {
        if ($Text -match $sp.Regex) {
            return $sp.Label
        }
    }
    return $null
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
# 1. File Edit / Write Checks - HARD DENY on Live Secrets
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

    # Skip .env.example/.env.sample/.env.template and strictly this guard script itself
    $isExempt = ($filePath -match '\.env\.(example|sample|template)$') -or
                ($filePath -match '[\\/](agent-sdlc-brain|agent_brain)[\\/]scripts[\\/]sdlc-pretool-guard\.ps1$')
    if (-not $isExempt) {
        $matchLabel = Find-SecretMatch -Text $content
        if ($matchLabel) {
            Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Detected $matchLabel in '$filePath'. Never hardcode live secrets - use environment variables and .env.example placeholders."
        }
    }

    Emit-Decision -Decision "allow"
}

# ---------------------------------------------------------------------------
# 2. Shell Command Checks - HARD DENY on literal secrets, FORCE_ASK on risks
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

    # Check S1: Hard-deny literal secret patterns passed through shell commands (e.g. echo/Set-Content)
    $cmdSecret = Find-SecretMatch -Text $cmd
    if ($cmdSecret) {
        Emit-Decision -Decision "deny" -Reason "SECURITY BLOCK (agent-sdlc-brain): Detected $cmdSecret in shell command. Never pass or write live secrets via shell commands."
    }

    # Check S2: Remote script piped straight into a shell interpreter
    if ($cmd -match '(?i)\b(curl|wget)\b[^|]*\|\s*(sh|bash|zsh|pwsh|powershell)\b' -or
        $cmd -match '(?i)\b(iwr|irm|Invoke-WebRequest|Invoke-RestMethod)\b[^|]*\|\s*(iex|Invoke-Expression)\b') {
        Emit-Decision -Decision "force_ask" -Reason "SECURITY WARNING (agent-sdlc-brain): Piping a remote script directly into a shell interpreter detected. Review the script first before executing."
    }

    # Check S3: Reading/printing .env or full environment variables into agent context
    $readsDotEnv = ($cmd -match '(?i)\b(Get-Content|gc|cat|type|more)\b[^;&|]*\.env(\.(local|production|staging|development))?(?!\.(example|sample|template)\b)(\s|$|''|"|;|[|])')
    $dumpsEnv = ($cmd -match '(?i)\b(printenv|env)\s*($|;|\|)' -or $cmd -match '(?i)\b(gci|Get-ChildItem|dir|ls)\s+env:\s*($|;|\|)')
    if ($readsDotEnv -or $dumpsEnv) {
        Emit-Decision -Decision "force_ask" -Reason "SECURITY WARNING (agent-sdlc-brain): Command may print secrets or .env values into the transcript/context. Approve explicitly only if safe."
    }

    # Check S4: Force-adding ignored secret files in Git
    if ($cmd -match '(?i)\bgit\b.*\badd\b.*(\s-f\b|--force\b).*(\.env|\.pem\b|\.key\b)') {
        Emit-Decision -Decision "force_ask" -Reason "SECURITY WARNING (agent-sdlc-brain): Force-adding an ignored secret file (.env / .pem / .key) to Git. Approve explicitly only if you intend to override .gitignore."
    }

    # Check S5: Overly permissive file permissions
    if ($cmd -match '(?i)\bchmod\s+(-[a-zA-Z]+\s+)?0?777\b' -or
        $cmd -match '(?i)\bicacls\b.*Everyone:\(?[A-Z]*F') {
        Emit-Decision -Decision "force_ask" -Reason "SECURITY WARNING (agent-sdlc-brain): Overly permissive ACL (chmod 777 / Everyone:F) detected. Use least-privilege permissions instead."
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
