# ============================================================
# DDK VPN Setup - Version 3
# ============================================================
# This version will:
#
# 1. Check Administrator privileges
# 2. Check whether Cisco AnyConnect is installed
# 3. Install AnyConnect silently ONLY if missing
# 4. Add SoftBank PKI to Windows Trusted Sites
# 5. Configure required Trusted Sites / ActiveX settings
# 6. Verify all changes
#
# NOT included yet:
# - Microsoft Edge IE Mode
# - Edge IE Mode PKI URLs
# - Certificate enrollment
# - VPN profile / server preconfiguration
# ============================================================


$ErrorActionPreference = "Stop"

Clear-Host


Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "          DDK VPN SETUP - VERSION 3"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""


# ============================================================
# 1. CHECK ADMINISTRATOR PRIVILEGES
# ============================================================

Write-Host "[1/6] Checking Administrator privileges..." -ForegroundColor Yellow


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
    Write-Host "Right-click the BAT file and select:" -ForegroundColor Yellow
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
Write-Host "[2/6] Checking Cisco AnyConnect..." -ForegroundColor Yellow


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
# 3. INSTALL ANYCONNECT ONLY IF MISSING
# ============================================================

Write-Host ""
Write-Host "[3/6] AnyConnect installation check..." -ForegroundColor Yellow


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
    # Verify AnyConnect installation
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
        Write-Host "Check the Cisco installation manually."
        Write-Host ""

    }

}



# ============================================================
# 4. ADD SOFTBANK PKI TO TRUSTED SITES
# ============================================================

Write-Host ""
Write-Host "[4/6] Configuring SoftBank PKI Trusted Site..." -ForegroundColor Yellow


