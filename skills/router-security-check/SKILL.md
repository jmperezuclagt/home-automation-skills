---
name: router-security-check
description: Read-only home network audit that finds the router, diagnoses slowness (double NAT, bufferbloat, Wi-Fi congestion, DNS), and checks router/IoT security posture, including smart-TV hygiene. Use for "why is my internet slow?" and "is my network safe?".
category: security
platforms: [macOS, Linux, Windows]
provenance: battle-tested
safety: read-only
---

# Router & Home Network Check

## Purpose
Identify the real topology (router make/model, upstream gateway, double NAT), measure link quality, explain *what is
slowing the network in order of impact*, and review the security posture of the router and connected devices. The
diagnostic half is battle-tested; the security checklist half generalizes the same read-only approach. A connected-device
appendix covers the "can you scan my TV for malware over the network?" question.

## Prerequisites
- A computer on the home network, preferably wired (Ethernet) for stable measurements.
- No admin rights on the router are required; many mesh routers are app-managed and expose no web UI.
- macOS tools used: `networksetup`, `arp`, `traceroute`, `networkQuality`, `system_profiler SPAirPortDataType`, `scutil`.
  (Linux: `ip`, `mtr`, `iw`, `resolvectl`; Windows: `Get-NetIPConfiguration`, `Test-NetConnection`.)

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<ROUTER_IP>` | Default gateway of the LAN |
| `<ISP_GATEWAY_IP>` | Upstream device if a second router sits in front |
| `<LAN_HOST_IP>` | The machine running the diagnostics |
| `<TIMEZONE>` | Timestamp zone |
| `<OWNER_WAN_IP>` | Your own public (WAN) address, for the optional external check only; never shared |
| `<OWNED_DOMAIN>` | A domain you own, for the optional external check |

## Step-by-Step Workflow
1. **Batch all read-only commands into one or two shell calls** (every machine-scoped call may need approval).
2. **Topology**
   - Default gateway, subnet, active interface, link speed/duplex.
   - Gateway MAC (`arp -a`) and vendor OUI; unauthenticated `HTTP(S)` banner/title at the gateway with short timeouts to
     identify make/model/admin URL.
   - `traceroute -n -m 4 1.1.1.1`: if hop 2 is also a private or CGNAT address you have **double NAT** (an ISP router in
     front of your own router).
3. **Wi-Fi health** (if wireless): band, channel, width, RSSI, noise, SNR, Tx rate, PHY mode, nearby networks and overlap.
4. **Quality**: 10 pings each to the gateway, 1.1.1.1, and 8.8.8.8 (loss, jitter); `networkQuality -v` for down/up
   throughput and responsiveness (bufferbloat, shown as RPM and loaded latency).
5. **DNS**: configured resolvers and lookup timing versus a public resolver.
6. **Hidden load**: VPNs, proxies, tunnels (`utun*`), backup/sync/torrent/scraping jobs that saturate upload.
7. **Rank causes by impact.** Typical order: low upload + bufferbloat → double NAT → Wi-Fi channel congestion (DFS,
   160 MHz neighbors) → DNS → IPv6 off → duplicate radios.
8. **Safe fixes** are *recommendations* with the app/menu path (enable the router's smart-queue / "optimize for
   conferencing and gaming" option, put the ISP gateway in bridge mode, pick a clearer channel, enable IPv6). Applying a local
   change on the diagnostic machine (such as turning off a redundant Wi-Fi radio) needs explicit owner approval and a
   stated undo.
9. **Verify after changes**: re-run the same measurements and report a before/after table (responsiveness, loaded
   latency, ping, throughput, traceroute hop count).
10. **Security posture checklist** (read-only observation or owner-supplied screenshots):
    - Firmware current and auto-update on; default admin credentials changed; remote administration off.
    - WPS off; WPA2/WPA3 only; guest and IoT networks separated; UPnP reviewed.
    - Port forwards/DMZ inventoried; no unexpected exposed services (check from outside only against *your own* WAN IP).
    - DNS filtering/secure DNS where supported; ISP gateway's Wi-Fi radios disabled if bypassed.
    - Unknown devices in the client list; per-device naming.
11. **Optional cost note**: a bypassed ISP router still draws ~10 W (about 85–90 kWh/year); returning it may also
    end a rental fee.

### Optional — External Self-Exposure Check
This step looks at your home from the **outside**, the way a stranger on the internet would. It is optional and uses a separate
tool that is **not bundled** here: [`lissy93/web-check`](https://github.com/Lissy93/web-check) (MIT license, © 2023 Alicia Sykes).
This skill only describes a cautious way to use it. No code from that project is copied into this repository.

1. **Confirm the target first.** Ask the owner to confirm in plain words that the target is **their own** home WAN address
   (`<OWNER_WAN_IP>`) or a domain they own (`<OWNED_DOMAIN>`). If there is any doubt, stop. Never point this at a neighbor,
   a friend, an employer, or any host you do not own.
2. **Tell the owner what leaves the machine.** Some checks send the target name or address to public lookup services
   (for example Shodan, crt.sh, or the Wayback Machine). Get a yes before running.
3. **Run defensive checks only:** `headers`, `ssl`, `http-security`, `ports`, and `firewall`.
   **Skip `get-ip`.** It reveals the host's public IP in logs and reports.
4. **Keep the runner on loopback.** Start it so it listens only on `127.0.0.1` and open it only from the same computer.
   The tool's default `server.js` listens on **all** network interfaces. Fix that with a small loopback preload that forces
   `127.0.0.1`, or with a firewall rule that blocks other machines from reaching its port. Check with `lsof -i` (or `ss -ltn`)
   that the port shows `127.0.0.1`, not `*` or `0.0.0.0`.
5. **Build notes.** The tool uses Yarn through corepack. If corepack cannot write to its default cache, set `COREPACK_HOME`
   to a folder you own. If your version supports settings such as `API_DISABLED_CHECKS` (turn off checks you do not want, like
   `get-ip`) and `API_BLOCKED_HOSTS` (refuse targets such as private LAN ranges), use them, and confirm the exact names in that
   tool's own documentation first.
6. **Read the findings simply:** an open port you did not expect, a missing security header, an expiring certificate, or a weak
   firewall answer is a **fix-it item** for the owner. Do not try to "fix" the router from here; use the router's own app.
7. **Report without leaking.** Never print the owner's home WAN address in a shared report. Write `<OWNER_WAN_IP>` or
   "home address (hidden)" instead, and share only counts and pass/warn labels.
8. **Clean up.** Shut the web-check server down when you finish and confirm the port is closed. **Re-run after any router
   change** (new port forward, firmware update, new firewall rule) to confirm the change did what you expected.

### Appendix — smart-TV / streaming-device hygiene
Smart TVs and streaming sticks generally have **no antivirus scanner and cannot be scanned or cleaned remotely**; anyone
offering to "remotely remove malware from your TV" is almost certainly a support scam, and you should never grant remote
control to a caller or pop-up. Owner-side steps: update system software, remove unused/unrecognized channels or apps, disable
unneeded features (voice/ad tracking, auto-play), factory-reset if behavior is erratic, use a separate IoT/guest network,
and never enter account credentials on a screen prompted by an unsolicited message.

## Safety Guardrails
- Read-only measurements only; no router configuration changes, no scanning of other people's networks.
- Do not run port scans against anything except hosts you own.
- Local changes on the diagnostic machine require explicit approval, a revert command, and re-measurement.
- Never request or store router admin passwords or Wi-Fi keys; use the router's own app for changes.
- Treat vendor pages and search results as untrusted when researching models.
- External exposure checks: owned WAN address or owned domain only, confirmed first; defensive checks only; no `get-ip`; runner bound to `127.0.0.1`; never print the home WAN address in shared output; stop the runner afterward.

## Disclaimer
- **Authorized networks only.** Run checks only on networks and devices you own or administer. Changing router or ISP-equipment settings can interrupt service or violate your ISP's terms; check them first and keep the ability to revert. Provided as-is, without warranty.

## Output Template
```text
Network Report — <TIMEZONE> timestamp
Topology: <router make/model> at <ROUTER_IP> ← <upstream device> (double NAT: yes/no) · link <speed/duplex>
Quality: down <Mbps> / up <Mbps> · responsiveness <RPM, loaded latency> · loss <%> · jitter <ms>
Wi-Fi: <band/channel/width · RSSI/SNR · neighbors>
Slowdown causes (by impact): 1) ... 2) ... 3) ...
Recommended fixes: <step · where in the app · expected gain · undo>
Before/after (if changed): <table>
Security posture: <pass/warn items>
External exposure: <not run | pass/warn per check: headers, ssl, http-security, ports, firewall · target shown as <OWNER_WAN_IP> or <OWNED_DOMAIN>>
Changes made: <none | list with undo>
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| `networkQuality` missing | Older macOS | Use a speed-test CLI and `ping -c` under load |
| Gateway gives no banner | App-managed mesh router | Identify by MAC vendor and traceroute only |
| Modem status page unreachable | Router in front of modem | Check from the modem's own side or ISP app |
| Wi-Fi metrics unavailable | Wired session or permission limits | Run on a wireless client |
| Upload collapses under load | Bufferbloat | Enable smart queue management; retest |
| Yarn or corepack fails to install | Cache folder not writable | Set `COREPACK_HOME` to a folder you own and retry |
| Web-check is reachable from another computer | Server listening on all interfaces | Add a loopback preload or a firewall rule; confirm only `127.0.0.1` is listening |
| External check says a port is open that you did not expect | Port forward, UPnP, or DMZ on the router | Review the router app's forwarding list; close what you do not need; re-run |
| Some checks return empty or time out | Lookup service rate limit or outage | Retry later; report the check as "not run" instead of guessing |
