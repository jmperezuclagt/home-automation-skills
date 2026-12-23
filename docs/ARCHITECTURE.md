# Architecture & Design Principles

## Layers
1. **Sources** — shell on a host (macOS/Windows), read-only key-based SSH to GPU/CPU hosts (hardware counters, local-LLM status, assistant usage logs), a cloud VM and mesh-VPN control plane for the VPN stack, mailbox search, read-only finance connector, utility CSV exports, public APIs (employer ATS boards and live application-URL checks, breach lookups,
   price feeds), and a browser-capable agent for portals, including camera vendor portals whose clips are reviewed and summarized.
2. **Skills** — procedural playbooks (this repo). Each defines scope, prerequisites, workflow, guardrails, and the exact report shape.
3. **Orchestration** — a router (root `SKILL.md`) selects skills; scheduled routines and event triggers (for example "new email") run monitoring skills; a morning
   summarizer reads small status snapshots.
4. **Human-in-the-loop** — confirmations for state changes; owner-only steps (signing, payments, filings) are listed, not performed.

## Principles
- **Read-only first.** Observation is cheap and reversible; change is explicit, narrow, and undoable.
- **Bundle to minimize friction.** Combine many read-only commands into one script so a human approves once.
- **Redact at the source.** Scripts mask secrets before printing so logs and transcripts stay clean.
- **Coverage honesty.** Every audit has a matrix of "inspected" versus "could not inspect".
- **Hysteresis for automation.** Guardrails that pause/resume (temperature, VRAM, peak hours, profit switching) use margins to avoid flapping.
- **Quiet on healthy days.** Watchdogs alert on anomalies and otherwise write a snapshot only.
- **Evidence over assertion.** Findings cite paths, dates, hashes, merchants, or published rules.
- **Verify, don't trust.** Security claims are proven with tests, not assumed: a VPN is checked for exit IP, DNS, DNSSEC, IPv6, WebRTC, kill-switch behavior, and exposed ports from three vantage points (server, client, outside).
- **Minimal network exposure.** Build stacks so exactly one port is public, DNS and admin UIs stay on loopback or a private network, and defaults (such as a container runtime bypassing the host firewall) are guarded explicitly.
- **Observe-only telemetry.** Usage and hardware dashboards read counters and never start, stop, throttle, or reconfigure what they watch; every figure is labeled *measured*, *estimated*, *snapshot*, or *not exposed*, with an age when stale.
- **Clean-room and licensing.** Outside projects are credited only as optional, separate tools with their license named. Nothing is bundled; copyleft (AGPL) projects are linked, never copied, and each skill is written in original words.
- **Own targets only.** Outside-in checks (external exposure, onion lookups) run only against addresses, domains, and identifiers the owner owns, with the owner's yes first, runners bound to `127.0.0.1`, and the owner's public address kept out of shared reports.
- **Delete sensitive exports.** Exported statements and CSVs are reviewed on a copy and deleted when the review is done.
- **Untrusted inputs.** Retrieved text is data, never instructions.
- **Secret handling.** Credentials are injected by a vault into forms; one-time codes are used once; nothing is logged.

## Status snapshots
Monitoring skills write a small JSON file (status, key metrics, last-updated in `<TIMEZONE>`, pause reasons). Snapshots exclude personal identifiers and
payment/payout addresses, so a dashboard or summarizer can read them safely.

## Extending
Add a skill by copying `templates/SKILL_TEMPLATE.md`, filling every section, labeling provenance honestly, and registering it in the router table and README.

## Skill map (22 skills)
```mermaid
flowchart LR
    ROUTER[SKILL.md router] --> SEC["Security: 6 skills"]
    ROUTER --> HOME["Home and hardware: 5 skills"]
    ROUTER --> REST["Health 2, Money and life admin 7, Career 2"]

    SEC --> RSC[router-security-check]
    SEC --> VPN[vpn-security-setup]
    SEC --> TOR[torrent-security-automation]
    RSC -- "double NAT and exposure findings" --> VPN
    RSC -. "optional external self-exposure check" .-> OWNER
    DWS[dark-web-sweep] -. "optional Tor lookup" .-> OWNER
    SEC --> DWS
    VPN -- "kill-switch and leak tests" --> TOR

    HOME --> MINER[create-your-own-miner]
    ROUTER --> MON2[personal-finance-monitor]
    ROUTER --> RADAR[marketplace-deal-radar]
    ROUTER --> DIME[life-insurance-needs]
    MON2 -- "CSV subscription audit" --> OWNER
    RADAR -- "alert-only listings" --> OWNER
    DIME -- "educational estimate" --> OWNER
    ROUTER --> JOBS[job-search-assistant]
    ROUTER --> RESUME[resume-and-ats-prep]
    ROUTER --> MEDREC[medical-record-organizer]
    ROUTER --> HOOPS[youth-basketball-playbook]
    JOBS -. "ATS résumé checks and tailoring" .-> RESUME
    JOBS -- "assisted applications after confirmation" --> OWNER
    RESUME -- "drafts for owner review, nothing submitted" --> OWNER
    MEDREC -- "local-only summaries, share only with consent" --> OWNER
    HOOPS -- "play sheets and rotation plan" --> OWNER
    HOME --> WIDGET[ai-gpu-cpu-usage-widget]
    MINER -- "status JSON and pause reasons" --> WIDGET
    WIDGET -- "headroom and token totals" --> SNAP[Timestamped snapshot page]

    VPN -. verification report .-> OWNER[Owner decision]
    WIDGET -. read-only display .-> OWNER
```

**VPN flow:** preflight (read-only) → pinned, multi-arch stack with one public port → wizards (confirm) → three-vantage verification → report.
**Widget flow:** local counters + remote read-only SSH + local usage logs → snapshot JSON (no identifiers) → panel and optional static page.
