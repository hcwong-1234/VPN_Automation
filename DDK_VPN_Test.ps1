# ============================================================
# DDK VPN Setup - TEST / DIAGNOSTIC VERSION
# ============================================================
# This script DOES NOT change any settings.
# It only checks the current PC configuration.
# ============================================================

$ErrorActionPreference = "Continue"

Clear-Host

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "          DDK VPN SETUP - TEST MODE"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script will NOT change the computer." -ForegroundColor Green
Write-Host ""


# ============================================================
# 1. CHECK ADMINISTRATOR
# ============================================================

Write-Host "[1/7] Checking Administrator privileges..." -ForegroundColor Yellow

$isAdmin = (
    New-Object Security.Principal.WindowsPrincipal(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    )
).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

if ($isAdmin) {
    Write-Host "      OK - Running as Administrator" -ForegroundColor Green
}
else {
    Write-Host "      WARNING - Not running as Administrator" -ForegroundColor Red
}


# ============================================================
# 2. CHECK WINDOWS VERSION
# ============================================================

Write-Host ""
Write-Host "[2/7] Checking Windows version..." -ForegroundColor Yellow

try {

    $os = Get-CimInstance Win32_OperatingSystem

    Write-Host "      Computer : $env:COMPUTERNAME"
    Write-Host "      Windows  : $($os.Caption)"
    Write-Host "      Version  : $($os.Version)"
    Write-Host "      Build    : $($os.BuildNumber)"

}
catch {

    Write-Host "      Unable to determine Windows version." -ForegroundColor Red

}


# ============================================================
# 3. CHECK CISCO ANYCONNECT
# ============================================================

Write-Host ""
Write-Host "[3/7] Checking Cisco AnyConnect..." -ForegroundColor Yellow

$vpnPaths = @(

    "C:\Program Files (x86)\Cisco\Cisco AnyConnect Secure Mobility Client\vpnui.exe",

    "C:\Program Files\Cisco\Cisco AnyConnect Secure Mobility Client\vpnui.exe",

    "C:\Program Files\Cisco\Cisco Secure Client\vpnui.exe"

)

$vpnFound = $false

foreach ($path in $vpnPaths) {

    if (Test-Path $path) {

        Write-Host "      FOUND: $path" -ForegroundColor Green

        $vpnFound = $true
    }
}

if (-not $vpnFound) {

    Write-Host "      Cisco AnyConnect / Secure Client NOT detected." -ForegroundColor Yellow
}


# ============================================================
# 4. CHECK ANYCONNECT INSTALLER
# ============================================================

Write-Host ""
Write-Host "[4/7] Checking AnyConnect installer..." -ForegroundColor Yellow

$installerName = "anyconnect-win-4.10.05085-core-vpn-predeploy-k9.msi"

$installer = Join-Path $PSScriptRoot $installerName

if (Test-Path $installer) {

    Write-Host "      FOUND:" -ForegroundColor Green
    Write-Host "      $installer"

}
else {

    Write-Host "      NOT FOUND:" -ForegroundColor Red
    Write-Host "      $installer"

}


# ============================================================
# 5. CHECK SOFTBANK PKI TRUSTED SITE
# ============================================================

Write-Host ""
Write-Host "[5/7] Checking SoftBank PKI Trusted Site..." -ForegroundColor Yellow

$domainKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ZoneMap\Domains\softbanktelecom.co.jp\pki-platform"

if (Test-Path $domainKey) {

    $value = Get-ItemProperty `
        -Path $domainKey `
        -Name "https" `
        -ErrorAction SilentlyContinue

    if ($value.https -eq 2) {

        Write-Host "      SoftBank PKI is already in Trusted Sites." -ForegroundColor Green

    }
    else {

        Write-Host "      Registry entry exists, but Trusted Sites" -ForegroundColor Yellow
        Write-Host "      configuration could not be confirmed." -ForegroundColor Yellow

    }

}
else {

    Write-Host "      SoftBank PKI Trusted Site NOT configured." -ForegroundColor Yellow

}


# ============================================================
# 6. CHECK MICROSOFT EDGE IE MODE
# ============================================================

Write-Host ""
Write-Host "[6/7] Checking Microsoft Edge IE Mode..." -ForegroundColor Yellow

$edgePolicy = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"

if (Test-Path $edgePolicy) {

    $edgeSettings = Get-ItemProperty `
        -Path $edgePolicy `
        -ErrorAction SilentlyContinue

    Write-Host "      Edge policy registry exists." -ForegroundColor Green

    if ($null -ne $edgeSettings.InternetExplorerIntegrationLevel) {

        Write-Host "      IE Integration Level: $($edgeSettings.InternetExplorerIntegrationLevel)"

    }
    else {

        Write-Host "      IE Mode integration policy NOT detected." -ForegroundColor Yellow

    }

}
else {

    Write-Host "      No Edge enterprise policy detected." -ForegroundColor Yellow

}


# ============================================================
# 7. CHECK CERTIFICATE STORE
# ============================================================

Write-Host ""
Write-Host "[7/7] Checking user certificate store..." -ForegroundColor Yellow

$certificates = Get-ChildItem Cert:\CurrentUser\My `
    -ErrorAction SilentlyContinue |
    Where-Object {

        $_.Subject -match "SRA2|PKI PLATFORM|SOFTBANK" -or
        $_.Issuer -match "SRA2|PKI PLATFORM|SOFTBANK"

    }

if ($certificates) {

    Write-Host "      Possible DDK / SoftBank certificate found." -ForegroundColor Green

    foreach ($cert in $certificates) {

        Write-Host ""
        Write-Host "      Subject : $($cert.Subject)"
        Write-Host "      Issuer  : $($cert.Issuer)"
        Write-Host "      Expires : $($cert.NotAfter)"

    }

}
else {

    Write-Host "      No obvious DDK / SoftBank VPN certificate detected." -ForegroundColor Yellow

}


# ============================================================
# SUMMARY
# ============================================================

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "                TEST COMPLETE"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""

if ($vpnFound) {

    Write-Host "AnyConnect : INSTALLED" -ForegroundColor Green

}
else {

    Write-Host "AnyConnect : NOT INSTALLED" -ForegroundColor Yellow

}

if (Test-Path $installer) {

    Write-Host "Installer  : FOUND" -ForegroundColor Green

}
else {

    Write-Host "Installer  : NOT FOUND" -ForegroundColor Red

}

Write-Host ""
Write-Host "No settings were changed." -ForegroundColor Green
Write-Host ""
Write-Host "Press ENTER to close."
Read-Host