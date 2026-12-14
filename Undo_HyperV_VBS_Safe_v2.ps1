# ============================================================
# Undo / Rollback Script for Disable_HyperV_VBS_Safe_v2.txt
# Windows 11 (Home / Pro / Enterprise)
#
# PURPOSE:
#   1. Run BEFORE rebooting if you realize you forgot your Microsoft /
#      Outlook / Hotmail / Gmail / Local password or cannot receive
#      email verification codes. Cancels SecConfig.efi BEFORE reboot
#      so your Windows Hello PIN is NOT invalidated.
#   2. Or run AFTER signing in (or via another Admin account) to restore
#      BCD, Registry, Hypervisor launch type, and Windows features from
#      backups saved in C:\DGLogs.
#
# IMPORTANT LIMITATION:
#   If SecConfig.efi (DISABLE-LSA-ISO,DISABLE-VBS) has ALREADY executed
#   during a reboot and invalidated your PIN, no script can recover a
#   forgotten password or restore the old PIN without signing in first.
# ============================================================

param(
    [string]$LogDir = "C:\DGLogs",
    [switch]$RestoreFeatures,
    [switch]$Force
)

function Write-UndoLog {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Color = "White"
    )
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $entry = "[$ts] [$Level] $Message"
    if ($script:undoLog) {
        try { Add-Content -Path $script:undoLog -Value $entry -Force -ErrorAction SilentlyContinue } catch {}
    }
    if ($Level -eq "SUCCESS") { Write-Host $Message -ForegroundColor Green }
    elseif ($Level -eq "WARN") { Write-Host $Message -ForegroundColor Yellow }
    elseif ($Level -eq "ERROR") { Write-Host $Message -ForegroundColor Red }
    else { Write-Host $Message -ForegroundColor $Color }
}

