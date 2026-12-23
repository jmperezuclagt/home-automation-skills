# Home & Life Automation Skills

**Twenty-two modular, production-minded skills for AI agents that run a household:** security sweeps, home energy and hardware, health,
finance, estate paperwork, a career pipeline, and youth coaching. Every skill is a self-contained `SKILL.md` with prerequisites, a step-by-step workflow, safety guardrails,
an output template, and troubleshooting — distilled from real, running automations and **fully sanitized** (no personal data, secrets, or identifiers).

> This is a public-facing showcase of how to architect safe, real-world AI automation: read-only by default, human confirmation for anything
> consequential, honest about coverage gaps, and explicit about what is battle-tested versus designed.

## Why it's different
- **Real workflows, not boilerplate.** Each skill reflects an operating pattern that was actually used (or, where labeled, designed) rather than a generic prompt.
- **Safety first.** Read-only defaults, redaction inside scripts, secure credential handling, and confirm-before-act gates. See [SECURITY.md](SECURITY.md).
- **Honest provenance.** Every skill is labeled `battle-tested`, `adapted`, or `design-only`.
- **Composable.** Skills hand off to one another through a router ([SKILL.md](SKILL.md)).
- **Portable.** Placeholders (`<MAC_USER>`, `<WINDOWS_HOST>`, `<LAN_HOST_IP>`, ...) replace every environment-specific value.

## Architecture

```mermaid
flowchart TD
    U[Owner request] --> R{Master router<br/>SKILL.md}
    R --> SEC[Security]
    R --> HOME[Home and hardware]
    R --> HLTH[Health]
    R --> MON[Money and life admin]
    R --> CAR[Career]

    SEC --> S1[mac-antivirus-sweep]
    SEC --> S2[windows-antivirus-sweep]
    SEC --> S3[dark-web-sweep]
    SEC --> S4[router-security-check]
    SEC --> S5[torrent-security-automation]
    SEC --> S6[vpn-security-setup]
    S4 -. optional external check .-> S6

    HOME --> H1[create-your-own-miner]
    HOME --> H2[solar-grid-monitor]
    HOME --> H3[bambu-3d-printer]
    HOME --> H4[overnight-property-report]
    HOME --> H5[ai-gpu-cpu-usage-widget]

    HLTH --> L1[health-dashboard]
    HLTH --> L2[medical-record-organizer]
    L1 -. organize raw records .-> L2

    MON --> M1[jarvis-life-ops]
    M1 --> M2[personal-finance-monitor]
    M1 --> M3[trust-estate-check]
    M1 --> M4[amazon-returns-audit]
    M2 --> M5[life-insurance-needs]
    M1 --> M6[marketplace-deal-radar]
    MON --> M7[youth-basketball-playbook]

    CAR --> C1[job-search-assistant]
    CAR --> C2[resume-and-ats-prep]
    C1 -. ATS résumé checks and tailoring .-> C2

    subgraph Guardrails
      G1[Read-only default]
      G2[Secrets in vault or env]
      G3[Confirm before acting]
      G4[Disclose coverage gaps]
    end
    SEC -.-> Guardrails
    HOME -.-> Guardrails
    MON -.-> Guardrails
```

Data flows: *sources* (shell on a host, mailbox, read-only finance connector, public APIs, utility exports) → *skill workflow* (collect, classify, reconcile)
→ *report* (templated output) → *owner decision* (confirmations, owner-only steps). Details in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Skill catalog

