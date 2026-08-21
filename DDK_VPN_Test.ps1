# ============================================================
# DDK VPN Setup - Version 2
# ============================================================
# This version will:
# 1. Check for Administrator privileges
# 2. Check whether Cisco AnyConnect is installed
# 3. Install AnyConnect silently ONLY if missing
# 4. Add SoftBank PKI to Windows Trusted Sites
# 5. Verify the changes
#
# It does NOT configure ActiveX / Edge IE Mode yet.
# ============================================================

$ErrorActionPreference = "Stop"

Clear-Host

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "          DDK VPN SETUP - VERSION 2"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""


# ============================================================
# 1. CHECK ADMINISTRATOR
# ============================================================

Write-Host "[1/5] Checking Administrator privileges..." -ForegroundColor Yellow

$isAdmin = (
    New-Object Security.Principal.WindowsPrincipal(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    )
).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

if (-not $isAdmin) {

    Write-Host ""
    Write-Host "ERROR: This script must be run as Administrator." -ForegroundColor Red
    Write-Host ""
    Write-Host "Right-click PowerShell and select:" -ForegroundColor Yellow
    Write-Host "Run as administrator"
    Write-Host ""
    Read-Host "Press ENTER to close"

    exit 1
}

Write-Host "      OK - Running as Administrator" -ForegroundColor Green


# ============================================================
# 2. CHECK CISCO ANYCONNECT
# ============================================================

Write-Host ""
Write-Host "[2/5] Checking Cisco AnyConnect..." -ForegroundColor Yellow

$vpnPaths = @(

    "C:\Program Files (x86)\Cisco\Cisco AnyConnect Secure Mobility Client\vpnui.exe",

    "C:\Program Files\Cisco\Cisco AnyConnect Secure Mobility Client\vpnui.exe",

    "C:\Program Files\Cisco\Cisco Secure Client\vpnui.exe"

)

$vpnFound = $false

foreach ($path in $vpnPaths) {

    if (Test-Path $path) {

        Write-Host "      Cisco AnyConnect already installed." -ForegroundColor Green
        Write-Host "      FOUND: $path" -ForegroundColor Green

        $vpnFound = $true
        break
    }
}


# ============================================================
# 3. INSTALL ANYCONNECT IF MISSING
# ============================================================

Write-Host ""
Write-Host "[3/5] AnyConnect installation check..." -ForegroundColor Yellow

$installerName = "anyconnect-win-4.10.05085-core-vpn-predeploy-k9.msi"

$installer = Join-Path $PSScriptRoot $installerName


