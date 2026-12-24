#Requires -Version 5.1
<#
.SYNOPSIS
    WinCleaner windowed interface.

.DESCRIPTION
    Same cleaning areas and safety rules as WinCleaner.ps1, in a window.
    Scanning and cleaning run in the background so the window stays responsive.
    A second tab applies common Windows settings with one button; each can be undone there.
    Never accesses the network.

.PARAMETER SelfTest
    Builds the window and runs a scan without showing it, then exits.
    Used by CI. Deletes nothing and changes no settings.
#>
[CmdletBinding()]
param(
    [switch]$SelfTest,
    # With -SelfTest: also save a picture of the window to this folder
    [string]$ScreenshotFolder = ''
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$ModulePath = Join-Path $PSScriptRoot 'WinCleaner.Core.psm1'
Import-Module $ModulePath -Force
Import-Module (Join-Path $PSScriptRoot 'WinCleaner.Tweaks.psm1') -Force
if (-not $SelfTest) { Unblock-WcFile }

# Settings and log live in %LOCALAPPDATA%\WinCleaner, shared with the console and the weekly run
$SettingsPath = Join-Path (Get-WcDataPath) 'settings.json'
$LogPath = Join-Path (Get-WcDataPath) 'WinCleaner.log'
$TweakBackupPath = Join-Path (Get-WcDataPath) 'settings-backup.json'

$Settings = Get-WcSettings -Path $SettingsPath
Set-WcLanguage $Settings.Language

# ---------------------------------------------------------------------------
# Window texts (area names and statuses come from the core module)
# ---------------------------------------------------------------------------
$UiTexts = @{
    tr = @{
        Subtitle     = 'Geçici dosyaları temizler, Windows ayarlarını tek tuşla yapar. İnternete bağlanmaz.'
        NotAdmin     = 'Yönetici olarak çalışmıyor, bazı alanlar atlanacak. Tümü için WinCleaner.bat ile açın.'
        Scan         = 'Tara'
        Clean        = 'Temizle'
        Weekly       = 'Haftalık otomatik temizlik'
        WeeklyNote   = 'Pencere kapalıyken de arka planda kendiliğinden çalışır.'
        ShowAdvanced = 'Gelişmiş alanları göster'
        Start        = 'Başlamak için Tara düğmesine bas.'
        StartDetail  = 'Tarama hiçbir şeyi silmez.'
        Scanning     = 'Taranıyor: {0}'
        Cleaning     = 'Temizleniyor: {0}'
        Found        = '{0} temizlenebilir'
        FoundDetail  = 'Temizlemek istemediğin alanların işaretini kaldır.'
        Freed        = '{0} yer açıldı'
        Skipped      = '{0} dosya kullanımda olduğu için atlandı.'
        Done         = 'Tamamlandı.'
        ConfirmTitle = 'Temizliği onayla'
        ConfirmBody  = '{0} alan temizlenecek. Geri Dönüşüm Kutusu seçiliyse içindekiler geri alınamaz. Devam edilsin mi?'
        Error        = 'Hata: {0}'
        AdminNeeded  = 'Bunun için WinCleaner.bat ile yönetici olarak açın.'
        NotScanned   = '–'
        TabClean     = 'Temizlik'
        TabTweaks    = 'Ayarlar'
        TweakGroupRecommended = 'Önerilen'
        TweakGroupOptional    = 'İsteğe bağlı'
        TweakIntro   = 'Bilgisayarını tek tuşla ayarla.'
        TweakIntroDetail = 'Önerilenler işaretli gelir. İstemediğinin işaretini kaldır, sonra düğmeye bas.'
        TweakApply   = 'Seçilenleri uygula'
        TweakUndo    = 'Geri al'
        TweakUndoAll = 'Tümünü geri al'
        TweakApplied = 'Uygulandı'
        TweakAlready = 'Zaten ayarlı'
        TweakNoLimit = 'Sınır yok'
        TweakLimitCpu    = 'Sınır: {0} işlemci'
        TweakLimitMemory = 'Bellek sınırı var'
        TweakNeedsAdmin  = 'Yönetici gerekli'
        TweakOtherUser   = 'Başka hesap'
        TweakOtherUserNote = 'WinCleaner başka bir kullanıcının izniyle açıldı. Bu hesabın ayarları buradan değiştirilemez.'
        TweakFailed  = 'Yapılamadı'
        TweakDone    = '{0} ayar uygulandı'
        TweakUndone  = '{0} ayar geri alındı'
        TweakRestart = 'Hepsinin etkin olması için bilgisayarı yeniden başlat.'
    }
    en = @{
        Subtitle     = 'Cleans temporary files and sets up Windows with one button. Never connects to the internet.'
        NotAdmin     = 'Not running as administrator, some areas will be skipped. Open with WinCleaner.bat for all.'
        Scan         = 'Scan'
        Clean        = 'Clean'
        Weekly       = 'Weekly automatic cleanup'
        WeeklyNote   = 'Runs in the background on its own, even when this window is closed.'
        ShowAdvanced = 'Show advanced areas'
        Start        = 'Press Scan to start.'
        StartDetail  = 'Scanning never deletes anything.'
        Scanning     = 'Scanning: {0}'
        Cleaning     = 'Cleaning: {0}'
        Found        = '{0} can be freed'
        FoundDetail  = 'Untick any area you want to keep.'
        Freed        = '{0} freed'
        Skipped      = '{0} files were skipped because they are in use.'
        Done         = 'Done.'
        ConfirmTitle = 'Confirm cleanup'
        ConfirmBody  = '{0} areas will be cleaned. If Recycle Bin is selected, its contents cannot be restored. Continue?'
        Error        = 'Error: {0}'
        AdminNeeded  = 'Open with WinCleaner.bat as administrator for this.'
        NotScanned   = '–'
        TabClean     = 'Cleanup'
        TabTweaks    = 'Settings'
        TweakGroupRecommended = 'Recommended'
        TweakGroupOptional    = 'Optional'
        TweakIntro   = 'Set up your PC with one button.'
        TweakIntroDetail = 'Recommended ones are ticked. Untick what you do not want, then press the button.'
        TweakApply   = 'Apply selected'
        TweakUndo    = 'Undo'
        TweakUndoAll = 'Undo all'
        TweakApplied = 'Applied'
        TweakAlready = 'Already set'
        TweakNoLimit = 'No limit set'
        TweakLimitCpu    = 'Limit: {0} processors'
        TweakLimitMemory = 'Memory limit set'
        TweakNeedsAdmin  = 'Needs administrator'
        TweakOtherUser   = 'Other account'
        TweakOtherUserNote = 'WinCleaner was opened with another user''s permission. Settings of this account cannot be changed here.'
        TweakFailed  = 'Failed'
        TweakDone    = '{0} settings applied'
        TweakUndone  = '{0} settings undone'
        TweakRestart = 'Restart the PC for all of them to take effect.'
    }
}
function T([string]$Key) { $UiTexts[(Get-WcLanguage)][$Key] }

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------
[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinCleaner" Width="700" Height="740" MinWidth="560" MinHeight="520"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="13"
        Background="{DynamicResource Bg}" Foreground="{DynamicResource Fg}">
  <Window.Resources>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="{DynamicResource Accent}"/>
      <Setter Property="Padding" Value="24,9"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Chrome" Background="{TemplateBinding Background}" CornerRadius="6"
                    BorderBrush="{DynamicResource Line}" BorderThickness="1" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Chrome" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="Chrome" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="BtnSecondary" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="{DynamicResource Card}"/>
      <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
    </Style>
    <Style x:Key="BtnSmall" TargetType="Button" BasedOn="{StaticResource BtnSecondary}">
      <Setter Property="Padding" Value="10,3"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="FontWeight" Value="Normal"/>
    </Style>
    <Style TargetType="TabItem">
      <Setter Property="Foreground" Value="{DynamicResource Muted}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TabItem">
            <Border x:Name="Bd" Background="Transparent" BorderBrush="Transparent" BorderThickness="0,0,0,2"
                    Padding="2,4,2,6" Margin="0,0,22,0" Cursor="Hand">
              <!-- Font set here, not on TabItem: the page inside the tab would inherit it -->
              <ContentPresenter ContentSource="Header" TextElement.FontSize="15" TextElement.FontWeight="SemiBold"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource Accent}"/>
                <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="{DynamicResource Line}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press"
                  IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border Background="{DynamicResource Card}" BorderBrush="{DynamicResource Line}"
                            BorderThickness="1" CornerRadius="6">
                      <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,10,0"
                            Data="M0,0 L4,4 L8,0" Stroke="{DynamicResource Muted}" StrokeThickness="1.5"/>
                    </Border>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter IsHitTestVisible="False" Margin="10,0,26,0" VerticalAlignment="Center"
                  Content="{TemplateBinding SelectionBoxItem}"
                  ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"/>
              <Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom"
                     AllowsTransparency="True" Focusable="False">
                <Border Background="{DynamicResource Card}" BorderBrush="{DynamicResource Line}" BorderThickness="1"
                        CornerRadius="6" Margin="0,4,0,0" Padding="3" MaxHeight="260"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                  <ScrollViewer VerticalScrollBarVisibility="Auto">
                    <ItemsPresenter/>
                  </ScrollViewer>
                </Border>
              </Popup>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{DynamicResource Fg}"/>
      <Setter Property="Padding" Value="9,5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="Bd" Background="Transparent" Padding="{TemplateBinding Padding}" CornerRadius="4">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="{DynamicResource Line}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid Margin="22">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>

    <DockPanel Grid.Row="0" Margin="0,0,0,16">
      <ComboBox x:Name="LangBox" DockPanel.Dock="Right" Width="110" VerticalAlignment="Top">
        <ComboBoxItem Tag="tr">Türkçe</ComboBoxItem>
        <ComboBoxItem Tag="en">English</ComboBoxItem>
      </ComboBox>
      <StackPanel>
        <TextBlock Text="WinCleaner" FontSize="26" FontWeight="Bold"/>
        <TextBlock x:Name="Subtitle" Foreground="{DynamicResource Muted}" Margin="0,2,0,0" TextWrapping="Wrap"/>
        <TextBlock x:Name="AdminNote" Foreground="#D97706" Margin="0,8,0,0" TextWrapping="Wrap" Visibility="Collapsed"/>
      </StackPanel>
    </DockPanel>

    <TabControl x:Name="Tabs" Grid.Row="1" Background="Transparent" BorderThickness="0" Padding="0">
      <TabItem x:Name="CleanTab">
        <Grid Margin="0,12,0,0" TextElement.Foreground="{DynamicResource Fg}">
          <Grid.RowDefinitions>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border Grid.Row="0" Background="{DynamicResource Card}" CornerRadius="8" Padding="4"
                  BorderBrush="{DynamicResource Line}" BorderThickness="1">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel x:Name="Rows"/>
            </ScrollViewer>
          </Border>

          <StackPanel Grid.Row="1" Margin="0,16,0,0">
            <TextBlock x:Name="Summary" FontSize="17" FontWeight="SemiBold"/>
            <TextBlock x:Name="Detail" Foreground="{DynamicResource Muted}" Margin="0,2,0,10" TextWrapping="Wrap"/>
            <ProgressBar x:Name="Progress" Height="6" Minimum="0" Maximum="1" Value="0" BorderThickness="0"
                         Foreground="{DynamicResource Accent}" Background="{DynamicResource Line}" Margin="0,0,0,14"/>
            <DockPanel>
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <Button x:Name="ScanBtn" Style="{StaticResource BtnSecondary}" Margin="0,0,8,0"/>
                <Button x:Name="CleanBtn" Style="{StaticResource Btn}" IsEnabled="False"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <CheckBox x:Name="WeeklyBox" Foreground="{DynamicResource Fg}" VerticalAlignment="Center"/>
                  <ComboBox x:Name="DayBox" Width="112" Margin="10,0,6,0"/>
                  <ComboBox x:Name="TimeBox" Width="80"/>
                </StackPanel>
                <TextBlock x:Name="WeeklyNote" Foreground="{DynamicResource Muted}" FontSize="11" Margin="20,3,0,0"/>
                <CheckBox x:Name="AdvancedBox" Foreground="{DynamicResource Fg}" Margin="0,8,0,0"/>
              </StackPanel>
            </DockPanel>
          </StackPanel>
        </Grid>
      </TabItem>
      <TabItem x:Name="TweakTab">
        <Grid Margin="0,12,0,0" TextElement.Foreground="{DynamicResource Fg}">
          <Grid.RowDefinitions>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border Grid.Row="0" Background="{DynamicResource Card}" CornerRadius="8" Padding="4"
                  BorderBrush="{DynamicResource Line}" BorderThickness="1">
            <ScrollViewer VerticalScrollBarVisibility="Auto">
              <StackPanel x:Name="TweakRows"/>
            </ScrollViewer>
          </Border>
          <DockPanel Grid.Row="1" Margin="0,16,0,0">
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0">
              <Button x:Name="TweakUndoAllBtn" Style="{StaticResource BtnSecondary}" Margin="0,0,8,0" IsEnabled="False"/>
              <Button x:Name="TweakApplyBtn" Style="{StaticResource Btn}" IsEnabled="False"/>
            </StackPanel>
            <StackPanel VerticalAlignment="Center">
              <TextBlock x:Name="TweakSummary" FontSize="17" FontWeight="SemiBold" TextWrapping="Wrap"/>
              <TextBlock x:Name="TweakDetail" Foreground="{DynamicResource Muted}" Margin="0,2,0,0" TextWrapping="Wrap"/>
            </StackPanel>
          </DockPanel>
        </Grid>
      </TabItem>
    </TabControl>
  </Grid>
</Window>
'@

$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Xaml))
$Ui = @{}
foreach ($name in 'LangBox', 'Subtitle', 'AdminNote', 'Rows', 'Summary', 'Detail', 'Progress',
                  'ScanBtn', 'CleanBtn', 'WeeklyBox', 'DayBox', 'TimeBox', 'WeeklyNote', 'AdvancedBox',
                  'Tabs', 'CleanTab', 'TweakTab', 'TweakRows', 'TweakSummary', 'TweakDetail',
                  'TweakUndoAllBtn', 'TweakApplyBtn') {
    $Ui[$name] = $Window.FindName($name)
}