| # | Skill | Category | Platform | Provenance | Safety | What it does |
|---|---|---|---|---|---|---|
| 1 | [`mac-antivirus-sweep`](skills/mac-antivirus-sweep/SKILL.md) | security | macOS | battle-tested | read-only | Read-only malware/persistence audit with a coverage matrix and owner-run root follow-ups |
| 2 | [`windows-antivirus-sweep`](skills/windows-antivirus-sweep/SKILL.md) | security | Windows | battle-tested | read-only | Defender/AV state, persistence, extensions, firewall, accounts, 7-day event logs |
| 3 | [`dark-web-sweep`](skills/dark-web-sweep/SKILL.md) | security | cloud agent | battle-tested | read-only + confirm | Breach lookups, inbox notices, data-broker opt-outs, credit freezes, public-record checks |
| 4 | [`router-security-check`](skills/router-security-check/SKILL.md) | security | macOS/Linux/Windows | battle-tested | read-only | Topology, double NAT, bufferbloat, Wi-Fi, DNS, security posture, smart-TV appendix |
| 5 | [`torrent-security-automation`](skills/torrent-security-automation/SKILL.md) | security | Docker | design-only | read-only + confirm | VPN kill switch, client hardening, malware hygiene, bandwidth schedule |
| 6 | [`vpn-security-setup`](skills/vpn-security-setup/SKILL.md) | security | macOS/Linux/Windows + cloud VM | design-only | read-write + confirm | Self-hosted WireGuard + private filtered DNS on a free-tier VM, mesh subnet router/exit node, leak/kill-switch/split-tunnel tests for any VPN |
| 7 | [`create-your-own-miner`](skills/create-your-own-miner/SKILL.md) | home | macOS + Windows | battle-tested | read-write + confirm | Auditable solo BTC miner, TOU/thermal/VRAM guardrails, persistence, widget |
| 8 | [`solar-grid-monitor`](skills/solar-grid-monitor/SKILL.md) | home | cloud agent | battle-tested | read-only | Interval-data analysis, rate plans, hardware-degradation watchdog |
| 9 | [`bambu-3d-printer`](skills/bambu-3d-printer/SKILL.md) | home | cloud agent + Mac | battle-tested | read-write + confirm | CadQuery/OpenSCAD to validated STL/3MF and slicer hand-off |
| 10 | [`overnight-property-report`](skills/overnight-property-report/SKILL.md) | home | cloud agent + browser | battle-tested | read-only | Unfiltered camera event history by date, per-clip downloads, independent visual review, nearby official crime reports and neighborhood camera posts, morning report or alert-only mode |
| 11 | [`ai-gpu-cpu-usage-widget`](skills/ai-gpu-cpu-usage-widget/SKILL.md) | home | macOS + Windows/Linux GPU host | battle-tested | read-only + confirm | Live CPU/GPU/VRAM/RAM/power panel across machines, local-LLM headroom, miner/AI process shares, token totals, labeled snapshots |
| 12 | [`health-dashboard`](skills/health-dashboard/SKILL.md) | health | macOS/iOS | battle-tested | read-only | Local-first six-tab dashboard, macro estimates, read-only health data |
| 13 | [`jarvis-life-ops`](skills/jarvis-life-ops/SKILL.md) | life-ops | cloud agent | battle-tested | read-only + confirm | Purchase/perk audits, charge lookups, vendor and fee checks, paperwork packets |
| 14 | [`personal-finance-monitor`](skills/personal-finance-monitor/SKILL.md) | finance | cloud agent | adapted | read-only | Duplicates, fees, subscriptions, refunds, net-worth reconciliation, alerts |
| 15 | [`amazon-returns-audit`](skills/amazon-returns-audit/SKILL.md) | finance | cloud agent | battle-tested | read-only | Match returns to refunds across mail, cards, and retailer site |
| 16 | [`trust-estate-check`](skills/trust-estate-check/SKILL.md) | life-ops | cloud agent | battle-tested | read-only | Beneficiary audit, trust funding check, deadlines, no-purchase cost options |
| 17 | [`job-search-assistant`](skills/job-search-assistant/SKILL.md) | career | cloud agent | battle-tested | read-write + confirm | Original ATS postings, live URL checks, résumé checklist, assisted apply with blockers, private log, interview prep, recruiter-reply alerts |
| 18 | [`marketplace-deal-radar`](skills/marketplace-deal-radar/SKILL.md) | life-ops | macOS/Linux/Windows | design-only | read-only | Alert-only watching of local marketplaces for items you want, simple deal scoring against comparable listings, loopback-only setup; you always contact sellers yourself |
| 19 | [`life-insurance-needs`](skills/life-insurance-needs/SKILL.md) | finance | macOS/Linux/Windows | design-only | read-only | Offline DIME (Debt, Income, Mortgage, Education) coverage-gap estimate with 5/10/15-year sensitivity; educational only, not a quote |
| 20 | [`resume-and-ats-prep`](skills/resume-and-ats-prep/SKILL.md) | career | macOS/Linux/Windows + cloud agent | design-only | read-only | Canonical résumé pick, PDF/DOCX ATS audit, placeholder scan, evidence-based match matrix, profile consistency, STAR stories, expanded offer worksheet |
| 21 | [`medical-record-organizer`](skills/medical-record-organizer/SKILL.md) | health | macOS/Linux/Windows | design-only | read-only + confirm | Local-only organizing of raw medical records: numbered folders, sealed originals, sourced notes, to-check list, summaries and lab trends |
| 22 | [`youth-basketball-playbook`](skills/youth-basketball-playbook/SKILL.md) | life-ops | macOS/Linux/Windows | design-only | read-only | Simple youth plays, fair rotation and playing-time checks, printable one-play-per-page sheets, no real rosters |

