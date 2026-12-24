# Win11 Featherweight — shrink Windows 11 in place on small-storage PCs


![Win11 Featherweight](docs/cover.png)
**One-click tool that makes a cramped Windows 11 dramatically smaller — without
reinstalling, and without touching your files or programs.** Built for machines like
a Dell Chromebook 3100 running Windows 11 on **16 GB** of storage, where Windows
itself leaves almost no room for anything else.

No risky "tiny Windows" ISO from the internet: this shrinks the Windows you already
have, so your programs, settings and drivers (including a fixed audio driver) stay
exactly as they are.

---

## ⬇️ Download

### [⬇️ Download Win11-Featherweight-OneClick.exe](https://github.com/ola1de/win11-featherweight/raw/main/release/Win11-Featherweight-OneClick.exe)

- **Size:** 149 KB — one single `.exe`, nothing else to download
- **SHA-256:** `108de3fb954493d61d5499a4a9a9451c4da2053f9527b3b98f447c79cf7bb52c`
- **Release notes:** https://github.com/ola1de/win11-featherweight/releases/tag/v1.0
- **Requires:** Windows 11 (64-bit), administrator rights, charger plugged in for the shrink modes

Verify the download in PowerShell (optional):

```powershell
Get-FileHash .\Win11-Featherweight-OneClick.exe -Algorithm SHA256
```

---

## How to use

1. Copy the `.exe` to the PC, double-click it, click **Yes**, then **Install**.
   A black window opens with three choices:
2. **1 — Analyze only.** Changes nothing. Writes a report to your Desktop: free space,
   pagefile and hibernation sizes, reserved storage, biggest program folders, and
   your own folder sizes. Start here if you want to see where the space is hiding.
3. **2 — Safe shrink (recommended).** Does everything in the table below and reports
   exactly how many MB it freed. Plug in the charger — component cleanup and
   compression take a while on a small CPU.
4. **3 — Deep shrink.** Safe shrink plus OneDrive and new Outlook removal,
   `Windows.old` deletion, search-index removal, and speech/handwriting/OCR removal.
   You must type `DEEP` to confirm.

Either way, a log lands on your Desktop: `Win11-Featherweight-Log.txt`.

---

## Where the space comes from

| Win | What happens | Typical saving |
|---|---|---|
| Reserved storage off | Windows holds back roughly **7 GB** for updates — nearly half of a 16 GB drive. Turning it off reclaims it. | ~7 GB |
| CompactOS | Compresses Windows' own binaries transparently. Fully reversible. | 2–6 GB |
| Component cleanup | DISM cleanup with ResetBase removes superseded update components. | varies |
| Hibernation file | Removed (hibernation off). | 1–2 GB |
| Pagefile cap | Capped at 1–2 GB instead of growing unchecked. | varies |
| Restore-point storage | Capped at 1 GB. | varies |
| Bloat apps | Teams, Copilot, Clipchamp, News, Xbox, Solitaire and similar pre-installed apps removed (including provisioned copies, so they do not return for new users). | varies |
| Bloat services | Unneeded background services disabled. | — |
| Optional features | XPS, Fax, Windows Media Player and similar capabilities removed. | varies |
| Caches | Temp files, Recycle Bin, Windows Update download cache cleared. | varies |

**Never touched:** your Documents, Downloads, Desktop and other files; your installed
programs; Microsoft Defender; Microsoft Edge; Microsoft Store; Windows Update;
and your device drivers.

## Honest trade-offs

- **Reserved storage off:** a future Windows feature update may ask for a USB stick
  as temporary space. That is the whole trade-off, and it is worth ~7 GB on a 16 GB drive.
- **Hibernation off:** no hibernate option until you turn it back on
  (`powercfg /hibernate on` in an administrator terminal). Sleep still works.
- **CompactOS:** Windows binaries are compressed; on a slow eMMC this is normally
  neutral-to-faster, and it can be undone with `compact /CompactOS:never`.
- **Deep shrink** deletes `Windows.old`, so rolling back to the previous Windows
  version is no longer possible, and removes OneDrive/new Outlook and the search
  index. That is why it asks you to type `DEEP`.
- Removed bloat apps can be reinstalled from the Microsoft Store if you ever want one back.

## Why not a "tiny Windows" ISO?

A tiny11-style reinstall can get Windows itself down to roughly 9–12 GB installed,
but it **wipes the machine** — drivers and fixes must be redone — and the aggressive
variants remove Defender, Windows Update and servicing, so updates and adding
features break. Shrink first, measure, and only consider an ISO if it is still not
enough. If you do, build it from an official Microsoft ISO, never a random
"lite Windows" download.

Companion tools for the same machine:

- [Dell Chromebook 3100 Audio Fix](https://github.com/ola1de/dell-chromebook-3100-audio-fix) — free one-click sound driver fix
- [VLC Lite for Windows](https://github.com/ola1de/vlc-lite-windows) — VLC at about a third of the size

---

## Repository layout

```
├── README.md                            ← you are here
├── LICENSE                              ← MIT
├── src/
│   ├── Featherweight.ps1                ← analyze / safe / deep shrink logic
│   ├── Win11-Featherweight.nsi          ← NSIS installer script
│   └── README.txt                       ← notes bundled in the .exe
└── release/
    ├── Win11-Featherweight-OneClick.exe ← the download
    └── SHA256SUMS.txt
```

## Credits

- **Built by Omotoso Omotayo Olawande — [github.com/ola1de](https://github.com/ola1de)**

If this saved your small-storage PC, a coffee is appreciated ☕

- **BTC:** `bc1qylg5s8eta989ltn6ggyvrqfk0ptjztv3h5q3ty`
- **ETH / BNB:** `0x158Fe4B4e1d0F456586fcFE4D2F1a7e64aF50185`
