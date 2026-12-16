# Paste into UnholyOS.ps1
# Types Windows clipboard text into QEMU or VMware Workstation.

param(
  [switch]$Check,
  [int]$QemuPid = 0,
  [string]$Text,
  [ValidateRange(1,1000)][int]$HoldMs = 5,
  [ValidateRange(0,1000)][int]$GapMs = 5,
  [ValidateSet('Auto','QEMU','VMware')][string]$Hypervisor = 'Auto',
  [string]$VmxPath
)
$ErrorActionPreference = 'Stop'
$logPath = Join-Path $PSScriptRoot 'UnholyOS-paste.log'
$sent = 0
function Write-PasteStatus([string]$message) {
  Write-Host $message
  try {
    Add-Content -LiteralPath $logPath -Value ("{0:yyyy-MM-dd HH:mm:ss} {1}" -f (Get-Date), $message) -ErrorAction Stop
  } catch {
    Write-Warning 'Could not write the diagnostic log.'
  }
}
trap {
  Write-PasteStatus ("ERROR after $sent completed key(s): " + $_.Exception.Message)
  exit 1
}
Write-PasteStatus "Starting UnholyOS paste (PowerShell $($PSVersionTable.PSVersion), PID $PID)."

function Ensure-Win32Type {
  if (-not ('UnholyPaste.Win32' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace UnholyPaste {
  public static class Win32 {
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int n);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
    [StructLayout(LayoutKind.Sequential)] struct KEYBDINPUT {
      public ushort vk, scan; public uint flags, time; public UIntPtr extra;
    }
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT {
      public int dx, dy; public uint data, flags, time; public UIntPtr extra;
    }
    [StructLayout(LayoutKind.Explicit)] struct INPUTUNION {
      [FieldOffset(0)] public KEYBDINPUT keyboard;
      [FieldOffset(0)] public MOUSEINPUT mouse;
    }
    [StructLayout(LayoutKind.Sequential)] struct INPUT {
      public uint type; public INPUTUNION data;
    }
    [DllImport("user32.dll", SetLastError=true)]
    static extern uint SendInput(uint count, INPUT[] inputs, int size);
    public static void SendScan(ushort scan, bool shift, bool up) {
      INPUT[] items = shift ? new INPUT[2] : new INPUT[1];
      uint flag = 8u | (up ? 2u : 0u);
      if (shift) {
        int si = up ? 1 : 0;
        int ki = up ? 0 : 1;
        items[si].type = 1;
        items[si].data.keyboard.scan = 0x2A;
        items[si].data.keyboard.flags = flag;
        items[ki].type = 1;
        items[ki].data.keyboard.scan = scan;
        items[ki].data.keyboard.flags = flag;
      } else {
        items[0].type = 1;
        items[0].data.keyboard.scan = scan;
        items[0].data.keyboard.flags = flag;
      }
      if (SendInput((uint)items.Length, items, Marshal.SizeOf(typeof(INPUT))) != items.Length)
        throw new InvalidOperationException("Windows rejected keyboard input (check administrator level). Error: " + Marshal.GetLastWin32Error());
    }
  }
}
'@
  }
}

