[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$IsoPath = (Join-Path (Split-Path $PSScriptRoot -Parent) "dist\OkanOS-x86_64.iso"),

    [Parameter(Mandatory = $false)]
    [ValidatePattern('^[A-Za-z0-9_. -]+$')]
    [string]$VmName = "OkanOS-Dev",

    [Parameter(Mandatory = $false)]
    [ValidateSet("uefi", "bios")]
    [string]$Firmware = "uefi",

    [Parameter(Mandatory = $false)]
    [ValidateRange(1024, 65536)]
    [int]$MemoryMB = 4096,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 64)]
    [int]$CpuCount = 4,

    [Parameter(Mandatory = $false)]
    [switch]$Headless
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$ProjectRoot = Split-Path $PSScriptRoot -Parent
$IsoPath = [System.IO.Path]::GetFullPath($IsoPath)

if (-not (Test-Path -LiteralPath $IsoPath -PathType Leaf)) {
    throw "ISO bulunamadı: $IsoPath"
}

$VBoxCommand = Get-Command VBoxManage.exe -ErrorAction SilentlyContinue
if ($null -eq $VBoxCommand) {
    $DefaultVBox = Join-Path $env:ProgramFiles "Oracle\VirtualBox\VBoxManage.exe"
    if (-not (Test-Path -LiteralPath $DefaultVBox -PathType Leaf)) {
        throw "VBoxManage.exe bulunamadı. VirtualBox 7 kurulumunu denetleyin."
    }
    $VBoxManage = $DefaultVBox
} else {
    $VBoxManage = $VBoxCommand.Source
}

function Invoke-VBoxManage {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$FailureMessage
    )

    $Output = & $VBoxManage @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) {
        $Details = $Output | Out-String
        throw "$FailureMessage`n$Details"
    }
    return $Output
}

$VmBaseDirectory = Join-Path $ProjectRoot ".vm"
$VmDirectory = Join-Path $VmBaseDirectory $VmName
$DiskPath = Join-Path $VmDirectory "$VmName.vdi"
New-Item -ItemType Directory -Path $VmBaseDirectory -Force | Out-Null

$ExistingInfo = & $VBoxManage showvminfo $VmName --machinereadable 2>$null
$VmExists = $LASTEXITCODE -eq 0
$CreatedVm = $false

if ($VmExists) {
    $StateLine = $ExistingInfo | Where-Object { $_ -match '^VMState=' } | Select-Object -First 1
    $VmState = if ($StateLine) { ($StateLine -split '=', 2)[1].Trim('"') } else { "unknown" }
    if ($VmState -notin @("poweroff", "aborted")) {
        throw "'$VmName' VM durumu '$VmState'. Çalışan veya kaydedilmiş VM otomatik değiştirilmez."
    }

    $ConfigLine = $ExistingInfo | Where-Object { $_ -match '^CfgFile=' } | Select-Object -First 1
    if (-not $ConfigLine) {
        throw "'$VmName' yapılandırma yolu okunamadı."
    }
    $ConfigPath = [System.IO.Path]::GetFullPath(($ConfigLine -split '=', 2)[1].Trim('"'))
    $ExpectedPrefix = [System.IO.Path]::GetFullPath($VmDirectory) + [System.IO.Path]::DirectorySeparatorChar
    if (-not $ConfigPath.StartsWith($ExpectedPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "'$VmName' OkanOS .vm dizini dışında. Güvenlik için değiştirilmedi: $ConfigPath"
    }
    Write-Host "[OkanOS] Var olan kapalı VM yeniden kullanılıyor: $VmName"
} else {
    New-Item -ItemType Directory -Path $VmDirectory -Force | Out-Null
}

try {
    if (-not $VmExists) {
        Write-Host "[OkanOS] VirtualBox VM oluşturuluyor: $VmName"
        Invoke-VBoxManage -Arguments @(
            "createvm", "--name", $VmName, "--ostype", "Debian_64",
            "--basefolder", $VmBaseDirectory, "--register"
        ) -FailureMessage "VirtualBox VM oluşturulamadı." | Out-Null
        $CreatedVm = $true
    }

    $VBoxFirmware = if ($Firmware -eq "uefi") { "efi" } else { "bios" }
    Invoke-VBoxManage -Arguments @(
        "modifyvm", $VmName,
        "--cpus", $CpuCount.ToString(),
        "--memory", $MemoryMB.ToString(),
        "--vram", "128",
        "--firmware", $VBoxFirmware,
        "--graphicscontroller", "vmsvga",
        "--accelerate3d", "on",
        "--ioapic", "on",
        "--boot1", "dvd",
        "--boot2", "disk",
        "--nic1", "nat",
        "--usb", "on",
        "--audio-enabled", "on",
        "--audio-controller", "hda",
        "--audio-driver", "default"
    ) -FailureMessage "VirtualBox VM ayarları uygulanamadı." | Out-Null

    if (-not (Test-Path -LiteralPath $DiskPath -PathType Leaf)) {
        Invoke-VBoxManage -Arguments @(
            "createmedium", "disk", "--filename", $DiskPath,
            "--size", "65536", "--format", "VDI"
        ) -FailureMessage "VirtualBox diski oluşturulamadı." | Out-Null
    }

    $CurrentInfo = & $VBoxManage showvminfo $VmName --machinereadable
    if ($LASTEXITCODE -ne 0) {
        throw "VirtualBox VM bilgisi okunamadı."
    }
    if (-not ($CurrentInfo | Where-Object { $_ -match '^storagecontrollername\d+="SATA"$' })) {
        Invoke-VBoxManage -Arguments @(
            "storagectl", $VmName, "--name", "SATA", "--add", "sata",
            "--controller", "IntelAhci", "--bootable", "on"
        ) -FailureMessage "SATA denetleyicisi oluşturulamadı." | Out-Null
    }

    Invoke-VBoxManage -Arguments @(
        "storageattach", $VmName, "--storagectl", "SATA", "--port", "0",
        "--device", "0", "--type", "hdd", "--medium", $DiskPath
    ) -FailureMessage "VirtualBox diski VM'e bağlanamadı." | Out-Null
    Invoke-VBoxManage -Arguments @(
        "storageattach", $VmName, "--storagectl", "SATA", "--port", "1",
        "--device", "0", "--type", "dvddrive", "--medium", $IsoPath
    ) -FailureMessage "ISO VM'e bağlanamadı." | Out-Null

    $StartType = if ($Headless) { "headless" } else { "gui" }
    Write-Host "[OkanOS] VM başlatılıyor: $Firmware, $CpuCount CPU, $MemoryMB MiB RAM."
    Invoke-VBoxManage -Arguments @(
        "startvm", $VmName, "--type", $StartType
    ) -FailureMessage "VirtualBox VM başlatılamadı." | Out-Null
}
catch {
    if ($CreatedVm) {
        & $VBoxManage unregistervm $VmName --delete 2>$null | Out-Null
    }
    throw
}
