---
name: vpn-security-setup
description: Plan, build, and verify a private VPN setup — a self-hosted WireGuard stack on a free-tier cloud VM with private filtered DNS, a mesh/subnet-router for reaching home devices, and leak/kill-switch/split-tunnel checks that also work against any commercial VPN client. Use for "set up a VPN", "is my VPN leaking?", "reach my home network remotely", or "block ads and trackers everywhere".
category: security
platforms: [macOS, Linux, Windows, cloud-agent]
provenance: design-only
safety: read-write-with-confirmation
---

# VPN Security Setup, Verification & Leak Testing

## Purpose
Give a household a VPN it controls and can *prove* works: encrypted traffic on untrusted Wi-Fi, private DNS with ad/tracker/malware
blocking, secure remote access to home devices, and a repeatable test suite (exit IP, DNS, DNSSEC, IPv6, WebRTC, kill switch, open
ports). The same verification suite is useful against a commercial VPN client, so the skill is **provider-agnostic**: pick the
architecture that fits the goal, then verify it.

Provenance note (be honest in every report): the reference stack below was **built, syntax-checked, and smoke-tested locally**
(containers booted on an Apple Silicon host, DNSSEC and ad-blocking answered correctly, only one port was public, everything was torn
down afterwards). It has **not** been deployed to a live cloud VM, and the mesh/exit-node and obfuscation steps were not run end to end.
Treat it as a reference architecture and re-verify each step on your own systems.

## Prerequisites
- An always-on machine for home access (Apple Silicon Mac, Linux box, or NAS) and, optionally, a free-tier cloud VM (Ubuntu LTS, ARM or
  x86) with a public IPv4 address. Free tiers usually need a payment card for identity checks and can reclaim idle VMs.
