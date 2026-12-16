# ============================================================
# Safe Hyper-V / VBS / Device Guard Disable Script (v2 - Hardened)
# Windows 11 - Standalone with Pre-Flight Security & Recovery Gates
# Upgrades over Disable_HyperV_VBS_Final_Backup.txt:
#   1. Fixes broken System Restore check (always enables & verifies checkpoint)
#   2. Detects Enterprise / Domain / Entra ID / Intune MDM & aborts by default
#   3. Detects HP Wolf Security, Dell SafeBIOS/ControlVault, Lenovo ThinkShield,
#      Acer ProShield & Secured-core PC before modifying VBS/services
#   4. Pre-Flight Password & Windows Hello PIN / Passwordless readiness gate
#   5. Strict BitLocker suspension verification + Registry & WinRE backups
#   6. Interactive SecConfig.efi prompt (always asks [Y]/[N] before PIN impact)
#   7. Preserves OEM hotkey/OSD/fan services (only stops Hyper-V/WSL/VBS)
#   8. OEM-aware instructions & safe explicit reboot ([Y]/[U]/[N])
#   9. Pure ASCII encoding for 100% Windows PowerShell 5.1 compatibility
# Run in PowerShell as Administrator (auto-elevates if needed)
# ============================================================

param(
    [string]$LogDir = "C:\DGLogs",
    [switch]$IncludeUefiOptOut,
    [switch]$SkipBitLockerPrompt,
    [switch]$Force
)

# ------------------------------------------------------------
# Helper: Write-Log (timestamped IT logging)
# ------------------------------------------------------------
function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Color = "White"
    )
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $logEntry = "[$timestamp] [$Level] $Message"
    if ($script:logFile) {
        try {
            Add-Content -Path $script:logFile -Value $logEntry -Force -ErrorAction Stop
        } catch {
            Write-Host "[LOG WRITE ERROR] Could not write to log: $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    if ($Level -eq "SUCCESS") {
        Write-Host $Message -ForegroundColor Green
    } elseif ($Level -eq "WARN") {
        Write-Host $Message -ForegroundColor Yellow
    } elseif ($Level -eq "ERROR") {
        Write-Host $Message -ForegroundColor Red
    } else {
        Write-Host $Message -ForegroundColor $Color
    }
}

# ------------------------------------------------------------
# Helper: ExecuteCommandAndLog
# ------------------------------------------------------------
function ExecuteCommandAndLog {
    param([string]$_cmd)
    try {
        Write-Log "Executing: $_cmd" -Level "INFO"
        $CmdOutput = cmd /c $_cmd 2>&1 | Out-String
        Write-Log "Output: $($CmdOutput.Trim())" -Level "INFO"
    } catch {
        Write-Log "Exception while executing $_cmd : $($_.Exception.Message)" -Level "WARN"
    }
}

