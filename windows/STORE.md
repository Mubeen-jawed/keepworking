# Publishing keepworking to the Microsoft Store

The Store build is an MSIX package (`windows\dist\keepworking.msix`, about 95 KB). Microsoft signs it after review, so it installs with no SmartScreen or "unknown publisher" warning. The direct installer (`keepworking-setup.exe`) keeps working alongside it.

## 1. Create your developer account (once)

1. Go to https://storedeveloper.microsoft.com and choose **Get started**. Sign in with a Microsoft account.
2. Choose **Individual** (or **Company** if you publish as a business; companies pay a one-time fee and need a business verification). Fill in the details and verify your identity.

## 2. Reserve the name

1. In [Partner Center](https://partner.microsoft.com/dashboard/apps-and-games/overview), choose **Apps and games › New product › MSIX or PWA app**.
2. Enter **keepworking** and choose **Reserve product name**.

## 3. Put your identity into the package

1. Open the app in Partner Center, then **Product management › Product identity**.
2. Copy three values into `windows\store\identity.json`:

| identity.json | Partner Center |
| --- | --- |
| `IdentityName` | Package/Identity/Name |
| `Publisher` | Package/Identity/Publisher (starts with `CN=`) |
| `PublisherDisplayName` | Package/Properties/PublisherDisplayName |

3. Build the package:

```powershell
cd windows
.\build-msix.ps1
```

For every update, raise `Version` in `identity.json` (for example `1.0.1.0`; the last number must stay 0) and build again.

## 4. Fill in the submission

In Partner Center choose **Start your submission**, then:

**Pricing and availability:** Free. All markets is fine.

**Properties:**
- Category: **Utilities + tools**
- Privacy policy: not required, since the app collects no data and doesn't use the internet. If Partner Center asks, link a page that says so.
- System requirements: keyboard and mouse.

**Age ratings:** answer the questionnaire. It has no user content, chat, purchases or location, so it comes out as 3+ / Everyone.

**Packages:** upload `windows\dist\keepworking.msix`. Device family: **Desktop** only.

**Store listings (English):**

- **Description:**

  > keepworking keeps your laptop running with the lid closed, so Claude Code, Codex and any other AI agent finish the job while your laptop is in your bag.
  >
  > It's a small cup next to the clock. Click it and flip the switch:
  > • On: closing the lid doesn't sleep your PC, and idle sleep is held off. Everything keeps running.
  > • Off: your normal lid and sleep settings apply again.
  >
  > No administrator rights needed. keepworking changes only your active power plan's "When I close the lid" setting, and puts your original setting back when you turn it off or quit.
  >
  > Before uninstalling, turn the switch off (or quit keepworking from its menu) so your PC sleeps normally again.
  >
  > Tip: a laptop running in a closed bag gets warm. Keep it somewhere ventilated.

- **What's new in this version:** First release.
- **Product features:** Keep working with the lid closed · One-click switch in the system tray · Restores your original setting when turned off · No admin rights needed · Starts with Windows (change it in Settings › Apps › Startup)
- **Screenshots:** at least one, 1366×768 or larger. Take a screenshot of your desktop with the cup's flyout open (click the cup, then press Win+Shift+S).
- **Search terms:** lid close, keep awake, prevent sleep, laptop, AI agent, Claude Code

**Submission options › Notes for certification** (paste this, it explains the restricted capability):

> keepworking is a desktop (full-trust) tray app. runFullTrust is needed for its notification-area icon and to call powrprof.dll (PowerWriteACValueIndex / PowerWriteDCValueIndex / PowerSetActiveScheme) to set the active power plan's lid-close action for the current user. To test: click the cup icon in the notification area and turn on "Keep running when lid is closed"; Control Panel › Power Options › "Choose what closing the lid does" then shows "Do nothing". Turning it off restores the previous value. No account or network access is needed.

Choose **Submit to the Store**. Certification usually takes 1–3 business days.

## 5. Point the website at the Store

When it's live, copy the Store link (it looks like `https://apps.microsoft.com/detail/9XXXXXXXXXXX`) into `storeUrl` in `website/app/downloads.ts`. The Windows button then opens the Store, and the hint keeps a link to the direct installer.

## How the Store build differs from the installer

- **Start with Windows** is a startup task declared in the package. It's on after the first launch; users change it in **Settings › Apps › Startup**, which the cup's **Start with Windows…** menu item opens.
- **Uninstalling can't restore the lid setting.** Store apps can't run anything on uninstall, so if someone uninstalls while the switch is on, the lid stays at "Do nothing". Quitting from the menu restores it, the first-run tip and the Store description say to turn it off first, and the fix is Control Panel › Power Options › Choose what closing the lid does. The direct installer's uninstaller does restore it.

## Testing the package on your PC

Turn on **Developer Mode** (Settings › Update & Security › For developers on Windows 10, Settings › System › For developers on Windows 11), then:

```powershell
.\build-msix.ps1 -Test     # registers it; open keepworking from Start
.\build-msix.ps1 -Remove   # removes the test copy
```
