---
name: windows-antivirus-sweep
description: Run a strictly read-only malware, persistence, browser-extension, network, and event-log sweep on a Windows PC over SSH or a local PowerShell session, mirroring the Mac sweep. Use for periodic Windows security reviews or after suspicious behavior.
category: security
platforms: [Windows, macOS-controller]
provenance: battle-tested
safety: read-only
---

# Windows Antivirus Sweep

## Purpose
A thorough, non-destructive audit of a Windows 10/11 desktop: registered antivirus state, persistence (Run keys, tasks,
services, WMI), browser extensions across every browser/profile, code-signing status of running processes, network and
firewall exposure, local accounts, SSH configuration, and the last week of security-relevant event logs.

Provenance note: this sweep was first run from a controller Mac against a Windows GPU desktop using passwordless admin SSH,
by adapting the Mac sweep. A *separate dedicated Windows-only skill did not previously exist* — treat this document as the
generalized, reviewed form of that single real run plus standard Defender/autoruns-style checks.

## Prerequisites
- Administrator PowerShell, either local or via key-based SSH (OpenSSH Server, password auth disabled).
- Windows PowerShell 5.1 or PowerShell 7. Optional: Sysinternals Autoruns/Sigcheck for a second opinion.
- Other maintenance jobs (uninstalls, installers) should be paused or noted so they do not appear as false findings.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<WINDOWS_HOST>` | SSH alias or hostname of the PC |
| `<WINDOWS_USER>` | Admin account used for the audit |
| `<LAN_HOST_IP>` | Expected peer allowed through firewall rules (e.g. the controller Mac) |
| `<KNOWN_GOOD_TASKS>` | Owner-confirmed scheduled tasks/services (e.g. a local model server, a self-written job) |
| `<TIMEZONE>` | Report timestamp zone |

## Step-by-Step Workflow
1. **Announce scope**: read-only; list the 10 categories below.
2. **Transport.** For each category, send a short PowerShell script as `-EncodedCommand` (UTF-16LE base64) over
   `ssh -o BatchMode=yes -o ConnectTimeout=10 <WINDOWS_HOST>` to avoid quoting problems. Keep each script fast.
3. **Categories**
   1. **AV and OS defenses**: `Get-CimInstance -Namespace root/SecurityCenter2 AntiVirusProduct`, `Get-MpComputerStatus`,
      `Get-MpThreatDetection`, SmartScreen, UAC level, BitLocker, OS build, pending updates. Note whether Defender is passive
      because a third-party AV is registered.
   2. **Browser extensions**: Chrome, Edge, Brave, Opera, Vivaldi (every `User Data\*` profile) and Firefox
      (`extensions.json`). For each: ID, name, version, `update_url`, permissions, host permissions, content-script matches,
      Web Store vs unpacked. Also browser policy keys (`ExtensionInstallForcelist`, homepage/proxy hijacks) and
      `NativeMessagingHosts` registry keys.
   3. **Persistence**: `HKLM/HKCU/WOW6432Node Run/RunOnce`, Startup folders, `Winlogon\Shell/Userinit`, IFEO `Debugger`
      values, **all non-Microsoft scheduled tasks** (path, action, arguments, signer), **all non-Microsoft services**
      (path, start mode, signer), and WMI subscriptions in `root\subscription` (filters, consumers, bindings).
   4. **Running processes**: unique executable paths outside `System32/SysWOW64` with `Get-AuthenticodeSignature` status
      and signer.
   5. **Network**: `Get-NetTCPConnection` (listening + established with owning process), `Get-NetFirewallRule` enabled
      inbound allows (flag `Any` remote addresses), DNS servers, proxy settings, `hosts` file.
   6. **Shell and SSH**: PowerShell profiles (all four scopes), `sshd_config` essentials (password auth off, pubkey on, no
      `ForceCommand`), `administrators_authorized_keys` (count, key type, comment, SHA-256 fingerprint only).
   7. **Accounts**: `Get-LocalUser`, members of Administrators and Remote Desktop Users, SMB shares.
   8. **Event logs (7 days)**: 7045 (new services), 4625 (failed logons, top sources/types), 4624 types 3/10 (remote logons
      by source, summarizing expected controller traffic), Defender operational events.
   9. **Disk anomalies**: unexplained large directories (for example a third-party AV quarantine vault holding hundreds of GB
      of files): count, top sizes, reparse/sparse attributes, creation-date clusters.
   10. **Gaps**: no offline/full-disk scan was run; locked AV directories; passive Defender; anything not enumerable.
4. **Triage and classify** with Critical/High/Medium/Low/Informational. Compare against `<KNOWN_GOOD_TASKS>`.
5. **Report** using the template. Recommend, do not execute, remediation (for example "narrow this firewall rule to
   `<LAN_HOST_IP>`", "run a Defender offline scan", "empty the AV quarantine from inside the AV's own UI").
6. **If the owner explicitly asks for cleanup** (e.g. emptying an AV quarantine), treat it as a separate **[CONFIRM]** task: show the
   path and size, probe-delete one item, verify no protection service is altered, proceed, and report before/after free space.

### Example snippets (read-only)
```powershell
Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct | Select displayName,productState
Get-MpComputerStatus | Select AMServiceEnabled,RealTimeProtectionEnabled,AntivirusSignatureLastUpdated
Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } |
  Select TaskName,TaskPath,State,@{n='Exec';e={$_.Actions.Execute}},@{n='Args';e={$_.Actions.Arguments}}
