![Disable_HyperV_VBS PowerShell Banner](assets/banner.svg)

# Disable_HyperV_VBS
### Easy & Safe PowerShell Tool to Turn Off, Undo, or Turn On Hyper-V & VBS on Windows 11

[![OS: Windows 11](https://img.shields.io/badge/OS-Windows%2011%20(26H2%20%7C%2024H2)-0078D6?logo=windows)](https://www.microsoft.com/windows)
[![PowerShell: 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell)](https://github.com/PowerShell/PowerShell)
[![Safe v2](https://img.shields.io/badge/Safe%20v2-Pre--Flight%20Gates-2EA043)](#-safety-checks--features)
[![Danger Warnings](https://img.shields.io/badge/Read%20First-Danger%20Warnings-D73A49)](#-warning-and-danger-rules)
[![WinRE Rollback](https://img.shields.io/badge/Recovery-Undo%20%26%20WinRE-1F6FEB)](#-emergency-recovery)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Hardware: ASUS | Lenovo | HP | Dell | Acer | MSI | Razer](https://img.shields.io/badge/Hardware-ASUS%20%7C%20Lenovo%20%7C%20HP%20%7C%20Dell%20%7C%20Acer%20%7C%20MSI-orange)](#-laptop-brand-tips)

A simple, safe PowerShell tool to **turn off, undo, or turn back on** **Hyper-V, VBS (Virtualization-Based Security), Memory Integrity, and Credential Guard** on Windows 11 (24H2 / 26H2) and Windows 10.

Every script comes in two formats:
* **`.ps1`** — Run directly in PowerShell. Supports automatic Admin popup (UAC) and extra flags like `-IncludeUefiOptOut`.
* **`.txt`** — Easy to read in Notepad or copy-paste into an **Admin PowerShell** window.

---

## 📦 Files in This Repo

| File Name | Type | What It Does |
| :--- | :---: | :--- |
| **`Disable_HyperV_VBS_Safe_v2.ps1`** | PowerShell | **Turn Off Hyper-V & VBS (Recommended)** — Runs 5 safety checks first, creates backups, keeps your laptop hotkeys working, and fixes Windows 11 24H2 locks |
| **`Disable_HyperV_VBS_Safe_v2.txt`** | Text | Plain-text copy of `Disable_HyperV_VBS_Safe_v2.ps1` |
| **`Undo_HyperV_VBS_Safe_v2.ps1`** | PowerShell | **Undo Changes** — Stops pending boot changes before restart, or restores your old BCD, Registry, and Windows features |
| **`Undo_HyperV_VBS_Safe_v2.txt`** | Text | Plain-text copy of `Undo_HyperV_VBS_Safe_v2.ps1` |
| **`Enable_HyperV_VBS_Final.ps1`** | PowerShell | **Turn Back On** — Turns Hyper-V, WSL2, Docker support, VBS, and Memory Integrity back on |
| **`Enable_HyperV_VBS_Final.txt`** | Text | Plain-text copy of `Enable_HyperV_VBS_Final.ps1` |

---

## 📑 Table of Contents
- [Why This Tool Is Needed](#-why-this-tool-is-needed)
- [Safety Checks & Features](#-safety-checks--features)
- [Which Laptops Work](#-which-laptops-work)
- [Warning and Danger Rules](#-warning-and-danger-rules)
- [How to Use](#-how-to-use)
- [Laptop Brand Tips](#-laptop-brand-tips)
- [Emergency Recovery](#-emergency-recovery)
- [Logs & Backups](#-logs--backups)
- [Disclaimer](#-disclaimer)

---

## ❓ Why This Tool Is Needed

On Windows 11 (especially **24H2** and **26H2**), just unchecking Hyper-V in Windows Features is often **not enough**. Background security features still lock your CPU virtualization (**Intel VT-x / AMD SVM**), which stops tools like **EVE-NG, GNS3, VMware Workstation, and VirtualBox** from working properly.

* **Use `Disable_HyperV_VBS_Safe_v2` when:**
  * VMware says *"does not support nested virtualization"* or *"Device Guard / Credential Guard is in conflict"*.
  * EVE-NG / GNS3 runs very slow or cannot start 64-bit VMs.
  * Windows 11 24H2 keeps VBS running because of `WindowsHello` security or `vsmlaunchtype`.
* **Use `Undo` or `Enable` when:**
  * You want to cancel changes before rebooting, or turn Hyper-V / WSL2 / Docker / Windows security back on later.

---

## 🚀 Safety Checks & Features

### 🛡️ 5 Built-In Safety Checks (Before Changing Anything)
1. **Work Laptop & Security App Check (Gate 1):** Checks if the PC is a company/school laptop (Domain, Entra ID, Intune) or has security suites like **HP Wolf Security, Lenovo ThinkShield, Dell SafeBIOS / ControlVault, or Acer ProShield**. If found, it warns you and stops by default.
2. **Charger Check (Gate 2):** Checks that your laptop is plugged into power so it does not shut off mid-change.
3. **Password & Lock-Screen Check (Gate 3):**
   * Reminds you that **PIN is NOT the same as your Password** (and a Microsoft account using `@gmail.com` has a separate Microsoft password).
   * Checks if **"Only allow Windows Hello sign-in"** (`DevicePasswordLessBuildVersion = 2`) is ON, and warns you if clearing your PIN will hide the Password box and require internet to sign back in.
4. **Restore Point & Backup Check (Gate 4):** Turns on System Protection on `C:\`, creates and verifies a Restore Point (`Before Hyper-V VBS Disable Script v2`), checks Windows Recovery (`WinRE`), and saves BCD + Registry backups in `C:\DGLogs\`.
5. **BitLocker Check (Gate 5):** Pauses BitLocker for 2 reboots and checks that it really paused before continuing.

### ⚡ Smart Features in `Safe v2` & `Undo v2`
* **Single-letter choices (`Y` / `N` / `U`):** You must press `Y`, `N`, or `U`. Pressing blank `Enter` will not accidentally skip or confirm anything.
* **Keeps laptop keys working:** Does **not** disable normal laptop apps for Fn keys, fans, or keyboard lights (`MyASUS`, `ArmouryCrate`, `LenovoVantage`, `MSICenter`, `AcerCareCenter`).
* **Fixes Windows 11 24H2 bugs:** Fixes DISM `Error 87` (by not using `/LimitAccess` when disabling), turns off `vsmlaunchtype`, and disables `WindowsHello` / `SystemGuard` VBS locks when present while keeping `DeviceGuard` keys at `0` so VBS stays off.
* **Asks before Step 6 (`SecConfig.efi`):** Always asks `[Y] Yes` or `[N] Skip` before touching UEFI opt-out (which can clear your PIN).
* **Pre-reboot `[U]` Undo:** Lets you press `U` at the very end to undo everything before rebooting so your PIN is never lost.

---

## 💻 Which Laptops Work

![Compatibility Overview](assets/compatibility-banner.svg)

| Windows Version | Status | Notes |
| :--- | :---: | :--- |
| **Windows 11 26H2** | **Supported** | Works with 24H2+ VBS settings |
| **Windows 11 24H2** | **Tested** | Fixes DISM Error 87 and `WindowsHello` VBS lock |
| **Windows 11 23H2 / 22H2** | **Supported** | Full safety checks included |
| **Windows 10 (64-bit)** | **Supported** | Works normally |

### ✅ Personal x86 Laptops (Works on All Brands)
This script works on **personal Intel or AMD laptops** from **HP, Lenovo, Dell, ASUS, Acer, MSI, Razer, and Intel Surface** when you do these 4 simple steps:
1. Turn **ON** `Intel VT-x` or `AMD SVM` in BIOS.
2. If your personal laptop came with **HP Wolf Security / Sure Click** or **Acer ProShield**, uninstall it from **Settings → Apps** and restart first *(leave normal apps like MyASUS, Armoury Crate, Lenovo Vantage, and MSI Center alone)*.
3. Check that you know your real **account password** (not just PIN).
4. Run `Disable_HyperV_VBS_Safe_v2.ps1`, restart, check **`msinfo32`**, and run `Resume-BitLocker -MountPoint "C:"` if BitLocker is used.

### 🚫 Laptops Where It Will NOT Work (Even If You Know the Password)
*(Note: The brands below work fine on personal unlocked x86 laptops. It is only impossible on these 3 setups:)*

| Brand | Models / Setup | Why It Cannot Work |
| :--- | :--- | :--- |
| **All Brands (ARM64)** | **Snapdragon / Copilot+ PCs** *(Surface Pro X / Snapdragon Surface, ASUS Vivobook S 15 Snapdragon, Lenovo Yoga Slim 7x / ThinkPad T14s Gen 6 Snapdragon, HP OmniBook X / EliteBook Ultra Snapdragon, Dell XPS 13 / Inspiron 14 Snapdragon, Acer Swift 14 AI Snapdragon)* | Snapdragon CPUs do not have x86 `Intel VT-x` or `AMD-V` hardware for nested x86 VMs. |
| **Microsoft** | **Surface for Business** *(with **SEMM** or **Intune DFCI**)* | Enterprise firmware certificates lock UEFI and VBS below Windows. |
| **HP** | **HP ProBook / EliteBook / ZBook** *(with **HP Wolf Security**, **HP Sure Start / BIOS password**, or company MDM)* | Firmware locks or company controls block changes. *(Personal HP units work after unlocking BIOS and uninstalling HP Wolf Security via Settings → Apps.)* |
| **Lenovo** | **Lenovo ThinkPad / ThinkBook** *(with **ThinkShield** company policies or **BIOS Supervisor Password**)* | BIOS/company locks stop local changes. *(Personal IdeaPad / Legion laptops work.)* |
| **Dell** | **Dell Latitude / Precision** *(with **SafeBIOS / ControlVault**, **Trusted Device**, or company GPO/Intune)* | Company agents and hardware locks turn VBS back on. |
| **Acer** | **Acer TravelMate** *(with **Acer ProShield**, company MDM, or BIOS password)* | Company policies and BIOS locks block changes. |
| **Any Brand (Old / Cloud)** | Very old **Atom / Celeron / Pentium** without VT-x + EPT, or **Cloud VMs / VDI** | Missing CPU features or cloud host blocks nested virtualization. |

---

## ⚠️ Warning and Danger Rules

![Critical Danger and Lockout Warning](assets/danger-warning.svg)

> [!TIP]
> **Simple Checklist Before You Start:** Turn on `VT-x`/`SVM` in BIOS → Test your real password at `account.microsoft.com` and with `Win + L` → Plug in your charger → Save your BitLocker 48-digit key.

### 🎨 Script Warning Colors
When you run `Disable_HyperV_VBS_Safe_v2`, the text colors show how serious a message is:

| Color | Meaning | Examples |
| :--- | :--- | :--- |
| **`Red`** | **Danger / High Risk / Error** | Managed/OEM security found, Offline lockout warning (`Hello-only`), Restore point failed, PIN wipe warning |
| **`Yellow`** | **Caution / Question Prompt** | Charger check, Password check, BitLocker pause prompt, Step 6 & Reboot prompts |
| **`Green`** | **Safe / Done** | Step passed, Backup saved, Cancelled safely with no changes |
| **`Cyan`** | **Section Title / Tip** | Step names, Settings paths, Recovery commands |
| **`White` / `Gray`** | **Info** | Status details and log info |

> [!CAUTION]
> ### 1. PIN, Password & No-Internet Lockout Risk
> Running Step 6 (`SecConfig.efi`) can **clear your Windows Hello PIN and Fingerprint**.
> * **Know your real password:** If you log in with a `@gmail.com` / `@outlook.com` / `@hotmail.com` Microsoft account, test your Microsoft password at `https://account.microsoft.com` first (your Microsoft password is NOT your Google/Gmail password).
> * **Turn off "Passwordless account"** at `https://account.microsoft.com/security` before running Step 6.
> * **No-internet trap:** If **Settings → Accounts → Sign-in options → Additional settings → *"For improved security, only allow Windows Hello sign-in for Microsoft accounts on this device"*** is **ON**, clearing your PIN hides the Password button on the login screen. You will **need internet** at `"Set up my PIN"` to get back in. Turn that toggle **OFF** first if you might not have internet after rebooting.

> [!WARNING]
> ### 2. Work Laptops & OEM Security Apps (HP Wolf Security, etc.)
> * Do **NOT** run this on a company or school laptop without asking IT.
> * Scripts cannot safely force-stop tamper-protected security suites (**HP Wolf Security / Sure Run**, **ThinkShield**, **Dell SafeBIOS / ControlVault**, **Acer ProShield**). On a personal laptop, uninstall HP Wolf Security or Acer ProShield cleanly from **Settings → Apps** and restart first.

> [!IMPORTANT]
> ### 3. BitLocker / Device Encryption
> * Save your **48-digit BitLocker recovery key** from `https://account.microsoft.com/devices/recoverykey` before starting.
> * After you reboot and confirm **`msinfo32`** shows `Virtualization-based security: Not enabled`, open **Admin PowerShell** and run:
>   ```powershell
>   Resume-BitLocker -MountPoint "C:"
>   ```
>   This locks BitLocker cleanly to your new settings right away instead of waiting for reboot #3.

> [!CAUTION]
> ### 4. Never Delete Signed Windows System Files
> Do **not** delete `C:\Windows\System32\CodeIntegrity\VbsSiPolicy.p7b` or `driversipolicy.p7b`. Deleting them on Windows 11 24H2 can stop Windows from booting.

> [!IMPORTANT]
> ### 5. Keep Your Charger Plugged In
> Never turn off or unplug the laptop during reboot or UEFI/TPM prompts.

---

## 🛠️ How to Use

### 🔻 Step-by-Step: Turn Off Hyper-V & VBS (`Safe v2`)
1. Open **PowerShell as Administrator** (Right-click Start → *Terminal (Admin)* or *PowerShell (Admin)*).
2. Run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\Disable_HyperV_VBS_Safe_v2.ps1
   ```
3. Answer each question using **`Y`** (Yes) or **`N`** (No). At the very end, press **`U`** to undo before rebooting, **`Y`** to reboot now, or **`N`** to reboot later.
4. **If Step 6 runs and a screen asks on reboot:** Press **`F3`** (or **`Fn + F3`** / **`Windows Key`**).
5. **Check after reboot:** Press **`Win + R`**, type **`msinfo32`**, and check the bottom of **System Summary**:
   * **Virtualization-based security** should say **`Not enabled`**.
   * **"A hypervisor has been detected"** should be **gone**.
   * If BitLocker is used, run `Resume-BitLocker -MountPoint "C:"` in Admin PowerShell.

### 🔄 How to Undo (`Undo v2`)
* **Before rebooting:** Press **`U`** at the end of `Disable_HyperV_VBS_Safe_v2.ps1`, or run `.\Undo_HyperV_VBS_Safe_v2.ps1` (keeps your PIN safe).
* **After logging in:** Run `.\Undo_HyperV_VBS_Safe_v2.ps1` as Admin to restore BCD, Registry backups, Fast Startup, BitLocker, and virtualization features.

### 🔺 How to Turn Everything Back On (`Enable`)
Run in **PowerShell as Administrator**:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\Enable_HyperV_VBS_Final.ps1
```

> [!TIP]
> **Using `.txt` files:** You cannot run `.\file.txt` directly. Open **PowerShell as Administrator** first and run:
> ```powershell
> Get-Content -Raw .\Disable_HyperV_VBS_Safe_v2.txt | Invoke-Expression
> ```
> Or with flags: `& ([scriptblock]::Create((Get-Content -Raw .\Disable_HyperV_VBS_Safe_v2.txt))) -IncludeUefiOptOut`

---

## 💻 Laptop Brand Tips

* **ASUS (VivoBook, ZenBook, ROG, TUF):** Press **`Windows Key`** or **`Fn + F3`** on the boot prompt (`F3` alone often controls volume). BIOS: **`F2`** → **`F7`** → *Advanced → CPU Configuration* → turn on **SVM Mode** (AMD) or **Intel Virtualization Technology** (Intel) → **`F10`**.
* **Lenovo (IdeaPad, ThinkPad, Yoga):** BIOS: **`F2`** / **`Fn + F2`** or **Novo button** (IdeaPad), **`Enter` → `F1`** (ThinkPad). Turn on **Intel Virtualization Technology** or **AMD V / SVM**.
* **HP (ProBook, EliteBook, Pavilion, Victus):** Boot Menu: **`Esc` → `F9`**; BIOS: **`Esc` → `F10`**. Note: if an HP BIOS password is set, removing the CMOS battery will not clear it.
* **Dell (Latitude, Inspiron, XPS):** BIOS: **`F2`**; Boot Menu: **`F12`**.

---

## 🔄 Emergency Recovery

![Emergency Rollback and WinRE Recovery](assets/recovery-banner.svg)

> [!NOTE]
> If `SecConfig.efi` already cleared your PIN during a reboot, System Restore or CMD rollback restores your system settings **but cannot bring back the old PIN or bypass a forgotten password**. You still need your real password to sign in.

### Method 1: System Restore
1. On the login screen, hold **`Shift`** and click **Power → Restart**.
2. Go to **Troubleshoot → Advanced options → System Restore**.
3. Pick **`Before Hyper-V VBS Disable Script v2`** and follow the steps.

### Method 2: Restore Backups in Recovery Command Prompt
*(Tip: If Recovery CMD uses a UK keyboard without `\`, `cd` into `DGLogs` one step at a time and press **`Tab`** to fill in filenames.)*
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
*(If Windows is on `D:` in Recovery Mode, type `D:` first instead of `C:`.)*

---

## 📝 Logs & Backups

Everything is saved in **`C:\DGLogs\`**:
* **Disable v2 Log:** `C:\DGLogs\Disable_HyperV_VBS_v2_Log_<timestamp>.txt`
* **Undo v2 Log:** `C:\DGLogs\Undo_HyperV_VBS_Log_<timestamp>.txt`
* **Enable Log:** `C:\DGLogs\Enable_HyperV_VBS_Log.txt`
* **BCD Backups:** `C:\DGLogs\BCD_Backup_<timestamp>.bcd`
* **Registry Backups:** `C:\DGLogs\RegBackup_DeviceGuard_<timestamp>.reg`, `RegBackup_Lsa_<timestamp>.reg`, `RegBackup_DeviceGuardPolicy_<timestamp>.reg`

---

## ⚖️ Disclaimer

This tool is provided **AS IS**, with no warranty, for developers, IT learners, and lab users who need **Intel VT-x / AMD SVM** for tools like **EVE-NG, VMware, GNS3, or VirtualBox**.

* Turning off VBS, Memory Integrity, Credential Guard, and Windows Hello Enhanced Sign-in Security **lowers Windows kernel and login protection**.
* You can turn protection back on anytime with the Undo or Enable scripts.
* Changing boot settings, BitLocker, and registry keys carries risk—always confirm your real password, save your BitLocker key, and keep backups first. You run these scripts at your own risk.
