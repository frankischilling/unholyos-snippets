# Paste into UnholyOS

[Paste into UnholyOS.ps1](./Paste%20into%20UnholyOS.ps1) types text from the Windows clipboard into an UnholyOS guest. Open the guest editor or terminal where the text should go, then run the script in PowerShell.

```powershell
& '.\Paste into UnholyOS.ps1'
```

The script looks for running guests named UnholyOS. If several match, it uses the focused QEMU window when it can identify one. Otherwise, it asks you to select a guest. Use `-Check` to test the connection.

## QEMU

Start QEMU with a local QMP monitor for the fastest paste. Add this option to your usual QEMU command and use a free port.

```text
-qmp tcp:127.0.0.1:4444,server=on,wait=off
```

The script reads the port from the running QEMU process. It also supports a local QEMU text monitor. If neither monitor is reachable, focus the QEMU window so the script can send Windows keystrokes to it.

```powershell
& '.\Paste into UnholyOS.ps1' -Hypervisor QEMU -Check
& '.\Paste into UnholyOS.ps1' -QemuPid 1234
```

## VMware Workstation

VMware needs a VNC console bound to `127.0.0.1` without a VNC password. Power off the guest, add these settings to its `.vmx`, and start it again. Give each running guest its own port.

```ini
RemoteDisplay.vnc.enabled = "TRUE"
RemoteDisplay.vnc.ip = "127.0.0.1"
RemoteDisplay.vnc.port = "5901"
```

The helper finds the running guest with `vmrun.exe` and types through its VNC console, even with the Workstation window closed. Use `-VmxPath` to select a specific guest or one with a generic name.

```powershell
& '.\Paste into UnholyOS.ps1' -Hypervisor VMware -Check
& '.\Paste into UnholyOS.ps1' -VmxPath 'C:\VMs\UnholyOS\UnholyOS.vmx'
```

## Text and timing

Use `-Text` to supply text directly. The helper accepts printable ASCII and newlines, and expands each tab to two spaces. If the guest drops characters, increase `-HoldMs` and `-GapMs`.

```powershell
& '.\Paste into UnholyOS.ps1' -Text 'Dir;' -HoldMs 30 -GapMs 30
```

The script writes connection and paste status to `UnholyOS-paste.log` beside the script.
