---
name: solar-grid-monitor
description: Analyze utility interval data, solar/battery telemetry, and EV-charging logs to catch hardware degradation early, compare rate plans, and run a daily watchdog with per-string checks once local battery telemetry is available. Use for home solar/storage monitoring and energy cost analysis.
category: home
platforms: [cloud-agent, macOS, Linux]
provenance: battle-tested
safety: read-only
---

# Solar & Grid Monitor

## Purpose
Turn raw 15-minute utility exports and solar/battery logs into (1) a clear cost and rate-plan analysis and (2) a **watchdog that
detects partial hardware failures within days instead of months**. The motivating pattern (illustrative figures): total solar output falls ~20-30% year over year and midday export power hits a hard ceiling well below the prior
year starting one specific week — a classic failed inverter/roof-string signature — yet it goes unnoticed for months because vendor alerts
usually fire only on hard faults or lost communications.

## Prerequisites
- Utility interval export (Green Button / CSV, 15-minute delivered/received kWh) for ≥ 2 years if possible.
- Solar/battery history (vendor app export or API) and, if relevant, EV-charging session logs.
- Python with `pandas` (analysis scripts); a scheduler for the daily watchdog (cloud routine or `launchd`/`cron`).
- Optional: a local battery-gateway telemetry client (the open-source `pypowerwall` project exposes
  local per-string voltage/current/power and inverter fault codes on supported hardware) running on an always-on host.
- Optional: loan/finance data via a read-only aggregator for payback math.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<UTILITY>` | Utility/rate schedule name |
| `<PEAK_START>` / `<PEAK_END>` | TOU windows (peak / mid / night) per season |
| `<RATE_TABLE>` | `$/kWh` per season × window × weekday/weekend (re-verify each rate change) |
| `<BASE_CHARGE>` | Fixed monthly charge |
| `<EXPORT_CREDIT>` | Net-metering/export credit assumption |
| `<HOME_ADDRESS>` | Service address (never written into reports) |
| `<TIMEZONE>` | Local zone for window boundaries |

## Step-by-Step Workflow
1. **Ingest.** Load all interval CSVs; skip header preambles; parse timestamps; **de-duplicate overlapping downloads**; handle the
   DST fall-back repeated hour with an occurrence counter so no interval is lost or double-counted.
2. **Classify each interval** by season, TOU window (peak/mid/night), weekday/weekend, and price from `<RATE_TABLE>`.
3. **Monthly and yearly rollups:** kWh delivered, received (exported), self-consumption, cost under each candidate plan, effective
   $/kWh, EV share (spread each charging session across its 15-minute buckets).
4. **Degradation checks (the core value)**
   - Trailing 30-day / 3-month / 6-month averages versus the same period last year (YoY) for solar production and peak export kW.
   - **Peak-export ceiling detector:** compare the 95th-percentile midday export power by week; flag a sustained step-down (> ~15%).
   - Compare sunny-day midday production, not totals, to separate weather from hardware.
   - Battery discharge steadiness and evening export to confirm the storage side is fine when production drops.
5. **Scenarios** for future years: rate plan alternatives, new storage capacity, export-credit changes, EV charging shifted outside peak.
6. **Daily watchdog (scheduled):** refresh data → compute daily/weekly/monthly checks → write a small snapshot file for the morning
   dashboard → **stay silent on healthy days** and alert immediately on: a string/inverter fault, peak-kW ceiling, export drop, or
   an expired utility-portal session needing re-login. Quiet during planned outages. Re-render the executive report on a weekly
   and monthly cadence.
7. **After equipment replacement:** run a one-time commissioning checklist — see live voltage/wattage on **every** roof string,
   confirm midday production recovers, and confirm the net-metering agreement/interconnection terms were preserved.
8. **Evidence file:** keep dated meter proof of the degradation window in case a warranty or service claim is needed.

## Safety Guardrails
- Read-only: no changes to inverters, batteries, or settings; local telemetry access stays on the home network.
- Vendor OAuth/refresh tokens and utility-portal logins live in a secret store; session expiry triggers a request to the owner, not a workaround.
- Rate tables are *illustrative until re-verified* against the current published tariff; label assumptions in every report.
- Avoid UI-scraping an unofficial mobile app; use official exports or APIs.
- No addresses, account numbers, or loan balances in published artifacts.

## Disclaimer
- **Electrical and warranty risk.** Solar, battery, and inverter systems carry high-voltage and fire hazards. This skill only reads data; any inspection or repair belongs to a licensed installer or electrician, and changes to equipment or local gateway access may affect warranties or vendor/utility agreements.
- **Not financial or tax advice.** Rate-plan, payback, and net-metering analyses are estimates based on the data and tariffs you supply; verify against your utility's published terms. Provided as-is, without warranty.

## Output Template
```text
Solar & Grid Health — <TIMEZONE> date
Status: <Healthy | Watch | Alert>
Production: today <kWh> · 30d <kWh> (YoY <±%>) · 6m <kWh> (YoY <±%>)
Peak export ceiling (95th pct, weekly): <kW> (YoY <±%>)  [flag if step-down > 15%]
Strings/inverters: <per-string V/I/W or "not available yet"> · faults: <none | list>
Grid: delivered <kWh> · exported <kWh> · peak-window import <kWh> · est. cost <$> under <plan>
Utility session: <ok | needs re-login>
Actions: <none | owner steps>
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Totals look doubled | Overlapping CSV downloads | De-duplicate on (timestamp, occurrence) |
| One hour missing/duplicated each fall | DST handling | Use the occurrence counter |
| False "degradation" in winter | Weather and day length | Compare sunny days / same-season YoY |
| Daily job returns nothing | Utility portal 2FA/session expired | Alert the owner to sign in; fetch the code only with consent |
| Per-string data unavailable | Cloud API aggregates strings | Use local gateway telemetry after hardware upgrade |
