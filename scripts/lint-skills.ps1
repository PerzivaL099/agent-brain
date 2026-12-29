[CmdletBinding()]
param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [int]$MaxRuleBytes = 24000,
    [int]$BodySoftBudgetChars = 24000
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

$forbiddenFiles = @(".env", ".env.example", ".gitignore")

# 1. Check root rule files against the Antigravity 24,000-byte cap
foreach ($ruleName in @("AGENTS.md", "GEMINI.md")) {
    $rulePath = Join-Path $RepoRoot $ruleName
    if (Test-Path $rulePath) {
        $bytes = (Get-Item $rulePath).Length
        if ($bytes -ge $MaxRuleBytes) {
            $errors.Add("[rule-size] $ruleName is $bytes bytes (>= $MaxRuleBytes-byte cap).")
        }
    }
}

# 2. Lint every skill directory under skills/
$skillsDir = Join-Path $RepoRoot "skills"
if (-not (Test-Path $skillsDir)) {
    $errors.Add("[missing-skills-dir] Expected skills directory at '$skillsDir'.")
} else {
    $skillFolders = Get-ChildItem -Path $skillsDir -Directory | Sort-Object Name
    foreach ($dir in $skillFolders) {
        $skillFile = Join-Path $dir.FullName "SKILL.md"
        if (-not (Test-Path $skillFile)) {
            $errors.Add("[missing-skill-md] '$($dir.Name)' has no SKILL.md.")
            continue
        }

        $raw = Get-Content -Path $skillFile -Raw -Encoding UTF8

        # 2a. Frontmatter presence & required keys (name, description)
        if ($raw -notmatch '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
            $errors.Add("[missing-frontmatter] '$($dir.Name)/SKILL.md' is missing YAML frontmatter (--- ... ---).")
            $body = $raw
        } else {
            $fm = $Matches[1]
            $body = $Matches[2]
            if ($fm -notmatch '(?m)^name:\s*\S+') {
                $errors.Add("[missing-name] '$($dir.Name)/SKILL.md' frontmatter is missing 'name'.")
            }
            if ($fm -notmatch '(?m)^description:\s*\S+') {
                $errors.Add("[missing-description] '$($dir.Name)/SKILL.md' frontmatter is missing 'description'.")
            }
        }

        # 2b. Oversized body soft budget warning
        if ($body.Length -gt $BodySoftBudgetChars) {
            $warnings.Add("[oversized-body] '$($dir.Name)/SKILL.md' body is $($body.Length) chars (> $BodySoftBudgetChars). Move deep reference material into references/.")
        }

        # 2c. Dangling references/ and templates/ links (excluding fenced code blocks)
        $prose = [regex]::Replace($body, '```[\s\S]*?```', '')
        $linkMatches = [regex]::Matches($prose, '(?<![\w/])((?:references|templates)/[\w./-]+)')
        $seen = New-Object System.Collections.Generic.HashSet[string]
        foreach ($m in $linkMatches) {
            $rel = $m.Groups[1].Value.TrimEnd('.', ',', ')', ']', ';', ':')
            if ($rel.Contains('*') -or $rel.EndsWith('/') -or -not $seen.Add($rel)) { continue }
            $fullTarget = Join-Path $dir.FullName $rel
            if (-not (Test-Path $fullTarget)) {
                $errors.Add("[dangling-reference] '$($dir.Name)/SKILL.md' references '$rel' which does not exist.")
            }
        }

        # 2d. Forbidden scaffolding files inside skill directories
        foreach ($bad in $forbiddenFiles) {
            if (Test-Path (Join-Path $dir.FullName $bad)) {
                $warnings.Add("[forbidden-file] '$($dir.Name)' contains scaffolding file '$bad'.")
            }
        }
    }
}

foreach ($w in $warnings) { Write-Host "WARN  $w" }
foreach ($e in $errors)   { Write-Host "ERROR $e" }

Write-Host "Lint complete: $($errors.Count) error(s), $($warnings.Count) warning(s)."
if ($errors.Count -gt 0) { exit 1 }
exit 0
