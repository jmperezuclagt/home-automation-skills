---
name: create-your-own-miner
description: Build, guard, and monitor your own auditable Bitcoin solo "lottery" miner on Apple Silicon and on a Windows NVIDIA GPU PC, with time-of-use peak pausing, thermal/VRAM guardrails, local-LLM coexistence, persistence via LaunchAgent/Scheduled Task, failover pools, and a menu-bar widget. Use when someone wants to run their own miner code rather than a closed binary.
category: home
platforms: [macOS-AppleSilicon, Windows, Linux]
provenance: battle-tested
safety: read-write-with-confirmation
---

# Create Your Own Miner (Solo BTC Lottery + Profit-Switch Engine)

## Purpose
Run small, transparent mining jobs on spare hardware with the same engineering discipline as any production service: validated
configuration, graceful start/stop, guardrails that protect the machine and the household electricity bill, persistence, and
one status command that other automation can read.

**Be honest about economics.** A solo lottery miner at tens or hundreds of MH/s against a network measured in zettahashes has
lottery-grade odds and will not pay its own electricity. A profit-switching engine on consumer GPUs usually loses money at
residential time-of-use prices. The value is education, optionality (for example when you have cheap or surplus solar power), and a clean
operational pattern — not income. The tooling should *show these numbers* (benchmark + break-even electricity price) and
default to stopping when unprofitable in profit-switch mode.

## Prerequisites
- **Apple Silicon Mac**: Python 3 (stdlib only), a C compiler (Xcode command-line tools) for the native SHA-256d scanner that
  uses the ARMv8 SHA2 instructions, `launchd`.
- **Windows GPU PC**: Python 3.10+ (a real install, not the Store alias), an NVIDIA driver (ships `OpenCL.dll`), `nvidia-smi`,
  Task Scheduler. No CUDA toolkit or compiler is required for the OpenCL path.