# ---------------------------------------------------------------------------
# Theme: follow the Windows light / dark app setting
# ---------------------------------------------------------------------------
$LightTheme = $true
try {
    $value = Get-ItemPropertyValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' `
        -Name AppsUseLightTheme -ErrorAction Stop
    $LightTheme = ($value -ne 0)
} catch { $null = $_ }

$Palette = if ($LightTheme) {
    @{ Bg = '#F3F4F6'; Card = '#FFFFFF'; Fg = '#111827'; Muted = '#6B7280'; Accent = '#2563EB'; Line = '#E5E7EB' }
} else {
    @{ Bg = '#1C1C1C'; Card = '#272727'; Fg = '#F3F4F6'; Muted = '#A1A1AA'; Accent = '#3B82F6'; Line = '#3A3A3A' }
}
$BrushConverter = New-Object Windows.Media.BrushConverter
foreach ($key in $Palette.Keys) {
    $Window.Resources[$key] = [Windows.Media.Brush]$BrushConverter.ConvertFromString($Palette[$key])
}

# ---------------------------------------------------------------------------
# Area rows
# ---------------------------------------------------------------------------
$Rows = [ordered]@{}
$GridLength = New-Object Windows.GridLengthConverter

function New-AreaRow($Target) {
    $border = New-Object Windows.Controls.Border
    $border.BorderThickness = '0,0,0,1'
    $border.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty, 'Line')
    $border.Padding = '12,9,12,9'

    $grid = New-Object Windows.Controls.Grid
    foreach ($w in '*', '110', '170') {
        $col = New-Object Windows.Controls.ColumnDefinition
        $col.Width = $GridLength.ConvertFromString($w)
        $grid.ColumnDefinitions.Add($col)
    }

    $check = New-Object Windows.Controls.CheckBox
    $check.VerticalContentAlignment = 'Center'
    $check.IsChecked = (-not $Target.Advanced) -and ($Settings.DisabledAreas -notcontains $Target.Id)
    $name = New-Object Windows.Controls.TextBlock
    $name.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Fg')
    $name.TextTrimming = 'CharacterEllipsis'
    $name.Margin = '4,0,0,0'
    $check.Content = $name

    $size = New-Object Windows.Controls.TextBlock
    $size.TextAlignment = 'Right'
    $size.VerticalAlignment = 'Center'
    $size.FontWeight = 'SemiBold'
    [Windows.Controls.Grid]::SetColumn($size, 1)

    $status = New-Object Windows.Controls.TextBlock
    $status.Margin = '18,0,0,0'
    $status.VerticalAlignment = 'Center'
    $status.TextTrimming = 'CharacterEllipsis'
    $status.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Muted')
    [Windows.Controls.Grid]::SetColumn($status, 2)

    [void]$grid.Children.Add($check)
    [void]$grid.Children.Add($size)
    [void]$grid.Children.Add($status)
    $border.Child = $grid
    [void]$Ui.Rows.Children.Add($border)

    [pscustomobject]@{
        Target = $Target; Border = $border; Check = $check; NameText = $name; SizeText = $size
        StatusText = $status; Status = ''; Bytes = [long]0; Freed = $null
    }
}

