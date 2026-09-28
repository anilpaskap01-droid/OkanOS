$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$ProjectRoot = Split-Path $PSScriptRoot -Parent
$GitBash = Join-Path $env:ProgramFiles "Git\bin\bash.exe"
if (-not (Test-Path -LiteralPath $GitBash -PathType Leaf)) {
    throw "Git Bash bulunamadı: $GitBash"
}

$ShellFiles = @(
    "auto/config",
    "build.sh",
    "clean.sh",
    "run-vm.sh",
    "scripts/lib/common.sh",
    "scripts/install-build-deps.sh",
    "scripts/validate-config.sh",
    "scripts/test-iso.sh",
    "tests/test-project.sh",
    "config/hooks/live/0100-okanos-baseline.hook.chroot",
    "config/hooks/live/0900-okanos-boot-branding.hook.binary",
    "config/includes.chroot/usr/local/bin/okanos-info"
)

foreach ($RelativePath in $ShellFiles) {
    & $GitBash -n (Join-Path $ProjectRoot $RelativePath)
    if ($LASTEXITCODE -ne 0) {
        throw "Shell sözdizimi hatası: $RelativePath"
    }
}

$PowerShellTokens = $null
$PowerShellErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    (Join-Path $ProjectRoot "scripts\run-virtualbox.ps1"),
    [ref]$PowerShellTokens,
    [ref]$PowerShellErrors
) | Out-Null
if ($PowerShellErrors.Count -gt 0) {
    throw ($PowerShellErrors | ForEach-Object Message | Out-String)
}

Push-Location $ProjectRoot
try {
    python -m unittest -v tests/test_project.py
    if ($LASTEXITCODE -ne 0) { throw "Python proje testleri başarısız." }

    git diff --check HEAD
    if ($LASTEXITCODE -ne 0) { throw "Git whitespace denetimi başarısız." }
} finally {
    Pop-Location
}

Write-Host "[OkanOS] Windows kaynak ağacı testleri başarılı."