Get-CimInstance Win32_Service | Where-Object { $_.PathName -and $_.PathName -notmatch 'System32|Microsoft' } |
  Select Name,State,StartMode,PathName
Get-CimInstance -Namespace root\subscription -ClassName __EventFilter
Get-NetFirewallRule -Direction Inbound -Enabled True -Action Allow |
  Get-NetFirewallAddressFilter | Where-Object RemoteAddress -eq 'Any'
Get-WinEvent -FilterHashtable @{LogName='System';Id=7045;StartTime=(Get-Date).AddDays(-7)} -MaxEvents 20
```

## Safety Guardrails
- Read-only: no `Remove-*`, `Set-*`, `Stop-*`, `Disable-*`, registry writes, or service changes in the sweep.
- Print signer/fingerprint and counts for keys and credentials, never their contents.
- Redact tokens and secrets in any command line or profile output.
- Do not disable or fight a third-party AV's self-protection; if deletion is blocked, report and stop.
- Acknowledge concurrent maintenance (installers/uninstallers) so artifacts are not misread as malware.

## Output Template
```text
Windows Sweep — <TIMEZONE> timestamp — <WINDOWS_HOST>, Windows <build>
Verdict: <Clean | Low | Medium | High | Critical> — <one line>
Defenses: AV <products/state> · Defender <active/passive> · UAC · BitLocker · Updates
Findings by severity: <item · path/ID · signer · sha256 · recommended action>
Browser extensions: <browser/profile · extension · risky permissions>
Persistence inventory (verified): run keys / tasks / services / WMI — <counts, unknowns>
Network & firewall: <listeners · overly broad rules>
Event logs (7d): <7045 count · failed logons by source · remote logons>
Disk anomalies: <path · size · explanation>
Visibility gaps: <list>
Changes made: none
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| SSH quoting errors | Nested quotes | Use `-EncodedCommand` with UTF-16LE base64 |
| `Get-MpComputerStatus` errors | Third-party AV owns real-time protection | Report Defender passive; check that AV's state instead |
| Event ID 4625/4624 empty | Auditing off or no admin rights | Run elevated; note gap |
| `Get-AuthenticodeSignature` slow | Many binaries | Limit to non-System32 unique paths |
| Large unexplained disk use | AV quarantine, installer cache, VM images | Measure and explain; clean only on explicit owner approval |