foreach ($t in Get-WcTarget -Advanced) { $Rows[$t.Id] = New-AreaRow $t }

# ---------------------------------------------------------------------------
# State and rendering
# ---------------------------------------------------------------------------
$State = @{ Phase = 'start'; Busy = $false; TotalFreed = [long]0; Skipped = 0; Error = ''; Init = $true }

function Update-View {
    $Ui.Subtitle.Text = T 'Subtitle'
    $Ui.AdminNote.Text = T 'NotAdmin'
    $Ui.AdminNote.Visibility = if (Test-WcAdmin) { 'Collapsed' } else { 'Visible' }
    $Ui.ScanBtn.Content = T 'Scan'
    $Ui.CleanBtn.Content = T 'Clean'
    $Ui.WeeklyBox.Content = T 'Weekly'
    $Ui.WeeklyNote.Text = T 'WeeklyNote'
    foreach ($item in $Ui.DayBox.Items) { $item.Content = Get-WcDayName $item.Tag }
    $Ui.AdvancedBox.Content = T 'ShowAdvanced'
    $Ui.CleanTab.Header = T 'TabClean'
    $Ui.TweakTab.Header = T 'TabTweaks'

    foreach ($row in $Rows.Values) {
        $row.NameText.Text = Get-WcTargetName $row.Target
        $row.Border.Visibility = if ($row.Target.Advanced -and -not $Ui.AdvancedBox.IsChecked) { 'Collapsed' } else { 'Visible' }
        if ($null -ne $row.Freed) {
            $row.SizeText.Text = Format-WcSize $row.Freed
            $row.StatusText.Text = T 'Done'
        } elseif ($row.Status) {
            $row.SizeText.Text = Format-WcSize $row.Bytes
            $row.StatusText.Text = Get-WcText $row.Status
        } else {
            $row.SizeText.Text = T 'NotScanned'
            $row.StatusText.Text = ''
        }
        $row.Check.IsEnabled = (-not $State.Busy) -and ($row.Status -eq '' -or $row.Status -eq 'Ready')
    }

    if ($State.Busy) { return }
    switch ($State.Phase) {
        'start' {
            $Ui.Summary.Text = T 'Start'
            $Ui.Detail.Text = T 'StartDetail'
        }
        'scanned' {
            $Ui.Summary.Text = (T 'Found') -f (Format-WcSize (Get-SelectedBytes))
            $Ui.Detail.Text = T 'FoundDetail'
        }
        'cleaned' {
            $Ui.Summary.Text = (T 'Freed') -f (Format-WcSize $State.TotalFreed)
            $Ui.Detail.Text = if ($State.Skipped -gt 0) { (T 'Skipped') -f $State.Skipped } else { T 'Done' }
        }
    }
    if ($State.Error) { $Ui.Detail.Text = (T 'Error') -f $State.Error }
    $Ui.ScanBtn.IsEnabled = $true
    $Ui.CleanBtn.IsEnabled = ($State.Phase -eq 'scanned') -and (@(Get-SelectedRow).Count -gt 0)
}

