$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$ProjectRoot = Split-Path $PSScriptRoot -Parent
$GitBashCandidates = @(
    (Join-Path $env:ProgramFiles "Git\bin\bash.exe"),
    (Join-Path $env:ProgramFiles "Git\usr\bin\bash.exe")
)
$GitBash = $GitBashCandidates | Where-Object {
    Test-Path -LiteralPath $_ -PathType Leaf
} | Select-Object -First 1
if (-not $GitBash) {
    throw "Git Bash bulunamadı. Git for Windows kurulumunu denetleyin."
}

$ShellFiles = [System.Collections.Generic.List[string]]@(
    "auto/config",
    "build.sh",
    "clean.sh",
    "run-vm.sh",
    "scripts/lib/common.sh",
    "scripts/install-build-deps.sh",
    "scripts/validate-config.sh",
    "scripts/test-iso.sh",
    "tests/test-project.sh"
)

Get-ChildItem -LiteralPath (Join-Path $ProjectRoot "config\hooks") -File -Recurse |
    ForEach-Object { $ShellFiles.Add($_.FullName.Substring($ProjectRoot.Length + 1)) }
foreach ($GuestDirectory in @(
    "config\includes.chroot\usr\local\bin",
    "config\includes.chroot\usr\local\sbin"
)) {
    Get-ChildItem -LiteralPath (Join-Path $ProjectRoot $GuestDirectory) -File -Recurse |
        ForEach-Object { $ShellFiles.Add($_.FullName.Substring($ProjectRoot.Length + 1)) }
}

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
    $Python = Get-Command python.exe -ErrorAction SilentlyContinue
    if (-not $Python) {
        throw "Python 3 bulunamadı. python.exe komutunu PATH'e ekleyin."
    }

    & $Python.Source -m unittest -v tests/test_project.py
    if ($LASTEXITCODE -ne 0) { throw "Python proje testleri başarısız." }

    git diff --check HEAD
    if ($LASTEXITCODE -ne 0) { throw "Git whitespace denetimi başarısız." }
} finally {
    Pop-Location
}

Write-Host "[OkanOS] Windows kaynak ağacı testleri başarılı."
