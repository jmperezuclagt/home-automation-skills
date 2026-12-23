---
name: health-dashboard
description: Build and maintain a private, local-first personal health and fitness dashboard (daily checklist, nutrition logging with macro estimates, workouts/strength, health metrics, planning calendar) and connect read-only health data sources such as Apple Health. Use for personal health tracking, not diagnosis.
category: health
platforms: [macOS, iOS, cloud-agent]
provenance: battle-tested
safety: read-only
---

# Health Dashboard ("Athlete OS" pattern)

## Purpose
Create a single place for daily health habits and data: a **single-file, offline-capable web app** with six tabs, packaged
as a native wrapper so data stays on the owner's devices and is never published online.

To organize raw medical records and lab reports offline, see [medical-record-organizer](../medical-record-organizer/SKILL.md).

## Prerequisites
- A modern browser engine for rendering and screenshot testing (headless Chromium + Playwright).
- Apple Health access through a connector or a local export, **read-only** and owner-approved per data type.
- For app packaging: Xcode toolchain on a Mac (a WKWebView wrapper app for macOS and iOS), Apple signing for device installs.
- Optional: an MCP-style health bridge. Prefer open-source, MIT-licensed, read-only servers that store data in a folder you choose;
  review each project's data flow before use.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<DAILY_CALORIE_TARGET>` | Calories per day |
| `<PROTEIN_TARGET_G>` / `<FAT_TARGET_G>` / `<CARB_TARGET_G>` | Macro targets |
| `<TRAINING_PLAN>` | Weekly split and progression |
| `<TIMEZONE>` | Day-boundary zone |
| `<APP_INSTALL_PATH>` | Where the packaged app is installed |

## Step-by-Step Workflow
1. **UI structure (six tabs):** Today (checklist + rings), Health (sleep, heart rate, activity trends), Nutrition (meal log, macro bars, grocery
   audit), Workouts, Strength (lift log/progression), Plan calendar. Persist everything with `localStorage` using a versioned key schema and a
   backup export; back up the HTML before each restyle (timestamped copies).
2. **Design system:** dark frosted-glass cards, ring charts for targets, bar/line charts for trends; test desktop and phone viewports; capture
   screenshots after each change and review them.
3. **Meal logging:** the owner describes a meal in free text → the agent returns an estimate as a **range** (calories/protein/carbs/fat), lists assumptions
   (portion sizes, ambiguous items such as sausage links vs patties), then *adds the entry to the dashboard*. Estimates are labeled estimates.
4. **Grocery audit:** compare a store-purchase list against macro targets to suggest swaps; keep purchase data out of published copies.
5. **Health data ingestion (read-only):** pull a bounded window (for example the last 30 days) of sleep, heart rate, steps, workouts. Report which sources are
   connected, latest data date, and history span. Workout apps that sync into the health store provide session-level summaries; richer per-set data needs the
   vendor's own export.
6. **Interpretation rules:** describe trends and flag data gaps; do **not** diagnose. Phrase sleep/heart observations as "what the data shows", suggest
   talking to a clinician for concerns.
7. **Packaging:** wrap the web app in a local app (macOS `.app`, iOS app via Xcode project); verify offline start and that saved entries persist across relaunch;
   install to `<APP_INSTALL_PATH>`. Device installs may need the phone online and trusted.
8. **Daily loop:** morning checklist → log meals/workouts through chat → evening review of targets vs actuals.

## Safety Guardrails
- Health data is sensitive: keep it local; never publish the dashboard URL or screenshots containing real values.
- Read-only access to health stores; no writes back to the health database.
- Not medical advice; no diagnosis; encourage professional care for symptoms.
- Third-party health bridges must be reviewed (license, data flow, where data is stored) before connecting.
- Do not log secrets or full identifiers in the app's local storage.

## Disclaimer
- **Not medical advice.** Dashboards, macro estimates, and trend notes are informational and can be inaccurate; they do not diagnose, treat, or replace a clinician. Seek professional care for symptoms or before changing diet, medication, or exercise. In an emergency, contact local emergency services.
- Health data is sensitive (and may be regulated where you live): keep it on your own devices, grant read-only access per data type, and review any third-party bridge before use. Provided as-is, without warranty.

## Output Template
```text
Health Snapshot — <TIMEZONE> date (sources: <list> · latest data <date>)
Sleep: <avg h, last night> · Resting HR: <range> · Steps: <avg>
Nutrition today: <kcal range> / <DAILY_CALORIE_TARGET> · Protein <g range> / <PROTEIN_TARGET_G> · Fat <g range> / <FAT_TARGET_G>
Training: <today's plan> · last session <summary>
Gaps: <missing data types>
Notes: estimate ranges are approximate; this is not medical advice.
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| No workouts found in health store | App doesn't sync sessions | Enable the app's health sync or use its export |
| Entries vanish after relaunch | Storage key changed | Keep a versioned key + migration; restore from backup copy |
| Phone shows device offline in Xcode | Device not trusted/connected | Reconnect, unlock, trust the Mac; or use the simulator |
| Charts misaligned on mobile | Fixed widths | Test at phone viewport; use responsive grid |