function Get-SelectedRow {
    $Rows.Values | Where-Object {
        $_.Check.IsChecked -and $_.Status -eq 'Ready' -and $_.Bytes -ne 0 -and $_.Border.Visibility -eq 'Visible'
    }
}

function Get-SelectedBytes {
    $sum = [long]0
    foreach ($row in Get-SelectedRow) { if ($row.Bytes -gt 0) { $sum += $row.Bytes } }
    $sum
}

function Save-Choice {
    $Settings.Language = Get-WcLanguage
    $Settings.DisabledAreas = @($Rows.Values | Where-Object { -not $_.Target.Advanced -and -not $_.Check.IsChecked } |
        ForEach-Object { $_.Target.Id })
    try { Save-WcSettings -Path $SettingsPath -Settings $Settings } catch { $null = $_ }
}

# ---------------------------------------------------------------------------
# Background work (scan or clean) in a separate runspace
# ---------------------------------------------------------------------------
$Worker = {
    param($ModulePath, $Ids, $Mode, $Language, $Sync)
    try {
        Import-Module $ModulePath -Force
        Set-WcLanguage $Language
        $targets = @(Get-WcTarget -Advanced | Where-Object { $Ids -contains $_.Id })
        foreach ($t in $targets) {
            $Sync.Current = Get-WcTargetName $t
            $status = Get-WcStatus -Target $t
            if ($Mode -eq 'scan') {
                $bytes = if ($status -eq 'NeedsAdmin') { [long]0 } else { Measure-WcTarget $t }
                $Sync.Results[$t.Id] = @{ Status = $status; Bytes = $bytes }
            } elseif ($status -eq 'Ready') {
                $r = Clear-WcTarget $t
                $Sync.Results[$t.Id] = @{ Status = $status; Freed = [long]$r.Freed; Skipped = [int]$r.Skipped }
            } else {
                # Became unavailable since the scan, e.g. the browser was opened
                $Sync.Results[$t.Id] = @{ Status = $status; Freed = $null; Skipped = 0 }
            }
            $Sync.Index++
        }
    } catch {
        $Sync.Error = $_.Exception.Message
    } finally {
        $Sync.Done = $true
    }
}