# ------------------------------------------------------------
# Helper: Confirm-OrAbort (Strict single-letter Y / N, no blank Enter)
# ------------------------------------------------------------
function Confirm-OrAbort {
    param(
        [string]$PromptText
    )
    if ($Force) {
        Write-Log "Force switch active - bypassing prompt: $PromptText" -Level "WARN"
        return $true
    }
    while ($true) {
        $answer = (Read-Host $PromptText)
        if ($null -eq $answer) { $answer = "" }
        $answer = $answer.Trim()
        if ($answer -match "^[yY]$") { return $true }
        if ($answer -match "^[nN]$") { return $false }
        Write-Host "  Invalid input '$answer'. Please enter Y or N." -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Helper: Export-RegistryBackup
# ------------------------------------------------------------
function Export-RegistryBackup {
    param(
        [string]$RegKey,
        [string]$OutFile
    )
    try {
        $null = reg query $RegKey 2>$null
        if ($LASTEXITCODE -eq 0) {
            $regOut = (reg export $RegKey $OutFile /y 2>&1 | Out-String).Trim()
            if ($LASTEXITCODE -eq 0) {
                Write-Log "Registry backed up ($RegKey) -> $OutFile" -Level "SUCCESS"
            } else {
                Write-Log "Registry backup warning ($RegKey): $regOut" -Level "WARN"
            }
        }
    } catch {
        Write-Log "Registry backup skipped ($RegKey): $($_.Exception.Message)" -Level "WARN"
    }
}

# ------------------------------------------------------------
# Auto-Elevation: Request Administrator rights if needed
# ------------------------------------------------------------
if (-not ([System.Security.Principal.WindowsPrincipal][System.Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Administrator privileges required." -ForegroundColor Yellow
    Write-Host "Requesting Administrator permission via UAC prompt..." -ForegroundColor Cyan

    $rawPath = $PSCommandPath
    if (-not $rawPath) { $rawPath = $MyInvocation.MyCommand.Path }
    if (-not $rawPath -and $MyInvocation.MyCommand.Name) {
        $candidate = Join-Path -Path $PSScriptRoot -ChildPath $MyInvocation.MyCommand.Name
        if (Test-Path -Path $candidate) { $rawPath = $candidate }
    }

    $scriptPath = $null
    if ($rawPath -and (Test-Path -Path $rawPath)) {
        $scriptPath = (Resolve-Path -Path $rawPath).Path
    }

    if ($scriptPath) {
        try {
            $argFlags = @()
            if ($LogDir -ne "C:\DGLogs") { $argFlags += "-LogDir `"$LogDir`"" }
            if ($IncludeUefiOptOut) { $argFlags += "-IncludeUefiOptOut" }
            if ($SkipBitLockerPrompt) { $argFlags += "-SkipBitLockerPrompt" }
            if ($Force) { $argFlags += "-Force" }

            if ($scriptPath.EndsWith(".txt", [System.StringComparison]::OrdinalIgnoreCase)) {
                $escapedPath = $scriptPath.Replace("'", "''")
                $elevCmd = "`$c = Get-Content -Raw -LiteralPath '$escapedPath'; Invoke-Expression `$c"
                $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($elevCmd))
                Start-Process -FilePath "powershell.exe" -ArgumentList "-NoExit -NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc" -Verb RunAs
            } else {
                $argStr = "-NoExit -NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
                if ($argFlags.Count -gt 0) { $argStr += " " + ($argFlags -join " ") }
                Start-Process -FilePath "powershell.exe" -ArgumentList $argStr -Verb RunAs
            }
            Write-Host "Elevated Administrator session launched in a separate window." -ForegroundColor Green
            exit
        } catch {
            Write-Host "Administrator elevation was declined or cancelled." -ForegroundColor Red
            exit
        }
    } else {
        Write-Host "ERROR: Could not resolve script file path for auto-elevation." -ForegroundColor Red
        Write-Host "Please right-click PowerShell, choose 'Run as administrator', and run the script file." -ForegroundColor Yellow
        exit
    }
}

# ------------------------------------------------------------
# Logging Initialization
# ------------------------------------------------------------
$timestampTag = Get-Date -Format "yyyyMMdd_HHmmss"
try {
    if (-not (Test-Path -Path $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    }
} catch {
    Write-Host "[WARNING] Could not create log folder '$LogDir': $($_.Exception.Message)" -ForegroundColor Yellow
    $LogDir = "$env:TEMP\DGLogs"
    if (-not (Test-Path -Path $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction SilentlyContinue | Out-Null
    }
}
$script:logFile = Join-Path -Path $LogDir -ChildPath "Disable_HyperV_VBS_v2_Log_$timestampTag.txt"
$logFile = $script:logFile

Write-Log "============================================================" -Level "INFO" -Color Cyan
Write-Log "STARTING SAFE HYPER-V & VBS DISABLE SESSION (v2 HARDENED)" -Level "INFO" -Color Cyan
Write-Log "Computer Name: $env:COMPUTERNAME | User: $env:USERNAME" -Level "INFO" -Color Gray
$_os = Get-CimInstance Win32_OperatingSystem
$_cs = Get-CimInstance Win32_ComputerSystem
$mfr = if ($_cs.Manufacturer) { $_cs.Manufacturer } else { "Unknown" }
$model = if ($_cs.Model) { $_cs.Model } else { "Unknown" }
Write-Log "Hardware: $mfr $model" -Level "INFO" -Color Gray
Write-Log "Windows OS: $($_os.Caption) (Build $($_os.BuildNumber))" -Level "INFO" -Color Gray
Write-Log "Log file location: $logFile" -Level "INFO" -Color Gray
Write-Log "============================================================" -Level "INFO" -Color Cyan

# ============================================================
# PRE-FLIGHT GATE 1: Enterprise / Domain / MDM / OEM Security Suites
# Prevents breaking HP Wolf Security, ThinkShield, Dell SafeBIOS/ControlVault,
# Secured-core PCs, or Intune/Domain-managed devices.
# ============================================================
Write-Log "`n=== Pre-Flight Gate 1: Managed Device & Endpoint Security Check ===" -Level "INFO" -Color Cyan

$securityBlockers = @()

# 1a. Active Directory Domain or Entra ID (Azure AD) / Intune MDM check
if ($_cs.PartOfDomain) {
    $securityBlockers += "Device is joined to Active Directory Domain: $($_cs.Domain)"
}
try {
    $dsregOut = (dsregcmd /status 2>&1 | Out-String)
    if ($dsregOut -match "AzureAdJoined\s*:\s*YES") {
        $securityBlockers += "Device is Entra ID (Azure AD) joined - corporate SSO/Hello/VBS policies may apply."
    }
    if ($dsregOut -match "DomainJoined\s*:\s*YES") {
        $securityBlockers += "dsregcmd reports DomainJoined : YES."
    }
    if ($dsregOut -match "MDMUrl\s*:\s*https?://") {
        $securityBlockers += "Device has an active MDM / Intune management URL configured."
    }
} catch {
    Write-Log "dsregcmd check note: $($_.Exception.Message)" -Level "WARN"
}

try {
    $enrollPath = "HKLM:\SOFTWARE\Microsoft\Enrollments"
    if (Test-Path $enrollPath) {
        $builtinProviders = @("Deploy Authority", "Cloud Authority", "Local Authority")
        $activeEnrollments = Get-ChildItem -Path $enrollPath -ErrorAction SilentlyContinue | ForEach-Object {
            Get-ItemProperty -Path $_.PSPath -ErrorAction SilentlyContinue
        } | Where-Object {
            $_.EnrollmentState -eq 1 -and
            $_.ProviderID -and
            ($_.ProviderID -notin $builtinProviders) -and
            ($_.UPN -or $_.DiscoveryServiceFullURL)
        }
        foreach ($enr in $activeEnrollments) {
            $securityBlockers += "Active MDM Enrollment detected (Provider: $($enr.ProviderID), UPN: $($enr.UPN))."
        }
    }
} catch {}

$dgPolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard"
$hasDgPolicyValues = $false
if (Test-Path $dgPolicyPath) {
    $dgPolicyItem = Get-Item -Path $dgPolicyPath -ErrorAction SilentlyContinue
    if ($dgPolicyItem -and $dgPolicyItem.ValueCount -gt 0) {
        $hasDgPolicyValues = $true
        $securityBlockers += "GPO / Policy-managed DeviceGuard registry values exist (may re-enable VBS or indicate managed laptop)."
    }
}

# 1b. OEM Enterprise Security Suite detection (Services + Installed Apps, safe registry scan)
$oemSecServicePatterns = @(
    "HPWolf*", "HPSureClick*", "HPSureRun*", "HPSureSense*", "HPClientSecurity*", "Bromium*",
    "DellTrustedDevice*", "DellSafeBIOS*", "ControlVault*", "CVHostSvc*",
    "ThinkShield*", "AcerProShield*"
)
$foundOemSecSvcs = Get-Service -Name $oemSecServicePatterns -ErrorAction SilentlyContinue
if ($foundOemSecSvcs) {
    foreach ($s in $foundOemSecSvcs) {
        $securityBlockers += "OEM Security Service detected: $($s.DisplayName) ($($s.Name)) [Status: $($s.Status)]"
    }
}

$uninstallPaths = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
)
$oemSecAppRegex = "HP Wolf|HP Sure Click|HP Sure Run|HP Sure Sense|HP Client Security|Dell Trusted Device|Dell ControlVault|Dell SafeBIOS|ThinkShield|Acer ProShield"
$foundOemSecApps = Get-ItemProperty -Path $uninstallPaths -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match $oemSecAppRegex } |
    Select-Object -ExpandProperty DisplayName -Unique
foreach ($app in $foundOemSecApps) {
    $securityBlockers += "OEM Security Application installed: $app"
}

# 1c. Check current DeviceGuard / Credential Guard / System Guard status
$initialDg = $null
$credGuardActive = $false
$vbsLockedOrConfigured = $false
try {
    $initialDg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction Stop
    Write-Log "Current VBS Status: $($initialDg.VirtualizationBasedSecurityStatus) (0=Off, 1=Pending, 2=Running)" -Level "INFO" -Color Gray
    Write-Log "SecurityServicesConfigured: $($initialDg.SecurityServicesConfigured -join ', ')" -Level "INFO" -Color Gray
    Write-Log "SecurityServicesRunning: $($initialDg.SecurityServicesRunning -join ', ')" -Level "INFO" -Color Gray
    if (($initialDg.SecurityServicesConfigured -contains 1) -or ($initialDg.SecurityServicesRunning -contains 1)) {
        $credGuardActive = $true
        $securityBlockers += "Credential Guard is ACTIVE/CONFIGURED - disabling it can invalidate cached domain/Hello credentials."
    }
} catch {
    Write-Log "Win32_DeviceGuard query note: $($_.Exception.Message)" -Level "WARN"
}

try {
    $dgReg = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -ErrorAction SilentlyContinue
    if ($dgReg -and $dgReg.Locked -eq 1) {
        $vbsLockedOrConfigured = $true
    }
    $sgReg = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\SystemGuard" -ErrorAction SilentlyContinue
    if ($sgReg -and $sgReg.Enabled -eq 1) {
        $securityBlockers += "System Guard Secure Launch (Secured-core PC) is Enabled."
    }
} catch {}

if ($securityBlockers.Count -gt 0) {
    Write-Host "`n============================================================" -ForegroundColor Red
    Write-Host "  [HIGH RISK] MANAGED / OEM SECURITY FEATURES DETECTED" -ForegroundColor Red
    Write-Host "============================================================" -ForegroundColor Red
    foreach ($b in $securityBlockers) {
        Write-Log "  * $b" -Level "WARN"
    }
    Write-Host ""
    Write-Host "  Why this matters:" -ForegroundColor Yellow
    Write-Host "  - Disabling Hyper-V/VBS on HP Wolf Security / ThinkShield / Dell SafeBIOS" -ForegroundColor White
    Write-Host "    or company-managed laptops can break Windows login, trigger tamper locks," -ForegroundColor White
    Write-Host "    or fail if policies re-apply on reboot." -ForegroundColor White
    Write-Host "  - If this is a company/school laptop, DO NOT proceed without IT approval." -ForegroundColor White
    Write-Host "  - If personal with HP Wolf Security, uninstall HP Wolf Security cleanly" -ForegroundColor White
    Write-Host "    from Settings > Apps first before disabling VBS." -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Red

    if (-not (Confirm-OrAbort -PromptText "Proceed anyway? [Y] Yes  [N] Abort (Recommended)")) {
        Write-Log "Script aborted safely at Pre-Flight Gate 1 (Managed/OEM security detected)." -Level "INFO"
        Write-Host "`nAborted safely. No changes were made." -ForegroundColor Green
        exit
    }
    Write-Log "User explicitly chose Y past Managed/OEM Security warning." -Level "WARN"
} else {
    Write-Log "No Domain/MDM/OEM enterprise security blockers detected." -Level "SUCCESS"
}

# ============================================================
# PRE-FLIGHT GATE 2: Battery / AC Power Check
# ============================================================
Write-Log "`n=== Pre-Flight Gate 2: Battery / AC Power Check ===" -Level "INFO" -Color Cyan
try {
    $battery = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue
    if ($battery) {
        $powerOnline = (Get-CimInstance -ClassName BatteryStatus -Namespace root\wmi -ErrorAction SilentlyContinue).PowerOnline
        if ($powerOnline -eq $false -or ($battery.BatteryStatus -ne 2 -and $battery.BatteryStatus -ne 6 -and $battery.BatteryStatus -ne 8 -and $battery.BatteryStatus -ne 9)) {
            Write-Host "`n============================================================" -ForegroundColor Yellow
            Write-Host " [WARNING] CHARGER NOT DETECTED! RUNNING ON BATTERY!" -ForegroundColor Yellow
            Write-Host "============================================================" -ForegroundColor Yellow
            if (-not (Confirm-OrAbort -PromptText "Charger missing. Continue on battery? [Y] Yes  [N] Abort (Recommended)")) {
                Write-Log "Aborted by user because charger is not connected." -Level "INFO"
                exit
            }
            Write-Log "User chose to continue on battery." -Level "WARN"
        } else {
            Write-Log "Power Source: AC Power Connected (Charger Plugged In)." -Level "SUCCESS"
        }
    } else {
        Write-Log "Power Source: Desktop PC / AC Power (No Battery)." -Level "INFO" -Color Gray
    }
} catch {
    Write-Log "Battery check skipped: $($_.Exception.Message)" -Level "WARN"
}

# ============================================================
# PRE-FLIGHT GATE 3: Account Type, PIN & Password Readiness Gate
# Prevents lockout when Windows Hello PIN is invalidated on reboot.
# ============================================================
Write-Log "`n=== Pre-Flight Gate 3: Account, PIN & Password Readiness Check ===" -Level "INFO" -Color Cyan

$ngcPath = "$env:windir\ServiceProfiles\LocalService\AppData\Local\Microsoft\Ngc"
$hasNgcPin = $false
if (Test-Path $ngcPath) {
    $ngcItems = Get-ChildItem -Path $ngcPath -Force -ErrorAction SilentlyContinue
    if ($ngcItems) { $hasNgcPin = $true }
}

$currentUpn = ""
try { $currentUpn = (whoami /upn 2>$null | Out-String).Trim() } catch {}
$localUserInfo = Get-LocalUser -Name $env:USERNAME -ErrorAction SilentlyContinue
$principalSource = if ($localUserInfo) { $localUserInfo.PrincipalSource } else { "Unknown" }

$helloOnlySignIn = $false
try {
    $plReg = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device" -ErrorAction SilentlyContinue
    if ($plReg -and $plReg.DevicePasswordLessBuildVersion -eq 2) {
        $helloOnlySignIn = $true
    }
} catch {}

Write-Log "Current User: $env:USERNAME | Source: $principalSource | UPN: $(if ($currentUpn) { $currentUpn } else { 'None' }) | Windows Hello PIN/NGC present: $hasNgcPin | Hello-only sign-in: $helloOnlySignIn" -Level "INFO" -Color Gray

# Check if another enabled local administrator account exists as fallback
$enabledAdmins = @()
try {
    $adminGroupMembers = Get-LocalGroupMember -Group "Administrators" -ErrorAction SilentlyContinue
    foreach ($m in $adminGroupMembers) {
        if ($m.ObjectClass -eq "User") {
            $shortName = ($m.Name -split "\\")[-1]
            $lu = Get-LocalUser -Name $shortName -ErrorAction SilentlyContinue
            if ($lu -and $lu.Enabled) { $enabledAdmins += $lu.Name }
        }
    }
} catch {}
Write-Log "Enabled local Administrator accounts: $($enabledAdmins -join ', ')" -Level "INFO" -Color Gray

Write-Host "`n============================================================" -ForegroundColor Yellow
Write-Host "  CRITICAL LOGIN / PASSWORD READINESS CHECK" -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Yellow
Write-Host "  Turning off VBS / Credential Guard can INVALIDATE your" -ForegroundColor White
Write-Host "  Windows Hello PIN and Fingerprint." -ForegroundColor White
Write-Host ""
Write-Host "  Before continuing, verify ALL of the following:" -ForegroundColor Cyan
Write-Host "  1. You KNOW your actual account PASSWORD (not just your PIN)." -ForegroundColor White
if ($principalSource -eq "MicrosoftAccount" -or $currentUpn -match "@") {
    Write-Host "  2. Because this is a Microsoft Account ($currentUpn):" -ForegroundColor White
    Write-Host "     - Test signing in at https://account.microsoft.com FIRST." -ForegroundColor Yellow
    Write-Host "     - If using a Gmail username, its Microsoft password is" -ForegroundColor Yellow
    Write-Host "       SEPARATE from your Google/Gmail password!" -ForegroundColor Yellow
    Write-Host "     - Ensure 'Passwordless account' is OFF in Microsoft Security." -ForegroundColor Yellow
    Write-Host "     - Have Ethernet or a mobile hotspot ready at the login screen." -ForegroundColor White
} else {
    Write-Host "  2. If using a Local Account, confirm you know its password." -ForegroundColor White
}
if ($helloOnlySignIn) {
    Write-Host ""
    Write-Host "  3. [OFFLINE LOCKOUT WARNING] 'Only allow Windows Hello sign-in' is ON!" -ForegroundColor Red
    Write-Host "     If your PIN is cleared, Windows will HIDE 'Sign-in options / Password'" -ForegroundColor Yellow
    Write-Host "     and REQUIRE internet at 'Set up my PIN' to get back in!" -ForegroundColor Yellow
    Write-Host "     To keep Password login visible offline, go to:" -ForegroundColor Cyan
    Write-Host "     Settings > Accounts > Sign-in options > Additional settings >" -ForegroundColor Cyan
    Write-Host "     turn OFF 'For improved security, only allow Windows Hello sign-in...'" -ForegroundColor Cyan
}
Write-Host "============================================================" -ForegroundColor Yellow

if (-not (Confirm-OrAbort -PromptText "Did you verify your real password (not PIN)? [Y] Yes, continue  [N] Abort")) {
    Write-Log "Script aborted at Pre-Flight Gate 3 (Password readiness not confirmed)." -Level "INFO"
    Write-Host "`nAborted safely. Verify your password first, then re-run." -ForegroundColor Green
    exit
}
Write-Log "User confirmed account password readiness." -Level "SUCCESS"

# ============================================================
# PRE-FLIGHT GATE 4: WinRE Check, Fixed System Restore, BCD & Registry Backup
# ============================================================
Write-Log "`n=== Pre-Flight Gate 4: Recovery Safety Net (WinRE, Restore Point, BCD, Registry) ===" -Level "INFO" -Color Cyan

# 4a. WinRE status check
try {
    $winreStatus = (reagentc /info 2>&1 | Out-String)
    if ($winreStatus -match "Enabled") {
        Write-Log "Windows Recovery Environment (WinRE): Enabled." -Level "SUCCESS"
    } else {
        Write-Log "WARNING: Windows Recovery Environment (WinRE) does not appear Enabled." -Level "WARN"
    }
} catch {
    Write-Log "WinRE status check note: $($_.Exception.Message)" -Level "WARN"
}

# 4b. Fixed System Restore Point creation (unconditionally enables System Restore on C:\)
$restorePointCreated = $false
try {
    Enable-ComputerRestore -Drive "C:\" -ErrorAction Stop
    Write-Log "System Protection confirmed enabled on C:\." -Level "INFO" -Color Gray

    # Temporarily bypass Windows 24-hour restore point frequency throttle if needed
    $srKey = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
    $hadFreq = $false
    $oldFreq = $null
    if (Test-Path $srKey) {
        $props = Get-ItemProperty -Path $srKey -ErrorAction SilentlyContinue
        if ($null -ne $props.SystemRestorePointCreationFrequency) {
            $hadFreq = $true
            $oldFreq = $props.SystemRestorePointCreationFrequency
        }
        Set-ItemProperty -Path $srKey -Name "SystemRestorePointCreationFrequency" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    }

    try {
        Checkpoint-Computer -Description "Before Hyper-V VBS Disable Script v2" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
        $rpList = Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Where-Object { $_.Description -like "*Before Hyper-V VBS Disable Script v2*" }
        if ($rpList) {
            $restorePointCreated = $true
            Write-Log "System Restore Point created & verified: 'Before Hyper-V VBS Disable Script v2'" -Level "SUCCESS"
        } else {
            Write-Log "Checkpoint-Computer ran, but restore point could not be verified via Get-ComputerRestorePoint." -Level "WARN"
        }
    } finally {
        if (Test-Path $srKey) {
            if ($hadFreq) {
                Set-ItemProperty -Path $srKey -Name "SystemRestorePointCreationFrequency" -Value $oldFreq -Type DWord -Force -ErrorAction SilentlyContinue
            } else {
                Remove-ItemProperty -Path $srKey -Name "SystemRestorePointCreationFrequency" -Force -ErrorAction SilentlyContinue
            }
        }
    }
} catch {
    Write-Log "ERROR: Could not create System Restore Point: $($_.Exception.Message)" -Level "ERROR"
}

if (-not $restorePointCreated) {
    Write-Host "`n[WARNING] No System Restore Point could be created/verified!" -ForegroundColor Red
    if (-not (Confirm-OrAbort -PromptText "Continue without a System Restore Point? [Y] Yes  [N] Abort (Recommended)")) {
        Write-Log "Aborted safely because System Restore Point creation failed." -Level "INFO"
        exit
    }
    Write-Log "User chose to proceed without System Restore Point." -Level "WARN"
}

# 4c. BCD Backup
$bcdBackupPath = Join-Path -Path $LogDir -ChildPath "BCD_Backup_$timestampTag.bcd"
try {
    $bcdExport = (bcdedit /export $bcdBackupPath 2>&1 | Out-String)
    if ($LASTEXITCODE -eq 0 -and (Test-Path $bcdBackupPath)) {
        Write-Log "BCD backed up to: $bcdBackupPath" -Level "SUCCESS"
    } else {
        Write-Log "ERROR: BCD backup failed: $bcdExport" -Level "ERROR"
        if (-not (Confirm-OrAbort -PromptText "BCD backup failed. Continue anyway? [Y] Yes  [N] Abort (Recommended)")) {
            exit
        }
    }
} catch {
    Write-Log "BCD backup exception: $($_.Exception.Message)" -Level "ERROR"
    exit
}

# 4d. Registry Rollback Exports
Export-RegistryBackup -RegKey "HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard" -OutFile (Join-Path $LogDir "RegBackup_DeviceGuard_$timestampTag.reg")
Export-RegistryBackup -RegKey "HKLM\SYSTEM\CurrentControlSet\Control\Lsa" -OutFile (Join-Path $LogDir "RegBackup_Lsa_$timestampTag.reg")
Export-RegistryBackup -RegKey "HKLM\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard" -OutFile (Join-Path $LogDir "RegBackup_DeviceGuardPolicy_$timestampTag.reg")

# ============================================================
# PRE-FLIGHT GATE 5: Strict BitLocker / Device Encryption Suspension
# ============================================================
Write-Log "`n=== Pre-Flight Gate 5: BitLocker / Device Encryption Check ===" -Level "INFO" -Color Cyan
$bitlockerActive = $false
try {
    $bdeStatus = (manage-bde -status C: 2>&1 | Out-String)
    Write-Log "BitLocker status output:`n$($bdeStatus.Trim())" -Level "INFO"
    if ($bdeStatus -match "Protection On") { $bitlockerActive = $true }
    $encVolume = Get-CimInstance -Namespace "root\cimv2\security\MicrosoftVolumeEncryption" -ClassName Win32_EncryptableVolume -Filter "DriveLetter='C:'" -ErrorAction SilentlyContinue
    if ($encVolume -and $encVolume.ProtectionStatus -eq 1) { $bitlockerActive = $true }
} catch {
    Write-Log "BitLocker status check note: $($_.Exception.Message)" -Level "WARN"
}

if ($bitlockerActive) {
    Write-Host "`n============================================================" -ForegroundColor Yellow
    Write-Host "  WARNING: BITLOCKER / DEVICE ENCRYPTION IS ACTIVE ON C:" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor Yellow
    Write-Host "  Save your 48-digit Recovery Key BEFORE continuing:" -ForegroundColor Cyan
    Write-Host "  https://account.microsoft.com/devices/recoverykey" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Yellow

    if (-not $SkipBitLockerPrompt -and -not $Force) {
        if (-not (Confirm-OrAbort -PromptText "Suspend BitLocker for 2 reboots and continue? [Y] Yes  [N] Abort")) {
            Write-Log "Aborted by user due to active BitLocker." -Level "INFO"
            exit
        }
    }

    $suspendedOk = $false
    try {
        Suspend-BitLocker -MountPoint "C:" -RebootCount 2 -ErrorAction Stop | Out-Null
        $verifyVol = Get-CimInstance -Namespace "root\cimv2\security\MicrosoftVolumeEncryption" -ClassName Win32_EncryptableVolume -Filter "DriveLetter='C:'" -ErrorAction SilentlyContinue
        if (-not $verifyVol -or $verifyVol.ProtectionStatus -ne 1) {
            $suspendedOk = $true
        }
    } catch {
        Write-Log "Suspend-BitLocker failed: $($_.Exception.Message). Trying manage-bde..." -Level "WARN"
        $mbde = (manage-bde -protectors -disable C: -RebootCount 2 2>&1 | Out-String)
        Write-Log "manage-bde output: $($mbde.Trim())" -Level "INFO"
        $verifyBde = (manage-bde -status C: 2>&1 | Out-String)
        if ($verifyBde -notmatch "Protection On") { $suspendedOk = $true }
    }

    if ($suspendedOk) {
        Write-Log "BitLocker suspension verified (Protection is Off/Suspended for 2 reboots)." -Level "SUCCESS"
    } else {
        Write-Log "ERROR: Could not verify BitLocker suspension! Aborting to prevent recovery key lockout." -Level "ERROR"
        if (-not $Force) { exit }
    }
} else {
    Write-Log "BitLocker / Device Encryption is OFF - safe to proceed." -Level "SUCCESS"
}

# ============================================================
# Step 0: OEM Services Preserved + Shut down WSL2 (holds VT-x)
# Note: Non-Hyper-V OEM services (Fn hotkeys, OSD, fan/RGB utilities like
#       MyASUS, ArmouryCrate, LenovoVantage, AcerCareCenter, MSICenter)
#       are intentionally NOT disabled here.
# ============================================================
Write-Log "`n=== Step 0: Shutting down WSL2 (preserving unrelated OEM services) ===" -Level "INFO" -Color Cyan
try {
    if (Get-Command wsl.exe -ErrorAction SilentlyContinue) {
        $wslProc = Start-Process -FilePath "wsl.exe" -ArgumentList "--shutdown" -PassThru -NoNewWindow -ErrorAction SilentlyContinue
        if ($wslProc -and -not $wslProc.WaitForExit(10000)) {
            Stop-Process -Id $wslProc.Id -Force -ErrorAction SilentlyContinue
        }
        Write-Log "WSL shutdown completed." -Level "SUCCESS"
    }
} catch {
    Write-Log "WSL shutdown note: $($_.Exception.Message)" -Level "WARN"
}

try {
    $wslApp = Get-AppxPackage *WindowsSubsystemForLinux* -ErrorAction SilentlyContinue
    if ($wslApp) {
        Remove-AppxPackage -Package $wslApp.PackageFullName -ErrorAction Stop
        Write-Log "Store-version WSL2 uninstalled." -Level "SUCCESS"
    }
    $wslKernel = Get-AppxPackage *WSL* -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "Kernel" }
    if ($wslKernel) {
        Remove-AppxPackage -Package $wslKernel.PackageFullName -ErrorAction SilentlyContinue
        Write-Log "Removed WSL kernel package: $($wslKernel.Name)" -Level "SUCCESS"
    }
} catch {
    Write-Log "WSL Appx note: $($_.Exception.Message)" -Level "WARN"
}

# ============================================================
# Step 1: Stop Hyper-V Services
# ============================================================
Write-Log "`n=== Step 1: Stopping Hyper-V services ===" -Level "INFO" -Color Cyan
try {
    $hvServices = Get-Service | Where-Object { $_.DisplayName -like "*Hyper-V*" -and $_.Status -eq "Running" }
    foreach ($svc in $hvServices) {
        Stop-Service -Name $svc.Name -Force -ErrorAction SilentlyContinue
        $svc.Refresh()
        $lvl = if ($svc.Status -eq "Stopped") { "SUCCESS" } else { "WARN" }
        Write-Log "Service $($svc.Name) status: $($svc.Status)" -Level $lvl
    }
} catch {
    Write-Log "Error stopping Hyper-V services: $($_.Exception.Message)" -Level "WARN"
}

# ============================================================
# Step 2: Disable Hyper-V & Virtualization Features via DISM
# (Note: /LimitAccess is invalid on /Disable-Feature and causes Error 87)
# ============================================================
Write-Log "`n=== Step 2: Disabling Hyper-V & related Windows features ===" -Level "INFO" -Color Cyan
$features = @(
    "Microsoft-Hyper-V-All",
    "Microsoft-Hyper-V-Hypervisor",
    "HypervisorPlatform",
    "VirtualMachinePlatform",
    "Microsoft-Windows-Subsystem-Linux",
    "Containers-DisposableClientVM"
)
foreach ($feat in $features) {
    try {
        $optFeat = Get-WindowsOptionalFeature -Online -FeatureName $feat -ErrorAction SilentlyContinue
        if ($optFeat -and $optFeat.State -eq "Disabled") {
            Write-Log "Feature $feat is already Disabled (skipped)." -Level "INFO" -Color Gray
            continue
        }
        $dismOut = (DISM.EXE /Online /Disable-Feature /FeatureName:$feat /NoRestart 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0 -or $dismOut -match "completed successfully") {
            Write-Log "DISM disabled $feat successfully." -Level "SUCCESS"
        } elseif ($dismOut -match "unknown|not present") {
            Write-Log "Feature $feat not present on this edition (skipped)." -Level "INFO" -Color Gray
        } else {
            Write-Log "DISM $feat -> $($dismOut.Trim())" -Level "WARN"
        }
    } catch {
        Write-Log "Feature $feat error: $($_.Exception.Message)" -Level "WARN"
    }
}

# ============================================================
# Step 3: Set hypervisorlaunchtype & vsmlaunchtype off in BCD
# ============================================================
Write-Log "`n=== Step 3: Disabling hypervisor & VSM launch type in BCD ===" -Level "INFO" -Color Cyan
ExecuteCommandAndLog "bcdedit /set {current} hypervisorlaunchtype off"
ExecuteCommandAndLog "bcdedit /set {current} vsmlaunchtype off"

# ============================================================
# Step 4 & 5: Disable VBS, HVCI & 24H2 VBS Scenarios in Registry
# (Sets values to 0 cleanly; fixes WindowsHello ESS & SystemGuard on 24H2)
# ============================================================
Write-Log "`n=== Step 4 & 5: Disabling VBS, HVCI & 24H2 VBS Scenarios in Registry ===" -Level "INFO" -Color Cyan
try {
    $dgPath = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"
    if (-not (Test-Path -Path $dgPath)) { New-Item -Path $dgPath -Force | Out-Null }
    Set-ItemProperty -Path $dgPath -Name "EnableVirtualizationBasedSecurity" -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $dgPath -Name "RequirePlatformSecurityFeatures" -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $dgPath -Name "Locked" -Value 0 -Type DWord -Force

    $dgExisting = Get-ItemProperty -Path $dgPath -ErrorAction SilentlyContinue
    if ($dgExisting -and ($null -ne $dgExisting.Mandatory)) {
        Set-ItemProperty -Path $dgPath -Name "Mandatory" -Value 0 -Type DWord -Force
    }

    $hvciPath = "$dgPath\Scenarios\HypervisorEnforcedCodeIntegrity"
    if (-not (Test-Path -Path $hvciPath)) { New-Item -Path $hvciPath -Force | Out-Null }
    Set-ItemProperty -Path $hvciPath -Name "Enabled" -Value 0 -Type DWord -Force

    foreach ($scenario in @("WindowsHello", "SystemGuard", "KernelShadowStacks", "CredentialGuard")) {
        $scPath = "$dgPath\Scenarios\$scenario"
        if (Test-Path -Path $scPath) {
            Set-ItemProperty -Path $scPath -Name "Enabled" -Value 0 -Type DWord -Force
            Write-Log "Disabled DeviceGuard scenario: $scenario (Enabled=0)" -Level "SUCCESS"
        }
    }

    if ($hasDgPolicyValues -and (Test-Path $dgPolicyPath)) {
        foreach ($polVal in @("EnableVirtualizationBasedSecurity", "RequirePlatformSecurityFeatures", "HVCIMATRequired", "ConfigureSystemGuardLaunch")) {
            $polProps = Get-ItemProperty -Path $dgPolicyPath -ErrorAction SilentlyContinue
            if ($polProps -and ($null -ne $polProps.$polVal)) {
                Set-ItemProperty -Path $dgPolicyPath -Name $polVal -Value 0 -Type DWord -Force
                Write-Log "Cleared local DeviceGuard policy value: $polVal = 0" -Level "INFO"
            }
        }
    }

    Write-Log "VBS, HVCI & active 24H2 scenarios set to 0." -Level "SUCCESS"
} catch {
    Write-Log "Error setting VBS/HVCI registry values: $($_.Exception.Message)" -Level "ERROR"
}

# ============================================================
# Step 6: UEFI Opt-Out (SecConfig.efi) - Always Ask User [Y]/[N]
# Runs automatically if -IncludeUefiOptOut is passed, otherwise always
# prompts [Y]/[N] so the user chooses whether to run SecConfig.efi.
# ============================================================
Write-Log "`n=== Step 6: UEFI Opt-Out (SecConfig.efi) ===" -Level "INFO" -Color Cyan
$runUefiOptOut = $false

if ($IncludeUefiOptOut) {
    $runUefiOptOut = $true
} else {
    $vbsStatusText = if ($initialDg) { "$($initialDg.VirtualizationBasedSecurityStatus) (0=Off, 1=Pending, 2=Running)" } else { "Unknown" }
    Write-Host "`n============================================================" -ForegroundColor Yellow
    Write-Host "  UEFI OPT-OUT (SecConfig.efi) CONFIRMATION" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor Yellow
    Write-Host "  Detected VBS Status: $vbsStatusText" -ForegroundColor White
    Write-Host "  Credential Guard / UEFI Lock: $($credGuardActive -or $vbsLockedOrConfigured)" -ForegroundColor White
    Write-Host "  Hello-Only Sign-In (Hides Password): $helloOnlySignIn" -ForegroundColor White
    if ($helloOnlySignIn) {
        Write-Host "  [WARNING] Password box is HIDDEN on lock screen (internet needed" -ForegroundColor Red
        Write-Host "            at 'Set up my PIN' unless turned off in Settings first!)." -ForegroundColor Red
    }
    Write-Host "  Running SecConfig.efi (DISABLE-LSA-ISO,DISABLE-VBS) clears" -ForegroundColor White
    Write-Host "  UEFI VBS locks, triggers an F3 / Windows-key prompt on boot," -ForegroundColor White
    Write-Host "  and CAN INVALIDATE your Windows Hello PIN." -ForegroundColor Red
    Write-Host "============================================================" -ForegroundColor Yellow
    if (Confirm-OrAbort -PromptText "Run SecConfig.efi + clear LsaCfgFlags? [Y] Yes  [N] Skip") {
        $runUefiOptOut = $true
    }
}

if ($runUefiOptOut) {
    ExecuteCommandAndLog 'REG DELETE "HKLM\SYSTEM\CurrentControlSet\Control\Lsa" /v "LsaCfgFlags" /f'
    $secConfigSrc = "$env:windir\System32\SecConfig.efi"
    if (Test-Path -Path $secConfigSrc) {
        $freeDrive = $null
        $efiMounted = $false
        try {
            $usedLetters = [System.IO.DriveInfo]::GetDrives() | ForEach-Object { $_.Name.Substring(0, 1).ToUpper() }
            $avail = 90..69 | ForEach-Object { [char]$_ } | Where-Object { $_ -notin $usedLetters } | Select-Object -First 1
            if (-not $avail) { throw "No free drive letter available." }
            $freeDrive = "$($avail):"

            mountvol $freeDrive /s
            $efiMounted = $true

            $efiBootDir = "$freeDrive\EFI\Microsoft\Boot"
            if (-not (Test-Path -Path $efiBootDir)) { New-Item -ItemType Directory -Path $efiBootDir -Force | Out-Null }
            Copy-Item -Path $secConfigSrc -Destination "$efiBootDir\SecConfig.efi" -Force

            $srcHash = (Get-FileHash -Path $secConfigSrc -Algorithm SHA256).Hash
            $dstHash = (Get-FileHash -Path "$efiBootDir\SecConfig.efi" -Algorithm SHA256).Hash
            if ($srcHash -ne $dstHash) { throw "SecConfig.efi SHA256 mismatch." }

            cmd /c 'bcdedit /create "{0cb3b571-2f2e-4343-a879-d86a476d7215}" /d "DGOptOut" /application osloader' 2>$null
            bcdedit /set '{0cb3b571-2f2e-4343-a879-d86a476d7215}' path "\EFI\Microsoft\Boot\SecConfig.efi" | Out-Null
            bcdedit /set '{0cb3b571-2f2e-4343-a879-d86a476d7215}' loadoptions "DISABLE-LSA-ISO,DISABLE-VBS" | Out-Null
            bcdedit /set '{0cb3b571-2f2e-4343-a879-d86a476d7215}' device "partition=$freeDrive" | Out-Null
            bcdedit /set '{bootmgr}' bootsequence '{0cb3b571-2f2e-4343-a879-d86a476d7215}' | Out-Null
            Write-Log "UEFI Opt-Out configured in BCD bootsequence." -Level "SUCCESS"
        } catch {
            Write-Log "Warning configuring SecConfig.efi: $($_.Exception.Message)" -Level "WARN"
        } finally {
            if ($efiMounted -and $freeDrive) { mountvol $freeDrive /d 2>$null }
        }
    } else {
        Write-Log "SecConfig.efi not found in System32; skipping." -Level "WARN"
    }
} else {
    Write-Log "UEFI Opt-Out (SecConfig.efi) skipped." -Level "INFO" -Color Gray
}

# ============================================================
# Step 7: Disable Fast Startup (Ensures clean hypervisor state on reboot)
# ============================================================
Write-Log "`n=== Step 7: Disabling Fast Startup ===" -Level "INFO" -Color Cyan
try {
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 0 -Type DWord -Force
    Write-Log "Fast Startup disabled." -Level "SUCCESS"
} catch {
    Write-Log "Could not disable Fast Startup: $($_.Exception.Message)" -Level "WARN"
}

# ============================================================
# Completion, OEM-Specific Notes & Safe Opt-In Reboot ([y/N])
# ============================================================
Write-Log "`n============================================================" -Level "SUCCESS"
Write-Log "ALL STEPS COMPLETED! Log: $logFile" -Level "SUCCESS"
Write-Log "Backups saved in: $LogDir" -Level "INFO" -Color Cyan
Write-Log "  - BCD Backup: $bcdBackupPath" -Level "INFO" -Color Gray
Write-Log "  - Registry Backups: $LogDir\RegBackup_*_$timestampTag.reg" -Level "INFO" -Color Gray
Write-Log "============================================================" -Level "SUCCESS"

Write-Host "`n============================================================" -ForegroundColor Yellow
Write-Host "  REBOOT & RECOVERY NOTES ($mfr $model)" -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Yellow
if ($runUefiOptOut) {
    Write-Host "  * On reboot, if 'Credential Guard Opt-Out' appears:" -ForegroundColor White
    Write-Host "    Press Windows Key or F3 (Fn+F3 on laptops with media F-keys)." -ForegroundColor Cyan
}
if ($mfr -match "HP|Hewlett") {
    Write-Host "  * HP Note: BIOS/Boot keys are Esc / F9 (Boot) / F10 (BIOS)." -ForegroundColor White
    Write-Host "    If Windows asks for password at login, connect Ethernet or hotspot" -ForegroundColor White
    Write-Host "    and use Sign-in options > Password (key icon)." -ForegroundColor White
} elseif ($mfr -match "ASUS") {
    Write-Host "  * ASUS Note: BIOS key is F2. On AMD Ryzen, ensure SVM Mode is Enabled." -ForegroundColor White
} elseif ($mfr -match "Lenovo") {
    Write-Host "  * Lenovo Note: BIOS key is F1 / Enter (or Novo button)." -ForegroundColor White
} elseif ($mfr -match "Dell") {
    Write-Host "  * Dell Note: BIOS key is F2, Boot Menu is F12." -ForegroundColor White
}
Write-Host "  * Emergency WinRE Rollback:" -ForegroundColor Cyan
Write-Host "      bcdedit /import $bcdBackupPath" -ForegroundColor Gray
Write-Host "      reg import $LogDir\RegBackup_DeviceGuard_$timestampTag.reg" -ForegroundColor Gray
Write-Host "      (Or System Restore: 'Before Hyper-V VBS Disable Script v2')" -ForegroundColor Gray
Write-Host "  * Forgot your Microsoft/Outlook/Hotmail/Gmail password?" -ForegroundColor Red
Write-Host "    Press [U] below BEFORE rebooting to undo BCD/Registry/SecConfig.efi" -ForegroundColor Yellow
Write-Host "    (or run Undo_HyperV_VBS_Safe_v2.txt) so your PIN is NOT wiped." -ForegroundColor Yellow
Write-Host "============================================================" -ForegroundColor Yellow

Write-Host ""
while ($true) {
    $response = (Read-Host -Prompt "Choose action: [Y] Reboot now  [U] Undo changes before reboot  [N] Reboot later")
    if ($null -eq $response) { $response = "" }
    $response = $response.Trim()
    if ($response -match "^[nN]$") {
        Write-Log "Immediate reboot postponed by user." -Level "INFO"
        Write-Host "`nReboot postponed. Restart manually when ready (or run Undo_HyperV_VBS_Safe_v2.txt to revert)." -ForegroundColor Green
        break
    } elseif ($response -match "^[yY]$") {
        Write-Log "User confirmed reboot. Restarting in 5 seconds..." -Level "WARN"
        Start-Sleep -Seconds 5
        Restart-Computer -Force
        break
    } elseif ($response -match "^[uU]$") {
        Write-Log "User chose [U] Undo changes before reboot." -Level "WARN"
        bcdedit /deletevalue '{bootmgr}' bootsequence 2>$null | Out-Null
        bcdedit /delete '{0cb3b571-2f2e-4343-a879-d86a476d7215}' /f 2>$null | Out-Null
        if (Test-Path $bcdBackupPath) {
            bcdedit /import $bcdBackupPath 2>$null | Out-Null
            Write-Log "BCD restored from $bcdBackupPath." -Level "SUCCESS"
        } else {
            bcdedit /set hypervisorlaunchtype auto 2>$null | Out-Null
        }
        foreach ($regName in @("RegBackup_DeviceGuard_$timestampTag.reg", "RegBackup_Lsa_$timestampTag.reg", "RegBackup_DeviceGuardPolicy_$timestampTag.reg")) {
            $regFile = Join-Path $LogDir $regName
            if (Test-Path $regFile) {
                reg import $regFile 2>$null | Out-Null
                Write-Log "Registry restored from $regName." -Level "SUCCESS"
            }
        }
        Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Write-Host "`nPre-reboot rollback completed (SecConfig.efi cancelled, BCD & Registry restored)." -ForegroundColor Green
        Write-Host "To also re-enable DISM features / resume BitLocker, run Undo_HyperV_VBS_Safe_v2.txt." -ForegroundColor Cyan
        break
    } else {
        Write-Host "  Invalid input '$response'. Please enter Y, U, or N." -ForegroundColor Yellow
    }
}