- A **public** payout address (mainnet). Never a seed phrase or private key; never put one in config, logs, or chat.
- Optional: a local LLM server on the same PC (guardrails below), SSH from the Mac to the PC for status polling.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<BTC_ADDRESS>` | Public payout address (validated Base58Check/Bech32/Bech32m, mainnet only) |
| `<POOL_URL>` | Primary solo pool (host:port); payout address is sent as the worker username |
| `<FAILOVER_POOL_URL>` | Secondary pool |
| `<WORKER_NAME>` | Per-machine worker label |
| `<PEAK_START>` / `<PEAK_END>` | Utility peak window to pause in |
| `<WINDOWS_HOST>` | SSH alias of the PC for polling |
| `<TIMEZONE>` | Schedule/report zone |

## Step-by-Step Workflow
1. **Architecture (both platforms)**
   - `stratum.py` — minimal Stratum V1 client (subscribe/authorize/notify/submit, reconnect, failover).
   - Hash core — native C (ARMv8 SHA2, midstate optimisation, background-QoS threads on efficiency cores) on the Mac;
     OpenCL SHA-256d kernel driven via `ctypes` on Windows. Both cross-checked against the genesis block in a self-test.
   - `guardrails.py` — pause/resume logic with hysteresis.
   - `minerctl` — single CLI: `set-address`, `start/stop/restart`, `status [--json]`, `logs`, `set <key> <value>`, `bench`,
     `selftest`, `doctor`, `install-task`/`uninstall-task`. **Nothing mines until a valid address is set**; start refuses (non-zero exit).
   - Tests with a **mock Stratum pool** and a fake external miner so the daemon logic is covered without touching the network.
2. **Mac (Apple Silicon) solo miner**
   - `minerctl set-address <BTC_ADDRESS> --start` validates the address, saves config, loads a per-user **LaunchAgent**.
   - Tunables: `threads` (e.g. 2 efficiency cores), `duty` percent, background QoS so interactive work is unaffected.
   - `minerctl bench` measures MH/s; `doctor` checks toolchain, pool reachability, and agent state.
3. **Windows GPU miner**
   - Modes: `solo_btc` (built in, lottery), `profit_switch` (NiceHash-style engine: live prices, per-GPU profiles,
     hysteresis `min_switch_delta_pct` and `min_dwell_minutes`, fee, TOU electricity, `stop_if_unprofitable`),
     `nicehash_direct` (one fixed algorithm). Only SHA-256 can be mined with the built-in code; other algorithms need an
     external miner that the owner chooses, checksum-pins, and approves (see guardrail below).
   - `minerctl bench` stores *measured* MH/s and watts; community-typical numbers are labeled estimates until measured.
   - GPU swaps need no reconfiguration: the model is re-read from `nvidia-smi` each tick and a new bench overrides baselines.
4. **Guardrails (pause, then auto-resume with hysteresis)** — evaluated every ~5 s:
   - **Time-of-use peak pause:** `pause_peak_hours` with `<PEAK_START>–<PEAK_END>` local time (resume automatically after).
   - **Thermals:** pause at `max_gpu_temp_c` (e.g. 78 °C), resume 8 °C lower.
   - **VRAM:** pause when free VRAM < `min_free_vram_mb` (e.g. 2500 MB), resume with a margin.
   - **Local LLM coexistence:** read-only `GET /api/ps` on the LLM server; `yield_when_loaded` pauses while a model is resident
     (plus a cool-down), `yield_when_busy` pauses only around recent activity, `ignore` disables. LLM unreachable never blocks mining.
   - **Fail safe:** if `nvidia-smi` is unreadable, pause. Optional `gpu_power_limit_w` and `duty_cycle_pct` caps.
   - The miner **never edits** the LLM service, its port, or any firewall rule; `doctor` only reads them.
5. **Persistence**
   - macOS: LaunchAgent in `~/Library/LaunchAgents` (KeepAlive), controlled via `minerctl`.
   - Windows: `install-task` registers a Scheduled Task at logon at *BelowNormal* priority, separate from the LLM server's own
     task; `--dry-run` prints the exact action first. Stop is graceful via a stop-flag file.
6. **Failover:** primary pool plus a public failover pool; the log shows the switch and the reason (for example a blocked
   socket on one host triggers the failover).
7. **Status contract for dashboards.** Each daemon writes a small JSON status (hashrate, shares, pause reasons, temps,
   watts, mode/algorithm, profit decision) plus a short summary file for a morning-report bot. Keep these free of the payout address.
8. **Menu-bar / desktop widget pattern.** A small SwiftUI menu-bar + floating-card app polls the Mac daemon every few seconds and
   the PC every ~10 s over key-based SSH (timeouts + background polling, never blocking the UI), caching the last
   snapshot to a JSON file; a second LaunchAgent runs the poller so the widget can flag when a helper stops. Show spot BTC price
   and network difficulty for context. Treat the widget as read-only.
9. **Never run two miners on one GPU** (for example a bundled third-party quick-miner plus your own); detect and report it in `doctor`.

## Safety Guardrails
- Public address only; reject anything that fails checksum validation; never copy addresses between modes.
- No closed-source miner binaries by default. An external miner requires `"enabled": true` **and** `"approved_by_user": true`, a
  pinned SHA-256, BelowNormal priority, and automatic termination whenever a guardrail pauses.
- Power/thermal limits are protective, not optional. Changing them requires owner confirmation.
- Do not open inbound firewall ports for mining (Stratum is outbound-only).
- Remote polling is read-only and uses a key restricted to the audit user.
- Report expected value honestly; never imply income.

## Disclaimer
- **Not financial, investment, or tax advice.** Mining outcomes are speculative and usually negative after electricity costs. Mined or received crypto can be taxable income and may carry reporting duties in your jurisdiction; consult a qualified tax professional.
- **Hardware, electrical, and thermal risk.** Sustained GPU/CPU load increases heat, power draw, and wear, and can void warranties or exceed circuit/PSU ratings. Use only hardware you own, keep thermal and power limits on, and never run it on employer, school, shared, or cloud resources without written permission. Check local laws and your utility or landlord terms.
- Provided as-is, without warranty. You are responsible for how you run any code produced from this playbook.

## Output Template
```text
Miner Report — <TIMEZONE> timestamp
Mac: <running/stopped> · <MH/s> · threads <n> · duty <%> · pool <POOL_URL> (failover <ok/used>)
PC:  <running/paused: reason> · mode <solo_btc|profit_switch|nicehash_direct> · <MH/s> at <W> · GPU <°C> · free VRAM <MB>
Guardrails: peak window <PEAK_START>-<PEAK_END> · LLM policy <policy> · last pause <reason, time>
Economics: electricity <$/kWh> · break-even <$/kWh> · decision <run/stop>
Lottery odds: <1 in N per day> (informational)
Widget/helper agents: <ok/stopped>
Changes made: none
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Start exits with code 3 | No valid address set | `set-address` with a validated public address |
| Pool connection fails with a socket-permission error | Local firewall or security software blocking one host | Let failover take over; review the firewall (read-only) |
| Miner idle while LLM is loaded | `yield_when_loaded` working as intended | Change policy only if you want contention |
| Hashrate far below the benchmark | Thermal pause, duty cap, or another GPU process | Read `status` pause reasons; check `nvidia-smi` |
| Task not running after reboot | Task registered for a different user or logon trigger | Re-run `install-task --dry-run` and compare |
| Widget stale | Poller LaunchAgent stopped or SSH key missing | Inspect the helper agent status; test SSH with `BatchMode` |