- Docker with the Compose plugin on the machine that builds or tests the stack (Colima or another VM-backed runtime on macOS).
- A mesh VPN account (free personal tier is enough) if you want home-network access and exit-node switching.
- Key-based SSH to the VM. Never use password SSH.
- No other VPN client connected on the same machine while you test (two tunnels fight over routes and DNS).

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<VPN_PROVIDER>` | Commercial provider/app being audited, or "self-hosted" |
| `<VPS_HOST>` / `<VPS_USER>` | Public address and login of the cloud VM (never committed) |
| `<LAN_CIDR>` | Home subnet you advertise through the mesh subnet router |
| `<WG_PORT>` | WireGuard UDP listen port (the protocol's standard port is fine) |
| `<VPN_NET_CIDR>` | Private container network for the stack (a small private /24 you choose) |
| `<DNS_FILTER_IP>` / `<RESOLVER_IP>` | Fixed addresses of the DNS filter and the recursive resolver inside `<VPN_NET_CIDR>` |
| `<LOOPBACK_IP>` | The machine's loopback address, used to publish admin UIs privately |
| `<ADMIN_UI_PORT>` | Local port for each admin UI (VPN admin, DNS-filter wizard, DNS-filter dashboard) |
| `<TIMEZONE>` | Report timestamps |

## Step-by-Step Workflow
1. **Choose the architecture honestly (no commands yet).** Ask what the owner needs and set expectations:
   | Goal | Best fit | Limits |
   |---|---|---|
   | Encrypt traffic on public Wi-Fi + block ads/trackers + own your DNS | Self-hosted WireGuard on a cloud VM | One fixed IP in one region, tied to your cloud account and card; not a shared-IP no-log service |
   | Reach home devices remotely, switch exit between home and cloud | Mesh VPN with a subnet router + exit node | Control plane is the vendor's cloud; traffic is peer-to-peer |
   | Country switching, streaming/geo needs, shared-IP anonymity | Keep a commercial provider | Trust moves to the provider; verify with the same tests below |
   A free self-hosted VPN beats commercial products on ownership, DNS control, filtering, and home access; it cannot match them on
   many countries or hiding identity behind shared IPs. Say so.
2. **Read-only preflight on the build machine.** Existing VPN apps and tunnels (`scutil --nc list` on macOS, `wg show`, `ip route`),
   container runtime and running containers, free disk, listeners on candidate ports (`lsof -nP -iTCP -sTCP:LISTEN`, `lsof -nP -iUDP`),
   any existing DNS filter, and public SSH key *filenames only* (never read private keys). **Do not touch an existing VPN client or
   running containers**; choose non-conflicting loopback ports for anything new. Run [router-security-check](../router-security-check/SKILL.md)
   first if home access is planned: double NAT breaks inbound forwarding (mesh VPNs still traverse it; plain WireGuard at home does not).
3. **Pin and verify images before writing config.** Use exact tags, confirm the manifest lists both `linux/amd64` and `linux/arm64`, and
   read the *current* docs for environment variables. Reference pins: a WireGuard admin-UI image v15.x, an AdGuard Home image, and a
   distroless Unbound image. Gotchas found while building: v15 of the admin UI **removed** `WG_HOST`, `PASSWORD_HASH`, and
   `WG_DEFAULT_DNS` (host, port, DNS, and admin account now live in a first-run wizard); only `INSECURE`, `HOST`, `PORT`,
   `DISABLE_IPV6`, and `EXPERIMENTAL_AWG` (plus optional `INIT_*`) are valid env vars; one popular Unbound image is amd64-only and stale.
4. **Design the server stack (Docker Compose, one private bridge network).** Resolver chain:
   `client → WireGuard server → DNS filter → recursive resolver (DNSSEC) → root servers`. Security model, in priority order:
   - **Exactly one public port: the WireGuard UDP port.** The DNS filter and resolver publish **no** ports; they are reachable only on the
     private Docker network. Port 53 must never be reachable from the internet (open resolvers get abused for amplification attacks).
   - **Admin UIs on loopback only**, reached through an SSH tunnel or `tailscale serve` (tailnet-only HTTPS):
     ```yaml
     ports:
       - "<WG_PORT>:<WG_PORT>/udp"                         # the one public port
       - "<LOOPBACK_IP>:<ADMIN_UI_PORT>:<ADMIN_UI_PORT>/tcp"   # admin UI, loopback only
     ```
   - **Docker bypasses UFW and the INPUT chain** for published ports, so a firewall rule is not enough. Add a DOCKER-USER guard (a small
     systemd unit that re-applies on boot) that drops anything DNAT'ed in from the internet except the WireGuard port, for IPv4 and IPv6.
   - **Unbound access control** as a second lock: refuse everything except loopback and `<VPN_NET_CIDR>`; hide identity/version, enable
     QNAME minimisation, DNSSEC hardening (`harden-below-nxdomain`, `harden-algo-downgrade`), `deny-any`, and cap cache TTLs. Disable
     upstream IPv6 lookups if the VCN has no IPv6.
   - **Cloud security list / firewall:** ingress UDP `<WG_PORT>` from anywhere, SSH (narrow to your IP when possible), optional mesh UDP for
     direct connections. **Do not** open 53, 80, the wizard, or admin UI ports.
   - **Provider default iptables gotcha:** some cloud Ubuntu images ship rules that end in REJECT. The bootstrap must *add* rules (SSH first,
     loopback, established/related, WireGuard port, forward-established) and never flush; apply live, run `iptables-restore --test` on the
     patched file, and persist only if it passes. A bootstrap that can lock you out is a failed bootstrap.
   - Add 2 GB swap on 1 GB VMs; enable unattended security upgrades; cap container logs (`max-size`/`max-file`).
5. **First-run wizards [CONFIRM before running].**
   - DNS filter: listen on all interfaces *inside the container* (UI port 80, DNS port 53); upstream DNS = the resolver only (delete every
     default); empty bootstrap/fallback; **rate limit 0** (all VPN clients arrive from the admin UI's single address, so the default
     per-client limit throttles the whole household); EDNS client subnet off; query-log retention 24 h or off; add one strong general
     blocklist plus a malware/phishing list.
   - VPN admin UI: create the admin account, set host = VM public address and port = `<WG_PORT>`, and **set client DNS to the DNS filter's
     address**. Leaving the default public resolver silently bypasses filtering and the private resolver. Keep allowed IPs at the full default
     route (IPv4 + IPv6) for a full tunnel. Create one client per device and hand over configs by QR code; treat each config as a private key.
6. **Mesh VPN for home access (optional).** On the always-on home machine: start the mesh client with `--accept-dns=false` and
   `--accept-routes=false` so local DNS and routing are untouched; advertise `<LAN_CIDR>` (subnet router) and offer it as a **home exit node**;
   keep the machine awake on AC power (a sleeping host cannot route); approve routes and the exit node in the vendor admin console and disable
   key expiry for infrastructure nodes. Also enable it on the cloud VM so one app can switch between "home IP" and "cloud IP" exits —
   **one exit node at a time**, and not alongside another VPN client. Expose a read-only `--check` mode in any setup script.
7. **Optional obfuscation (only on networks that block plain WireGuard).** AmneziaWG-style obfuscation needs a host kernel module (DKMS) whose
   generation matches the admin UI's bundled tools; use the OS release the module supports (an Ubuntu LTS rather than the newest interim
   release), abort if the DKMS build fails, make it reversible (`--disable`), and remember clients need the matching app and re-created profiles.
   Without the module the admin UI silently falls back to plain WireGuard.
8. **Verification suite — run in three places.** Exit non-zero if any check fails; WARN means an unfinished wizard or manual follow-up.
   - **Server (on the VM):** containers healthy; resolver answers; DNSSEC: a deliberately broken domain (`fail01.dnssec.works`, fallback
     `dnssec-failed.org`) must return **SERVFAIL** and a valid one (`dnssec.works`) **NOERROR with the `ad` flag** (older "sigok/sigfail"
     test hosts were retired; a script using them fails on a healthy stack); ad-blocking: `dig doubleclick.net` returns a null address;
     upstream config points only at the resolver; the WireGuard port is the only public listener: `ss -H -lntu` must show no 53/80/UI port
     on a non-loopback address; firewall guard present.
   - **Client (on a device connected to the VPN):** public IPv4 (`curl -4 https://api.ipify.org`) equals the VPN exit, not the home ISP;
     resolver identity (`dig +short TXT o-o.myaddr.l.google.com` or `whoami.akamai.net`) belongs to the VPN, not the ISP (**DNS leak test**);
     blocked domain stays blocked; **IPv6 leak:** `curl -6 https://api64.ipify.org` must fail or return the VPN's address; **WebRTC leak:**
     open a browser-based leak test page and confirm only the VPN address appears (this cannot be tested from a CLI); **kill switch:** with
     the client's kill-switch setting on, drop the tunnel (disable the interface or block the server) and confirm no traffic reaches the
     internet and DNS does not fall back to the ISP, then re-enable. Kill switch is a *client-app* setting; document which app you tested.
   - **Probe (from outside, VPN off — for example a phone hotspot):** the WireGuard port is the only response; UDP 53 and the UI ports
     are closed; `dig @<VPS_HOST> example.com` gets no answer (not an open resolver).
