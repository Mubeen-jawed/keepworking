# keepworking for Windows

A tray toggle that keeps your Windows laptop working with the lid closed, so Claude Code, Codex, scripts, builds, downloads and any other agent keep running.

A cup sits in the notification area next to Wi‑Fi, volume and Bluetooth. It steams while the PC keeps working with the lid closed. Click it for a small flyout with one switch:

- **On:** closing the lid doesn't sleep the PC, and idle sleep is blocked. Everything keeps running.
- **Off:** your normal lid and sleep settings apply.

Right-click the cup for **Start with Windows** and **Quit keepworking**.

## Install

Download and run **keepworking-setup.exe** (2 MB). It installs for your account only, so there's no administrator prompt. It adds a Start menu shortcut and turns on **Start with Windows**. Uninstall from **Settings › Apps** at any time. Uninstalling quits keepworking and puts your lid setting back first.

keepworking.exe itself is about 50 KB. It targets .NET Framework 4.8, which is built into every supported Windows 10 and 11, so there's nothing else to install.

Windows hides new tray icons in the overflow (the **^** arrow). Drag the cup from there onto the taskbar so it sits next to Bluetooth. On Windows 11 you can also turn it on under **Settings › Personalization › Taskbar › Other system tray icons**.

The installer isn't code-signed yet, so on a fresh download Windows SmartScreen shows "Windows protected your PC". Choose **More info › Run anyway**.

### Build it yourself

Needs the .NET SDK (`winget install Microsoft.DotNet.SDK.8`) and Inno Setup (`winget install JRSoftware.InnoSetup`).

```powershell
cd windows
.\build.ps1            # app + windows\dist\keepworking-setup.exe
.\build.ps1 -Website   # also copies the installer into website\public\downloads
```

`keepworking.exe --quit` quits a running copy and restores the original lid setting. The uninstaller uses it.

## How it works

No administrator rights are needed. Windows lets your account change the active power plan's settings.

Turning the switch on:

1. Saves the active power plan's **Lid close action** (battery and plugged in) to `%LOCALAPPDATA%\keepworking\state.json`.
2. Sets both to **Do nothing**, the same setting as **Control Panel › Power Options › Choose what closing the lid does**.
3. Holds an `ES_SYSTEM_REQUIRED` request, so the **Sleep after** idle timer can't sleep the PC either. The screen can still turn off.

Turning it off, or quitting, puts the saved lid action back and releases the request.

The switch shows the live setting. Every few seconds and after resume, keepworking checks it:

- If you switch power plans, the old plan gets its setting back and the new one is changed instead.
- If you change the lid action yourself in Settings or with `powercfg`, your change wins and the switch turns off.

The state is saved to disk. If keepworking crashes or the PC restarts while it's on, the lid stays set to **Do nothing**, and the next launch picks it up again.

## Limits

- Choosing **Sleep** from the Start menu, or pressing the power or sleep button, still sleeps the PC.
- Critical battery still hibernates or shuts down, to protect your battery.
- A laptop running in a closed bag gets hot. Keep it somewhere ventilated.
- On laptops with Modern Standby (`powercfg /a` lists **Standby (S0 Low Power Idle)**), it usually works, but some manufacturers' firmware behaves differently.
- Company-managed PCs can lock or override power settings with Group Policy.

## Uninstall

Use **Settings › Apps › keepworking › Uninstall**. It quits keepworking, restores your original lid setting, and removes the app, its settings and the startup entry.
