# Installs RotationGod into World of Warcraft: Forever, and updates it from its GitHub page.
# It changes files only inside Interface\AddOns\RotationGod, and only when you press the button. It sends nothing about you.
# Besides that it keeps one small folder, %LOCALAPPDATA%\RotationGod, for the place of your game and the last download,
# and a Start menu shortcut to open this window again. "Start with Windows" is one more shortcut, only if you switch it on.
# -Do find, look or install works without the window. -Picture draws the window into a file, -Press presses its button first. The tests use those.
param([string]$Do = '', [string]$AddOns = '', [string]$Source = '', [string]$Data = "$env:LOCALAPPDATA\RotationGod", [string]$Feed = 'https://api.github.com/repos/SoftJazz1/RotationGod/releases/latest',
    [string]$Links = '', [string]$Startup = '', [string]$Picture = '', [switch]$Press, [switch]$Quiet)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$Here = $PSScriptRoot
if (-not $Links) { $Links = [Environment]::GetFolderPath('Programs') }
if (-not $Startup) { $Startup = [Environment]::GetFolderPath('Startup') }

#------------------------------------------------------------------------------- the work, without a window
$Work = {
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    function Answer($ok, $text, $version = '', $kind = '') { [pscustomobject]@{ ok = $ok; text = $text; version = $version; kind = $kind } }
    function VersionIn($folder) {
        $toc = Join-Path $folder 'RotationGod.toc'
        if (-not (Test-Path -LiteralPath $toc)) { return }
        $m = [regex]::Match([IO.File]::ReadAllText($toc), '(?m)^## Version: (\d+\.\d+\.\d+)\s*$'); if ($m.Success) { [version]$m.Groups[1].Value }
    }
    function Same($a, $b) { (Test-Path -LiteralPath $b) -and (Get-FileHash -LiteralPath $a).Hash -eq (Get-FileHash -LiteralPath $b).Hash }
    # From any folder of the game to its AddOns folder. Only the Forever client counts.
    function AddOnsFrom($path) {
        if (-not $path) { return }
        $at = [string]$path
        for ($i = 0; $i -lt 6 -and $at; $i++) {
            $forever = if ((Split-Path $at -Leaf) -eq '_forever_') { $at } else { Join-Path $at '_forever_' }
            if (Test-Path -LiteralPath $forever -PathType Container) { return Join-Path $forever 'Interface\AddOns' }
            $at = Split-Path $at -Parent
        }
    }
    function FindGame($data) {
        $places = New-Object Collections.ArrayList
        $note = Join-Path $data 'game.txt'
        if (Test-Path -LiteralPath $note) { [void]$places.Add([IO.File]::ReadAllText($note).Trim()) }
        foreach ($key in 'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft', 'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft') {
            try { [void]$places.Add((Get-ItemProperty -Path $key -ErrorAction Stop).InstallPath) } catch { }
        }
        try { foreach ($one in Get-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction Stop) { if ($one.DisplayName -like 'World of Warcraft*') { [void]$places.Add($one.InstallLocation) } } } catch { }
        foreach ($disk in [IO.DriveInfo]::GetDrives()) {
            if ($disk.DriveType -ne 'Fixed' -or -not $disk.IsReady) { continue }
            foreach ($in in '', 'Program Files (x86)', 'Program Files', 'Games', 'Blizzard', 'Battle.net') { [void]$places.Add([IO.Path]::Combine($disk.Name, $in, 'World of Warcraft')) }
        }
        foreach ($place in $places) { try { $found = AddOnsFrom $place; if ($found) { return $found } } catch { } }
    }
    # The newest release on GitHub: version, file, or what went wrong.
    function Newest($feed) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        try { $release = Invoke-RestMethod -Uri $feed -UseBasicParsing -TimeoutSec 20 -Headers @{ 'User-Agent' = 'RotationGod' } } catch { return @{ why = "GitHub didn't answer. Check your connection and try again in a while." } }
        if ([string]$release.tag_name -notmatch '^v(\d+\.\d+\.\d+)$') { return @{ why = "The newest version on GitHub couldn't be read." } }
        $new = [version]$Matches[1]
        $file = @($release.assets | Where-Object { $_.name -eq "RotationGod-$new.zip" })[0]
        if (-not $file) { return @{ why = "Version $new has no download yet. Try again later." } }
        $from = [string]$file.browser_download_url
        $page = if ($feed -like 'https://api.github.com/*') { 'https://github.com/SoftJazz1/RotationGod/releases/download/' } else { $feed.Substring(0, $feed.LastIndexOf('/') + 1) } # the second one is for tests
        if (-not $from.StartsWith($page, 'Ordinal') -or [string]$file.digest -notmatch '^sha256:[0-9a-f]{64}$' -or [long]$file.size -gt 50MB) { return @{ why = "The download for $new doesn't look right, so nothing was changed." } }
        @{ version = $new; from = $from; digest = [string]$file.digest }
    }
    # Downloads it into the data folder and unpacks what belongs to RotationGod. The answer is that folder, or why not.
    function Fetch($new, $data) {
        $work = Join-Path $data 'download'
        if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
        $fresh = Join-Path $work 'new'; [void](New-Item -ItemType Directory -Force $fresh); $zip = Join-Path $work 'RotationGod.zip'
        try { Invoke-WebRequest -Uri $new.from -OutFile $zip -UseBasicParsing -TimeoutSec 120 -Headers @{ 'User-Agent' = 'RotationGod' } } catch { return @{ why = "The download didn't finish. Nothing was changed." } }
        if ('sha256:' + (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower() -ne $new.digest) { return @{ why = 'The download arrived damaged. Nothing was changed. Try again.' } }
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $root = [IO.Path]::GetFullPath((Join-Path $fresh 'RotationGod')) + '\'
        $box = [IO.Compression.ZipFile]::OpenRead($zip)
        try {
            foreach ($one in $box.Entries) {
                if ($one.FullName -eq 'Install RotationGod.cmd') { continue }
                $to = [IO.Path]::GetFullPath((Join-Path $fresh $one.FullName))
                if (-not $to.StartsWith($root, 'OrdinalIgnoreCase')) { return @{ why = 'The download holds files that are not part of RotationGod. Nothing was changed.' } }
                if ($one.FullName.EndsWith('/')) { continue }
                [void](New-Item -ItemType Directory -Force (Split-Path $to)); [IO.Compression.ZipFileExtensions]::ExtractToFile($one, $to, $false)
            }
        } finally { $box.Dispose() }
        if ((VersionIn $root) -ne $new.version -or -not (Test-Path -LiteralPath ($root + 'Core.lua'))) { return @{ why = 'The download is incomplete. Nothing was changed.' } }
        @{ folder = $root.TrimEnd('\') }
    }
    # Only what differs is written, the version number last, so a half-finished install can simply be run again.
    function Put($from, $addons, $data) {
        $root = [IO.Path]::GetFullPath($from).TrimEnd('\') + '\'; $home_ = Join-Path $addons 'RotationGod'; $new = VersionIn $root; $mine = VersionIn $home_
        if (-not $new) { return Answer $false 'The files to install are incomplete. Nothing was changed.' }
        # A linked folder leads somewhere else, such as a copy someone is working on.
        if ((Test-Path -LiteralPath $home_) -and ((Get-Item -LiteralPath $home_).Attributes -band [IO.FileAttributes]::ReparsePoint)) { return Answer $false 'The RotationGod folder is a link to another folder, so it is left alone.' }
        $old = Join-Path $data 'before'; if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }; [void](New-Item -ItemType Directory -Force $old)
        $names = @(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object { $_.FullName.Substring($root.Length) } | Where-Object { -not (Same ($root + $_) (Join-Path $home_ $_)) } | Sort-Object { $_ -eq 'RotationGod.toc' })
        $added = New-Object Collections.ArrayList; $swapped = New-Object Collections.ArrayList
        try {
            foreach ($name in $names) {
                $to = Join-Path $home_ $name; $keep = Join-Path $old $name
                if (Test-Path -LiteralPath $to) { [void](New-Item -ItemType Directory -Force (Split-Path $keep)); Copy-Item -LiteralPath $to -Destination $keep; [void]$swapped.Add($name) }
                else { [void](New-Item -ItemType Directory -Force (Split-Path $to)); [void]$added.Add($name) }
                for ($i = 0; ; $i++) { try { Copy-Item -LiteralPath ($root + $name) -Destination $to -Force; break } catch { if ($i -ge 4) { throw }; Start-Sleep -Milliseconds 200 } }
                try { Unblock-File -LiteralPath $to } catch { }
            }
        } catch {
            $why = $_.Exception.Message; $left = 0
            foreach ($name in $swapped) { $to = Join-Path $home_ $name; $keep = Join-Path $old $name; try { if (-not (Same $keep $to)) { Copy-Item -LiteralPath $keep -Destination $to -Force } } catch { $left++ } }
            foreach ($name in $added) { $to = Join-Path $home_ $name; if (Test-Path -LiteralPath $to) { try { Remove-Item -LiteralPath $to -Force } catch { $left++ } } }
            if ($left) { return Answer $false "It stopped halfway. Close WoW and press the button again. ($why)" }
            return Answer $false "It couldn't be installed, so everything was put back. Close WoW and try again. ($why)"
        }
        $code = @($added | Where-Object { $_ -match '\.(lua|toc|tga|ttf)$' }).Count
        $how = if (-not $mine) { 'Start WoW, or restart it if it''s open.' } elseif ($code) { 'Close WoW completely and start it again.' } else { 'In the game, type /reload.' }
        Answer $true $(if (-not $mine) { "Installed $new. $how" } elseif (-not $names.Count) { "You have $new already." } else { "Updated to $new. $how" }) "$new" $(if ($names.Count) { 'done' } else { 'same' })
    }
    # One job: look (changes nothing) or install.
    function Job($do, $addons, $source, $data, $feed) {
        try {
            $mine = if ($addons) { VersionIn (Join-Path $addons 'RotationGod') }
            $local = if ($source) { VersionIn $source }
            $new = Newest $feed
            $best = if ($new.version -and (-not $local -or $new.version -gt $local)) { $new.version } else { $local }
            if ($do -eq 'look') {
                if (-not $best -and -not $mine) { return Answer $false $new.why '' 'offline' }
                if ($best -and -not $mine) { return Answer $true "Ready to install $best." "$best" 'install' }
                if ($best -and $best -gt $mine) { return Answer $true "Update available: $best." "$best" 'update' }
                if ($new.why) { return Answer $false $new.why "$mine" 'offline' }
                return Answer $true "You have the newest version, $mine." "$mine" 'same'
            }
            if (-not $addons) { return Answer $false 'Choose your World of Warcraft folder first.' }
            if ($mine -and $best -and $best -le $mine -and -not $new.why) { return Answer $true $(if ($best -eq $mine) { "You have the newest version, $mine." } else { "You have $mine, which is newer than $best on GitHub." }) "$mine" 'same' }
            [void](New-Item -ItemType Directory -Force $data)
            if ($best -and $best -eq $local -and (-not $mine -or $local -gt $mine)) { return Put $source $addons $data }
            if ($new.why) { return Answer $false $new.why }
            $got = Fetch $new $data
            if ($got.why) { return Answer $false $got.why }
            return Put $got.folder $addons $data
        } catch { return Answer $false "That didn't work: $($_.Exception.Message)" }
    }
}
. $Work

# Started from inside AddOns, that is the game. Started from an unpacked download, the files are right here.
$mineAt = Split-Path $Here -Parent
$inside = (Split-Path (Split-Path $mineAt -Parent) -Leaf) -eq 'AddOns'
if (-not $AddOns) { $AddOns = if ($inside) { Split-Path $mineAt -Parent } else { FindGame $Data } }
if (-not $Source -and -not $inside -and (VersionIn $mineAt)) { $Source = $mineAt }
if ($Do -eq 'find') { return [string]$AddOns }
if ($Do) { return Job $Do $AddOns $Source $Data $Feed | ConvertTo-Json -Compress }

#------------------------------------------------------------------------------- the window
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
if (-not ('RotationGodShell' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public class RotationGodShell {
    [DllImport("shell32.dll")] static extern int SetCurrentProcessExplicitAppUserModelID([MarshalAs(UnmanagedType.LPWStr)] string id);
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int what, ref int value, int size);
    public static void Own() { try { SetCurrentProcessExplicitAppUserModelID("RotationGod.Updater"); } catch { } }
    public static void Round(IntPtr h) { int v = 2; try { DwmSetWindowAttribute(h, 33, ref v, 4); } catch { } }
}
'@
}
# One window at a time.
$first = $false
$one = New-Object Threading.Mutex $true, 'Local\RotationGodUpdater', ([ref]$first)
if (-not $first -and -not $Picture) { return }
[RotationGodShell]::Own()
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
  Title="RotationGod" Width="400" SizeToContent="Height" WindowStyle="None" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" Background="#111318"
  Foreground="#F1F3F7" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
 <WindowChrome.WindowChrome><WindowChrome CaptionHeight="52" CornerRadius="0" GlassFrameThickness="0,0,0,1" ResizeBorderThickness="0" UseAeroCaptionButtons="False"/></WindowChrome.WindowChrome>
 <Window.Resources>
  <Style x:Key="Card" TargetType="Border"><Setter Property="Background" Value="#1A1D24"/><Setter Property="BorderBrush" Value="#303641"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="8"/><Setter Property="Padding" Value="14,12"/><Setter Property="Margin" Value="0,0,0,10"/></Style>
  <Style x:Key="Small" TargetType="TextBlock"><Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#A4ACBA"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
  <Style TargetType="Button">
   <Setter Property="Foreground" Value="#F1F3F7"/><Setter Property="Background" Value="#242832"/><Setter Property="BorderBrush" Value="#303641"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Padding" Value="14,7"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#F1F3F7"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Bare" TargetType="Button">
   <Setter Property="Width" Value="32"/><Setter Property="Height" Value="28"/><Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="b" Background="Transparent" CornerRadius="6"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#2D323E"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="CheckBox">
   <Setter Property="Foreground" Value="#F1F3F7"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
    <Grid Background="Transparent"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
     <ContentPresenter VerticalAlignment="Center"/>
     <Border x:Name="t" Grid.Column="1" Width="36" Height="20" CornerRadius="10" Background="#242832" BorderBrush="#303641" BorderThickness="1" VerticalAlignment="Center" Margin="12,0,0,0"><Ellipse x:Name="k" Width="12" Height="12" Fill="#717A89" HorizontalAlignment="Left" Margin="3,0"/></Border>
    </Grid>
    <ControlTemplate.Triggers>
     <Trigger Property="IsChecked" Value="True"><Setter TargetName="t" Property="Background" Value="#69A7FF"/><Setter TargetName="t" Property="BorderBrush" Value="#69A7FF"/><Setter TargetName="k" Property="Fill" Value="#111318"/><Setter TargetName="k" Property="HorizontalAlignment" Value="Right"/></Trigger>
     <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="t" Property="BorderBrush" Value="#F1F3F7"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <Border Background="#111318" BorderBrush="#303641" BorderThickness="1"><DockPanel>
  <Grid DockPanel.Dock="Top" Height="52" Margin="14,0,10,0">
   <StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Image x:Name="Logo" Width="26" Height="26" RenderOptions.BitmapScalingMode="HighQuality"/><TextBlock Text="RotationGod" FontSize="16" FontWeight="Bold" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
    <Button x:Name="Min" Style="{StaticResource Bare}" ToolTip="Minimize"><Rectangle Width="11" Height="1.5" Fill="#A4ACBA"/></Button>
    <Button x:Name="Quit" Style="{StaticResource Bare}" ToolTip="Close"><Path Data="M0,0 L10,10 M10,0 L0,10" Stroke="#A4ACBA" StrokeThickness="1.5"/></Button>
   </StackPanel>
  </Grid>
  <StackPanel Margin="14,0,14,4">
   <Border Style="{StaticResource Card}"><StackPanel>
    <DockPanel><Ellipse x:Name="Dot" Width="10" Height="10" Fill="#717A89" Margin="0,1,10,0" VerticalAlignment="Center"/><TextBlock x:Name="Status" Text="Looking for your game" FontSize="15" FontWeight="SemiBold" TextWrapping="Wrap" VerticalAlignment="Center"/></DockPanel>
    <TextBlock x:Name="Note" Style="{StaticResource Small}" Margin="20,3,0,0"/>
    <Button x:Name="Go" Content="Install" Margin="0,12,0,0" Padding="14,9" Background="#69A7FF" BorderBrush="#69A7FF" Foreground="#111318"/>
   </StackPanel></Border>
   <Border Style="{StaticResource Card}"><DockPanel><Button x:Name="Change" DockPanel.Dock="Right" Content="Change" Margin="12,0,0,0" VerticalAlignment="Center"/>
    <StackPanel VerticalAlignment="Center"><TextBlock Text="World of Warcraft folder"/><TextBlock x:Name="Folder" Style="{StaticResource Small}" Margin="0,2,0,0"/></StackPanel></DockPanel></Border>
   <Border Style="{StaticResource Card}"><CheckBox x:Name="Auto"><StackPanel><TextBlock Text="Start with Windows"/><TextBlock Style="{StaticResource Small}" Margin="0,2,0,0" Text="Opens minimized and tells you about updates. It never updates by itself."/></StackPanel></CheckBox></Border>
  </StackPanel>
 </DockPanel></Border>
</Window>
'@
$Window = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$Ui = @{}; foreach ($n in 'Logo', 'Min', 'Quit', 'Dot', 'Status', 'Note', 'Go', 'Change', 'Folder', 'Auto') { $Ui[$n] = $Window.FindName($n) }
$State = @{ addons = $AddOns; source = $Source; job = $null; kind = ''; next = [DateTime]::MinValue }
$Colors = @{ soft = '#717A89'; accent = '#69A7FF'; good = '#42C993'; bad = '#EF7272' }
function Paint($name) { [Windows.Media.BrushConverter]::new().ConvertFromString($Colors[$name]) }
$fonts = Join-Path (Split-Path $Here) 'Media\Fonts'
if (Test-Path -LiteralPath $fonts) { $Window.FontFamily = New-Object Windows.Media.FontFamily ([Uri]($fonts + '\')), './#Inter, Segoe UI' }
$ico = Join-Path $Here 'RotationGod.ico'
if (Test-Path -LiteralPath $ico) {
    $Window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$ico, 'None', 'OnLoad')
    $Ui.Logo.Source = [Windows.Media.Imaging.BitmapDecoder]::Create([Uri]$ico, 'None', 'OnLoad').Frames | Sort-Object PixelWidth | Select-Object -Last 1
}
function Say($color, $text, $note) { $Ui.Dot.Fill = Paint $color; $Ui.Status.Text = $text; $Ui.Note.Text = $note; $Ui.Note.Visibility = if ($note) { 'Visible' } else { 'Collapsed' } }
function Link($file, $quiet) {
    $target = Join-Path $State.addons 'RotationGod\Updater\RotationGod.ps1'
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($file)
    $s.TargetPath = Join-Path $env:SystemRoot 'System32\conhost.exe'
    $s.Arguments = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $target + '"' + $(if ($quiet) { ' -Quiet' })
    $s.WorkingDirectory = Split-Path $target; $s.IconLocation = Join-Path (Split-Path $target) 'RotationGod.ico'; $s.WindowStyle = 7; $s.Description = 'Checks for RotationGod updates'
    $s.Save()
}
function Installed { [bool]($State.addons -and (VersionIn (Join-Path $State.addons 'RotationGod'))) }
function Refresh {
    $Ui.Folder.Text = if ($State.addons) { Split-Path (Split-Path (Split-Path $State.addons)) } else { 'Not found. Choose the folder World of Warcraft is in.' }
    $Ui.Auto.IsEnabled = Installed
}
# Work happens beside the window, so it never freezes.
function Begin($do) {
    if ($State.job) { return }
    $Ui.Go.IsEnabled = $false; $Ui.Change.IsEnabled = $false
    if ($do -eq 'install') { Say 'accent' 'Installing' '' } elseif (-not $State.kind) { Say 'soft' 'Looking for the newest version' '' }
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript("param(`$do, `$addons, `$source, `$data, `$feed)`n" + $Work.ToString() + "`nJob `$do `$addons `$source `$data `$feed").AddArgument($do).AddArgument($State.addons).AddArgument($State.source).AddArgument($Data).AddArgument($Feed)
    $State.job = @{ do = $do; ps = $ps; wait = $ps.BeginInvoke() }
    $State.next = [DateTime]::Now.AddMinutes(30)
}
function Finish {
    $job = $State.job; $State.job = $null
    try { $r = @($job.ps.EndInvoke($job.wait))[-1] } catch { $r = Answer $false "That didn't work: $($_.Exception.Message)" }
    $job.ps.Dispose()
    if (-not $r) { $r = Answer $false "That didn't work. Try again." }
    $was = $State.kind; $State.kind = $r.kind; $Ui.Change.IsEnabled = $true; Refresh
    $Ui.Go.Content = if ($r.kind -eq 'update') { 'Update' } elseif (Installed) { 'Check for updates' } else { 'Install' }
    $Ui.Go.IsEnabled = [bool]$State.addons
    if ($job.do -eq 'install') {
        $first, $rest = $r.text -split '(?<=\d\.) ', 2
        if (-not $r.ok) { Say 'bad' "That didn't work" $r.text; return }
        Say 'good' $first $rest
        $State.source = ''; try { [IO.File]::WriteAllText((Join-Path $Data 'game.txt'), $State.addons) } catch { }
        try { if (Test-Path -LiteralPath $Links) { Link (Join-Path $Links 'RotationGod Updater.lnk') $false } } catch { }
        if ($r.kind -eq 'done') { $State.kind = 'done' }
    } elseif ($r.kind -eq 'offline') { if ($was -ne 'done') { Say $(if (Installed) { 'soft' } else { 'bad' }) $(if ($r.version) { "Version $($r.version) installed" } else { 'No connection' }) $r.text } }
    elseif (-not $State.addons) { Say 'bad' 'Where is your game?' 'World of Warcraft: Forever was not found. Press Change and choose its folder.' }
    elseif ($r.kind -eq 'same') { if ($was -ne 'done') { Say 'good' $r.text '' } }
    else {
        Say 'accent' $r.text $(if ($r.kind -eq 'update') { 'Press Update when it suits you.' } else { 'It goes into your AddOns folder and nowhere else.' })
        if ($r.kind -eq 'update' -and $was -ne 'update' -and $Window.WindowState -eq 'Minimized') { $Window.TaskbarItemInfo = New-Object Windows.Shell.TaskbarItemInfo; $Window.TaskbarItemInfo.ProgressState = 'Paused'; $Window.TaskbarItemInfo.ProgressValue = 1 }
    }
    $Window.Title = if ($r.kind -eq 'update') { 'Update available - RotationGod' } else { 'RotationGod' }
}
$Ui.Min.Add_Click({ $Window.WindowState = 'Minimized' }); $Ui.Quit.Add_Click({ $Window.Close() })
$Ui.Go.Add_Click({ if ($Ui.Go.Content -eq 'Check for updates') { $State.kind = ''; Begin 'look' } else { Begin 'install' } })
$Ui.Change.Add_Click({
    $pick = New-Object Windows.Forms.FolderBrowserDialog; $pick.Description = 'Choose the folder World of Warcraft is in.'; $pick.ShowNewFolderButton = $false
    if ($pick.ShowDialog() -ne 'OK') { return }
    $found = AddOnsFrom $pick.SelectedPath
    if (-not $found) { Say 'bad' "That isn't it" 'World of Warcraft: Forever is not in that folder. It holds a folder named _forever_.'; return }
    $State.addons = $found; $State.kind = ''; Refresh; Begin 'look'
})
$autoFile = Join-Path $Startup 'RotationGod Updater.lnk'
$Ui.Auto.IsChecked = Test-Path -LiteralPath $autoFile
$Ui.Auto.Add_Click({ try { if ($Ui.Auto.IsChecked) { Link $autoFile $true } elseif (Test-Path -LiteralPath $autoFile) { Remove-Item -LiteralPath $autoFile -Force } } catch { $Ui.Auto.IsChecked = -not $Ui.Auto.IsChecked } })
$Window.Add_StateChanged({ if ($Window.WindowState -ne 'Minimized') { $Window.TaskbarItemInfo = $null } })
$Window.Add_SourceInitialized({ [RotationGodShell]::Round((New-Object Windows.Interop.WindowInteropHelper $Window).Handle) })
$clock = New-Object Windows.Threading.DispatcherTimer; $clock.Interval = [TimeSpan]::FromMilliseconds(200)
$clock.Add_Tick({
    if ($State.job) { if ($State.job.wait.IsCompleted) { Finish } }
    elseif ([DateTime]::Now -ge $State.next -and $State.kind -ne 'done') { Begin 'look' }
    # For checking how it looks, without anyone at the screen.
    if ($Press -and -not $State.job -and $State.kind) { $script:Press = $false; Begin 'install' }
    elseif ($Picture -and -not $State.job -and $State.kind) {
        $clock.Stop(); $Window.UpdateLayout(); $body = $Window.Content; $scale = 2
        $shot = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($body.ActualWidth * $scale)), ([int]($body.ActualHeight * $scale)), (96 * $scale), (96 * $scale), ([Windows.Media.PixelFormats]::Pbgra32)
        $shot.Render($body); $png = New-Object Windows.Media.Imaging.PngBitmapEncoder; $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($shot))
        $file = [IO.File]::Create($Picture); $png.Save($file); $file.Close(); $Window.Close()
    }
})
Refresh; if ($Quiet) { $Window.WindowState = 'Minimized' }
if ($Picture) { $Window.WindowStartupLocation = 'Manual'; $Window.Left = -3000; $Window.Top = 0; $Window.ShowActivated = $false; $Window.ShowInTaskbar = $false }
$clock.Start(); [void]$Window.ShowDialog(); if ($first) { $one.ReleaseMutex() }
