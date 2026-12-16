```powershell
#  ____                        ____  _          _ _   _____           _ _    _ _
# |  _ \ _____      _____ _ __/ ___|| |__   ___| | | |_   _|__   ___ | | | _(_) |_
# | |_) / _ \ \ /\ / / _ \ '__\___ \| '_ \ / _ \ | |   | |/ _ \ / _ \| | |/ / | __|
# |  __/ (_) \ V  V /  __/ |   ___) | | | |  __/ | |   | | (_) | (_) | |   <| | |_
# |_|   \___/ \_/\_/ \___|_|  |____/|_| |_|\___|_|_|   |_|\___/ \___/|_|_|\_\_|\__|
#
#  PS C:\> .\Disable_HyperV_VBS_Safe_v2.ps1   # Hyper-V | VBS | HVCI | 24H2 / 26H2
```

# Windows 11 (26H2 / 24H2) Hyper-V, VBS & Device Guard Switch Utility
### Complete Safe Disable, Rollback & Restoration Suite

[![OS: Windows 11](https://img.shields.io/badge/OS-Windows%2011%20(26H2%20%7C%2024H2)-0078D6?logo=windows)](https://www.microsoft.com/windows)
[![PowerShell: 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell)](https://github.com/PowerShell/PowerShell)
[![Safe v2](https://img.shields.io/badge/Safe%20v2-Pre--Flight%20Gates-2EA043)](#-key-features)
[![Danger Warnings](https://img.shields.io/badge/Read%20First-Danger%20Warnings-D73A49)](#-pre-execution-safety--warnings)
[![WinRE Rollback](https://img.shields.io/badge/Recovery-Undo%20%26%20WinRE-1F6FEB)](#-emergency-rollback--recovery)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Hardware: ASUS | Lenovo | HP | Dell | Acer | MSI | Razer](https://img.shields.io/badge/Hardware-ASUS%20%7C%20Lenovo%20%7C%20HP%20%7C%20Dell%20%7C%20Acer%20%7C%20MSI-orange)](#-brand-specific-bios--uefi-notes)

A standalone PowerShell toolkit engineered to **safely disable, roll back, or re-enable** **Hyper-V, Virtualization-Based Security (VBS), Memory Integrity (HVCI), Credential Guard, and Windows 11 24H2 VBS scenarios** on Windows 11 (24H2 / 26H2) and Windows 10.

Available in both **`.ps1`** (supports UAC auto-elevation and command-line flags) and **`.txt`** (easy to inspect, share, or run inside an already-elevated PowerShell window).

---

## 📦 Suite Components

| File Name | Format | Purpose | Description |
| :--- | :---: | :---: | :--- |
| **`Disable_HyperV_VBS_Safe_v2.ps1`** | PowerShell | **Disable (Recommended)** | Hardened v2 with managed/OEM security gates, password & Hello-only checks, verified System Restore + `.reg`/BCD backups, 24H2 scenario fixes, and preserved OEM hotkeys |
| **`Disable_HyperV_VBS_Safe_v2.txt`** | Text | **Disable (Recommended)** | Plain-text copy of the hardened v2 disable script |
| **`Undo_HyperV_VBS_Safe_v2.ps1`** | PowerShell | **Undo / Rollback** | Cancels pending `SecConfig.efi` before reboot or restores BCD, `.reg` backups, Fast Startup, BitLocker, and virtualization features |
| **`Undo_HyperV_VBS_Safe_v2.txt`** | Text | **Undo / Rollback** | Plain-text copy of the v2 undo/rollback script |
| **`Enable_HyperV_VBS_Final.ps1`** | PowerShell | **Restore / Enable** | Force-restores Hyper-V, VBS, HVCI, Credential Guard, WSL2, and OEM services |
| **`Enable_HyperV_VBS_Final.txt`** | Text | **Restore / Enable** | Plain-text copy of the enable script |

---

## 📑 Table of Contents
- [Why This Suite Is Needed](#-why-this-suite-is-needed)
- [Key Features](#-key-features)
  - [Pre-Flight Safety Shield (v2 Hardened Suite)](#-pre-flight-safety-shield-v2-hardened-suite)
  - [Disable Script Features (Safe v2)](#-disable-script-features-safe-v2)
  - [Undo / Rollback Features (Undo v2)](#-undo--rollback-features-undo-v2)
  - [Enable Script Features (Full Restoration)](#-enable-script-features-full-restoration)
- [Compatibility](#-compatibility)
  - [Personal x86 Laptops (Supported Across All Brands)](#-personal-x86-laptops-supported-across-all-brands)
  - [Devices & Models Where It Will NOT Work (Even With the Password)](#-devices--models-where-it-will-not-work-even-with-the-password)
- [Pre-Execution Safety & Warnings](#-pre-execution-safety--warnings)
  - [Script Warning Color Legend](#-script-warning-color-legend)
- [How to Use](#-how-to-use)
- [Brand-Specific BIOS & UEFI Notes](#-brand-specific-bios--uefi-notes)
- [Emergency Rollback & Recovery](#-emergency-rollback--recovery)
- [Execution Logs](#-execution-logs)
- [Disclaimer](#-disclaimer)

---

## ❓ Why This Suite Is Needed

In Windows 11 (especially **24H2 / 26H2**), turning off Hyper-V in *Turn Windows features on or off* is often not enough to release **Intel VT-x / AMD SVM** for nested virtualization labs (**EVE-NG**, **GNS3**, **VMware Workstation**, **VirtualBox**):

* **When you need to Disable:**
  * `"VMware Workstation does not support nested virtualization on this host"`
  * `"Device Guard/Credential Guard is in conflict"`
  * Windows 11 24H2 keeps VBS active via `DeviceGuard\Scenarios\WindowsHello\Enabled = 1`, `SystemGuard`, `vsmlaunchtype`, or Store WSL2.
  * Legacy `DISM /Disable-Feature ... /LimitAccess` fails on Windows 11 24H2 with **Error 87**, and deleting `EnableVirtualizationBasedSecurity` instead of keeping it set to `0` allows Windows 11 to re-enable VBS automatically.

* **When you need to Undo / Re-Enable:**
  * Cancelling a pending `SecConfig.efi` reboot immediately if you forgot your Microsoft/Windows password.
  * Restoring BCD, DeviceGuard/LSA registry keys, Hyper-V, WSL2, Docker support, Memory Integrity (Core Isolation), and Credential Guard.

---

## 🚀 Key Features

### 🛡️ Pre-Flight Safety Shield (`v2` Hardened Suite)
* **Gate 1 — Managed Device & OEM Security Check:** Detects Active Directory domain join, Entra ID (`dsregcmd`), Intune/MDM enrollments, GPO `DeviceGuard`, Credential Guard, System Guard (Secured-core PC), and OEM security suites (**HP Wolf Security / Sure Click / Sure Run / Sure Sense / Client Security**, **Dell SafeBIOS / Trusted Device / ControlVault**, **Lenovo ThinkShield**, **Acer ProShield**) and **aborts by default** unless explicitly confirmed (`Y`).
* **Gate 2 — AC Power Check:** Verifies the charger is connected before touching BCD or UEFI settings.
* **Gate 3 — Password, PIN & Offline Lockout Gate:**
  * Warns that **Windows Hello PIN ≠ Account Password** (and that a Microsoft Account using `@gmail.com` / `@outlook.com` / `@hotmail.com` has a separate Microsoft password).
  * Checks `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device\DevicePasswordLessBuildVersion -eq 2` (*"For improved security, only allow Windows Hello sign-in..."*) and warns if clearing the PIN will hide **`Sign-in options` / Password** on the lock screen and require internet at **`Set up my PIN`**.
* **Gate 4 — Verified System Restore + BCD & Registry Backups:** Unconditionally enables System Protection on `C:\`, temporarily bypasses the 24-hour restore point cooldown, verifies the checkpoint via `Get-ComputerRestorePoint`, checks WinRE (`reagentc /info`), and exports both `BCD_Backup_*.bcd` and `RegBackup_*.reg` files into `C:\DGLogs\`.
* **Gate 5 — Strict BitLocker Verification:** Suspends BitLocker / Device Encryption for 2 reboots and **verifies** protection status actually dropped before proceeding.
* **Explicit Single-Letter Prompts (`Y` / `N` / `U`):** Blank `Enter` is rejected on all confirmation prompts so you never accidentally confirm or skip a step.

### 🔻 Disable Script Features (`Safe v2`)
* **Preserves OEM Hardware Utilities:** Does **not** disable consumer OEM hotkey, OSD, touchpad, or fan/RGB services (`MyASUS`, `ArmouryCrate`, `LenovoVantage`, `AcerCareCenter`, `MSICenter`, `RazerSynapse`).
* **Fixed Windows 11 24H2 DISM & BCD Handling:** Removes invalid `/LimitAccess` from `/Disable-Feature` (preventing **Error 87**), disables `Microsoft-Hyper-V-All`, `Microsoft-Hyper-V-Hypervisor`, `HypervisorPlatform`, `VirtualMachinePlatform`, `Microsoft-Windows-Subsystem-Linux`, and `Containers-DisposableClientVM` (Windows Sandbox), and sets both `hypervisorlaunchtype off` and `vsmlaunchtype off`.
* **24H2 Scenario Support:** Explicitly sets `EnableVirtualizationBasedSecurity = 0`, `RequirePlatformSecurityFeatures = 0`, `Locked = 0`, `HypervisorEnforcedCodeIntegrity\Enabled = 0`, and disables active 24H2 scenarios (`WindowsHello`, `SystemGuard`, `KernelShadowStacks`, `CredentialGuard`, `Mandatory = 0`) when present.
* **Interactive Step 6 (`SecConfig.efi`):** Always asks `[Y] Yes  [N] Skip` (unless `-IncludeUefiOptOut` is passed) and displays current VBS / Credential Guard / Hello-Only sign-in status before modifying UEFI opt-out.
* **Pre-Reboot `[U]` Undo & Quoted UAC Elevation:** Supports paths containing spaces (such as `New folder (2)`) and lets you press `U` at the final prompt to undo changes before restarting.

### 🔄 Undo / Rollback Features (`Undo v2`)
* Cancels any pending `SecConfig.efi` (`DGOptOut`) bootsequence **before** rebooting to protect your Windows Hello PIN.
* Automatically scans `C:\DGLogs` (and `C:`–`Z:` when needed) to import the latest `BCD_Backup_*.bcd` and `RegBackup_*.reg` files.
* Restores Fast Startup (`HiberbootEnabled = 1`), optionally re-enables edition-supported virtualization features via DISM, resumes BitLocker if suspended, and lists available System Restore points (`rstrui.exe`).

### 🔺 Enable Script Features (Full Restoration)
* Sets BCD `hypervisorlaunchtype auto`, removes `DGOptOut`, re-enables Hyper-V / WSL2 / VirtualMachinePlatform / HypervisorPlatform, restores VBS + Credential Guard (`LsaCfgFlags = 2`) + HVCI (`Enabled = 1`), deploys default `SIPolicy.p7b`, re-activates OEM services/tasks, and initiates `wsl --update`.

---

## 💻 Compatibility

| Operating System | Support Status | Notes |
| :--- | :---: | :--- |
| **Windows 11 26H2** | **Supported** | Handles 24H2+ VBS scenarios and DISM syntax |
| **Windows 11 24H2** | **Tested / Hardened** | Fixes DISM Error 87 and `WindowsHello` ESS VBS lock |
| **Windows 11 23H2 / 22H2** | **Supported** | Full toggle with safety gates |
| **Windows 10 (64-bit)** | **Supported** | Backward compatible |

### ✅ Personal x86 Laptops (Supported Across All Brands)
On **personal, unmanaged x86-64 (Intel / AMD) laptops** from **HP, Lenovo, Dell, ASUS, Acer, MSI, Razer, and Intel Surface**, this script works cleanly for nested virtualization (**EVE-NG, VMware Workstation, GNS3, VirtualBox**) when you follow this checklist:
1. **Enable `Intel VT-x / VMX` or `AMD SVM / AMD-V` in BIOS.**
2. **Uninstall virtualization-based OEM security apps cleanly via Settings → Apps** *(e.g., HP Wolf Security / Sure Click, Acer ProShield — Gate 1 detects and warns if present; do not try to force-kill tamper-protected security services).*
3. **Leave normal consumer OEM utilities running** (`MyASUS`, `ArmouryCrate`, `LenovoVantage`, `MSICenter`, `AcerCareCenter`) — they do not block nested virtualization.
4. **Verify your real password & Hello-only setting** before Step 6 (`SecConfig.efi`), run `Disable_HyperV_VBS_Safe_v2.ps1`, verify `msinfo32` shows `Not enabled`, and run `Resume-BitLocker -MountPoint "C:"` if BitLocker is enabled.

### 🚫 Devices & Models Where It Will NOT Work (Even With the Password)
*(Note: The brands below are **not** unsupported as a whole—personal unlocked x86 models work fine. Nested virtualization is only impossible on these specific hardware, firmware, or IT-managed configurations:)*

| Brand | Models / Configurations | Why It Fails (Even With Password) |
| :--- | :--- | :--- |
| **All Brands (ARM64)** | **Snapdragon / Copilot+ PCs** *(Microsoft Surface Pro X / Surface Pro & Laptop Snapdragon, ASUS Vivobook S 15 Snapdragon, Lenovo Yoga Slim 7x / ThinkPad T14s Gen 6 Snapdragon, HP OmniBook X / EliteBook Ultra Snapdragon, Dell XPS 13 / Inspiron 14 Snapdragon, Acer Swift 14 AI Snapdragon)* | **Hardware limitation:** ARM64 CPUs lack x86 `Intel VT-x` / `AMD-V (SVM)` extensions required by x86-64 nested virtualization labs. |
| **Microsoft** | **Surface for Business** *(managed with **SEMM** or **Intune DFCI**)* | Firmware certificates lock UEFI / VBS / boot settings below Windows; PowerShell scripts cannot override SEMM/DFCI. |
| **HP** | **HP ProBook / EliteBook / ZBook** *(with **HP Wolf Security / Sure Click / Sure Run**, **HP Sure Start / BIOS Admin lock**, or company MDM)* | HP Sure Click relies on virtualization micro-VMs and HP Sure Run protects services. *(Only unmanaged personal HP units work, and only after unlocking BIOS VT-x/SVM and uninstalling HP Wolf Security via **Settings → Apps** first.)* |
| **Lenovo** | **Lenovo ThinkPad / ThinkBook** *(with **ThinkShield** enterprise policies, **Secured-core firmware lock**, or **BIOS Supervisor Password**)* | Firmware/Supervisor locks and IT policies override local scripts or keep `Intel VT-x / AMD V` locked. *(Consumer IdeaPad / Legion models without BIOS locks are supported.)* |
| **Dell** | **Dell Latitude / Precision** *(with **Dell SafeBIOS / ControlVault**, **Trusted Device**, or IT **GPO/Intune**)* | Enterprise policy agents and hardware security enclaves block or revert VBS/Credential Guard changes. |
| **Acer** | **Acer TravelMate** *(with **Acer ProShield** / IT MDM / BIOS Admin lock)* | Managed security policies and BIOS locks prevent local VBS/BIOS changes. |
| **Any Brand (Legacy / VDI)** | Older **Intel Atom / Celeron / Pentium** without VT-x + EPT (SLAT), or **Cloud VMs / VDI** *(Citrix, Azure/AWS)* without host nested VT-x | Missing CPU virtualization extensions or host hypervisor does not expose nested VT-x/SVM to Windows. |

---

## ⚠️ Pre-Execution Safety & Warnings

```diff
@@ ===============  CRITICAL DANGER & LOCKOUT WARNING  =============== @@
-                        ______
-                     .-"      "-.
-                    /            \
-                   |              |
-                   |,  .-.  .-.  ,|
-                   | )(__/  \__)( |
-                   |/     /\     \|
-                   (_     ^^     _)
-                    \__|IIIIII|__/
-                     | \IIIIII/ |
-                     \          /
-                      `--------`
-                _                    _
-               ( )_                _( )
-              (_   \              /   _)
-                \   '.          .'   /
-                 \    '-.    .-'    /
-                  '-.    '\/'    .-'
-                    /    ./\.    \
-                 .-'   .'    '.   '-.
-               (_     /        \     _)
-                 '---'          '---'
-
-  [DANGER]  DO NOT RUN BLINDLY -- CAN WIPE WINDOWS HELLO PIN & BITLOCKER!
!  [WARN]    PIN != Password (Microsoft Gmail/Outlook != Gmail login)
!  [WARN]    "Only allow Windows Hello sign-in" ON = Hides offline password
!  [WARN]    BitLocker ON = Save 48-digit key at account.microsoft.com FIRST
!  [WARN]    HP Wolf Security / Managed PC = Uninstall / Ask IT FIRST
-  [DANGER]  NEVER delete VbsSiPolicy.p7b or driversipolicy.p7b (BSOD risk!)
+  [SAFE]    Verify password -> Check Gate 1/3 -> Run Safe_v2 -> Check msinfo32
```

> [!TIP]
> **Quick Green Checklist Before Running:** Enable `VT-x`/`SVM` in BIOS → Test your real password at `account.microsoft.com` (and `Win + L` → Key icon) → Keep your charger plugged in → Save your BitLocker 48-digit key.

### 🎨 Script Warning Color Legend
When running `Disable_HyperV_VBS_Safe_v2.ps1` / `.txt` in PowerShell, output colors indicate severity:

| Console Color | Meaning | Examples |
| :--- | :--- | :--- |
| **`Red`** | **Critical / High-Risk Warning or Error** | `[HIGH RISK] MANAGED / OEM SECURITY FEATURES DETECTED`, `[OFFLINE LOCKOUT WARNING]` (`Hello-only`), System Restore failure, `CAN INVALIDATE your Windows Hello PIN`, `-Level "ERROR"` |
| **`Yellow`** | **Standard Caution / Prompt / Verification** | Battery warning, Password Readiness gate, BitLocker active prompt, invalid input notice, Step 6 & Reboot frames, `-Level "WARN"` |
| **`Green`** | **Safe / Success** | Check passed, Restore Point / BCD / `.reg` backup saved, safe abort with zero changes |
| **`Cyan`** | **Section Header / Action Hint** | Gate & Step headers, Settings paths, WinRE rollback hints |
| **`White` / `Gray`** | **Details & Diagnostics** | Detected VBS/service status and informational logs |

> [!CAUTION]
> ### 1. Windows Hello PIN, Microsoft Account Password & Offline Lockout Risk
> Disabling VBS / Credential Guard (`SecConfig.efi` in Step 6) can **invalidate your Windows Hello PIN and Fingerprint**.
> * **PIN ≠ Password:** You MUST know your real **account password** (for Microsoft Accounts using `@gmail.com` / `@outlook.com` / `@hotmail.com`, the Microsoft password is **separate** from your Gmail/Google password—verify it first at `https://account.microsoft.com`).
> * **Passwordless Accounts:** Turn **OFF** *"Passwordless account"* at `https://account.microsoft.com/security` before disabling VBS/Credential Guard.
> * **Hidden "Sign-in options" / Offline Trap (`DevicePasswordLessBuildVersion = 2`):** If **Settings → Accounts → Sign-in options → Additional settings → *"For improved security, only allow Windows Hello sign-in for Microsoft accounts on this device"*** is **ON**, clearing your PIN will hide the Password login button and **require an active internet connection** at **`"Set up my PIN"`** to get back into Windows. Turn that setting **OFF** and test **`Win + L` → Sign-in options → Password (key icon)** first if you may be offline after reboot.

> [!WARNING]
> ### 2. Enterprise / Managed Devices & OEM Security Suites (HP Wolf Security, etc.)
> * Do **NOT** run these scripts on company, school, or Intune/Active Directory-managed laptops without IT approval.
> * **HP Wolf Security / Sure Click / Sure Run**, **Lenovo ThinkShield**, **Dell SafeBIOS / ControlVault**, and **Acer ProShield** rely on hardware virtualization or firmware tamper protection (Protected Process / driver locks). A script cannot safely force-stop their background services—Gate 1 detects these and aborts by default. If you own a personal laptop with HP Wolf Security or Acer ProShield, **uninstall it cleanly from Settings → Apps** and reboot before disabling VBS.

> [!IMPORTANT]
> ### 3. BitLocker / Device Encryption & Recovery Key
> * Always save your **48-digit BitLocker Recovery Key** from `https://account.microsoft.com/devices/recoverykey` **before** running any script.
> * `Safe v2` suspends BitLocker for 2 reboots (`-RebootCount 2`). Once you reboot and confirm **`msinfo32`** shows `Virtualization-based security: Not enabled`, open **PowerShell as Administrator** and run:
>   ```powershell
>   Resume-BitLocker -MountPoint "C:"
>   ```
>   so BitLocker re-seals cleanly to the updated boot state right away instead of waiting for reboot #3.

> [!CAUTION]
> ### 4. Do NOT Delete Signed Inbox Code Integrity Files
> Never manually delete `C:\Windows\System32\CodeIntegrity\VbsSiPolicy.p7b` or `driversipolicy.p7b`. Removing signed inbox `.p7b` files on Windows 11 24H2 can cause an unbootable system / BSOD.

> [!IMPORTANT]
> ### 5. Keep Charger Plugged In
> Do not interrupt power during reboot, `SecConfig.efi` UEFI opt-out, or TPM/firmware initialization.

---

## 🛠️ How to Use

### 🔻 Option A: Disabling Hyper-V & VBS (`Safe v2` — Recommended)

1. Open **PowerShell as Administrator** (Right-click Start → *Terminal (Admin)* or *PowerShell (Admin)*).
2. Allow local script execution for the current window:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   ```
3. Run the hardened disable script:
   ```powershell
   .\Disable_HyperV_VBS_Safe_v2.ps1
   ```
   *(Or to force Step 6 `SecConfig.efi` without the Step 6 prompt: `.\Disable_HyperV_VBS_Safe_v2.ps1 -IncludeUefiOptOut`.)*
4. Read each pre-flight gate and answer explicitly with **`Y`** or **`N`** (at the final prompt, press **`U`** to undo before reboot, **`Y`** to reboot, or **`N`** to reboot later).
5. **If `SecConfig.efi` ran and prompts during reboot:** Press **`F3`** (or **`Fn + F3`** / **`Windows Key`**).
6. **Verify after reboot:** Press **`Win + R`** → **`msinfo32`** → confirm **Virtualization-based security** says **`Not enabled`** and **"A hypervisor has been detected"** is gone. If BitLocker is used, run `Resume-BitLocker -MountPoint "C:"` in Admin PowerShell.

---

### 🔄 Option B: Undoing Changes (`Undo v2`)

* **Before rebooting:** Press **`U`** at the final prompt of `Disable_HyperV_VBS_Safe_v2.ps1` (cancels `SecConfig.efi` before it wipes your PIN) or run:
  ```powershell
  .\Undo_HyperV_VBS_Safe_v2.ps1
  ```
* **After signing back in:** Run `.\Undo_HyperV_VBS_Safe_v2.ps1` in PowerShell as Administrator to restore your latest BCD backup, `.reg` backups, Fast Startup, BitLocker protection, and virtualization features.

---

### 🔺 Option C: Full Re-Enabling (`Enable_HyperV_VBS_Final`)

1. Open **PowerShell as Administrator** and run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\Enable_HyperV_VBS_Final.ps1
   ```
2. Follow the prompts and restart your PC to restore Hyper-V, WSL2, Docker support, VBS, HVCI, and Credential Guard.

> [!TIP]
> **Running `.txt` files directly:** You cannot launch a `.txt` file with `.\file.txt`. Open **PowerShell as Administrator** first and run:
> ```powershell
> Get-Content -Raw .\Disable_HyperV_VBS_Safe_v2.txt | Invoke-Expression
> ```
> (Or with switches: `& ([scriptblock]::Create((Get-Content -Raw .\Disable_HyperV_VBS_Safe_v2.txt))) -IncludeUefiOptOut`.)

---

## 💻 Brand-Specific BIOS & UEFI Notes

* **ASUS (VivoBook, ZenBook, ROG, TUF):**
  * Press **`Windows Key`** or **`Fn + F3`** on the `SecConfig.efi` boot screen (`F3` alone often maps to volume).
  * BIOS key: **`F2`** → **`F7`** (*Advanced Mode*) → *CPU Configuration* → enable **SVM Mode** (AMD) or **Intel Virtualization Technology** (Intel) → **`F10`** to Save & Exit.
* **Lenovo (IdeaPad, ThinkPad, Yoga):**
  * BIOS key: **`F2`** / **`Fn + F2`** or **Novo button** (IdeaPad) / **`Enter` → `F1`** (ThinkPad). Enable **Intel Virtualization Technology** / **AMD V Technology / SVM**.
* **HP (ProBook, EliteBook, Pavilion, Victus):**
  * Boot Menu: **`Esc` → `F9`**; BIOS Setup: **`Esc` → `F10`**. If **HP Sure Start** / **BIOS Administrator Password** is set, CMOS battery removal will not clear it.
* **Dell (Latitude, Inspiron, XPS):**
  * BIOS key: **`F2`**; Boot Menu: **`F12`**.

---

## 🔄 Emergency Rollback & Recovery

```diff
@@ ===============  EMERGENCY ROLLBACK & RECOVERY BOARD  =============== @@
+  [BEFORE REBOOT]  Press [U] in Safe v2 OR run Undo_HyperV_VBS_Safe_v2.ps1
!  [AFTER REBOOT]   Hold Shift + Restart -> Troubleshoot -> Advanced Options
-  [LIMITATION]     If SecConfig.efi already wiped PIN, you still need password
```

> [!NOTE]
> If `SecConfig.efi` already executed on reboot and invalidated your Windows Hello PIN, rolling back BCD/Registry/System Restore in Recovery Mode restores VBS/boot settings **but cannot restore an invalidated PIN or unlock a forgotten password** without valid credentials.

### Method 1: System Restore
1. On the login screen, hold **`Shift`** and click **Power → Restart**.
2. Go to **Troubleshoot → Advanced options → System Restore**.
3. Select **`Before Hyper-V VBS Disable Script v2`** (or `Before Hyper-V VBS Enable Script`).

### Method 2: Restore BCD & Registry from WinRE Command Prompt
*(Tip: If Recovery Mode defaults to a UK keyboard layout without `\`, `cd` into `DGLogs` step-by-step and press **`Tab`** to autocomplete filenames.)*
```cmd
C:
cd ..
cd ..
cd DGLogs
dir
bcdedit /deletevalue {bootmgr} bootsequence
bcdedit /delete {0cb3b571-2f2e-4343-a879-d86a476d7215} /f
bcdedit /import BCD_Backup_<timestamp>.bcd
reg import RegBackup_DeviceGuard_<timestamp>.reg
reg import RegBackup_Lsa_<timestamp>.reg
```
*(If your Windows drive in WinRE is `D:` instead of `C:`, switch to `D:` first.)*

---

## 📝 Execution Logs & Backups

All operations, pre-flight checks, and rollback artifacts are stored in **`C:\DGLogs\`**:
* **Disable v2 Logs:** `C:\DGLogs\Disable_HyperV_VBS_v2_Log_<timestamp>.txt`
* **Undo v2 Logs:** `C:\DGLogs\Undo_HyperV_VBS_Log_<timestamp>.txt`
* **Enable Logs:** `C:\DGLogs\Enable_HyperV_VBS_Log.txt`
* **BCD Backups:** `C:\DGLogs\BCD_Backup_<timestamp>.bcd`
* **Registry Backups:** `C:\DGLogs\RegBackup_DeviceGuard_<timestamp>.reg`, `RegBackup_Lsa_<timestamp>.reg`, `RegBackup_DeviceGuardPolicy_<timestamp>.reg`

---

## ⚖️ Disclaimer

This toolkit is provided **AS IS**, without warranty of any kind, for developers, systems engineers, and networking lab practitioners who need control over hardware virtualization (**Intel VT-x / AMD SVM**) on Windows 11.

* Disabling VBS, Memory Integrity (HVCI), Credential Guard, and Windows Hello Enhanced Sign-in Security **reduces OS kernel-level isolation and credential protection**.
* Re-enabling restores Microsoft's recommended security baseline.
* Modifying boot configuration (BCD), UEFI opt-out variables (`SecConfig.efi`), BitLocker suspension, or system registry keys carries inherent risk—always verify your account password, save your BitLocker recovery key, and keep backups before making changes. You assume full responsibility for running these scripts in personal, development, or enterprise environments.