$Sync = [hashtable]::Synchronized(@{})
$Job = @{ PowerShell = $null; Handle = $null }
$Timer = New-Object Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(150)

function Start-Work([string]$Mode, [string[]]$Ids) {
    $Sync.Clear()
    $Sync.Mode = $Mode
    $Sync.Total = [Math]::Max(1, $Ids.Count)
    $Sync.Index = 0
    $Sync.Current = ''
    $Sync.Results = [hashtable]::Synchronized(@{})
    $Sync.Done = $false
    $Sync.Error = ''
    $State.Busy = $true
    $State.Error = ''
    $Ui.ScanBtn.IsEnabled = $false
    $Ui.CleanBtn.IsEnabled = $false
    $Ui.Progress.Value = 0
    Update-View

    if ($SelfTest) {
        # Synchronous run for CI, no window shown
        & $Worker $ModulePath $Ids $Mode (Get-WcLanguage) $Sync
        Complete-Work
        return
    }
    # STA so the Recycle Bin shell object works in the background runspace
    $runspace = [runspacefactory]::CreateRunspace()
    $runspace.ApartmentState = 'STA'
    $runspace.Open()
    $ps = [PowerShell]::Create()
    $ps.Runspace = $runspace
    [void]$ps.AddScript($Worker)
    [void]$ps.AddArgument($ModulePath)
    [void]$ps.AddArgument($Ids)
    [void]$ps.AddArgument($Mode)
    [void]$ps.AddArgument((Get-WcLanguage))
    [void]$ps.AddArgument($Sync)
    $Job.PowerShell = $ps
    $Job.Handle = $ps.BeginInvoke()
    $Timer.Start()
}

function Update-Progress {
    $Ui.Progress.Value = $Sync.Index / $Sync.Total
    $key = if ($Sync.Mode -eq 'scan') { 'Scanning' } else { 'Cleaning' }
    $Ui.Summary.Text = (T $key) -f $Sync.Current
    $Ui.Detail.Text = ''
    foreach ($id in @($Sync.Results.Keys)) {
        $row = $Rows[$id]
        $res = $Sync.Results[$id]
        if ($Sync.Mode -eq 'scan') {
            $row.SizeText.Text = Format-WcSize $res.Bytes
            $row.StatusText.Text = Get-WcText $res.Status
        } elseif ($null -ne $res.Freed) {
            $row.SizeText.Text = Format-WcSize $res.Freed
            $row.StatusText.Text = T 'Done'
        }
    }
    if ($Sync.Done) { Complete-Work }
}

function Complete-Work {
    $Timer.Stop()
    if ($Job.PowerShell) {
        try { $Job.PowerShell.EndInvoke($Job.Handle) | Out-Null } catch { $null = $_ }
        $Job.PowerShell.Runspace.Dispose()
        $Job.PowerShell.Dispose()
        $Job.PowerShell = $null
    }
    $State.Busy = $false
    $State.Error = $Sync.Error
    $Ui.Progress.Value = 1

    if ($Sync.Mode -eq 'scan') {
        foreach ($id in @($Sync.Results.Keys)) {
            $Rows[$id].Status = $Sync.Results[$id].Status
            $Rows[$id].Bytes = [long]$Sync.Results[$id].Bytes
            $Rows[$id].Freed = $null
        }
        $State.Phase = 'scanned'
    } else {
        $State.TotalFreed = [long]0
        $State.Skipped = 0
        $log = @('--- {0} (GUI) ---' -f (Get-Date -Format 'yyyy-MM-dd HH:mm'))
        foreach ($id in @($Sync.Results.Keys)) {
            $res = $Sync.Results[$id]
            $Rows[$id].Status = $res.Status
            if ($null -ne $res.Freed) {
                $Rows[$id].Freed = [long]$res.Freed
                $State.TotalFreed += [long]$res.Freed
                $State.Skipped += [int]$res.Skipped
                $log += '{0}: {1}' -f $id, (Format-WcSize $res.Freed)
            }
        }
        $log += 'Total: {0}, skipped files: {1}' -f (Format-WcSize $State.TotalFreed), $State.Skipped
        try { Add-Content -LiteralPath $LogPath -Value $log -Encoding UTF8 } catch { $null = $_ }
        $State.Phase = 'cleaned'
    }
    Update-View
}

