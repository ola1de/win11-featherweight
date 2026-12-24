# Windows 11 Featherweight - shrink a small-storage Windows 11 in place
# Built by Omotoso Omotayo Olawande - github.com/ola1de
# For Coffee (BTC): bc1qylg5s8eta989ltn6ggyvrqfk0ptjztv3h5q3ty
#
# Modes (chosen in the window): 1 Analyze only | 2 Safe shrink | 3 Deep shrink
# Never touches Documents/Downloads/Desktop files or installed programs.
# Never removes Defender, Edge, Microsoft Store or Windows Update.
param([string]$Mode = "Menu")

$ErrorActionPreference = "Continue"

# Relaunch in 64-bit PowerShell if started in 32-bit (pnputil/DISM lesson).
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
    $ps64 = Join-Path $env:SystemRoot "Sysnative\WindowsPowerShell\v1.0\powershell.exe"
    if (Test-Path $ps64) {
        Write-Host "Restarting in 64-bit PowerShell..."
        & $ps64 -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Mode $Mode
        exit $LASTEXITCODE
    }
}
$script:SysDir = Join-Path $env:SystemRoot "System32"
$sysnativeDir = Join-Path $env:SystemRoot "Sysnative"
if (Test-Path (Join-Path $sysnativeDir "dism.exe")) { $script:SysDir = $sysnativeDir }
$script:Dism = Join-Path $script:SysDir "dism.exe"
$script:Compact = Join-Path $script:SysDir "compact.exe"
$script:PowerCfg = Join-Path $script:SysDir "powercfg.exe"
$script:VssAdmin = Join-Path $script:SysDir "vssadmin.exe"

$script:LogDir = Join-Path $env:ProgramData "Win11Featherweight"
New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null
$script:LogFile = Join-Path $script:LogDir "featherweight-log.txt"
$script:Desktop = [Environment]::GetFolderPath("Desktop")
if (-not $script:Desktop) { $script:Desktop = Join-Path $env:USERPROFILE "Desktop" }
$script:DesktopLog = Join-Path $script:Desktop "Win11-Featherweight-Log.txt"

