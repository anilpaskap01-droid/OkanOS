[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$IsoPath = (Join-Path (Split-Path $PSScriptRoot -Parent) "dist\OkanOS-x86_64.iso"),

    [Parameter(Mandatory = $false)]
    [ValidatePattern('^[A-Za-z0-9_. -]+$')]
    [string]$VmName = "OkanOS-Dev"
)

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

    & $VBoxManage @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw $FailureMessage
    }
}

& $VBoxManage showvminfo $VmName 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    throw "'$VmName' adlı VM zaten var. Var olan bir VM otomatik olarak değiştirilmedi; farklı bir -VmName seçin."
}

$VmDirectory = Join-Path $ProjectRoot ".vm\$VmName"
$DiskPath = Join-Path $VmDirectory "$VmName.vdi"
New-Item -ItemType Directory -Path $VmDirectory -Force | Out-Null

Write-Host "[OkanOS] VirtualBox VM oluşturuluyor: $VmName"
Invoke-VBoxManage -Arguments @("createvm", "--name", $VmName, "--ostype", "Debian_64", "--basefolder", $VmDirectory, "--register") -FailureMessage "VirtualBox VM oluşturulamadı."
Invoke-VBoxManage -Arguments @("modifyvm", $VmName, "--cpus", "4", "--memory", "8192", "--vram", "128", "--firmware", "efi", "--graphicscontroller", "vmsvga", "--boot1", "dvd", "--boot2", "disk", "--nic1", "nat", "--usb", "on") -FailureMessage "VirtualBox VM ayarları uygulanamadı."
Invoke-VBoxManage -Arguments @("createmedium", "disk", "--filename", $DiskPath, "--size", "65536", "--format", "VDI") -FailureMessage "VirtualBox diski oluşturulamadı."
Invoke-VBoxManage -Arguments @("storagectl", $VmName, "--name", "SATA", "--add", "sata", "--controller", "IntelAhci", "--bootable", "on") -FailureMessage "SATA denetleyicisi oluşturulamadı."
Invoke-VBoxManage -Arguments @("storageattach", $VmName, "--storagectl", "SATA", "--port", "0", "--device", "0", "--type", "hdd", "--medium", $DiskPath) -FailureMessage "VirtualBox diski VM'e bağlanamadı."
Invoke-VBoxManage -Arguments @("storageattach", $VmName, "--storagectl", "SATA", "--port", "1", "--device", "0", "--type", "dvddrive", "--medium", $IsoPath) -FailureMessage "ISO VM'e bağlanamadı."

Write-Host "[OkanOS] VM başlatılıyor."
Invoke-VBoxManage -Arguments @("startvm", $VmName, "--type", "gui") -FailureMessage "VirtualBox VM başlatılamadı."