**Provenance legend** — *battle-tested*: run in a real setup. *adapted*: generalized from a related workflow. *design-only*: specified and partly prepared, not yet fully deployed.

**Notes on scope** — The retailer skill audits returns and refunds (the source workflow did not monitor streaming video); a smart-TV hygiene appendix lives in the router skill.
The finance skill is extracted from the life-ops assistant's account-aggregation pattern. The torrent skill is strictly **legal P2P hygiene**.
The VPN skill's reference stack was built and smoke-tested locally but not deployed to a live cloud VM (hence `design-only`); its leak, DNS, and kill-switch tests also apply to any commercial VPN client.
The usage widget is read-only: it observes machines and never starts, stops, or throttles anything.

The finance skill also has an optional **CSV subscription audit**, the dark-web skill an optional **Tor `.onion` lookup** (owner's own identifiers only), and the router skill an optional **external self-exposure check** (own WAN address or owned domain only). Skills credit outside projects only as optional, separate tools with their licenses; nothing from them is bundled, and the copyleft (AGPL) ones are linked, never copied.

## Taxonomy
| Category | Skills | Shared pattern |
|---|---|---|
| security | 1–6 | Inspect → classify by severity → coverage matrix → owner-run remediation |
| home | 7–11 | Measure → guardrail → persist → report status JSON |
| health | 12, 21 | Local-first data, read-only ingestion, no diagnosis |
| finance / life-ops | 13–16, 18–19, 22 | Reconcile multiple sources → evidence-backed answer → owner confirmation |
| career | 17, 20 | Collect original ATS postings → verify dates and live URLs → tailor an honest résumé → confirm before applying → log privately and watch for real recruiter replies |

## Quickstart
1. **Pick a skill:** open [SKILL.md](SKILL.md) (the router) or browse `skills/<slug>/SKILL.md`.
2. **Configure placeholders** in a private, git-ignored `.env` (copy `.env.example`). Never commit real values.
3. **Load into your agent**: point a skills-capable agent at the `skills/` directory (or paste one `SKILL.md` into the agent's instructions).
   Each file's frontmatter (`name`, `description`, `category`, `platforms`) is what a router uses to choose it.
4. **Run read-only first.** Review the report; approve any state-changing step explicitly.
5. **Validate your edits:** `bash scripts/validate-skills.sh`.

## Customization placeholders
| Placeholder | Replace with |
|---|---|
| `<MAC_USER>` / `<MAC_HOST>` | Local macOS account / hostname |
| `<WINDOWS_USER>` / `<WINDOWS_HOST>` | Windows admin account / SSH alias |
| `<LAN_HOST_IP>` / `<ROUTER_IP>` | LAN addresses of the relevant devices |
| `<BTC_ADDRESS>` | Your **public** payout address (never a seed phrase) |
| `<POOL_URL>` / `<FAILOVER_POOL_URL>` | Mining pool endpoints |
| `<FINANCE_AGGREGATOR>` | Read-only account-linking provider |
| `<EMAIL_ADDRESS>` | Mailbox used for notices and receipts |
| `<HOME_ADDRESS>` | Service/mailing address (kept out of artifacts) |
| `<OWNER_WAN_IP>` / `<OWNED_DOMAIN>` | Your own public address / a domain you own, for the optional external exposure check only (never shared) |
| `<UTILITY>`, `<PEAK_START>`, `<PEAK_END>` | Utility and time-of-use windows |
| `<TIMEZONE>` | Your IANA time zone |
| `<PRIVATE_RESUME_DIR>` / `<APPLIED_LIST_PATH>` | Private résumé folder / private application log (never committed) |
| `<COMP_FLOOR>` / `<COMPANY_BOARDS>` | Private pay floor / ATS board slugs for the job-search skill |
| `<CAMERA_PORTAL_URL>` / `<CLIPS_DIR>` | Camera vendor web portal / local folder for downloaded clips |
| `<LOCAL_TZ>` | Local time zone for camera-report timestamps |
| `<TRASH_DAYS>` / `<STREET_SWEEP_DAY>` | Days trash collection / street sweeping normally happen |
| `<VPN_PROVIDER>` / `<VPS_HOST>` / `<VPS_USER>` | VPN provider (or self-hosted) / cloud VM public address / VM login |
| `<LAN_CIDR>` / `<WG_PORT>` | Home subnet to advertise / WireGuard UDP port |
| `<VPN_NET_CIDR>` / `<DNS_FILTER_IP>` / `<RESOLVER_IP>` / `<LOOPBACK_IP>` / `<ADMIN_UI_PORT>` | Private container network, its DNS filter and resolver addresses, loopback address, local admin UI port |
| `<GPU_HOST_ALIAS>` / `<LLM_API_URL>` | SSH alias of the GPU machine / local LLM server API base URL |
| `<LAPTOP_STATUS_FILE>` / `<TOKEN_LOG_ROOT>` | Laptop status-feed JSON path / folder of local assistant logs to total tokens from |
| `<LOCAL_POLL_S>` / `<REMOTE_POLL_S>` | Widget refresh cadence in seconds |

## Repository layout
```text
SKILL.md                 master router / index
skills/<slug>/SKILL.md   22 skills
templates/               skill template
docs/ARCHITECTURE.md     design principles and data flow
scripts/validate-skills.sh  structural validator
SECURITY.md  CONTRIBUTING.md  .env.example  .gitignore
```

## Contributing & security
See [CONTRIBUTING.md](CONTRIBUTING.md) (Conventional Commits, review checklist) and [SECURITY.md](SECURITY.md) (privacy rules, legal P2P boundary,
what to scan before publishing).

## Disclaimer
These playbooks are provided **as-is, without warranty**, for educational and personal-automation use. They are **not** legal, financial, investment, tax, medical, or electrical/engineering advice,
and no professional relationship is created. You are responsible for complying with applicable laws and the terms of every service, device, and account you connect, and for
physical safety when working with hardware (mining rigs, 3D printers, solar/battery gear). Product and company names (for example camera, printer, battery, VPN, and operating-system
vendors) are trademarks of their owners, are used only to identify interoperability, and imply no affiliation or endorsement.

## License
License: **MIT** — see [LICENSE](LICENSE).