if ($vpnFound) {

    Write-Host "      SKIPPED - AnyConnect is already installed." -ForegroundColor Green

}
else {

    Write-Host "      AnyConnect is NOT installed." -ForegroundColor Yellow

    if (-not (Test-Path $installer)) {

        Write-Host ""
        Write-Host "ERROR: AnyConnect installer was not found." -ForegroundColor Red
        Write-Host ""
        Write-Host "Expected location:" -ForegroundColor Yellow
        Write-Host "$installer"
        Write-Host ""
        Read-Host "Press ENTER to close"

        exit 1
    }

    Write-Host "      Installer found." -ForegroundColor Green
    Write-Host "      Installing Cisco AnyConnect..." -ForegroundColor Yellow
    Write-Host ""

    try {

        $process = Start-Process `
            -FilePath "msiexec.exe" `
            -ArgumentList "/i `"$installer`" /qn /norestart" `
            -Wait `
            -PassThru

        if ($process.ExitCode -eq 0) {

            Write-Host "      MSI installation completed." -ForegroundColor Green

        }
        elseif ($process.ExitCode -eq 3010) {

            Write-Host "      Installation successful." -ForegroundColor Green
            Write-Host "      Windows restart may be required." -ForegroundColor Yellow

        }
        else {

            Write-Host ""
            Write-Host "ERROR: AnyConnect installation failed." -ForegroundColor Red
            Write-Host "MSI Exit Code: $($process.ExitCode)" -ForegroundColor Red
            Write-Host ""

            Read-Host "Press ENTER to close"

            exit 1
        }

    }
    catch {

        Write-Host ""
        Write-Host "ERROR while installing AnyConnect:" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        Write-Host ""

        Read-Host "Press ENTER to close"

        exit 1
    }


    # --------------------------------------------------------
    # Verify installation
    # --------------------------------------------------------

    Write-Host ""
    Write-Host "      Verifying installation..." -ForegroundColor Yellow

    Start-Sleep -Seconds 2

    $vpnFoundAfterInstall = $false

    foreach ($path in $vpnPaths) {

        if (Test-Path $path) {

            Write-Host "      VERIFIED: $path" -ForegroundColor Green

            $vpnFoundAfterInstall = $true
            break
        }
    }

    if (-not $vpnFoundAfterInstall) {

        Write-Host ""
        Write-Host "WARNING:" -ForegroundColor Yellow
        Write-Host "The MSI reported success, but vpnui.exe was not found."
        Write-Host "We should inspect the installation manually."
        Write-Host ""

    }

}


# ============================================================
# 4. ADD SOFTBANK PKI TO TRUSTED SITES
# ============================================================

Write-Host ""
Write-Host "[4/5] Configuring SoftBank PKI Trusted Site..." -ForegroundColor Yellow


# Registry location used by Windows Internet Options:
#
# https://pki-platform.softbanktelecom.co.jp
#
# Zone 2 = Trusted Sites


$domainKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ZoneMap\Domains\softbanktelecom.co.jp\pki-platform"


try {

    if (-not (Test-Path $domainKey)) {

        Write-Host "      Creating Trusted Site registry entry..."

        New-Item `
            -Path $domainKey `
            -Force |
            Out-Null

    }
    else {

        Write-Host "      Existing SoftBank registry entry found."

    }


    $currentValue = Get-ItemProperty `
        -Path $domainKey `
        -Name "https" `
        -ErrorAction SilentlyContinue


    if ($currentValue.https -eq 2) {

        Write-Host "      SKIPPED - SoftBank PKI already configured." -ForegroundColor Green

    }
    else {

        New-ItemProperty `
            -Path $domainKey `
            -Name "https" `
            -PropertyType DWord `
            -Value 2 `
            -Force |
            Out-Null

        Write-Host "      SoftBank PKI added to Trusted Sites." -ForegroundColor Green

    }

}
catch {

    Write-Host ""
    Write-Host "ERROR configuring Trusted Sites:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red

}


# ============================================================
# 5. VERIFY TRUSTED SITE
# ============================================================

Write-Host ""
Write-Host "[5/5] Verifying configuration..." -ForegroundColor Yellow


$verification = Get-ItemProperty `
    -Path $domainKey `
    -Name "https" `
    -ErrorAction SilentlyContinue


if ($verification.https -eq 2) {

    Write-Host "      SoftBank PKI Trusted Site : VERIFIED" -ForegroundColor Green

}
else {

    Write-Host "      SoftBank PKI Trusted Site : FAILED" -ForegroundColor Red

}


# ============================================================
# FINAL ANYCONNECT CHECK
# ============================================================

$finalVPNStatus = $false

foreach ($path in $vpnPaths) {

    if (Test-Path $path) {

        $finalVPNStatus = $true
        break
    }
}


Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "             VERSION 2 COMPLETE"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""


if ($finalVPNStatus) {

    Write-Host "AnyConnect       : INSTALLED" -ForegroundColor Green

}
else {

    Write-Host "AnyConnect       : NOT DETECTED" -ForegroundColor Red

}


if ($verification.https -eq 2) {

    Write-Host "SoftBank Trusted : CONFIGURED" -ForegroundColor Green

}
else {

    Write-Host "SoftBank Trusted : NOT CONFIGURED" -ForegroundColor Red

}


Write-Host ""
Write-Host "ActiveX settings : NOT CHANGED" -ForegroundColor Yellow
Write-Host "Edge IE Mode     : NOT CHANGED" -ForegroundColor Yellow
Write-Host "Certificate      : NOT CHANGED" -ForegroundColor Yellow
Write-Host ""
Write-Host "Press ENTER to close."

Read-Host