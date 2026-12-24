#Requires -Version 5.1
<#
    WinCleaner settings module.

    Holds the list of Windows settings shown on the Settings tab and the
    apply / undo logic. Nothing here runs on its own or on the weekly schedule.

    Before a setting is changed, its old value is written to a backup file, so undo
    brings back exactly what was there. The backup holds values only: registry paths
    always come from the list below, never from the file.

    This module never accesses the network. CI fails if a network command is added.
#>

Set-StrictMode -Version 2.0

$script:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
$script:SameUser = $null

# ---------------------------------------------------------------------------
# Settings
#   Id          : stable identifier, used in the backup file and the log
#   Recommended : ticked by default
#   MinBuild    : hidden on older Windows builds
#   Special     : BootLimit (boot configuration instead of the registry, no undo)
#   Values      : registry values. Data is the wanted value; ClearBit removes one
#                 bit and keeps the rest (Default is used when the value is missing)
# ---------------------------------------------------------------------------
function Get-TweakList {
    $CV = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
    $Adv = "$CV\Explorer\Advanced"
    $CDM = "$CV\ContentDeliveryManager"
    $Access = 'HKCU:\Control Panel\Accessibility'

    @(
        @{ Id = 'BootLimit'; Recommended = $true; Special = 'BootLimit'
           Tr = 'İşlemci ve bellek sınırını kaldır'; En = 'Remove processor and memory limit'
           TrNote = 'msconfig içinde yanlışlıkla konmuş bir sınır varsa kaldırır; Windows tüm çekirdekleri ve belleği kullanır. Sınır yoksa bir şey yapmaz.'
           EnNote = 'Removes a limit set by mistake in msconfig, so Windows uses all cores and memory. Does nothing if there is no limit.' }
        @{ Id = 'FileExtensions'; Recommended = $true
           Tr = 'Dosya uzantılarını göster'; En = 'Show file extensions'
           TrNote = '"fatura.pdf.exe" gibi sahte dosyaları fark etmeni sağlar.'
           EnNote = 'Helps you spot fake files such as "invoice.pdf.exe".'
           Values = @(@{ Path = $Adv; Name = 'HideFileExt'; Data = 0 }) }
        @{ Id = 'ThisPcIcon'; Recommended = $true
           Tr = 'Masaüstüne "Bu bilgisayar" simgesini koy'; En = 'Show "This PC" on the desktop'
           TrNote = 'Format sonrası kaybolan simgeyi geri getirir.'
           EnNote = 'Brings back the icon that is missing after a fresh install.'
           Values = @(@{ Path = "$CV\Explorer\HideDesktopIcons\NewStartPanel"; Name = '{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; Data = 0 }) }
        @{ Id = 'ExplorerThisPc'; Recommended = $true
           Tr = 'Dosya Gezgini "Bu bilgisayar" ile açılsın'; En = 'Open File Explorer to "This PC"'
           TrNote = 'Son kullanılanlar yerine diskleri gösterir.'
           EnNote = 'Shows your drives instead of recent files.'
           Values = @(@{ Path = $Adv; Name = 'LaunchTo'; Data = 1 }) }
        @{ Id = 'StickyKeys'; Recommended = $true
           Tr = 'Yapışkan Tuşlar uyarısını kapat'; En = 'Turn off the Sticky Keys prompt'
           TrNote = 'Shift tuşuna 5 kez basınca çıkan pencere artık açılmaz.'
           EnNote = 'The window that opens after pressing Shift 5 times no longer appears.'
           Values = @(@{ Path = "$Access\StickyKeys"; Name = 'Flags'; Type = 'String'; ClearBit = 4; Default = 510 }
                      @{ Path = "$Access\ToggleKeys"; Name = 'Flags'; Type = 'String'; ClearBit = 4; Default = 62 }
                      @{ Path = "$Access\Keyboard Response"; Name = 'Flags'; Type = 'String'; ClearBit = 4; Default = 126 }) }
        @{ Id = 'Suggestions'; Recommended = $true
           Tr = 'Windows önerilerini ve reklamlarını kapat'; En = 'Turn off Windows suggestions and ads'
           TrNote = 'Başlat ve Ayarlar önerileri, ipucu bildirimleri, kendiliğinden kurulan tanıtım uygulamaları ve reklam kimliği.'
           EnNote = 'Start and Settings suggestions, tip notifications, promoted apps that install themselves, and the advertising ID.'
           Values = @(@{ Path = $Adv; Name = 'Start_IrisRecommendations'; Data = 0 }
                      @{ Path = $CDM; Name = 'SystemPaneSuggestionsEnabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SilentInstalledAppsEnabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-310093Enabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-338388Enabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-338389Enabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-338393Enabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-353694Enabled'; Data = 0 }
                      @{ Path = $CDM; Name = 'SubscribedContent-353696Enabled'; Data = 0 }
                      @{ Path = "$CV\UserProfileEngagement"; Name = 'ScoobeSystemSettingEnabled'; Data = 0 }
                      @{ Path = "$CV\Privacy"; Name = 'TailoredExperiencesWithDiagnosticDataEnabled'; Data = 0 }
                      @{ Path = "$CV\AdvertisingInfo"; Name = 'Enabled'; Data = 0 }) }

        @{ Id = 'WebSearch'
           Tr = 'Başlat aramasında internet sonuçlarını kapat'; En = 'Turn off web results in Start search'
           TrNote = 'Arama yalnızca bilgisayarındakileri gösterir. Dosya Gezgini arama geçmişi önerileri de kapanır.'
           EnNote = 'Search shows only what is on your PC. File Explorer search history suggestions are turned off too.'
           Values = @(@{ Path = "$CV\SearchSettings"; Name = 'IsWebSuggestionsEnabled'; Data = 0 }
                      @{ Path = "$CV\Search"; Name = 'BingSearchEnabled'; Data = 0 }
                      @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; Name = 'DisableSearchBoxSuggestions'; Data = 1 }) }
        @{ Id = 'ClipboardHistory'
           Tr = 'Pano geçmişini aç (Win + V)'; En = 'Turn on clipboard history (Win + V)'
           TrNote = 'Son kopyaladıkların listelenir. Kopyaladığın şifreler de listede görünebilir.'
           EnNote = 'Lists what you copied recently. Copied passwords may show up there too.'
           Values = @(@{ Path = 'HKCU:\Software\Microsoft\Clipboard'; Name = 'EnableClipboardHistory'; Data = 1 }) }
        @{ Id = 'MouseAcceleration'
           Tr = 'Fare ivmesini kapat'; En = 'Turn off mouse acceleration'
           TrNote = 'İmleç, el hareketinle hep aynı oranda gider. Oyunlarda nişan almayı kolaylaştırır.'
           EnNote = 'The pointer always moves in proportion to your hand. Makes aiming in games more consistent.'
           Values = @(@{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseSpeed'; Type = 'String'; Data = 0 }
                      @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold1'; Type = 'String'; Data = 0 }
                      @{ Path = 'HKCU:\Control Panel\Mouse'; Name = 'MouseThreshold2'; Type = 'String'; Data = 0 }) }
        @{ Id = 'GameCapture'
           Tr = 'Xbox oyun kaydını kapat'; En = 'Turn off Xbox game recording'
           TrNote = 'Oyun Çubuğu ile video kaydı yapılamaz. Kayıt kullanıyorsan işaretleme.'
           EnNote = 'Game Bar can no longer record video. Leave unticked if you record games with it.'
           Values = @(@{ Path = "$CV\GameDVR"; Name = 'AppCaptureEnabled'; Data = 0 }
                      @{ Path = 'HKCU:\System\GameConfigStore'; Name = 'GameDVR_Enabled'; Data = 0 }) }
        @{ Id = 'DarkTheme'
           Tr = 'Koyu temayı aç'; En = 'Use the dark theme'
           TrNote = 'Windows ve uygulamalar koyu renkle açılır.'
           EnNote = 'Windows and apps use dark colors.'
           Values = @(@{ Path = "$CV\Themes\Personalize"; Name = 'AppsUseLightTheme'; Data = 0 }
                      @{ Path = "$CV\Themes\Personalize"; Name = 'SystemUsesLightTheme'; Data = 0 }) }
        @{ Id = 'TaskbarLeft'; MinBuild = 22000
           Tr = 'Başlat düğmesini sola al'; En = 'Move the Start button to the left'
           TrNote = 'Görev çubuğu Windows 10''daki gibi soldan başlar.'
           EnNote = 'The taskbar starts from the left, as in Windows 10.'
           Values = @(@{ Path = $Adv; Name = 'TaskbarAl'; Data = 0 }) }
        @{ Id = 'TaskbarEndTask'; MinBuild = 22621
           Tr = 'Görev çubuğuna "Görevi sonlandır" ekle'; En = 'Add "End task" to the taskbar'
           TrNote = 'Donan programı sağ tıklayıp kapatabilirsin.'
           EnNote = 'Lets you right-click a frozen app and close it.'
           Values = @(@{ Path = "$Adv\TaskbarDeveloperSettings"; Name = 'TaskbarEndTask'; Data = 1 }) }
        @{ Id = 'FastStartup'
           Tr = 'Hızlı başlatmayı kapat'; En = 'Turn off fast startup'
           TrNote = '"Kapat" bilgisayarı tam kapatır. Bazı sürücü ve kapanma sorunlarını çözer, açılış biraz uzayabilir.'
           EnNote = '"Shut down" fully shuts the PC down. Fixes some driver and shutdown problems; starting may take a little longer.'
           Values = @(@{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power'; Name = 'HiberbootEnabled'; Data = 0 }) }
    ) | ForEach-Object {
        $t = $_
        if (-not $t.ContainsKey('Recommended')) { $t.Recommended = $false }
        if (-not $t.ContainsKey('MinBuild')) { $t.MinBuild = 0 }
        if (-not $t.ContainsKey('Special')) { $t.Special = '' }
        if (-not $t.ContainsKey('Values')) { $t.Values = @() }
        foreach ($v in $t.Values) { if (-not $v.ContainsKey('Type')) { $v.Type = 'DWord' } }
        $t.Admin = ($t.Special -eq 'BootLimit') -or [bool]@($t.Values | Where-Object { $_.Path -like 'HKLM:*' -or $_.Path -like '*\Policies\*' })
        $t.PerUser = [bool]@($t.Values | Where-Object { $_.Path -like 'HKCU:*' })
        [pscustomobject]$t
    }
}

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# When a standard user types another account's password at the administrator prompt,
# HKCU belongs to that other account and changes would land in the wrong profile.
function Test-SameUser {
    if ($null -eq $script:SameUser) {
        $script:SameUser = $true
        try {
            $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
            $shell = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe' AND SessionId=$session" -ErrorAction Stop)
            if ($shell.Count -gt 0) {
                $owner = (Invoke-CimMethod -InputObject $shell[0] -MethodName GetOwnerSid -ErrorAction Stop).Sid
                $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
                if ($owner) { $script:SameUser = ($owner -eq $me) }
            }
        } catch { $null = $_ }
    }
    $script:SameUser
}

# Current data of a registry value, or $null when it does not exist
function Get-RegValue($Value) {
    if (-not (Test-Path -LiteralPath $Value.Path)) { return $null }
    (Get-Item -LiteralPath $Value.Path).GetValue($Value.Name, $null)
}

function Set-RegValue($Value, $Data) {
    # New-Item -Force would empty an existing key, so only create missing ones
    if (-not (Test-Path -LiteralPath $Value.Path)) { New-Item -Path $Value.Path -Force -ErrorAction Stop | Out-Null }
    $typed = if ($Value.Type -eq 'DWord') { [int]$Data } else { [string]$Data }
    New-ItemProperty -LiteralPath $Value.Path -Name $Value.Name -PropertyType $Value.Type -Value $typed -Force -ErrorAction Stop | Out-Null
}

# The data this setting wants, given what is there now
function Get-WantedData($Value) {
    if (-not $Value.ContainsKey('ClearBit')) { return $Value.Data }
    $flags = 0
    if (-not [int]::TryParse([string](Get-RegValue $Value), [ref]$flags)) { $flags = $Value.Default }
    $flags -band (-bnot $Value.ClearBit)
}

function Test-RegValue($Value) {
    $now = Get-RegValue $Value
    ($null -ne $now) -and ([string]$now -eq [string](Get-WantedData $Value))
}

# Limits set under msconfig > Boot > Advanced options. When none is stored,
# Windows already uses every core and all memory.
function Get-BootLimit {
    $lines = & "$env:SystemRoot\System32\bcdedit.exe" /enum '{current}'
    if ($LASTEXITCODE -ne 0) { throw "bcdedit: $($lines -join ' ')" }
    foreach ($line in $lines) {
        if ($line -match '^(numproc|onecpu|truncatememory|removememory)\s+(\S+)') {
            [pscustomobject]@{ Name = $Matches[1]; Value = $Matches[2] }
        }
    }
}

function Read-Backup([string]$Path) {
    $backup = @{}
    if (Test-Path -LiteralPath $Path) {
        # An unreadable backup must stop the change, or the old values would be lost
        $json = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        if ($json) { foreach ($p in $json.PSObject.Properties) { $backup[$p.Name] = @($p.Value) } }
    }
    $backup
}

function Save-Backup([string]$Path, [hashtable]$Backup) {
    ConvertTo-Json -InputObject $Backup -Depth 5 | Set-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop
}

# ---------------------------------------------------------------------------
# Public functions
# ---------------------------------------------------------------------------

<#
.SYNOPSIS
    Returns the settings available on this Windows version.
#>
function Get-WcTweak {
    $build = [Environment]::OSVersion.Version.Build
    Get-TweakList | Where-Object { $build -ge $_.MinBuild }
}

<#
.SYNOPSIS
    Returns Status (Available, Applied, NoLimit, NeedsAdmin, OtherUser),
    CanUndo and, for the boot limit, the limits found.
#>
function Get-WcTweakStatus {
    param($Tweak, [Parameter(Mandatory)][string]$BackupPath)
    $result = [pscustomobject]@{ Status = 'Available'; CanUndo = $false; Limits = @() }
    if ($Tweak.Admin -and -not $script:IsAdmin) { $result.Status = 'NeedsAdmin'; return $result }
    if ($Tweak.PerUser -and -not (Test-SameUser)) { $result.Status = 'OtherUser'; return $result }
    if ($Tweak.Special -eq 'BootLimit') {
        $result.Limits = @(Get-BootLimit)
        if ($result.Limits.Count -eq 0) { $result.Status = 'NoLimit' }
        return $result
    }
    if (@($Tweak.Values | Where-Object { -not (Test-RegValue $_) }).Count -eq 0) { $result.Status = 'Applied' }
    $result.CanUndo = (Read-Backup $BackupPath).ContainsKey($Tweak.Id)
    $result
}

<#
.SYNOPSIS
    Applies one setting. The old values are saved first. Throws if it did not work.
#>
function Set-WcTweak {
    param($Tweak, [Parameter(Mandatory)][string]$BackupPath)
    if ($Tweak.Special -eq 'BootLimit') {
        foreach ($limit in @(Get-BootLimit)) {
            $out = & "$env:SystemRoot\System32\bcdedit.exe" /deletevalue '{current}' $limit.Name
            if ($LASTEXITCODE -ne 0) { throw "bcdedit: $($out -join ' ')" }
        }
        return
    }
    $backup = Read-Backup $BackupPath
    if (-not $backup.ContainsKey($Tweak.Id)) {
        $backup[$Tweak.Id] = @(foreach ($v in $Tweak.Values) {
            $old = Get-RegValue $v
            @{ Name = $v.Name; Existed = ($null -ne $old); Old = [string]$old; New = [string](Get-WantedData $v) }
        })
        Save-Backup $BackupPath $backup
    }
    foreach ($v in $Tweak.Values) {
        Set-RegValue $v (Get-WantedData $v)
        if (-not (Test-RegValue $v)) { throw "$($v.Path)\$($v.Name)" }
    }
}

<#
.SYNOPSIS
    Puts back the values saved by Set-WcTweak. A value that was changed again
    since then (in Windows Settings, for example) is left as it is.
#>
function Undo-WcTweak {
    param($Tweak, [Parameter(Mandatory)][string]$BackupPath)
    $backup = Read-Backup $BackupPath
    if (-not $backup.ContainsKey($Tweak.Id)) { return }
    $saved = @($backup[$Tweak.Id])
    for ($i = 0; $i -lt $Tweak.Values.Count -and $i -lt $saved.Count; $i++) {
        $v = $Tweak.Values[$i]
        $s = $saved[$i]
        if ($s.Name -ne $v.Name -or [string](Get-RegValue $v) -ne $s.New) { continue }
        if ($s.Existed) {
            Set-RegValue $v $s.Old
        } elseif ($null -ne (Get-RegValue $v)) {
            Remove-ItemProperty -LiteralPath $v.Path -Name $v.Name -Force -ErrorAction Stop
        }
    }
    $backup.Remove($Tweak.Id)
    Save-Backup $BackupPath $backup
}

Export-ModuleMember -Function Get-WcTweak, Get-WcTweakStatus, Set-WcTweak, Undo-WcTweak