$Timer.Add_Tick({ Update-Progress })

# ---------------------------------------------------------------------------
# Settings tab
# ---------------------------------------------------------------------------
$TweakRows = [ordered]@{}
$TweakHeaders = @{}
$TweakState = @{ Loaded = $false; Message = ''; Count = 0; Errors = @() }

function New-TweakHeader([string]$Key) {
    $text = New-Object Windows.Controls.TextBlock
    $text.FontWeight = 'SemiBold'
    $text.Margin = '12,12,12,4'
    $text.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Accent')
    [void]$Ui.TweakRows.Children.Add($text)
    $TweakHeaders[$Key] = $text
}

function New-TweakRow($Tweak) {
    $border = New-Object Windows.Controls.Border
    $border.BorderThickness = '0,0,0,1'
    $border.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty, 'Line')
    $border.Padding = '12,9,12,9'

    $grid = New-Object Windows.Controls.Grid
    foreach ($w in '*', 'Auto') {
        $col = New-Object Windows.Controls.ColumnDefinition
        $col.Width = $GridLength.ConvertFromString($w)
        $grid.ColumnDefinitions.Add($col)
    }

    $name = New-Object Windows.Controls.TextBlock
    $name.TextWrapping = 'Wrap'
    $name.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Fg')
    $note = New-Object Windows.Controls.TextBlock
    $note.TextWrapping = 'Wrap'
    $note.FontSize = 12
    $note.Margin = '0,2,0,0'
    $note.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Muted')
    $texts = New-Object Windows.Controls.StackPanel
    $texts.Margin = '4,0,0,0'
    [void]$texts.Children.Add($name)
    [void]$texts.Children.Add($note)
    $check = New-Object Windows.Controls.CheckBox
    $check.IsChecked = $Tweak.Recommended
    $check.Content = $texts

    $status = New-Object Windows.Controls.TextBlock
    $status.VerticalAlignment = 'Center'
    $status.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Muted')
    $undo = New-Object Windows.Controls.Button
    $undo.Style = $Window.FindResource('BtnSmall')
    $undo.Margin = '10,0,0,0'
    $undo.VerticalAlignment = 'Center'
    $undo.Tag = $Tweak.Id
    $undo.Add_Click({ param($source) Invoke-Tweak 'undo' @([string]$source.Tag) })
    $right = New-Object Windows.Controls.StackPanel
    $right.Orientation = 'Horizontal'
    $right.Margin = '16,0,0,0'
    [void]$right.Children.Add($status)
    [void]$right.Children.Add($undo)
    [Windows.Controls.Grid]::SetColumn($right, 1)

    [void]$grid.Children.Add($check)
    [void]$grid.Children.Add($right)
    $border.Child = $grid
    [void]$Ui.TweakRows.Children.Add($border)

    [pscustomobject]@{
        Tweak = $Tweak; Check = $check; NameText = $name; NoteText = $note; StatusText = $status
        UndoBtn = $undo; Status = ''; CanUndo = $false; Limits = @()
    }
}

$AllTweaks = @(Get-WcTweak)
foreach ($group in $true, $false) {
    New-TweakHeader $(if ($group) { 'TweakGroupRecommended' } else { 'TweakGroupOptional' })
    foreach ($t in $AllTweaks | Where-Object { $_.Recommended -eq $group }) { $TweakRows[$t.Id] = New-TweakRow $t }
}

function Get-TweakStatusText($Row) {
    switch ($Row.Status) {
        'Applied' { if ($Row.CanUndo) { T 'TweakApplied' } else { T 'TweakAlready' } }
        'NoLimit' { T 'TweakNoLimit' }
        'NeedsAdmin' { T 'TweakNeedsAdmin' }
        'OtherUser' { T 'TweakOtherUser' }
        'Failed' { T 'TweakFailed' }
        default {
            $cpu = @($Row.Limits | Where-Object { $_.Name -in 'numproc', 'onecpu' })
            if ($cpu.Count -gt 0) {
                (T 'TweakLimitCpu') -f $(if ($cpu.Name -contains 'onecpu') { 1 } else { $cpu[0].Value })
            } elseif (@($Row.Limits).Count -gt 0) { T 'TweakLimitMemory' } else { '' }
        }
    }
}

function Get-SelectedTweak { $TweakRows.Values | Where-Object { $_.Check.IsEnabled -and $_.Check.IsChecked } }