function Log($msg) {
    Write-Host $msg
    Add-Content -Path $script:LogFile -Value ("[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg) -Encoding UTF8 -ErrorAction SilentlyContinue
}
function Copy-Log { try { Copy-Item $script:LogFile $script:DesktopLog -Force -ErrorAction Stop } catch { } }
function Get-FreeMB { try { return [math]::Round((Get-PSDrive C).Free / 1MB) } catch { return -1 } }
function Get-FileMB($path) {
    try { if (Test-Path $path) { return [math]::Round((Get-Item $path -Force).Length / 1MB) } } catch { }
    return 0
}
function Get-FolderMB($path) {
    try {
        if (-not (Test-Path $path)) { return 0 }
        $sum = (Get-ChildItem $path -Recurse -Force -File -ErrorAction SilentlyContinue |
                Measure-Object Length -Sum).Sum
        if ($sum) { return [math]::Round($sum / 1MB) }
    } catch { }
    return 0
}
function Run-Tool($exe, $arguments, $label) {
    Log ("Running: {0} {1}" -f (Split-Path $exe -Leaf), $arguments)
    $out = & $exe $arguments.Split(" ") 2>&1 | Out-String
    Log ("{0} exit code: {1}" -f $label, $LASTEXITCODE)
    if ($out) {
        foreach ($line in ($out -split "`r?`n")) {
            if ($line.Trim()) { Log ("  " + $line.Trim()) }
        }
    }
    return $LASTEXITCODE
}

function Write-Analysis {
    Log ""
    Log "----- ANALYSIS (nothing changed by this section) -----"
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        Log ("Windows: {0} build {1}" -f $os.Caption, $os.BuildNumber)
        $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
        Log ("Drive C: {0} MB total, {1} MB free" -f [math]::Round($disk.Size/1MB), [math]::Round($disk.FreeSpace/1MB))
    } catch { }
    Log ("hiberfil.sys: {0} MB | pagefile.sys: {1} MB | swapfile.sys: {2} MB" -f `
        (Get-FileMB "C:\hiberfil.sys"), (Get-FileMB "C:\pagefile.sys"), (Get-FileMB "C:\swapfile.sys"))
    if (Test-Path "C:\Windows.old") { Log ("Windows.old folder: {0} MB (Deep shrink can remove it; rollback to the old Windows is then gone)" -f (Get-FolderMB "C:\Windows.old")) }
    Run-Tool $script:Dism "/Online /Get-ReservedStorageState" "Reserved storage state" | Out-Null
    Run-Tool $script:Compact "/compactos:query" "CompactOS state" | Out-Null
    Run-Tool $script:VssAdmin "list shadowstorage" "Shadow storage" | Out-Null
    Log "Component store (WinSxS) analysis - this can take a minute..."
    Run-Tool $script:Dism "/Online /Cleanup-Image /AnalyzeComponentStore" "Component store" | Out-Null
    Log "Biggest program folders (report only, never deleted by this tool):"
    $folders = @()
    foreach ($root in @("C:\Program Files", "C:\Program Files (x86)")) {
        if (Test-Path $root) {
            foreach ($d in (Get-ChildItem $root -Directory -ErrorAction SilentlyContinue)) {
                $folders += [pscustomobject]@{ Name = $d.FullName; MB = (Get-FolderMB $d.FullName) }
            }
        }
    }
    foreach ($f in ($folders | Sort-Object MB -Descending | Select-Object -First 12)) {
        Log ("  {0} MB  {1}" -f $f.MB, $f.Name)
    }
    Log "Your folders (report only):"
    foreach ($name in @("Desktop", "Documents", "Downloads", "Pictures", "Videos", "Music")) {
        $p = Join-Path $env:USERPROFILE $name
        Log ("  {0} MB  {1}" -f (Get-FolderMB $p), $p)
    }
    Log "----- END ANALYSIS -----"
}

function Clear-SafeCaches {
    Log "Clearing safe caches (temp, Recycle Bin, Windows Update cache, dumps)..."
    foreach ($dir in @($env:TEMP, (Join-Path $env:SystemRoot "Temp"),
                       (Join-Path $env:SystemRoot "Minidump"),
                       (Join-Path $env:LOCALAPPDATA "Microsoft\Windows\INetCache"),
                       (Join-Path $env:LOCALAPPDATA "CrashDumps"))) {
        if ($dir -and (Test-Path $dir)) {
            Get-ChildItem $dir -Recurse -Force -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    $memDump = Join-Path $env:SystemRoot "MEMORY.DMP"
    if (Test-Path $memDump) { Remove-Item $memDump -Force -ErrorAction SilentlyContinue }
    try { Clear-RecycleBin -DriveLetter C -Force -ErrorAction Stop; Log "- Recycle Bin emptied." } catch { }
    try {
        Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
        Stop-Service DoSvc -Force -ErrorAction SilentlyContinue
        foreach ($dl in @((Join-Path $env:SystemRoot "SoftwareDistribution\Download"),
                          (Join-Path $env:SystemRoot "SoftwareDistribution\DeliveryOptimization"))) {
            if (Test-Path $dl) {
                Get-ChildItem $dl -Recurse -Force -ErrorAction SilentlyContinue |
                    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        Start-Service wuauserv -ErrorAction SilentlyContinue
        Log "- Windows Update / Delivery Optimization caches cleared."
    } catch { }
}

function Remove-BloatApps($deep) {
    $apps = @(
        "MicrosoftTeams", "MSTeams", "Microsoft.Copilot", "Clipchamp.Clipchamp",
        "Microsoft.BingNews", "Microsoft.BingWeather", "Microsoft.GetHelp",
        "Microsoft.Getstarted", "Microsoft.MicrosoftSolitaireCollection",
        "Microsoft.XboxApp", "Microsoft.GamingApp", "Microsoft.XboxGamingOverlay",
        "Microsoft.People", "Microsoft.WindowsMaps", "Microsoft.YourPhone",
        "Microsoft.Todos", "Microsoft.PowerAutomateDesktop",
        "Microsoft.549981C3F5F10", "Microsoft.MicrosoftOfficeHub",
        "Microsoft.OneConnect", "Microsoft.WindowsFeedbackHub",
        "Microsoft.MixedReality.Portal", "Microsoft.SkypeApp",
        "Microsoft.Microsoft3DViewer", "Microsoft.Print3D", "Microsoft.Wallet",
        "SpotifyAB.SpotifyMusic", "Disney.37853FC22B2CE", "AmazonVideo.PrimeVideo",
        "BytedancePte.Ltd.TikTok", "Microsoft.BingSearch", "Microsoft.StartExperiencesApp"
    )
    if ($deep) { $apps += @("Microsoft.OutlookForWindows", "Microsoft.XboxIdentityProvider", "Microsoft.ZuneMusic", "Microsoft.ZuneVideo") }
    Log "Removing bloat apps (they can be reinstalled from the Microsoft Store):"
    foreach ($name in $apps) {
        $pkgs = Get-AppxPackage -AllUsers -Name $name -ErrorAction SilentlyContinue
        foreach ($pkg in $pkgs) {
            try {
                Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop
                Log ("- Removed {0}" -f $name)
            } catch { Log ("- Could not remove {0}: {1}" -f $name, $_.Exception.Message) }
        }
        $prov = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -eq $name }
        foreach ($p in $prov) {
            try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null } catch { }
        }
    }
}

function Disable-BloatServices($deep) {
    $services = @("SysMain", "DiagTrack", "dmwappushservice", "RetailDemo", "Fax",
                  "MapsBroker", "WalletService", "XboxGipSvc", "XblAuthManager",
                  "XblGameSave", "XboxNetApiSvc", "PhoneSvc", "lfsvc",
                  "SensorService", "WMPNetworkSvc", "RemoteRegistry", "AJRouter")
    if ($deep) { $services += @("WSearch", "OneSyncSvc", "MessagingService", "PimIndexMaintenanceSvc") }
    Log "Disabling background services a small Chromebook does not need:"
    foreach ($svc in $services) {
        try {
            Stop-Service $svc -Force -ErrorAction SilentlyContinue
            Set-Service $svc -StartupType Disabled -ErrorAction Stop
            Log ("- Disabled {0}" -f $svc)
        } catch { }
    }
    if ($deep) {
        # Search index can be hundreds of MB; deleting it makes file search slower.
        $indexDir = Join-Path $env:ProgramData "Microsoft\Search\Data"
        if (Test-Path $indexDir) {
            Remove-Item $indexDir -Recurse -Force -ErrorAction SilentlyContinue
            Log "- Windows Search index removed (search will be slower; re-enable WSearch to rebuild it)."
        }
    }
}

function Remove-OptionalFeatures($deep) {
    Log "Removing optional Windows features this machine does not need..."
    foreach ($feature in @("Printing-XPSServices-Features", "FaxServicesClientPackage",
                           "WorkFolders-Client", "SMB1Protocol", "TelnetClient",
                           "TFTP", "SimpleTCP", "WindowsMediaPlayer")) {
        Run-Tool $script:Dism "/Online /Disable-Feature /FeatureName:$feature /NoRestart" $feature | Out-Null
    }
    $patterns = @("*StepsRecorder*", "*MathRecognizer*", "*InternetExplorer*")
    if ($deep) { $patterns += @("*Handwriting*", "*Speech*", "*OCR*", "*TextToSpeech*") }
    try {
        $caps = Get-WindowsCapability -Online -ErrorAction Stop |
                Where-Object { $_.State -eq "Installed" }
        foreach ($cap in $caps) {
            foreach ($pat in $patterns) {
                if ($cap.Name -like $pat) {
                    Log ("- Removing capability {0}" -f $cap.Name)
                    try { Remove-WindowsCapability -Online -Name $cap.Name -ErrorAction Stop | Out-Null } catch { }
                    break
                }
            }
        }
    } catch { Log "Capability list could not be read (continuing)." }
}

function Set-LightTweaks {
    Log "Applying light tweaks (Copilot/widgets/transparency/Game DVR off)..."
    $tweaks = @(
        @("HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot", "TurnOffWindowsCopilot", 1),
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced", "TaskbarDa", 0),
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings", "IsDynamicSearchBoxEnabled", 0),
        @("HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "EnableTransparency", 0),
        @("HKCU:\System\GameConfigStore", "GameDVR_Enabled", 0),
        @("HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection", "AllowTelemetry", 1)
    )
    foreach ($t in $tweaks) {
        try {
            if (-not (Test-Path $t[0])) { New-Item -Path $t[0] -Force | Out-Null }
            Set-ItemProperty -Path $t[0] -Name $t[1] -Value $t[2] -Type DWord -ErrorAction Stop
        } catch { }
    }
}

function Invoke-Shrink($deep) {
    $before = Get-FreeMB
    Log ""
    Log ("Free space before shrink: {0} MB" -f $before)
    try {
        Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description "Before Win11 Featherweight" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
        Log "Restore point created."
    } catch { Log "Restore point could not be created (continuing)." }

    Log "Step 1: hibernation off, reserved storage off, pagefile capped, restore storage capped..."
    & $script:PowerCfg /hibernate off 2>&1 | Out-Null
    Log "- Hibernation off."
    Run-Tool $script:Dism "/Online /Set-ReservedStorageState /State:Disabled" "Reserved storage off" | Out-Null
    Log "  (Reserved storage is the ~7 GB Windows holds back for updates. Feature updates may later ask for a USB stick as temporary space.)"
    try {
        $cs = Get-CimInstance Win32_ComputerSystem
        if ($cs.AutomaticManagedPagefile) {
            Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false } -ErrorAction Stop
        }
        $pf = Get-CimInstance Win32_PageFileSetting -ErrorAction SilentlyContinue |
              Where-Object { $_.Name -like "C:*" } | Select-Object -First 1
        if ($pf) {
            Set-CimInstance -InputObject $pf -Property @{ InitialSize = 1024; MaximumSize = 2048 } -ErrorAction Stop
        } else {
            New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = "C:\pagefile.sys"; InitialSize = 1024; MaximumSize = 2048 } -ErrorAction Stop | Out-Null
        }
        Log "- Pagefile capped at 1-2 GB (takes effect after restart)."
    } catch { Log ("- Pagefile could not be capped: {0}" -f $_.Exception.Message) }
    Run-Tool $script:VssAdmin "Resize ShadowStorage /For=C: /On=C: /MaxSize=1GB" "Restore storage cap" | Out-Null

    Log "Step 2: caches, bloat apps, services, optional features..."
    Clear-SafeCaches
    Remove-BloatApps $deep
    Disable-BloatServices $deep
    Remove-OptionalFeatures $deep
    Set-LightTweaks

    if ($deep) {
        Log "Deep extras: OneDrive removal and Windows.old removal..."
        $oneDriveSetup = Join-Path $env:SystemRoot "SysWOW64\OneDriveSetup.exe"
        if (-not (Test-Path $oneDriveSetup)) { $oneDriveSetup = Join-Path $env:SystemRoot "System32\OneDriveSetup.exe" }
        if (Test-Path $oneDriveSetup) {
            Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
            & $oneDriveSetup /uninstall 2>&1 | Out-Null
            Log "- OneDrive uninstalled (your OneDrive files in the cloud are untouched; reinstall any time)."
        }
        if (Test-Path "C:\Windows.old") {
            Log "- Removing C:\Windows.old (rollback to the previous Windows is gone after this)..."
            & (Join-Path $script:SysDir "takeown.exe") /F "C:\Windows.old" /R /D Y 2>&1 | Out-Null
            & (Join-Path $script:SysDir "icacls.exe") "C:\Windows.old" /grant "*S-1-5-32-544:F" /T /C /Q 2>&1 | Out-Null
            Remove-Item "C:\Windows.old" -Recurse -Force -ErrorAction SilentlyContinue
            if (Test-Path "C:\Windows.old") { Log "  Windows.old could not be fully removed; Disk Cleanup > Clean up system files can finish it." }
            else { Log "  Windows.old removed." }
        }
    }

    Log "Step 3: component store cleanup (this is the slow part - plug in the charger, do not close this window)..."
    Run-Tool $script:Dism "/Online /Cleanup-Image /StartComponentCleanup /ResetBase" "Component cleanup" | Out-Null
    Log "  (ResetBase means already-installed updates can no longer be uninstalled. Future updates still work.)"

    Log "Step 4: CompactOS - compressing Windows itself (also slow, charger plugged in)..."
    Run-Tool $script:Compact "/compactos:always" "CompactOS" | Out-Null
    Log "  (Reversible any time with: compact /compactos:never)"

    Clear-SafeCaches
    $after = Get-FreeMB
    Log ""
    Log ("Free space after shrink: {0} MB" -f $after)
    if ($before -ge 0 -and $after -gt $before) {
        Log ("TOTAL FREED THIS RUN: about {0} MB ({1} GB). Pagefile and some removals finish after the restart, so check again then." -f ($after - $before), [math]::Round(($after - $before) / 1024, 1))
    } else {
        Log "Free space did not grow this run - some steps finish after the restart. Check the log above for failures and send it to Muse."
    }
}

# ---------- main ----------
Log ""
Log "============================================================"
Log ("Windows 11 Featherweight - {0}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"))
Log "Built by Omotoso Omotayo Olawande - github.com/ola1de"
Log "============================================================"
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Log "Run this as administrator: right-click the exe and choose Run as administrator."
    Copy-Log
    try { Read-Host "Press Enter to close" | Out-Null } catch { }
    exit 30
}

$choice = $Mode
if ($choice -eq "Menu") {
    Write-Host ""
    Write-Host "What do you want to do?"
    Write-Host "  1  Analyze only (changes nothing, writes a report to your Desktop)"
    Write-Host "  2  Safe shrink (recommended: reserved storage, CompactOS, cleanup, bloat apps/services)"
    Write-Host "  3  Deep shrink (safe shrink + OneDrive/new Outlook removal, Windows.old, search index)"
    Write-Host ""
    $choice = Read-Host "Type 1, 2 or 3 and press Enter"
}
if ($choice -notin @("1", "2", "3", "Analyze", "Safe", "Deep")) {
    Log "No valid choice made. Nothing was changed."
    Copy-Log
    try { Read-Host "Press Enter to close" | Out-Null } catch { }
    exit 0
}
$deep = ($choice -eq "3" -or $choice -eq "Deep")
if ($deep) {
    Write-Host ""
    Write-Host "Deep shrink also removes OneDrive and new Outlook, deletes C:\Windows.old"
    Write-Host "(no rollback to the old Windows), and removes the search index."
    $confirm = Read-Host "Type DEEP and press Enter to continue (anything else cancels)"
    if ($confirm -ne "DEEP") {
        Log "Deep shrink cancelled. Nothing was changed."
        Copy-Log
        try { Read-Host "Press Enter to close" | Out-Null } catch { }
        exit 0
    }
}

Write-Analysis
if ($choice -eq "1" -or $choice -eq "Analyze") {
    Log ""
    Log "Analyze only - nothing was changed. Send Win11-Featherweight-Log.txt from your Desktop to Muse for the exact plan."
    Copy-Log
    try { Read-Host "Press Enter to close" | Out-Null } catch { }
    exit 0
}

Invoke-Shrink $deep
Log ""
Log "Log saved to your Desktop: Win11-Featherweight-Log.txt"
Log "Built by Omotoso Omotayo Olawande - github.com/ola1de"
Log "For Coffee (BTC): bc1qylg5s8eta989ltn6ggyvrqfk0ptjztv3h5q3ty"
Copy-Log
$a = ""
try { $a = Read-Host "Restart now to finish? Type Y and press Enter (anything else = later)" } catch { }
if ($a -match "^[Yy]") {
    Log "Restarting now..."
    Copy-Log
    Restart-Computer -Force
    Start-Sleep -Seconds 30
}
exit 0