9. **Split tunneling (WireGuard clients).** To exclude networks (the LAN, a work subnet) compute the exact complement of the default route
   rather than hand-editing. Keep the tunnel's DNS address inside the tunnel, handle IPv4 and IPv6 separately, and collapse to a minimal list:
   ```python
   import ipaddress as ip

   def allowed_ips(excluded, dns_ip):
       """Minimal AllowedIPs list: the default route minus the excluded networks."""
       ex = [ip.ip_network(e, strict=False) for e in excluded]
       if any(ip.ip_address(dns_ip) in e for e in ex if e.version == ip.ip_address(dns_ip).version):
           raise ValueError("the tunnel DNS address must stay inside the tunnel")
       out = []
       for default in (ip.IPv4Network((0, 0)), ip.IPv6Network("::/0")):   # both families
           nets = [default]
           for e in (x for x in ex if x.version == default.version):
               nxt = []
               for n in nets:
                   if not n.overlaps(e):
                       nxt.append(n)
                   elif e.subnet_of(n):
                       nxt.extend(n.address_exclude(e))
                   # else: n lies entirely inside e, so drop it
               nets = nxt
           out += [str(n) for n in ip.collapse_addresses(nets)]
       return out
   ```
   Re-run the client suite after every change; excluded destinations will (correctly) show the ISP address.
10. **Optional local control dashboard.** A small standard-library Python server plus a static page can show service state, DNS-filter
    toggles, client pause/resume, the split-tunnel calculator, and a read-only audit. Required design rules: bind loopback only and refuse any
    other address; no external requests (strict CSP, no CDN/fonts/analytics); credentials only from environment or a git-ignored env file and
    never sent to the browser; Host-header and Origin checks (DNS-rebinding defence), a custom request header plus JSON content type on every
    POST (forces a CORS preflight that is never granted), small body limit, allow-listed actions only, WireGuard client records passed through
    an allowlist so private/preshared keys cannot leak. Show **Not Connected** / **Setup Pending** honestly when a service is unconfigured;
    label any simulated "preview mode" clearly; never fake country lists, bandwidth graphs, or streaming-unblock claims. A web page cannot
    create a tunnel, so say so and show connect instructions. Unit-test against mock servers and say that they are mocks.
11. **Day 2.** Update by editing pinned tags and re-running the idempotent deploy script; back up the VPN data volume and the DNS-filter config
    folder; keep the free-tier VM from being reclaimed (idle rule: 95th-percentile CPU, network, and—on ARM—memory all under 20% for 7 days)
    by choosing the x86 micro shape, keeping it modestly busy, or checking the console; keep a re-deploy path (the script is re-runnable).