function Update-TweakView {
    foreach ($key in $TweakHeaders.Keys) { $TweakHeaders[$key].Text = T $key }
    $Ui.TweakApplyBtn.Content = T 'TweakApply'
    $Ui.TweakUndoAllBtn.Content = T 'TweakUndoAll'
    $turkish = (Get-WcLanguage) -eq 'tr'
    foreach ($row in $TweakRows.Values) {
        $row.NameText.Text = if ($turkish) { $row.Tweak.Tr } else { $row.Tweak.En }
        $row.NoteText.Text = if ($turkish) { $row.Tweak.TrNote } else { $row.Tweak.EnNote }
        $row.StatusText.Text = Get-TweakStatusText $row
        $row.UndoBtn.Content = T 'TweakUndo'
        $row.UndoBtn.Visibility = if ($row.CanUndo) { 'Visible' } else { 'Collapsed' }
        $row.Check.IsEnabled = $row.Status -in 'Available', 'Failed'
    }
    if ($TweakState.Message) {
        $Ui.TweakSummary.Text = (T $TweakState.Message) -f $TweakState.Count
        $Ui.TweakDetail.Text = if ($TweakState.Count -gt 0) { T 'TweakRestart' } else { '' }
    } else {
        $Ui.TweakSummary.Text = T 'TweakIntro'
        $Ui.TweakDetail.Text = T 'TweakIntroDetail'
        if (@($TweakRows.Values | Where-Object { $_.Status -eq 'OtherUser' }).Count -gt 0) {
            $Ui.TweakDetail.Text = T 'TweakOtherUserNote'
        }
    }
    if ($TweakState.Errors.Count -gt 0) {
        $Ui.TweakDetail.Text = (T 'Error') -f ($TweakState.Errors -join '; ')
    }
    $Ui.TweakApplyBtn.IsEnabled = @(Get-SelectedTweak).Count -gt 0
    $Ui.TweakUndoAllBtn.IsEnabled = @($TweakRows.Values | Where-Object { $_.CanUndo }).Count -gt 0
}

function Read-TweakRow($Row) {
    try {
        $now = Get-WcTweakStatus -Tweak $Row.Tweak -BackupPath $TweakBackupPath
        $Row.Status = $now.Status
        $Row.CanUndo = $now.CanUndo
        $Row.Limits = $now.Limits
        if ($Row.Status -eq 'NoLimit') { $Row.Check.IsChecked = $false }
    } catch {
        $Row.Status = 'Failed'
        $Row.CanUndo = $false
        $TweakState.Errors += $_.Exception.Message
    }
}

function Import-TweakStatus {
    $TweakState.Loaded = $true
    $TweakState.Errors = @()
    foreach ($row in $TweakRows.Values) { Read-TweakRow $row }
    Update-TweakView
}

function Invoke-Tweak([ValidateSet('apply', 'undo')][string]$Mode, [string[]]$Ids) {
    $TweakState.Message = if ($Mode -eq 'apply') { 'TweakDone' } else { 'TweakUndone' }
    $TweakState.Count = 0
    $TweakState.Errors = @()
    $log = @('--- {0} (settings, {1}) ---' -f (Get-Date -Format 'yyyy-MM-dd HH:mm'), $Mode)
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        foreach ($id in $Ids) {
            $row = $TweakRows[$id]
            $limits = (@($row.Limits | ForEach-Object { ' {0}={1}' -f $_.Name, $_.Value }) -join '')
            $failed = ''
            try {
                if ($Mode -eq 'apply') {
                    Set-WcTweak -Tweak $row.Tweak -BackupPath $TweakBackupPath
                } else {
                    Undo-WcTweak -Tweak $row.Tweak -BackupPath $TweakBackupPath
                }
                $TweakState.Count++
                $log += '{0}: OK{1}' -f $id, $limits
            } catch {
                $failed = $_.Exception.Message
                $TweakState.Errors += '{0}: {1}' -f $row.NameText.Text, $failed
                $log += '{0}: {1}' -f $id, $failed
            }
            Read-TweakRow $row
            if ($failed) { $row.Status = 'Failed' }
            # After an undo, do not offer to apply it again right away
            if ($Mode -eq 'undo') { $row.Check.IsChecked = $false }
        }
    } finally {
        $Window.Cursor = $null
    }
    try { Add-Content -LiteralPath $LogPath -Value $log -Encoding UTF8 } catch { $null = $_ }
    Update-TweakView
}

# ---------------------------------------------------------------------------
# Events
# ---------------------------------------------------------------------------
# Current settings are read when the tab is first opened, so the window starts as fast as before
$Ui.Tabs.Add_SelectionChanged({
    if ($Ui.TweakTab.IsSelected -and -not $TweakState.Loaded) { Import-TweakStatus }
})
$Ui.TweakApplyBtn.Add_Click({ Invoke-Tweak 'apply' @(Get-SelectedTweak | ForEach-Object { $_.Tweak.Id }) })
$Ui.TweakUndoAllBtn.Add_Click({
    Invoke-Tweak 'undo' @($TweakRows.Values | Where-Object { $_.CanUndo } | ForEach-Object { $_.Tweak.Id })
})
foreach ($row in $TweakRows.Values) { $row.Check.Add_Click({ Update-TweakView }) }

$Ui.ScanBtn.Add_Click({
    foreach ($row in $Rows.Values) { $row.Status = ''; $row.Bytes = [long]0; $row.Freed = $null }
    Start-Work 'scan' @($Rows.Keys)
})

$Ui.CleanBtn.Add_Click({
    $selected = @(Get-SelectedRow)
    if ($selected.Count -eq 0) { return }
    $answer = [Windows.MessageBox]::Show($Window, ((T 'ConfirmBody') -f $selected.Count), (T 'ConfirmTitle'),
        [Windows.MessageBoxButton]::YesNo, [Windows.MessageBoxImage]::Question)
    if ($answer -ne [Windows.MessageBoxResult]::Yes) { return }
    Save-Choice
    Start-Work 'clean' @($selected | ForEach-Object { $_.Target.Id })
})

foreach ($row in $Rows.Values) {
    $row.Check.Add_Click({ if (-not $State.Busy) { Update-View } })
}

$Ui.AdvancedBox.Add_Click({ Update-View })

