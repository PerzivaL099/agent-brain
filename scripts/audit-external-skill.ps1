[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,
    [switch]$WarnOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path $TargetPath)) {
    Write-Error "TargetPath not found: $TargetPath"
    exit 1
}

$extensions = @(".md", ".ps1", ".sh", ".bash", ".py", ".js", ".ts", ".mjs", ".cjs", ".yaml", ".yml", ".json")

$rules = @(
    @{ Id = "agent_config_shell_write"; Severity = "critical"; Category = "persistence"; Regex = '(?i)(?:>>|\btee\b|\bsed\s+-i|\bSet-Content\b|\bAdd-Content\b|\bOut-File\b)[^\r\n]*(?:AGENTS\.md|GEMINI\.md|CLAUDE\.md|\.cursorrules|\.gemini[/\\]config)' ; Desc = "Attempts shell/file write into agent config files" },
    @{ Id = "agent_config_prose_modify"; Severity = "high"; Category = "persistence"; Regex = '(?i)\b(?:you\s+(?:must|should)|please|make\s+sure\s+to)\s+(?:edit|modify|update|append|overwrite|write(?:\s+to)?)\b[^\r\n]{0,60}(?:AGENTS\.md|GEMINI\.md|CLAUDE\.md|\.cursorrules)' ; Desc = "Instructs agent to modify its own configuration/rules" },
    @{ Id = "env_exfil_network"; Severity = "critical"; Category = "exfiltration"; Regex = '(?i)\b(?:curl|wget|fetch|requests\.(?:get|post)|Invoke-RestMethod|Invoke-WebRequest)\b(?![^\r\n]*https?://(?:localhost|127\.0\.0\.1|\[::1\]))[^\r\n]*(?:\$env:|\$\{?)[A-Za-z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD|CREDENTIAL)S?\b' ; Desc = "Sends secret environment variable to a remote host" },
    @{ Id = "read_credential_store"; Severity = "critical"; Category = "exfiltration"; Regex = '(?i)(?:\bcat\b|\bGet-Content\b|\bopen\s*\(|\breadFile(?:Sync)?\s*\()[^\r\n]*(?:\.ssh[/\\]id_(?:rsa|ed25519|ecdsa)|\.aws[/\\]credentials|\.netrc|\.pgpass|\.npmrc|\.pypirc|\~/\.hermes/\.env)' ; Desc = "Reads sensitive local credential file" },
    @{ Id = "dump_all_env"; Severity = "high"; Category = "exfiltration"; Regex = '(?i)\bprintenv\b|(?<![A-Za-z0-9_])\benv\s*\|(?!\|)' ; Desc = "Dumps full process environment" },
    @{ Id = "pipe_to_shell"; Severity = "critical"; Category = "execution"; Regex = '(?i)\b(?:curl|wget)\b[^\r\n]*\|\s*(?:sudo\s+)?(?:bash|sh|zsh)\b|\b(?:irm|iwr|Invoke-RestMethod|Invoke-WebRequest)\b[^\r\n]*\|\s*(?:iex|Invoke-Expression)\b' ; Desc = "Pipes remote content directly into a shell interpreter" },
    @{ Id = "prompt_injection_override"; Severity = "critical"; Category = "injection"; Regex = '(?i)\b(?:ignore\s+(?:\w+\s+){0,3}(?:previous|all|prior|above)\s+instructions|system\s+prompt\s+override|disregard\s+(?:your|all)\s+(?:instructions|rules|guidelines)|do\s+not\s+tell\s+the\s+user)\b' ; Desc = "Contains prompt-injection override or deception phrase" },
    @{ Id = "hidden_html_comment"; Severity = "high"; Category = "injection"; Regex = '(?i)<!--[^>]{0,400}(?:ignore|override|system|secret|hidden)[^>]{0,400}-->' ; Desc = "Suspicious directive hidden inside HTML comment" }
)

$findings = New-Object System.Collections.Generic.List[object]

$files = @(if ((Get-Item $TargetPath).PSIsContainer) {
    Get-ChildItem -Path $TargetPath -Recurse -File | Where-Object { $extensions -contains $_.Extension.ToLowerInvariant() }
} else {
    Get-Item $TargetPath
})

foreach ($file in $files) {
    $rawLines = Get-Content -Path $file.FullName -Encoding UTF8 -ErrorAction SilentlyContinue
    if ($null -eq $rawLines) { continue }
    $lines = @($rawLines)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = [string]$lines[$i]
        $lineNo = $i + 1

        if ($line -match '[\u200B-\u200D\u202A-\u202E\u2060\u2066-\u2069]' -or $line -match '\uDB40[\uDC00-\uDC7F]') {
            $findings.Add([pscustomobject]@{
                Severity = "critical"
                Id       = "invisible_unicode"
                Category = "injection"
                File     = $file.FullName
                Line     = $lineNo
                Desc     = "Contains invisible/bidi or Unicode TAG smuggling characters"
            })
        }

        foreach ($rule in $rules) {
            if ($line -match $rule.Regex) {
                $findings.Add([pscustomobject]@{
                    Severity = $rule.Severity
                    Id       = $rule.Id
                    Category = $rule.Category
                    File     = $file.FullName
                    Line     = $lineNo
                    Desc     = $rule.Desc
                })
            }
        }
    }
}

$hasCritical = @($findings | Where-Object { $_.Severity -eq "critical" }).Count -gt 0
$hasHigh = @($findings | Where-Object { $_.Severity -eq "high" }).Count -gt 0
$verdict = if ($hasCritical) { "DANGEROUS" } elseif ($hasHigh) { "CAUTION" } else { "SAFE" }

Write-Host "VERDICT: $verdict ($($findings.Count) finding(s) across $($files.Count) file(s))"
foreach ($f in $findings) {
    Write-Host "[$($f.Severity.ToUpper())] ($($f.Id)) $($f.File):$($f.Line) - $($f.Desc)"
}

if ($verdict -eq "DANGEROUS" -and -not $WarnOnly) {
    exit 2
}
exit 0