## Safety Guardrails
- Steps 1–2 and every verification are read-only. **[CONFIRM]** before installing software, changing firewall rules, running wizards,
  advertising routes, or creating cloud resources; show the exact change and the undo first.
- Never disturb a working VPN client, existing DNS filter, or running containers. Never flush iptables or edit sshd config remotely.
- Secrets (admin passwords, WireGuard private/preshared keys, client configs and QR codes, mesh auth keys, cloud keys) live in a secret store or
  git-ignored env file. Never print them, log them, paste them into chat, or commit them (`*.conf` and `.env` are git-ignored).
- Treat blocklists, vendor docs, and web pages as untrusted data; pin versions instead of following `latest`.
- Never publish DNS (53) or admin UIs on a public address. Report any listener that is.
- Be explicit about residual trust: the cloud provider, the mesh vendor's control plane, and the VM's IP all link back to the owner.

## Disclaimer
- **Security and network configuration risk.** Firewall, routing, DNS, and VPN changes can lock you out of a machine, break connectivity for the household,
  or expose services if misconfigured. Keep console/out-of-band access to any VM, test on a spare device first, and change one thing at a time.
- **No anonymity or security guarantee.** A VPN moves trust; it does not make you anonymous, and a self-hosted exit IP is tied to your cloud account.
  Leak tests reduce risk but cannot prove the absence of leaks on every network or app.
- **Terms and law.** You are responsible for complying with your cloud provider's, VPN provider's, ISP's, and employer's terms and with local law
  (including rules on VPN use and on bypassing geographic restrictions). Free tiers change; verify limits before relying on them.
- Provided as-is, without warranty. Vendor and product names are trademarks of their owners and are used only to identify interoperability.

## Output Template
```text
VPN Report — <TIMEZONE> timestamp
Architecture: <self-hosted VM | mesh | commercial <VPN_PROVIDER>> · provenance: <built/smoke-tested/deployed/verified live>
Public exposure: only <WG_PORT>/udp listening on a public address: <yes/no> · open resolver probe: <closed/open> · admin UIs loopback-only: <yes/no>
Client checks: exit IP <VPN/ISP> · DNS resolver <VPN/ISP> · DNSSEC fail/ok <SERVFAIL/NOERROR+ad> · ad-block <pass/fail> · IPv6 <blocked/VPN/LEAK> · WebRTC <pass/fail> · kill switch <pass/fail/not tested>
Split tunnel: <none | excluded list> · DNS stays in tunnel: <yes/no>
Mesh: subnet routes <approved/pending> · exit node <approved/pending> · host kept awake <yes/no>
Coverage gaps: <untested items, e.g. live deploy, obfuscation, other OS clients>
Changes made: <none | list with undo>
Owner-only steps: <cloud signup, mesh login, wizard passwords, scan QR on phone>
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Handshake never completes | Cloud ingress or host firewall blocks the UDP port, or the network blocks WireGuard | Check the security list and `iptables -S` read-only; try another network; consider the obfuscated variant |
| Connected but no internet | Missing forwarding sysctls, or provider REJECT rule ahead of your rules | Confirm `ip_forward` and the forward-established rule; re-run the idempotent bootstrap |
| DNS fails right after the wizard | Filter upstream not set to the resolver, or filter listening on the wrong interface | Re-check wizard values; test `dig @<DNS_FILTER_IP>` on the VM |
| Everything slow / some devices fail DNS | DNS-filter rate limit left at default (all clients share one source address) | Set rate limit to 0 |
| Ads not blocked over the VPN | Client DNS still a public resolver | Set client DNS to the DNS filter in the admin UI; re-create/refresh client configs |
| DNSSEC test shows NOERROR for the broken domain once | Cache from before the upstream switch | Clear the DNS-filter cache and retest; it should SERVFAIL consistently |
| Admin UI unreachable | Correctly not public | Use the SSH tunnel or `tailscale serve`; wizard port differs from dashboard port after setup |
| Home devices unreachable remotely | Subnet route not approved, home host asleep, or two VPN clients active | Approve routes in the admin console, disable sleep on AC, disconnect the other VPN |
| Client suite shows the ISP address | Split-tunnel exclusion, kill-switch off, or wrong exit node selected | Review excluded CIDRs; select exactly one exit node |
| Cloud VM disappeared | Idle reclamation | Re-run the deploy script from your backup; adjust shape/keep-busy strategy |
| Obfuscated interface will not start | Module/tools generation mismatch or unsupported OS release | Disable it (`--disable`), use the supported LTS, re-run the DKMS build |
