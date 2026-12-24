#Requires -Version 5.1
<#
    CI only: applies and undoes every setting on the throwaway runner and checks
    that undo brings back exactly the old values. Do not run this on your own PC.
#>
$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'This test changes Windows settings. It only runs on GitHub Actions.' }
Import-Module (Join-Path $PSScriptRoot '..\app\WinCleaner.Tweaks.psm1') -Force
$backup = Join-Path $env:RUNNER_TEMP 'tweaks-test.json'

function Get-Snapshot($Tweak) {
    foreach ($v in $Tweak.Values) {
        $key = Get-Item -LiteralPath $v.Path -ErrorAction SilentlyContinue
        if ($key -and $key.GetValueNames() -contains $v.Name) {
            '{0}|{1}|{2}|{3}' -f $v.Path, $v.Name, $key.GetValueKind($v.Name), $key.GetValue($v.Name)
        } else { '{0}|{1}|missing' -f $v.Path, $v.Name }
    }
}
function Get-Neighbor($Tweak) {
    # Names of everything else in the same keys; a change must not remove any of them
    foreach ($path in $Tweak.Values.Path | Select-Object -Unique) {
        $key = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
        if ($key) { @($key.GetValueNames()) + @($key.GetSubKeyNames()) | ForEach-Object { "$path|$_" } }
    }
}
function Assert($Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
function Get-Status($Tweak) { Get-WcTweakStatus -Tweak $Tweak -BackupPath $backup }

$tweaks = @(Get-WcTweak)
Assert ($tweaks.Count -ge 14) "Only $($tweaks.Count) settings listed"
foreach ($t in $tweaks | Where-Object { -not $_.Special }) {
    # Start once from the runner's own values and once with every value missing
    foreach ($start in 'as is', 'missing') {
        if ($start -eq 'missing') {
            foreach ($v in $t.Values) { Remove-ItemProperty -LiteralPath $v.Path -Name $v.Name -ErrorAction SilentlyContinue }
        }
        $before = @(Get-Snapshot $t) -join "`n"
        $neighbors = @(Get-Neighbor $t)
        Set-WcTweak -Tweak $t -BackupPath $backup
        $now = Get-Status $t
        Assert ($now.Status -eq 'Applied' -and $now.CanUndo) "$($t.Id) ($start): $($now.Status) after apply"
        $after = @(Get-Neighbor $t)
        $lost = @($neighbors | Where-Object { $after -notcontains $_ })
        Assert ($lost.Count -eq 0) "$($t.Id) ($start): removed $($lost -join ', ')"
        Set-WcTweak -Tweak $t -BackupPath $backup   # applying twice must keep the first backup
        Undo-WcTweak -Tweak $t -BackupPath $backup
        Assert ((@(Get-Snapshot $t) -join "`n") -eq $before) "$($t.Id) ($start): undo did not restore the old values"
        Assert (-not (Get-Status $t).CanUndo) "$($t.Id) ($start): still offers undo"
    }
    Write-Host "OK: $($t.Id)"
}

# A value the user changed after applying must survive undo
$t = $tweaks | Where-Object Id -eq 'ExplorerThisPc'
Set-WcTweak -Tweak $t -BackupPath $backup
Set-ItemProperty -LiteralPath $t.Values[0].Path -Name LaunchTo -Value 3
Undo-WcTweak -Tweak $t -BackupPath $backup
Assert ((Get-ItemPropertyValue -LiteralPath $t.Values[0].Path -Name LaunchTo) -eq 3) 'Undo overwrote a later change'

# Sticky Keys: only the shortcut bit may change, the feature itself stays on if someone uses it
$t = $tweaks | Where-Object Id -eq 'StickyKeys'
Set-ItemProperty -LiteralPath $t.Values[0].Path -Name Flags -Value '511'
Set-WcTweak -Tweak $t -BackupPath $backup
Assert ((Get-ItemPropertyValue -LiteralPath $t.Values[0].Path -Name Flags) -eq '507') 'Sticky Keys: wrong flags'
Undo-WcTweak -Tweak $t -BackupPath $backup

# Boot limits, never rebooted here
$t = $tweaks | Where-Object Id -eq 'BootLimit'
Assert ((Get-Status $t).Status -eq 'NoLimit') 'BootLimit: expected no limit at start'
bcdedit /set '{current}' numproc 1 | Out-Null
bcdedit /set '{current}' truncatememory 0x100000000 | Out-Null
$now = Get-Status $t
Assert ($now.Status -eq 'Available' -and $now.Limits.Count -eq 2) "BootLimit: found $($now.Limits.Count) limits"
Assert (@($now.Limits | Where-Object Name -eq 'numproc')[0].Value -eq '1') 'BootLimit: wrong processor count'
Set-WcTweak -Tweak $t -BackupPath $backup
Assert ((Get-Status $t).Status -eq 'NoLimit') 'BootLimit: limit was not removed'
Write-Host 'OK: BootLimit'
