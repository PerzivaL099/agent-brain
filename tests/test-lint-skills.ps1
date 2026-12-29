Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Linter = Join-Path $RepoRoot "scripts\lint-skills.ps1"
$script:Passed = 0
$script:Failed = 0

function Run-Linter {
    param([string]$TargetRoot)
    $output = & powershell -NoProfile -ExecutionPolicy Bypass -File $Linter -RepoRoot $TargetRoot 2>&1
    return @{ ExitCode = $LASTEXITCODE; Output = ($output -join "`n") }
}

function Assert-Check {
    param([string]$Name, [bool]$Condition, [string]$Detail = "")
    if ($Condition) {
        Write-Host "[PASS] $Name"
        $script:Passed++
    } else {
        Write-Host "[FAIL] $Name :: $Detail"
        $script:Failed++
    }
}

# 1. Real repository skills tree should pass cleanly
$realRes = Run-Linter -TargetRoot $RepoRoot
Assert-Check "Real repo passes skill linter" ($realRes.ExitCode -eq 0) $realRes.Output

# 2. Synthetic fixture tests
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("lint-skills-test-" + [guid]::NewGuid().ToString("N"))
try {
    # 2a. Valid fixture
    $validRoot = Join-Path $tmp "valid"
    New-Item -ItemType Directory -Path (Join-Path $validRoot "skills\sample-skill\references") -Force | Out-Null
    Set-Content -Path (Join-Path $validRoot "AGENTS.md") -Value "# Rules"
    Set-Content -Path (Join-Path $validRoot "skills\sample-skill\references\guide.md") -Value "# Guide"
    Set-Content -Path (Join-Path $validRoot "skills\sample-skill\SKILL.md") -Value "---`nname: sample-skill`ndescription: Short valid skill.`n---`nSee references/guide.md."
    $rValid = Run-Linter -TargetRoot $validRoot
    Assert-Check "Valid fixture passes with 0 errors" ($rValid.ExitCode -eq 0) $rValid.Output

    # 2b. Dangling reference & missing frontmatter
    $badRoot = Join-Path $tmp "bad"
    New-Item -ItemType Directory -Path (Join-Path $badRoot "skills\broken-skill") -Force | Out-Null
    Set-Content -Path (Join-Path $badRoot "skills\broken-skill\SKILL.md") -Value "# No frontmatter`nSee references/does-not-exist.md"
    Set-Content -Path (Join-Path $badRoot "skills\broken-skill\.env") -Value "FOO=bar"
    $rBad = Run-Linter -TargetRoot $badRoot
    Assert-Check "Broken fixture fails with non-zero exit" ($rBad.ExitCode -ne 0) $rBad.Output
    Assert-Check "Flags missing-frontmatter" ($rBad.Output -match '\[missing-frontmatter\]') $rBad.Output
    Assert-Check "Flags dangling-reference" ($rBad.Output -match '\[dangling-reference\]') $rBad.Output
    Assert-Check "Warns on forbidden-file (.env)" ($rBad.Output -match '\[forbidden-file\]') $rBad.Output
} finally {
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
}

Write-Host "`nSummary: $($script:Passed) passed, $($script:Failed) failed."
if ($script:Failed -gt 0) { exit 1 }
exit 0
