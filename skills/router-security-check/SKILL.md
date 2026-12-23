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
