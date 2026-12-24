Windows 11 Featherweight - shrink a small-storage Windows 11 in place
24 Dec 2026, for the Dell Chromebook 3100 (16GB / 4GB RAM)

Built by Omotoso Omotayo Olawande - github.com/ola1de
For Coffee (BTC): bc1qylg5s8eta989ltn6ggyvrqfk0ptjztv3h5q3ty

THREE CHOICES IN THE WINDOW
1. Analyze only - changes nothing. Reports free space, hibernation/pagefile
   sizes, reserved storage, CompactOS state, component store, biggest
   program folders and your folder sizes. Log goes to your Desktop.
2. Safe shrink (recommended) - hibernation off; reserved storage off
   (the ~7GB Windows holds back for updates; feature updates may later ask
   for a USB stick as temporary space); pagefile capped at 1-2GB; restore
   storage capped at 1GB; temp/Recycle Bin/Windows Update caches cleared;
   bloat apps removed (Teams, Copilot, Clipchamp, News, Xbox, Solitaire
   and friends - reinstallable from the Store); background services a small
   Chromebook does not need disabled; XPS/Fax/legacy Media Player and a few
   capabilities removed; component store cleanup with ResetBase (installed
   updates can no longer be uninstalled, future updates still work);
   CompactOS compression of Windows itself (reversible:
   compact /compactos:never).
3. Deep shrink - everything above, plus OneDrive and new Outlook removal,
   C:\Windows.old deletion (no rollback), search index removal (slower
   file search), speech/handwriting/OCR capability removal.
   Requires typing DEEP to confirm.

NEVER TOUCHED
Your Documents/Downloads/Desktop files, installed programs, Defender,
Microsoft Edge, Microsoft Store, Windows Update, and the audio drivers.
Plug in the charger for choices 2 and 3 - component cleanup and CompactOS
can take a long while on this CPU. Do not close the black window.

FEATHERWEIGHT ISO ALTERNATIVE
A tiny11-style reinstall can get Windows itself to roughly 9-12GB, but it
wipes the machine, the audio fix and drivers must be redone, and the
aggressive Core variants remove Defender/Windows Update/servicing so
updates and adding features break. Shrink in place first; only go ISO if
the result is still not enough, and build it from an official Microsoft
ISO - never download a pre-made "lite Windows" from a random site.

Log: Desktop\Win11-Featherweight-Log.txt
