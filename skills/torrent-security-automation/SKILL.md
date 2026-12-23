---
name: torrent-security-automation
description: Design, verify, and operate a VPN-bound, hardened BitTorrent client for legal transfers only (open-source releases, Linux distributions, public-domain works, open datasets). Covers kill-switch verification, client hardening, malware hygiene, and bandwidth scheduling.
category: security
platforms: [macOS, Linux, Docker]
provenance: design-only
safety: read-only-with-confirmation
---

# Torrent Security & Hygiene (Legal P2P Only)

## Purpose
Run peer-to-peer transfers of *content you have the right to share or download* with defense in depth: traffic can only
leave through a VPN tunnel (kill switch), the client is isolated and hardened, completed files are scanned, and bandwidth
is scheduled so the rest of the household is unaffected.

Provenance note: the stack below was designed and prepared with the owner (container runtime verified, VPN approach chosen,
hygiene rules defined). Treat it as a reference architecture; verify each step on your own system.

## Scope boundary (important)
This skill **does not** help find, source, or evaluate copyrighted movies, music, games, or software from piracy sources, and
agents must decline such requests. Suggest legitimate alternatives instead (public-domain archives, free ad-supported
streaming, library-card streaming services). Appropriate content: official project releases and installer ISOs, Linux
distributions, public datasets, and works under open licenses.

## Prerequisites
- A container runtime (Docker with Compose; Colima or another VM-backed runtime on macOS).
- A VPN that exports a WireGuard or OpenVPN profile (a dedicated provider, or a router-integrated VPN that can export a
  WireGuard config). Port forwarding availability varies; without it, well-seeded files work, rare ones are slower.
- Enough free storage on a dedicated download volume (check before starting; prefer an external drive).

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<VPN_PROVIDER>` | VPN service or router-based VPN |
| `<LOCAL_PATH_TO_CONF>` | Path to the WireGuard profile (secret; never commit) |
| `<LOCAL_DOWNLOAD_DIR>` | Dedicated download folder or volume |
| `<LAN_HOST_IP>` | Machine allowed to reach the client Web UI |
| `<TIMEZONE>` | Schedule zone |

## Step-by-Step Workflow
1. **Preflight (read-only).** Architecture/OS, container runtime running, free space on the download volume, existing VPN
   apps, any existing torrent clients. Report findings before installing anything.
2. **Stack design** — two containers; the client shares the VPN container's network namespace so it has no other route:
```yaml
services:
  vpn:
    image: qmcgaw/gluetun
    cap_add: [NET_ADMIN]
    devices: ["/dev/net/tun:/dev/net/tun"]
    environment:
      VPN_SERVICE_PROVIDER: custom
      VPN_TYPE: wireguard
      # Mount the provider's profile read-only; do not commit it.
    volumes:
      - <LOCAL_PATH_TO_CONF>:/gluetun/wireguard/wg0.conf:ro
    ports:
      - "127.0.0.1:8080:8080"   # client Web UI published on loopback only
  client:
    image: lscr.io/linuxserver/qbittorrent
    network_mode: "service:vpn"   # no network of its own: if the tunnel drops, traffic stops
    volumes:
      - <LOCAL_DOWNLOAD_DIR>:/downloads   # the only host path the client can see
```
3. **Kill-switch verification (required before any transfer).**
   - Compare the public IP seen from the host with the one seen from inside the client's namespace; they must differ and
     the latter must belong to the VPN.
   - Stop the VPN container (or block the tunnel) and confirm the client can no longer reach any external address.
   - Confirm DNS resolves via the tunnel (no leak to the ISP resolver).
   - Re-run after every VPN config change or container update.
4. **Client hardening.** Change the default Web UI credentials immediately; bind the UI to loopback or an allow-listed
   `<LAN_HOST_IP>`; disable UPnP/NAT-PMP on the router and in the client; enforce encryption preference; turn off
   anonymous-mode leaks you do not want (e.g. review DHT/PEX/local peer discovery); limit connections; pin the image
   version; no privileged mode beyond the VPN container's `NET_ADMIN`.
5. **Malware hygiene.**
   - Source only from the publisher's official site, the Internet Archive, or an open-data torrent index; verify the
     published SHA-256/GPG signature.
   - Configure an **excluded file-name list** (executables and scripts such as `*.exe`, `*.bat`, `*.scr`, `*.lnk`, `*.sh`,
     `*.pkg`, `*.dmg` unless the download is an installer you deliberately want) so they are never written.
   - Run an on-completion scan (ClamAV) before the files are touched; quarantine, do not auto-delete.
   - Open media/documents only in updated viewers; never run installers from unverified torrents.
6. **Bandwidth scheduling.** Use the client's alternative-speed schedule (for example full speed overnight, throttled during
   work/video-call hours, and optionally paused during utility peak-price windows). Cap upload to avoid bufferbloat
   (see the router skill).
7. **Operate through the client's Web API** only for listing, adding vetted links/magnet URIs for legal content, pausing,
   and removing completed jobs — and only on explicit owner instruction.
8. **Decline and redirect** any request for copyrighted content; offer legal alternatives.

## Safety Guardrails
- Legal content only; refuse piracy sourcing and mirror/clone-site recommendations.
- VPN profile and Web UI credentials are secrets: keep them in a secret store, never in the repo or logs.
- Read-only preflight first; installing containers, changing firewall rules, or deleting downloads each need confirmation.
- The client must never run with host networking or access to the home directory.
- No auto-execution of downloaded files.

## Disclaimer
- **Legal use only.** Only transfer content you have the right to share or download. A VPN does not make an unlawful transfer lawful; copyright and VPN-provider terms vary by jurisdiction, and you are responsible for compliance. Provided as-is, without warranty; verify the kill switch yourself before any transfer.

## Output Template
```text
P2P Hygiene Report — <TIMEZONE> timestamp
Runtime: <docker/colima ok> · Free space on <LOCAL_DOWNLOAD_DIR>: <GB>
Kill switch: host IP ≠ tunnel IP: <pass/fail> · drop test: <pass/fail> · DNS leak: <pass/fail>
Client hardening: Web UI bound <loopback/allow-list> · default creds changed · UPnP off · encryption on
Hygiene: excluded types <list> · on-complete scan <on/off> · checksum verified <n/n>
Schedule: <windows and limits>
Active transfers: <name (legal source) · progress>
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Client has no connectivity | Tunnel down (kill switch working) | Check VPN logs/profile; restart the VPN container first |
| Slow or no peers | No port forwarding on provider | Prefer well-seeded releases or a provider with forwarding |
| Web UI unreachable from LAN | Published on loopback only | Add an allow-listed `<LAN_HOST_IP>` mapping deliberately |
| Download volume fills | Small internal drive | Move to external storage; set a free-space floor in the client |
| Scan flags a file | Real or false positive | Leave quarantined; re-verify the checksum; ask the owner |