$plain = [ordered]@{ ' ' = 'spc'; '-' = 'minus'; '=' = 'equal'; '[' = 'bracket_left'; ']' = 'bracket_right'; ';' = 'semicolon'; "'" = 'apostrophe'; ',' = 'comma'; '.' = 'dot'; '/' = 'slash'; '\' = 'backslash'; [string][char]96 = 'grave_accent' }
$shifted = [ordered]@{ '!' = '1'; '@' = '2'; '#' = '3'; '$' = '4'; '%' = '5'; '^' = '6'; '&' = '7'; '*' = '8'; '(' = '9'; ')' = '0'; '_' = 'minus'; '+' = 'equal'; '{' = 'bracket_left'; '}' = 'bracket_right'; ':' = 'semicolon'; '"' = 'apostrophe'; '<' = 'comma'; '>' = 'dot'; '?' = 'slash'; '|' = 'backslash'; '~' = 'grave_accent' }
$scan = @{
  '1'=0x02; '2'=0x03; '3'=0x04; '4'=0x05; '5'=0x06; '6'=0x07; '7'=0x08; '8'=0x09; '9'=0x0A; '0'=0x0B
  minus=0x0C; equal=0x0D; ret=0x1C; spc=0x39
  q=0x10; w=0x11; e=0x12; r=0x13; t=0x14; y=0x15; u=0x16; i=0x17; o=0x18; p=0x19
  bracket_left=0x1A; bracket_right=0x1B
  a=0x1E; s=0x1F; d=0x20; f=0x21; g=0x22; h=0x23; j=0x24; k=0x25; l=0x26
  semicolon=0x27; apostrophe=0x28; grave_accent=0x29; backslash=0x2B
  z=0x2C; x=0x2D; c=0x2E; v=0x2F; b=0x30; n=0x31; m=0x32; comma=0x33; dot=0x34; slash=0x35
}

function Get-QemuGuests {
  Get-CimInstance Win32_Process -Filter "Name LIKE 'qemu-system%.exe'" | ForEach-Object {
    $proc = Get-Process -Id $_.ProcessId -ErrorAction SilentlyContinue
    if ($proc -and ($_.CommandLine -match 'unholyos' -or $proc.MainWindowTitle -match 'unholyos')) {
      [pscustomobject]@{
        Kind = 'QEMU'; Id = [int]$_.ProcessId; CommandLine = $_.CommandLine
        Window = $proc.MainWindowHandle; Title = $proc.MainWindowTitle
      }
    }
  }
}

function Get-VmwareGuests([string]$selectedPath) {
  $vmrun = (Get-Command vmrun.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
  if (!$vmrun) {
    $vmrun = foreach ($base in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
      if (!$base) { continue }
      $candidate = Join-Path $base 'VMware\VMware Workstation\vmrun.exe'
      if (Test-Path -LiteralPath $candidate -PathType Leaf) { $candidate; break }
    }
  }
  if (!$vmrun) { return }

  $running = & $vmrun -T ws list
  if ($LASTEXITCODE -ne 0) { throw 'vmrun could not list the running VMware guests.' }
  foreach ($line in $running) {
    $path = $line.Trim()
    if ($path -notmatch '\.vmx$' -or ($selectedPath -and $selectedPath -ne $path)) { continue }
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { continue }
    $settings = @{}
    foreach ($setting in Get-Content -LiteralPath $path) {
      if ($setting -match '^\s*(displayName|RemoteDisplay\.vnc\.(?:enabled|ip|port)|[^\s=]+\.fileName)\s*=\s*"([^"]*)"') {
        $settings[$Matches[1]] = $Matches[2]
      }
    }
    $title = $settings['displayName']
    $bootImage = $settings.Values | Where-Object { $_ -match '([^\\/]*unholyos[^\\/]*\.iso)$' } | Select-Object -First 1
    if (!$selectedPath -and $title -notmatch 'unholyos' -and [IO.Path]::GetFileName($path) -notmatch 'unholyos' -and !$bootImage) { continue }
    [pscustomobject]@{
      Kind = 'VMware'; Path = $path; Title = $title
      VncEnabled = $settings['RemoteDisplay.vnc.enabled'] -eq 'TRUE'
      VncAddress = $settings['RemoteDisplay.vnc.ip']; VncPort = $settings['RemoteDisplay.vnc.port']
    }
  }
}

if (($QemuPid -and ($VmxPath -or $Hypervisor -eq 'VMware')) -or ($VmxPath -and $Hypervisor -eq 'QEMU')) {
  throw 'Use -QemuPid for QEMU or -VmxPath for VMware.'
}
if ($VmxPath) { $VmxPath = (Resolve-Path -LiteralPath $VmxPath).ProviderPath }
$guests = @(
  if ($Hypervisor -ne 'VMware' -and !$VmxPath) { Get-QemuGuests }
  if ($Hypervisor -ne 'QEMU' -and !$QemuPid) {
    try { Get-VmwareGuests $VmxPath }
    catch {
      if ($Hypervisor -eq 'VMware' -or $VmxPath) { throw }
      Write-Warning $_.Exception.Message
    }
  }
)
if ($QemuPid) {
  $guest = $guests | Where-Object Id -eq $QemuPid | Select-Object -First 1
  if (!$guest) { throw "PID $QemuPid is not a detected UnholyOS QEMU process." }
} elseif (!$guests.Count) {
  if ($VmxPath) { throw "vmrun did not list this VMware guest as running: $VmxPath" }
  throw "No running UnholyOS guest found for $Hypervisor. Use -VmxPath if VMware uses a generic VM name."
} elseif ($guests.Count -eq 1) {
  $guest = $guests[0]
} else {
  Ensure-Win32Type
  $foreground = [UnholyPaste.Win32]::GetForegroundWindow()
  $guest = $guests | Where-Object { $_.Kind -eq 'QEMU' -and $_.Window -ne [IntPtr]::Zero -and $_.Window -eq $foreground } | Select-Object -First 1
  if (!$guest) {
    for ($i = 0; $i -lt $guests.Count; $i++) {
      $option = $guests[$i]
      $location = if ($option.Kind -eq 'QEMU') { "PID $($option.Id)" } else { $option.Path }
      Write-Host "[$($i + 1)] $($option.Kind) $($option.Title) ($location)"
    }
    $choice = 0
    if (![int]::TryParse((Read-Host 'Enter the target number'), [ref]$choice) -or $choice -lt 1 -or $choice -gt $guests.Count) {
      throw 'No matching guest selected.'
    }
    $guest = $guests[$choice - 1]
  }
}

if ($guest.Kind -eq 'QEMU') {
  Write-PasteStatus "Selected QEMU PID $($guest.Id): $($guest.Title)"
} else {
  Write-PasteStatus "Selected VMware VM: $($guest.Title) ($($guest.Path))"
}
$customTiming = $PSBoundParameters.ContainsKey('HoldMs') -or $PSBoundParameters.ContainsKey('GapMs')
if (!$Check) {
  $clip = if ($PSBoundParameters.ContainsKey('Text')) { $Text } else { Get-Clipboard -Raw }
  if ([string]::IsNullOrEmpty($clip)) { throw 'The Windows clipboard is empty.' }
  $clip = $clip.Replace([string][char]13 + [char]10, [string][char]10).Replace([string][char]13, [string][char]10).Replace([string][char]9, '  ')
  $keys = [System.Collections.Generic.List[string]]::new($clip.Length)
  foreach ($char in $clip.ToCharArray()) {
    $key = [string]$char
    if ($char -eq [char]10) { $keys.Add('ret') }
    elseif ($key -cmatch '^[A-Z]$') { $keys.Add('shift-' + $key.ToLowerInvariant()) }
    elseif ($key -cmatch '^[a-z0-9]$') { $keys.Add($key) }
    elseif ($plain.Contains($key)) { $keys.Add($plain[$key]) }
    elseif ($shifted.Contains($key)) { $keys.Add('shift-' + $shifted[$key]) }
    else { throw ('Unsupported character U+{0:X4}. Nothing was pasted.' -f [int]$char) }
  }
  Write-PasteStatus "Prepared $($keys.Count) characters."
}

function Read-VncBytes([IO.BinaryReader]$reader, [int]$count) {
  $bytes = $reader.ReadBytes($count)
  if ($bytes.Length -ne $count) { throw 'VMware closed the VNC connection.' }
  return ,$bytes
}

function Connect-VmwareVnc([Net.Sockets.TcpClient]$client, [int]$port) {
  $connect = $client.ConnectAsync('127.0.0.1', $port)
  if (!$connect.Wait(2000)) { throw 'VMware VNC connection timed out.' }
  $client.NoDelay = $true
  $client.ReceiveTimeout = 5000
  $client.SendTimeout = 5000
  $connection = $client.GetStream()
  $inputReader = [IO.BinaryReader]::new($connection)
  $banner = [Text.Encoding]::ASCII.GetString((Read-VncBytes $inputReader 12))
  if ($banner -notmatch '^RFB 003\.(003|007|008)\n$') { throw 'Unexpected VMware VNC protocol version.' }
  $version = [int]$Matches[1]
  $versionBytes = [Text.Encoding]::ASCII.GetBytes($banner)
  $connection.Write($versionBytes, 0, $versionBytes.Length)

  if ($version -eq 3) {
    $security = Read-VncBytes $inputReader 4
    if ([BitConverter]::ToString($security) -ne '00-00-00-01') {
      throw 'This helper requires a loopback VMware VNC listener with no VNC password.'
    }
  } else {
    $securityCount = $inputReader.ReadByte()
    $security = Read-VncBytes $inputReader $securityCount
    if ($security -notcontains 1) {
      throw 'This helper requires a loopback VMware VNC listener with no VNC password.'
    }
    $connection.WriteByte(1)
    if ($version -eq 8 -and [BitConverter]::ToString((Read-VncBytes $inputReader 4)) -ne '00-00-00-00') {
      throw 'VMware rejected the VNC connection.'
    }
  }

  $connection.WriteByte(1) # Share the console with existing viewers.
  $null = Read-VncBytes $inputReader 20
  $nameLength = [Net.IPAddress]::NetworkToHostOrder($inputReader.ReadInt32())
  if ($nameLength -lt 0 -or $nameLength -gt 65536) { throw 'Invalid VMware VNC desktop name length.' }
  $null = Read-VncBytes $inputReader $nameLength
  return $connection
}

function Send-VncKey([IO.Stream]$connection, [int]$keySym, [bool]$down) {
  $message = [byte[]]@(4, [byte]$down, 0, 0, 0, 0, ($keySym -shr 8), ($keySym -band 255))
  $connection.Write($message, 0, $message.Length)
}

if ($guest.Kind -eq 'VMware') {
  $port = 0
  if (!$guest.VncEnabled -or $guest.VncAddress -ne '127.0.0.1' -or
      ![int]::TryParse($guest.VncPort, [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
    throw 'VMware needs a VNC listener on 127.0.0.1. See the Paste README for the three .vmx settings.'
  }
  $vmwareHold = if ($PSBoundParameters.ContainsKey('HoldMs')) { $HoldMs } else { 15 }
  $vmwareGap = if ($PSBoundParameters.ContainsKey('GapMs')) { $GapMs } else { 15 }
  $vncSymbols = @{ ret = 0xFF0D }
  foreach ($entry in $plain.GetEnumerator()) {
    $vncSymbols[$entry.Value] = [int][char]$entry.Key
  }
  $client = [Net.Sockets.TcpClient]::new()
  try {
    $connection = Connect-VmwareVnc $client $port
    if ($Check) { Write-PasteStatus "Verified VMware VNC on 127.0.0.1:$port."; return }
    Write-PasteStatus "Pasting via VMware VNC on 127.0.0.1:$port."
    foreach ($key in $keys) {
      $shift = $key.StartsWith('shift-')
      $base = if ($shift) { $key.Substring(6) } else { $key }
      $keySym = if ($vncSymbols.ContainsKey($base)) { $vncSymbols[$base] } else { [int][char]$base }
      # Workstation maps the keysym to a physical key, so send Shift explicitly.
      if ($shift) { Send-VncKey $connection 0xFFE1 $true }
      try {
        Send-VncKey $connection $keySym $true
        try { Start-Sleep -Milliseconds $vmwareHold }
        finally { Send-VncKey $connection $keySym $false }
      } finally {
        if ($shift) { Send-VncKey $connection 0xFFE1 $false }
      }
      $sent++
      if ($vmwareGap) { Start-Sleep -Milliseconds $vmwareGap }
    }
    Write-PasteStatus "Pasted $sent characters using VMware VNC."
  } finally {
    $client.Dispose()
  }
  return
}

function Read-MonitorPrompt {
  $response = [Text.StringBuilder]::new()
  do {
    $byte = $stream.ReadByte()
    if ($byte -lt 0) { throw 'QEMU monitor closed the connection.' }
    $null = $response.Append([char]$byte)
  } until ($response.ToString().EndsWith('(qemu) '))
  $response.ToString()
}
function Invoke-Monitor([string]$command) {
  $bytes = [Text.Encoding]::ASCII.GetBytes($command + [char]10)
  $stream.Write($bytes, 0, $bytes.Length)
  Read-MonitorPrompt
}
function Invoke-QmpRaw([string]$json) {
  $writer.WriteLine($json)
  while ($null -ne ($line = $reader.ReadLine())) {
    if ($line -match '"error"\s*:') {
      $reply = ConvertFrom-Json $line
      throw $reply.error.desc
    }
    if ($line -match '"return"\s*:') { return $line }
  }
  throw 'QEMU monitor closed the connection.'
}
function Build-QmpBatches([System.Collections.Generic.List[string]]$keyList, [int]$maxSet2Bytes) {
  $batches = [System.Collections.Generic.List[object]]::new()
  $events = [System.Collections.Generic.List[string]]::new()
  $budget = 0
  $batchChars = 0
  $shiftHeld = $false
  foreach ($k in $keyList) {
    $needShift = $k.StartsWith('shift-')
    $code = if ($needShift) { $k.Substring(6) } else { $k }
    $shiftDelta = if ($needShift -ne $shiftHeld) { if ($needShift) { 1 } else { 2 } } else { 0 }
    $closeCost = if ($needShift) { 2 } else { 0 }
    # Cap each input-send-event call under QEMU's 16-byte PS/2 buffer and end with Shift released.
    if ($budget + 3 + $shiftDelta + $closeCost -gt $maxSet2Bytes -and $events.Count -gt 0) {
      if ($shiftHeld) {
        $events.Add('{"type":"key","data":{"down":false,"key":{"type":"qcode","data":"shift"}}}')
        $shiftHeld = $false
      }
      $batches.Add([pscustomobject]@{
        Json = '{"execute":"input-send-event","arguments":{"events":[' + ($events -join ',') + ']}}'
        Chars = $batchChars
      })
      $events.Clear()
      $budget = 0
      $batchChars = 0
    }
    if ($needShift -and -not $shiftHeld) {
      $events.Add('{"type":"key","data":{"down":true,"key":{"type":"qcode","data":"shift"}}}')
      $shiftHeld = $true
      $budget += 1
    } elseif (-not $needShift -and $shiftHeld) {
      $events.Add('{"type":"key","data":{"down":false,"key":{"type":"qcode","data":"shift"}}}')
      $shiftHeld = $false
      $budget += 2
    }
    $events.Add('{"type":"key","data":{"down":true,"key":{"type":"qcode","data":"' + $code + '"}}}')
    $events.Add('{"type":"key","data":{"down":false,"key":{"type":"qcode","data":"' + $code + '"}}}')
    $budget += 3
    $batchChars++
  }
  if ($shiftHeld) {
    $events.Add('{"type":"key","data":{"down":false,"key":{"type":"qcode","data":"shift"}}}')
  }
  if ($events.Count -gt 0) {
    $batches.Add([pscustomobject]@{
      Json = '{"execute":"input-send-event","arguments":{"events":[' + ($events -join ',') + ']}}'
      Chars = $batchChars
    })
  }
  return $batches
}

# Only connect to loopback endpoints advertised by the selected process.
$endpoints = @(foreach ($m in [regex]::Matches([string]$guest.CommandLine, '(?i)(?:^|\s)-(?<kind>qmp|monitor)\s+(?:"(?<arg>[^"]+)"|(?<arg>\S+))')) {
  if ($m.Groups['arg'].Value -match '^tcp:(?<host>127\.0\.0\.1|localhost|0\.0\.0\.0|\[::1\]|\[::\]|):(?<port>\d+)(?:,|$)' -and
      $m.Groups['arg'].Value -match '(?:,server(?:=on)?)(?:,|$)') {
    $null = $m.Groups['arg'].Value -match '^tcp:(?<host>127\.0\.0\.1|localhost|0\.0\.0\.0|\[::1\]|\[::\]|):(?<port>\d+)'
    $address = if ($Matches.host -in '[::1]','[::]') { '::1' } else { '127.0.0.1' }
    [pscustomobject]@{ Kind = $m.Groups['kind'].Value.ToLowerInvariant(); Port = [int]$Matches.port; Address = $address }
  }
})
$endpoints = @($endpoints | Sort-Object @{Expression={ if ($_.Kind -eq 'qmp') { 0 } else { 1 } }})
foreach ($endpoint in $endpoints) {
  $client = [Net.Sockets.TcpClient]::new()
  $ready = $false
  $paused = $false
  try {
    $connect = $client.ConnectAsync($endpoint.Address, $endpoint.Port)
    if (!$connect.Wait(2000)) { throw 'Monitor connection timed out.' }
    $client.NoDelay = $true
    $client.ReceiveTimeout = 5000
    $client.SendTimeout = 5000
    $stream = $client.GetStream()
    $canBatchInput = $false
    if ($endpoint.Kind -eq 'qmp') {
      $reader = [IO.StreamReader]::new($stream)
      $writer = [IO.StreamWriter]::new($stream, [Text.UTF8Encoding]::new($false))
      $writer.AutoFlush = $true
      $writer.NewLine = [string][char]10
      $greeting = ConvertFrom-Json ($reader.ReadLine())
      if (!$greeting.QMP) { throw 'Invalid QMP greeting.' }
      $null = Invoke-QmpRaw '{"execute":"qmp_capabilities"}'
      $status = ConvertFrom-Json (Invoke-QmpRaw '{"execute":"query-status"}')
      $paused = !$status.return.running
      $canBatchInput = (Invoke-QmpRaw '{"execute":"query-commands"}') -match '"input-send-event"'
    } else {
      $null = Read-MonitorPrompt
      $paused = (Invoke-Monitor 'info status') -notmatch 'VM status: running'
    }
    $ready = $true
    if ($paused) { throw 'The guest is paused or stopped.' }
    if ($Check) { Write-PasteStatus "Verified $($endpoint.Kind) connection to PID $($guest.Id), port $($endpoint.Port)."; return }
    Write-PasteStatus "Pasting via $($endpoint.Kind) monitor on port $($endpoint.Port)."
    if ($endpoint.Kind -eq 'qmp' -and $canBatchInput -and !$customTiming) {
      # Cap at 8 Set-2 bytes (<= half of QEMU's 16-byte i8042 buffer) with 2ms pacing to prevent drops under Ed/GUI load.
      $batches = Build-QmpBatches $keys 8
      foreach ($batch in $batches) {
        $null = Invoke-QmpRaw $batch.Json
        $swBatch = [Diagnostics.Stopwatch]::StartNew()
        while ($swBatch.Elapsed.TotalMilliseconds -lt 2) { [Threading.Thread]::SpinWait(200) }
        $sent += $batch.Chars
      }
    } else {
      foreach ($key in $keys) {
        if ($endpoint.Kind -eq 'qmp') {
          $null = Invoke-QmpRaw ('{"execute":"human-monitor-command","arguments":{"command-line":"sendkey ' + $key + ' ' + $HoldMs + '"}}')
        } else {
          $reply = Invoke-Monitor "sendkey $key $HoldMs"
          if ($reply -match 'Error:|invalid parameter|unknown command') { throw $reply }
        }
        Start-Sleep -Milliseconds ($HoldMs + $GapMs)
        $sent++
      }
    }
    Write-PasteStatus "Pasted $($keys.Count) characters into PID $($guest.Id) using $($endpoint.Kind)."
    return
  } catch {
    # Never restart a paste after a monitor accepted any part of it.
    if ($ready) { throw }
    Write-Warning "Monitor $($endpoint.Port) unavailable: $($_.Exception.Message)"
  } finally {
    $client.Dispose()
  }
}

Ensure-Win32Type
$window = $guest.Window
if ($window -eq [IntPtr]::Zero -or ![UnholyPaste.Win32]::IsWindow($window)) {
  throw 'The selected guest has no accessible monitor or native QEMU window.'
}
if ($Check) {
  Write-PasteStatus "Detected native QEMU window for PID $($guest.Id): $($guest.Title). Keyboard injection has not been tested."
  return
}

Write-PasteStatus 'No usable monitor; switching to the QEMU window. Keep its editor focused.'
if ([UnholyPaste.Win32]::IsIconic($window)) { $null = [UnholyPaste.Win32]::ShowWindowAsync($window, 9) }
$null = [UnholyPaste.Win32]::SetForegroundWindow($window)
if ([UnholyPaste.Win32]::GetForegroundWindow() -ne $window) {
  $shell = New-Object -ComObject WScript.Shell
  $null = $shell.AppActivate($guest.Id)
}
Start-Sleep -Milliseconds 250
if ([UnholyPaste.Win32]::GetForegroundWindow() -ne $window) {
  Write-PasteStatus 'Click the selected QEMU window within 20 seconds to begin pasting.'
  $deadline = [DateTime]::UtcNow.AddSeconds(20)
  while ([UnholyPaste.Win32]::GetForegroundWindow() -ne $window -and [DateTime]::UtcNow -lt $deadline) {
    Start-Sleep -Milliseconds 100
  }
}
if ([UnholyPaste.Win32]::GetForegroundWindow() -ne $window) { throw 'Could not focus the selected QEMU window. Nothing was pasted.' }
# Allow keys held while launching or switching windows to be released.
$deadline = [DateTime]::UtcNow.AddSeconds(5)
do {
  $held = @(0x10,0x11,0x12,0x5B,0x5C,0x14 | Where-Object {
    ([UnholyPaste.Win32]::GetAsyncKeyState($_) -band 0x8000) -ne 0
  })
  if (!$held.Count) { break }
  Start-Sleep -Milliseconds 100
} while ([DateTime]::UtcNow -lt $deadline)
if ($held.Count) { throw 'Release the modifier keys before pasting.' }
Write-PasteStatus 'QEMU window focused; sending keyboard input.'
foreach ($key in $keys) {
  if ([UnholyPaste.Win32]::GetForegroundWindow() -ne $window) { throw 'QEMU lost focus; paste stopped.' }
  foreach ($modifier in 0x10,0x11,0x12,0x5B,0x5C,0x14) {
    $state = [UnholyPaste.Win32]::GetAsyncKeyState($modifier)
    if (($state -band 0x8000) -ne 0) { throw 'Release Shift, Ctrl, Alt, Windows or Caps Lock keys before pasting.' }
  }
  $shift = $key.StartsWith('shift-')
  $base = if ($shift) { $key.Substring(6) } else { $key }
  $code = [uint16]$scan[$base]
  if (!$code) { throw "Missing scan code for $key." }
  $downSent = $false
  try {
    [UnholyPaste.Win32]::SendScan($code, $shift, $false)
    $downSent = $true
    Start-Sleep -Milliseconds $HoldMs
  } finally {
    if ($downSent) { [UnholyPaste.Win32]::SendScan($code, $shift, $true) }
  }
  if ($GapMs -gt 0) { Start-Sleep -Milliseconds $GapMs }
  $sent++
}
Write-PasteStatus "Pasted $($keys.Count) characters into PID $($guest.Id) using the QEMU window."