# DDK guide:
# https://pki-platform.softbanktelecom.co.jp
#
# Windows security zone:
# 2 = Trusted Sites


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


    $currentTrustedValue = Get-ItemProperty `
        -Path $domainKey `
        -Name "https" `
        -ErrorAction SilentlyContinue


    if ($currentTrustedValue.https -eq 2) {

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
    Write-Host "ERROR configuring SoftBank Trusted Site:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""

}



# ============================================================
# 5. CONFIGURE TRUSTED SITES SECURITY / ACTIVEX SETTINGS
# ============================================================

Write-Host ""
Write-Host "[5/6] Configuring Trusted Sites security settings..." -ForegroundColor Yellow


# ============================================================
# IMPORTANT
#
# These settings apply ONLY to:
#
# Internet Options
#   -> Security
#      -> Trusted Sites
#
# Registry Zone 2 = Trusted Sites
#
#
# DDK guide requires these five settings:
#
# 1001 = Download signed ActiveX controls
# 1004 = Download unsigned ActiveX controls
# 1200 = Run ActiveX controls and plug-ins
# 1201 = Initialize and script ActiveX controls not marked safe
# 1405 = Script ActiveX controls marked safe for scripting
#
#
# Internet Security Manager value:
#
# 0 = Enable
# 1 = Prompt
# 3 = Disable
#
# DDK guide specifies ENABLE.
# ============================================================


$trustedZonePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Zones\2"


$activeXSettings = [ordered]@{

    "1001" = 0   # Download signed ActiveX controls
    "1200" = 0   # Run ActiveX controls and plug-ins
    "1201" = 0   # Initialize and script ActiveX controls not marked safe
    "1400" = 0   # Active scripting
    "2201" = 0   # Automatic prompting for ActiveX controls

}


$activeXNames = @{

    "1001" = "Download signed ActiveX controls"

    "1200" = "Run ActiveX controls and plug-ins"

    "1201" = "Initialize and script ActiveX controls not marked safe"

    "1400" = "Active scripting"

    "2201" = "Automatic prompting for ActiveX controls"

}


try {

    if (-not (Test-Path $trustedZonePath)) {

        Write-Host "      Trusted Sites registry zone does not exist." -ForegroundColor Yellow
        Write-Host "      Creating Zone 2 registry path..."


        New-Item `
            -Path $trustedZonePath `
            -Force |
            Out-Null

    }


    foreach ($settingName in $activeXSettings.Keys) {

        $desiredValue = $activeXSettings[$settingName]

        $description = $activeXNames[$settingName]


        $existingSetting = Get-ItemProperty `
            -Path $trustedZonePath `
            -Name $settingName `
            -ErrorAction SilentlyContinue


        if ($null -ne $existingSetting) {

            $currentValue = $existingSetting.$settingName

        }

        else {

            $currentValue = $null

        }


        if ($currentValue -eq $desiredValue) {

            Write-Host ""
            Write-Host "      $settingName - $description"
            Write-Host "      SKIPPED - Already enabled." -ForegroundColor Green

        }

        else {

            New-ItemProperty `
                -Path $trustedZonePath `
                -Name $settingName `
                -PropertyType DWord `
                -Value $desiredValue `
                -Force |
                Out-Null


            Write-Host ""
            Write-Host "      $settingName - $description"
            Write-Host "      CONFIGURED - Enabled." -ForegroundColor Green

        }

    }

}

catch {

    Write-Host ""
    Write-Host "ERROR configuring Trusted Sites security:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""

}



# ============================================================
# 6. VERIFY CONFIGURATION
# ============================================================

Write-Host ""
Write-Host "[6/6] Verifying configuration..." -ForegroundColor Yellow



# ------------------------------------------------------------
# Verify SoftBank Trusted Site
# ------------------------------------------------------------

$trustedSiteVerified = $false


$verification = Get-ItemProperty `
    -Path $domainKey `
    -Name "https" `
    -ErrorAction SilentlyContinue


if ($verification.https -eq 2) {

    Write-Host ""
    Write-Host "      SoftBank PKI Trusted Site : VERIFIED" -ForegroundColor Green

    $trustedSiteVerified = $true

}

else {

    Write-Host ""
    Write-Host "      SoftBank PKI Trusted Site : FAILED" -ForegroundColor Red

}



# ------------------------------------------------------------
# Verify all five ActiveX settings
# ------------------------------------------------------------

$securityVerified = $true


Write-Host ""
Write-Host "      Checking Trusted Sites security settings..."


foreach ($settingName in $activeXSettings.Keys) {

    $desiredValue = $activeXSettings[$settingName]

    $description = $activeXNames[$settingName]


    $check = Get-ItemProperty `
        -Path $trustedZonePath `
        -Name $settingName `
        -ErrorAction SilentlyContinue


    if (
        $null -ne $check -and
        $check.$settingName -eq $desiredValue
    ) {

        Write-Host "      $settingName : VERIFIED - $description" -ForegroundColor Green

    }

    else {

        Write-Host "      $settingName : FAILED - $description" -ForegroundColor Red

        $securityVerified = $false

    }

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



# ============================================================
# FINAL SUMMARY
# ============================================================

Write-Host ""
Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "             VERSION 3 COMPLETE"
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""


if ($finalVPNStatus) {

    Write-Host "AnyConnect       : INSTALLED" -ForegroundColor Green

}

else {

    Write-Host "AnyConnect       : NOT DETECTED" -ForegroundColor Red

}



if ($trustedSiteVerified) {

    Write-Host "SoftBank Trusted : CONFIGURED" -ForegroundColor Green

}

else {

    Write-Host "SoftBank Trusted : NOT CONFIGURED" -ForegroundColor Red

}



if ($securityVerified) {

    Write-Host "ActiveX settings : CONFIGURED" -ForegroundColor Green

}

else {

    Write-Host "ActiveX settings : INCOMPLETE" -ForegroundColor Red

}



Write-Host "Edge IE Mode     : NOT CHANGED" -ForegroundColor Yellow
Write-Host "Certificate      : NOT CHANGED" -ForegroundColor Yellow


Write-Host ""
Write-Host "============================================="
Write-Host ""


Write-Host "Press ENTER to close."

Read-Host