function Read-YesNo {
    param(
        [string]$PromptText
    )
    if ($Force) { return $true }
    while ($true) {
        $ans = Read-Host $PromptText
        if ($null -eq $ans) { $ans = "" }
        $ans = $ans.Trim()
        if ($ans -match "^[yY]$") { return $true }
        if ($ans -match "^[nN]$") { return $false }
        Write-Host "  Invalid input '$ans'. Please enter Y or N." -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Auto-Elevation (when running in normal Windows)
# ------------------------------------------------------------
if (-not ([System.Security.Principal.WindowsPrincipal][System.Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Administrator privileges required. Requesting UAC elevation..." -ForegroundColor Yellow
    $rawPath = $PSCommandPath
    if (-not $rawPath) { $rawPath = $MyInvocation.MyCommand.Path }
    if ($rawPath -and (Test-Path -Path $rawPath)) {
        $scriptPath = (Resolve-Path -Path $rawPath).Path
        if ($scriptPath.EndsWith(".txt", [System.StringComparison]::OrdinalIgnoreCase)) {
            $escapedPath = $scriptPath.Replace("'", "''")
            $elevCmd = "`$c = Get-Content -Raw -LiteralPath '$escapedPath'; Invoke-Expression `$c"
            $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($elevCmd))
            Start-Process -FilePath "powershell.exe" -ArgumentList "-NoExit -NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc" -Verb RunAs
        } else {
            $argStr = "-NoExit -NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
            if ($LogDir -ne "C:\DGLogs") { $argStr += " -LogDir `"$LogDir`"" }
            if ($RestoreFeatures) { $argStr += " -RestoreFeatures" }
            if ($Force) { $argStr += " -Force" }
            Start-Process -FilePath "powershell.exe" -ArgumentList $argStr -Verb RunAs
        }
        exit
    } else {
        Write-Host "ERROR: Please right-click PowerShell -> Run as administrator and run this script." -ForegroundColor Red
        exit
    }
}

# ------------------------------------------------------------
# Locate DGLogs folder (checks specified LogDir, then C:\DGLogs..Z:\DGLogs)
# ------------------------------------------------------------
$foundLogDir = $null
if (Test-Path -Path $LogDir) {
    $foundLogDir = $LogDir
} else {
    foreach ($code in 67..90) {
        $candidate = "$([char]$code):\DGLogs"
        if (Test-Path -Path $candidate) {
            $foundLogDir = $candidate
            break
        }
    }
}
if (-not $foundLogDir) {
    $foundLogDir = $LogDir
    New-Item -ItemType Directory -Path $foundLogDir -Force -ErrorAction SilentlyContinue | Out-Null
}

$tsTag = Get-Date -Format "yyyyMMdd_HHmmss"
$script:undoLog = Join-Path -Path $foundLogDir -ChildPath "Undo_HyperV_VBS_Log_$tsTag.txt"

Write-UndoLog "============================================================" -Level "INFO" -Color Cyan
Write-UndoLog "STARTING HYPER-V / VBS UNDO & ROLLBACK SESSION" -Level "INFO" -Color Cyan
Write-UndoLog "Using backup folder: $foundLogDir" -Level "INFO" -Color Gray
Write-UndoLog "Log file: $($script:undoLog)" -Level "INFO" -Color Gray
Write-UndoLog "============================================================" -Level "INFO" -Color Cyan

if (-not $Force) {
    Write-Host "`nThis will cancel any pending SecConfig.efi UEFI opt-out and" -ForegroundColor White
    Write-Host "restore your BCD, DeviceGuard/LSA registry backups, and Fast Startup." -ForegroundColor White
    if (-not (Read-YesNo -PromptText "Undo changes now? [Y] Yes  [N] Cancel")) {
        Write-UndoLog "Undo cancelled by user." -Level "INFO"
        exit
    }
}

# ------------------------------------------------------------
# Step 1: Cancel any pending SecConfig.efi (DGOptOut) bootsequence FIRST
# (Crucial if run BEFORE rebooting - prevents Credential Guard / PIN wipe!)
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 1: Cancelling pending SecConfig.efi (DGOptOut) bootsequence ===" -Level "INFO" -Color Cyan
try {
    $seqOut = (bcdedit /deletevalue '{bootmgr}' bootsequence 2>&1 | Out-String).Trim()
    Write-UndoLog "bcdedit /deletevalue {bootmgr} bootsequence -> $seqOut" -Level "INFO"
} catch {}
try {
    $delOut = (bcdedit /delete '{0cb3b571-2f2e-4343-a879-d86a476d7215}' /f 2>&1 | Out-String).Trim()
    Write-UndoLog "bcdedit /delete DGOptOut -> $delOut" -Level "INFO"
} catch {}

# ------------------------------------------------------------
# Step 2: Restore latest BCD backup (or reset hypervisorlaunchtype auto)
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 2: Restoring Boot Configuration Data (BCD) ===" -Level "INFO" -Color Cyan
$latestBcd = Get-ChildItem -Path $foundLogDir -Filter "BCD_Backup_*.bcd" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1

if ($latestBcd) {
    Write-UndoLog "Found latest BCD backup: $($latestBcd.FullName)" -Level "INFO" -Color Gray
    $impOut = (bcdedit /import $latestBcd.FullName 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -eq 0) {
        Write-UndoLog "BCD restored successfully from $($latestBcd.Name): $impOut" -Level "SUCCESS"
    } else {
        Write-UndoLog "BCD import warning: $impOut - setting hypervisorlaunchtype auto as fallback." -Level "WARN"
        $autoOut = (bcdedit /set hypervisorlaunchtype auto 2>&1 | Out-String).Trim()
        Write-UndoLog "bcdedit /set hypervisorlaunchtype auto -> $autoOut" -Level "INFO"
    }
} else {
    Write-UndoLog "No BCD_Backup_*.bcd found in $foundLogDir - setting hypervisorlaunchtype auto." -Level "WARN"
    $autoOut = (bcdedit /set hypervisorlaunchtype auto 2>&1 | Out-String).Trim()
    Write-UndoLog "bcdedit /set hypervisorlaunchtype auto -> $autoOut" -Level "SUCCESS"
}

# ------------------------------------------------------------
# Step 3: Restore latest Registry Backups (DeviceGuard, Lsa, Policy)
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 3: Restoring DeviceGuard & LSA Registry Backups ===" -Level "INFO" -Color Cyan
$regPrefixes = @("RegBackup_DeviceGuard_*.reg", "RegBackup_Lsa_*.reg", "RegBackup_DeviceGuardPolicy_*.reg")
$restoredAnyReg = $false

foreach ($pattern in $regPrefixes) {
    $latestReg = Get-ChildItem -Path $foundLogDir -Filter $pattern -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($latestReg) {
        $regImp = (reg import $latestReg.FullName 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -eq 0) {
            Write-UndoLog "Restored registry from $($latestReg.Name)" -Level "SUCCESS"
            $restoredAnyReg = $true
        } else {
            Write-UndoLog "Failed importing $($latestReg.Name): $regImp" -Level "WARN"
        }
    }
}

if (-not $restoredAnyReg) {
    Write-UndoLog "No RegBackup_*.reg files found in $foundLogDir. Re-enabling standard VBS defaults..." -Level "WARN"
    try {
        $dgPath = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"
        if (-not (Test-Path $dgPath)) { New-Item -Path $dgPath -Force | Out-Null }
        Set-ItemProperty -Path $dgPath -Name "EnableVirtualizationBasedSecurity" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path $dgPath -Name "RequirePlatformSecurityFeatures" -Value 1 -Type DWord -Force
        Write-UndoLog "Set EnableVirtualizationBasedSecurity=1 in Registry." -Level "SUCCESS"
    } catch {
        Write-UndoLog "Registry fallback note: $($_.Exception.Message)" -Level "WARN"
    }
}

# ------------------------------------------------------------
# Step 4: Restore Fast Startup
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 4: Restoring Fast Startup setting ===" -Level "INFO" -Color Cyan
try {
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 1 -Type DWord -Force
    Write-UndoLog "Fast Startup restored (HiberbootEnabled=1)." -Level "SUCCESS"
} catch {
    Write-UndoLog "Fast Startup restore note: $($_.Exception.Message)" -Level "WARN"
}

# ------------------------------------------------------------
# Step 5: Re-enable Windows Virtualization Features (optional / online OS only)
# ------------------------------------------------------------
if ($env:SystemDrive -ne "X:") {
    $doFeatures = $RestoreFeatures
    if (-not $doFeatures -and -not $Force) {
        $doFeatures = Read-YesNo -PromptText "`nRe-enable VirtualMachinePlatform / Hypervisor features? [Y] Yes  [N] Skip"
    } elseif ($Force) {
        $doFeatures = $true
    }

    if ($doFeatures) {
        Write-UndoLog "`n=== Step 5: Re-enabling Windows virtualization features ===" -Level "INFO" -Color Cyan
        $featuresToCheck = @(
            "VirtualMachinePlatform",
            "HypervisorPlatform",
            "Microsoft-Hyper-V-All"
        )
        foreach ($feat in $featuresToCheck) {
            try {
                $info = (DISM.EXE /Online /Get-FeatureInfo /FeatureName:$feat 2>&1 | Out-String)
                if ($info -match "Feature Name\s*:\s*$feat") {
                    $enOut = (DISM.EXE /Online /Enable-Feature /FeatureName:$feat /All /NoRestart /LimitAccess 2>&1 | Out-String)
                    Write-UndoLog "DISM Enable $feat -> $($enOut.Trim())" -Level "INFO"
                } else {
                    Write-UndoLog "Feature $feat not applicable on this Windows edition (skipped)." -Level "INFO" -Color Gray
                }
            } catch {
                Write-UndoLog "Feature $feat note: $($_.Exception.Message)" -Level "WARN"
            }
        }
    }
}

# ------------------------------------------------------------
# Step 6: Resume BitLocker if suspended
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 6: Checking BitLocker protection status ===" -Level "INFO" -Color Cyan
try {
    $encVol = Get-CimInstance -Namespace "root\cimv2\security\MicrosoftVolumeEncryption" -ClassName Win32_EncryptableVolume -Filter "DriveLetter='C:'" -ErrorAction SilentlyContinue
    if ($encVol -and $encVol.ConversionStatus -eq 1 -and $encVol.ProtectionStatus -eq 0) {
        Resume-BitLocker -MountPoint "C:" -ErrorAction SilentlyContinue | Out-Null
        manage-bde -protectors -enable C: 2>&1 | Out-Null
        Write-UndoLog "BitLocker protection resumed on C:." -Level "SUCCESS"
    } else {
        Write-UndoLog "BitLocker does not need resuming." -Level "INFO" -Color Gray
    }
} catch {
    Write-UndoLog "BitLocker resume note: $($_.Exception.Message)" -Level "WARN"
}

# ------------------------------------------------------------
# Step 7: Check Available System Restore Points
# ------------------------------------------------------------
Write-UndoLog "`n=== Step 7: Checking System Restore Points ===" -Level "INFO" -Color Cyan
try {
    $rps = Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Select-Object -Last 5
    if ($rps) {
        Write-UndoLog "Available System Restore Points (you can run 'rstrui.exe' to roll back fully):" -Level "INFO" -Color White
        foreach ($rp in $rps) {
            Write-UndoLog "  Seq $($rp.SequenceNumber): $($rp.Description) ($($rp.CreationTime))" -Level "INFO" -Color Gray
        }
    } else {
        Write-UndoLog "No System Restore Points listed." -Level "INFO" -Color Gray
    }
} catch {}

Write-UndoLog "`n============================================================" -Level "SUCCESS"
Write-UndoLog "UNDO / ROLLBACK COMPLETED! Log: $($script:undoLog)" -Level "SUCCESS"
Write-UndoLog "============================================================" -Level "SUCCESS"

if (Read-YesNo -PromptText "`nReboot now to apply rollback? [Y] Yes  [N] Later") {
    Write-UndoLog "Rebooting in 5 seconds..." -Level "WARN"
    Start-Sleep -Seconds 5
    Restart-Computer -Force
} else {
    Write-Host "Reboot postponed. Restart manually when ready." -ForegroundColor Green
}