$Ui.LangBox.Add_SelectionChanged({
    $lang = $Ui.LangBox.SelectedItem.Tag
    if ($lang -and $lang -ne (Get-WcLanguage)) {
        Set-WcLanguage $lang
        if (-not $State.Busy) { Update-View }
        Update-TweakView
    }
})

function Set-Weekly([bool]$Enabled) {
    if (-not (Test-WcAdmin)) {
        [void][Windows.MessageBox]::Show($Window, (T 'AdminNeeded'), 'WinCleaner')
        return $false
    }
    try {
        Save-Choice
        if ($Enabled) {
            Register-WcSchedule -SourceFolder $PSScriptRoot -Day $Settings.ScheduleDay -Time $Settings.ScheduleTime
        } else {
            Unregister-WcSchedule
        }
        return $true
    } catch {
        [void][Windows.MessageBox]::Show($Window, ((T 'Error') -f $_.Exception.Message), 'WinCleaner')
        return $false
    }
}

$Ui.WeeklyBox.Add_Click({
    $want = [bool]$Ui.WeeklyBox.IsChecked
    if (-not (Set-Weekly $want)) { $Ui.WeeklyBox.IsChecked = -not $want }
})

$OnScheduleChanged = {
    if ($State.Init) { return }
    if ($Ui.DayBox.SelectedItem) { $Settings.ScheduleDay = [string]$Ui.DayBox.SelectedItem.Tag }
    if ($Ui.TimeBox.SelectedItem) { $Settings.ScheduleTime = [string]$Ui.TimeBox.SelectedItem.Tag }
    if ($Ui.WeeklyBox.IsChecked) { [void](Set-Weekly $true) } else { Save-Choice }
}
$Ui.DayBox.Add_SelectionChanged($OnScheduleChanged)
$Ui.TimeBox.Add_SelectionChanged($OnScheduleChanged)

$Window.Add_Closing({
    if ($Job.PowerShell) { $Timer.Stop(); $Job.PowerShell.Stop(); $Job.PowerShell.Dispose() }
    Save-Choice
})

function Save-WindowImage([string]$Path) {
    $root = $Window.Content
    $root.Background = $Window.Background
    $size = New-Object Windows.Size $Window.Width, $Window.Height
    $root.Measure($size)
    $root.Arrange((New-Object Windows.Rect 0, 0, $Window.Width, $Window.Height))
    $root.UpdateLayout()
    $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($Window.Width * 2)), ([int]($Window.Height * 2)), 192, 192, ([Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($root)
    $encoder = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream = [IO.File]::Create($Path)
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}

# ---------------------------------------------------------------------------
# Start
# ---------------------------------------------------------------------------
$Ui.LangBox.SelectedIndex = if ((Get-WcLanguage) -eq 'tr') { 0 } else { 1 }

foreach ($day in 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday') {
    $item = New-Object Windows.Controls.ComboBoxItem
    $item.Tag = $day
    [void]$Ui.DayBox.Items.Add($item)
    if ($day -eq $Settings.ScheduleDay) { $Ui.DayBox.SelectedItem = $item }
}
$times = @(0..23 | ForEach-Object { '{0:D2}:00' -f $_ })
if ($times -notcontains $Settings.ScheduleTime) { $times = @($times + $Settings.ScheduleTime | Sort-Object) }
foreach ($time in $times) {
    $item = New-Object Windows.Controls.ComboBoxItem
    $item.Tag = $time
    $item.Content = $time
    [void]$Ui.TimeBox.Items.Add($item)
    if ($time -eq $Settings.ScheduleTime) { $Ui.TimeBox.SelectedItem = $item }
}
$Weekly = $false
try { $Weekly = Get-WcSchedule } catch { $null = $_ }
$Ui.WeeklyBox.IsChecked = $Weekly
# After an update, refresh the weekly task's copy so scheduled runs use this version
if ($Weekly -and (Test-WcAdmin) -and -not $SelfTest) {
    try {
        Register-WcSchedule -SourceFolder $PSScriptRoot -Day $Settings.ScheduleDay -Time $Settings.ScheduleTime
    } catch { $null = $_ }
}
Update-View
Update-TweakView
$State.Init = $false

if ($SelfTest) {
    foreach ($lang in 'en', 'tr') {
        Set-WcLanguage $lang
        Start-Work 'scan' @($Rows.Keys)
        if ($State.Error) { throw "Scan failed: $($State.Error)" }
        Write-Output ('[{0}] {1}' -f $lang, $Ui.Summary.Text)
        foreach ($row in $Rows.Values) {
            Write-Output ('  {0,-45} {1,12}  {2}' -f $row.NameText.Text, $row.SizeText.Text, $row.StatusText.Text)
        }
        if ($ScreenshotFolder) { Save-WindowImage (Join-Path $ScreenshotFolder "window-$lang.png") }

        $Ui.Tabs.SelectedItem = $Ui.TweakTab
        Import-TweakStatus
        if ($TweakState.Errors.Count -gt 0) { throw "Reading settings failed: $($TweakState.Errors -join '; ')" }
        foreach ($row in $TweakRows.Values) {
            Write-Output ('  {0,-50} {1}' -f $row.NameText.Text, $row.StatusText.Text)
        }
        if ($ScreenshotFolder) { Save-WindowImage (Join-Path $ScreenshotFolder "settings-$lang.png") }
        $Ui.Tabs.SelectedItem = $Ui.CleanTab
    }
    $Window.Close()
    return
}

[void]$Window.ShowDialog()
