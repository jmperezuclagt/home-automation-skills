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
- macOS tools used: `networksetup`, `ifconfig`, `route`, `arp`, `traceroute`, `dig`, `networkQuality`,
  `system_profiler SPAirPortDataType`, `scutil`, `lsof`, `ps`, `/usr/libexec/ApplicationFirewall/socketfilterfw`.
  (Linux: `ip`, `mtr`, `iw`, `resolvectl`; Windows: `Get-NetIPConfiguration`, `Test-NetConnection`.)
- Clean-output rule: every command either succeeds or has its failure handled in place (missing tool, timeout, empty
  result). Raw errors, tracebacks, and empty output are never findings; report that step as `N/A (<reason>)`,
  `not available`, or `not run`. Do not use `sudo`.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<ROUTER_IP>` | Default gateway of the LAN |
| `<ISP_GATEWAY_IP>` | Upstream device if a second router sits in front |
| `<LAN_HOST_IP>` | The machine running the diagnostics |
| `<IFACE>` | Active network interface (from the default route) |
| `<SERVICE>` | Network service name for `<IFACE>` (from `networksetup -listnetworkserviceorder`) |
| `<WIFI_IFACE>` | Wi-Fi hardware interface, used only to read airport power / link type |
| `<TIMEZONE>` | Timestamp zone |
| `<OWNER_WAN_IP>` | Your own public (WAN) address, for the optional external check only; never shared |
| `<OWNED_DOMAIN>` | A domain you own, for the optional external check |

## Step-by-Step Workflow
1. **Batch all read-only commands into one or two shell calls** (every machine-scoped call may need approval). Print a
   labeled section per step. Where a tool can legitimately be absent or time out, redirect its error and print a handled
   status line (`N/A (...)`) instead.

2. **Topology**
   - Default route and active interface: `route -n get default` gives `<ROUTER_IP>` and `<IFACE>`.
   - **Service name:** derive `<SERVICE>` from the default-route interface instead of guessing `"Wi-Fi"` or
     `"Ethernet"`. In `networksetup -listnetworkserviceorder`, find the `(Hardware Port: ..., Device: <IFACE>)`
     entry and use that hardware port (service) name, then run `networksetup -getinfo "<SERVICE>"`.
   - **Link speed/duplex/quality:** `ifconfig -v <IFACE>` reports media (rate, duplex) and, where available, link
     quality.
   - **IPv6 (explicit):** run `route -n get -inet6 default` and list global IPv6 addresses with
     `ifconfig <IFACE> inet6` (ignore `fe80::` link-local and `::1`). No default route or no global address means
     "IPv6 off / not configured" (minor finding, not an error).
   - **Gateway MAC and vendor OUI:** `arp -a`. macOS `arp` drops leading zeros from MAC octets, so **zero-pad every
     octet to two hex digits** (a one-digit octet such as `a` becomes `0a`) before any OUI lookup. There may be no
     local OUI database: state the lookup method, either a local IEEE OUI database if present, or an optional vendor
     lookup that sends only the 3-byte OUI (never the full MAC), disclosed to the owner. If no lookup is done, report
     the padded OUI as "vendor not looked up". Never print a real MAC in a shared report.
   - Unauthenticated `HTTP(S)` banner/title at the gateway with short timeouts (for example 3 s, no credentials). A
     redirect to the vendor page, or a refused/closed port, is a normal observation, not an error.
   - `traceroute -n -m 4 1.1.1.1`: if hop 2 is also a private or CGNAT address you have **double NAT** (an ISP router in
     front of your own router). A public hop 2 means no double NAT.

3. **Wi-Fi health: wired-vs-wireless branch first.**
   - Determine the link type from `<SERVICE>` / hardware port and `networksetup -getairportpower <WIFI_IFACE>`.
   - **If the active interface is wired Ethernet** (and/or the Wi-Fi card is Off), report Wi-Fi checks as
     `N/A (wired)` and skip `system_profiler SPAirPortDataType`. Empty Wi-Fi output on a wired machine is expected,
     not an error.
   - **If wireless:** band, channel, width, RSSI, noise, SNR, Tx rate, PHY mode, nearby networks and overlap.

4. **Quality**: 10 pings each to the gateway, 1.1.1.1, and 8.8.8.8 (`ping -c 10 -i 0.3`; loss, jitter; an unreachable
   host is 100% loss, not a failure); `networkQuality -v` for down/up throughput and responsiveness
   (bufferbloat, shown as RPM and loaded latency). Note any concurrent upload/CPU load found in step 6.

5. **DNS**: list configured resolvers (`scutil --dns`). Compare the default resolver against `1.1.1.1` across 2–3
   public names (for example `apple.com`, `cloudflare.com`, `example.com`), or use a fresh random uncached label,
   and print query time **and TTL**. A single cached answer (TTL below the zone default) is only weakly informative.
   Handle `NXDOMAIN`/`SERVFAIL` or a missing `dig` as `no answer` / `not available`, not as an error.

6. **Hidden load and local posture**
   - VPNs, proxies (`scutil --proxy`), tunnels (`utun*`).
   - **CPU/upload hogs by executable name only:** `ps -axo pid,pcpu,comm` (top 15 by CPU). Never inspect command-line
     arguments, environment, or credentials. Flag cloud sync/backup (`cloudd`, `bird`, `backupd`, Dropbox,
     OneDrive, `rclone`, etc.), torrents, and miner-like names. Warn that concurrent uploads skew
     `networkQuality -v` and suggest an idle retest.
   - **Local posture:** macOS Application Firewall state
     (`/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`) and wildcard TCP listeners
     (`lsof -nP -iTCP -sTCP:LISTEN`, grouped by process; list those bound to `*`, `0.0.0.0`, or `::`).
     Recommend binding LAN-unneeded services to `127.0.0.1` (owner decides).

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
    - Local host posture: firewall on; no unexpected wildcard listeners.

11. **Optional cost note**: a bypassed ISP router still draws ~10 W (about 85–90 kWh/year); returning it may also
    end a rental fee.

### Optional — External Self-Exposure Check
This step looks at your home from the **outside**, the way a stranger on the internet would. It is optional and uses a separate
tool that is **not bundled** here: [`lissy93/web-check`](https://github.com/Lissy93/web-check) (MIT license, © 2023 Alicia Sykes).
This skill only describes a cautious way to use it. No code from that project is copied into this repository.

1. **Confirm the target first.** Ask the owner to confirm in plain words that the target is **their own** home WAN address
   (`<OWNER_WAN_IP>`) or a domain they own (`<OWNED_DOMAIN>`). If there is any doubt, stop. Never point this at a neighbor,
   a friend, an employer, or any host you do not own.

2. **Step 0: egress preflight (mandatory, before starting or calling web-check).** The runner needs a direct, unproxied
   **outside** vantage point: not a proxied cloud VM/container, and not inside the home LAN (which hits hairpin NAT and
   is not an outside view).
   - TCP-connect to RFC 5737 TEST-NET-3 `203.0.113.1` on ports 53, 80, and 443. This address is reserved and not
     routable, so a direct path never connects. Any connect, especially an instant one (`<50 ms`), proves a local
     proxy or transparent interceptor accepted the connection.
   - Inspect any HTTP response for proxy clues: a proxy `Server` header (for example `Server: Pingora` or another
     proxy product), an egress header such as `x-egress-reason`, or a `502 Bad Gateway` whose body says
     `could not connect to`.
   - Environment proxies (`HTTP_PROXY`/`HTTPS_PROXY`) are a hint; their absence does not prove direct egress.
   - **If intercepted:** report `inconclusive (proxied/intercepted egress)` with `errors: []`. Do **not** report any
     port as open, do not run web-check checks, and do not look up or fetch `<OWNER_WAN_IP>` (it is not needed once
     interception is proven). Recommend rerunning from an unproxied outside network (cellular hotspot or a
     direct-egress VPS). An optional unbundled helper (example name only: `external-preflight.py`) can run this
     step and print a clean JSON verdict; this repository does not include that file and does not expect it.

3. **Tell the owner what leaves the machine.** Some checks send the target name or address to public lookup services
   (for example Shodan, crt.sh, or the Wayback Machine). Get a yes before running. Prefer the five direct checks below,
   which contact only the target.

4. **Run defensive checks only:** `headers`, `ssl`, `http-security`, `ports`, and `firewall`.
   **Skip `get-ip`.** It reveals the host's public IP in logs and reports. Never call the combined `/api` endpoint.

5. **Enforce guardrails in the caller/wrapper (single-route caveat).** In web-check's `server.js`,
   `API_DISABLED_CHECKS`, `API_ENABLED_CHECKS`, and `API_BLOCKED_HOSTS` are applied through `shouldSkip()`
   **only on the combined `/api` endpoint**; individual `/api/<check>` routes call their handler directly and bypass
   `shouldSkip()`. Those variables are therefore only defense in depth. Before any request, the caller/wrapper must:
   allow only `headers`, `ssl`, `http-security`, `ports`, `firewall`; refuse `get-ip` and every other check;
   and refuse private, loopback, link-local, CGNAT (`100.64.0.0/10`), and reserved IP targets (a confirmed owned
   domain is fine if it resolves to a public address).

6. **Keep the runner on loopback.** Start it so it listens only on `127.0.0.1` and open it only from the same computer.
   The tool's default `server.js` listens on **all** network interfaces. Fix that with a small loopback preload that forces
   `127.0.0.1`, or with a firewall rule that blocks other machines from reaching its port. Check with `ss -ltn`
   (preferred; `lsof` may be missing on minimal Linux) that the port shows `127.0.0.1`, not `*` or `0.0.0.0`.

7. **Build notes.** The tool uses Yarn through corepack. If corepack cannot write to its default cache, set `COREPACK_HOME`
   to a folder you own. If your version supports settings such as `API_DISABLED_CHECKS` (turn off checks you do not want, like
   `get-ip`) and `API_BLOCKED_HOSTS` (refuse targets such as private LAN ranges), use them, and confirm the exact names in that
   tool's own documentation first (see step 5 for their limits).

8. **Safe `<OWNER_WAN_IP>` handling.** Only after the preflight passes and the owner confirmed the target: run
   web-check on the same unproxied machine where the address is known, or pass it through a mode-600 temp file. Scrub
   the raw address from all output before showing it, and delete temp files and logs afterward.

9. **Interpret results by check value, without raw errors:**
   - `headers`, `ssl`, `http-security`, and `firewall` target public websites or owned domains. On a bare home
     router with no public web server, connection refusal, a TLS disconnect, or missing headers are **normal**: report
     `not exposed (no public web server)` / `N/A`, never a raw error or traceback.
   - `ports` probes 32 common ports with a 1.5 s per-port timeout and a 9 s global timeout. It cannot tell closed
     from filtered and may return a timeout message on silent-drop firewalls: report that as
     `filtered / timed out — no ports confirmed open`, not as an unhandled error. Trust port results only after the
     egress preflight passed.
   - Read the findings simply: an open port you did not expect, a missing security header on a real site, an expiring
     certificate, or a weak firewall answer is a **fix-it item** for the owner. Do not try to "fix" the router from here;
     use the router's own app.

10. **Report without leaking.** Never print the owner's home WAN address in a shared report. Write `<OWNER_WAN_IP>` or
    "home address (hidden)" instead, and share only counts and pass/warn labels.

11. **Clean up.** Shut the web-check server down by its exact PID when you finish and confirm the port is closed with
    `ss -ltn`. Delete temp files and logs. **Re-run after any router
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
- Do not use `sudo`; inspect processes by executable name only (`comm`), never arguments or environment.
- External exposure checks: owned WAN address or owned domain only, confirmed first; egress preflight first; defensive checks only; no `get-ip`; allowlist and target checks enforced by the caller (individual routes bypass `shouldSkip()`); runner bound to `127.0.0.1`; never print the home WAN address in shared output; stop the runner afterward.
- Never present raw errors, proxy artifacts, or intercepted responses as findings.

## Disclaimer
- **Authorized networks only.** Run checks only on networks and devices you own or administer. Changing router or ISP-equipment settings can interrupt service or violate your ISP's terms; check them first and keep the ability to revert. Provided as-is, without warranty.

## Output Template
```text
Network Report — <TIMEZONE> timestamp
Topology: <router make/model> at <ROUTER_IP> ← <upstream device> (double NAT: yes/no) · <IFACE> (<SERVICE>) link <speed/duplex, link quality> · IPv6 <on/off>
Quality: down <Mbps> / up <Mbps> · responsiveness <RPM, loaded latency> · loss <%> · jitter <ms> · concurrent load <none | noted>
Wi-Fi: <band/channel/width · RSSI/SNR · neighbors | N/A (wired)>
DNS: <resolvers> · <name: default ms/TTL vs 1.1.1.1 ms/TTL> (cached answers noted as weakly informative)
Slowdown causes (by impact): 1) ... 2) ... 3) ...
Recommended fixes: <step · where in the app · expected gain · undo>
Before/after (if changed): <table>
Local posture: firewall <on/off> · wildcard listeners <list or none> · proxy/tunnels <none | list>
Security posture: <pass/warn/unknown items>
External exposure: <not run | inconclusive (proxied egress) | not exposed (no public web server) | filtered / timed out — no ports confirmed open | pass/warn per check: headers, ssl, http-security, ports, firewall · target shown as <OWNER_WAN_IP> or <OWNED_DOMAIN>>
Errors: <none | handled steps listed as N/A>
Changes made: <none | list with undo>
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| `networkQuality` missing | Older macOS | Use a speed-test CLI and `ping -c` under load |
| Gateway gives no banner | App-managed mesh router | Identify by MAC vendor and traceroute only |
| Modem status page unreachable | Router in front of modem | Check from the modem's own side or ISP app |
| Wi-Fi metrics unavailable | Wired session or permission limits | Run on a wireless client |
| No Wi-Fi metrics on wired Mac | Active interface is Ethernet / Wi-Fi is Off | Report `N/A (wired)` and skip the Wi-Fi scan; not an error |
| ARP omits leading zeros | macOS `arp` prints shortened octets | Zero-pad each octet before OUI lookup; state lookup method (local IEEE db, or disclosed 3-byte-OUI lookup) |
| DNS comparison hits cache | Cached answer with lowered TTL | Compare 2–3 names or a fresh label, print TTLs, treat cached results as weakly informative |
| Upload collapses under load | Bufferbloat | Enable smart queue management; retest |
| Speed test skewed | Cloud sync/backup or other upload running | Check `ps -axo pid,pcpu,comm`; pause sync and retest idle |
| Yarn or corepack fails to install | Cache folder not writable | Set `COREPACK_HOME` to a folder you own and retry |
| Web-check is reachable from another computer | Server listening on all interfaces | Add a loopback preload or a firewall rule; confirm only `127.0.0.1` is listening (`ss -ltn`) |
| Proxy intercepts egress / false open ports | Runner behind an egress proxy or inside the home LAN (hairpin NAT) | Run the TEST-NET-3 preflight and look for proxy clues; if intercepted, report `inconclusive (proxied egress)`, trust no open ports, rerun from an unproxied outside network |
| Individual `/api/<check>` ignores `API_DISABLED_CHECKS` | `shouldSkip()` runs only on combined `/api` | Enforce the allowlist, `get-ip` block, and private/reserved target block in the caller/wrapper |
| `ports` returns timeout on silent-drop router | Firewall drops probes; 9 s global timeout | Report `filtered / timed out — no ports confirmed open`; not an error |
| `ssl`/`headers` fail on home router | No public web server on the router | Report `not exposed (no public web server)`; not an error |
| External check says a port is open that you did not expect | Port forward, UPnP, or DMZ on the router (only after preflight passed) | Review the router app's forwarding list; close what you do not need; re-run |
| Some checks return empty or time out | Lookup service rate limit or outage | Retry later; report the check as "not run" instead of guessing |
