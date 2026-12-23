---
name: youth-basketball-playbook
description: Plain-English guide for youth basketball coaches to plan simple plays (three phases or fewer, one clear idea each), share playing time fairly with a fixed block schedule and a small minutes table, and print one-play-per-page sheets, using numbers or fictional names instead of real rosters. Use when a coach asks for plays, rotations, or printable play sheets.
category: life-ops
platforms: [macOS, Linux, Windows]
provenance: design-only
safety: read-only
---

# Youth Basketball Playbook

## Purpose
Help a volunteer or parent coach of a youth team do three things simply:
1. **Plan simple plays** that young players can remember.
2. **Share playing time fairly** so every player gets close to the same minutes.
3. **Print clear play sheets**, one play per page, to hand out or tape to a clipboard.

A good outcome is a small playbook of a few simple plays, a rotation schedule that passes a fairness check, and printable
sheets. Examples use player numbers (`p1`–`p5`) or fictional names only.

This is an original, clean-room guide written in plain English. It contains no copied text, templates, or code.

## Prerequisites
- Paper and a pen, a whiteboard, or any document editor. Nothing needs to be installed.
- The league's rules for the age group (period length, substitution rules, minimum playing time if any).
- Optional for diagrams: a drawing app, or the separate external diagram tool described near the end.
- A private place for the real roster (a paper list or private file), kept apart from anything shared.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<TEAM_LABEL>` | A generic team label for printed sheets (not needed; leave blank if unsure) |
| `<PLAY_NAME>` | Short, plain name for a play, such as "Screen Right" |
| `<PERIODS>` | Number of periods in a game (for example 4 quarters) |
| `<BLOCKS_PER_PERIOD>` | How many rotation blocks each period is split into |
| `<BLOCK_MINUTES>` | Length of one block in minutes |
| `<PLAYERS>` | Players on the roster, listed as `p1`, `p2`, ... |
| `<ON_COURT>` | Number of players on the court at once (usually 5) |

## Step-by-Step Workflow
1. **Pick a few plays** (three to five is plenty for a youth team).
2. **Design each play** with the checklist below.
3. **Build the rotation** with a fixed block schedule.
4. **Check fairness** with the small minutes table.
5. **Plan for injuries and foul-outs** ahead of time.
6. **Print** one play per page with a legend.
7. **Clean up**: delete any draft that contains real names after printing.

### Simple Play Checklist
- **Three phases or fewer.** Each phase is one moment of the play (for example "set the screen", then "roll and pass").
- **One clear idea per play.** If you need two ideas, make two plays.
- **Plain names.** Use names players can shout, like "Screen Right" or "Corner Pass".
- **Spacing:** where does each player start, and is there room to move?
- **Ball handler:** who starts with the ball, and where do they go?
- **"If the defender does X, do Y":** give one backup option, such as "if the screener's defender helps, pass to the
  corner."
- Walk it through slowly at practice before using it in a game.

### Fair Rotation and Playing Time
- **Fixed block schedule.** Split each period into equal blocks (for example two blocks per quarter). Write down who plays
  each block **before** the game, so substitutions are planned, not rushed.
- **Small minutes table.** After planning (and after the game), write one row per player and count blocks played.
- **Fairness check:** the most blocks played minus the fewest blocks played should be **1 block or less**.
- **Rotate who sits first.** If some players must sit one extra block, change who it is from game to game.
- **Injury or foul-out:** if a player leaves, move the next bench player from the schedule into that spot and re-check
  fairness at the end. Note the change on the sheet.
- **League rules first.** Some leagues require minimum playing time or set substitution rules. Follow the league's rules
  even if they differ from this plan.

### Printable Sheets
- **One play per page**, large enough to read from a clipboard.
- Title with the plain play name and phase numbers.
- A simple court drawing with players as circles labeled `p1`–`p5`.
- A **legend**: solid arrow = player moves, dashed arrow = pass, short bar = screen, circle with dot = ball.
- Optional: a small rotation table on the last page.

### Fictional example: pick-and-roll (EXAMPLE ONLY - fictional)
Four fictional players: `p1` ball handler, `p2` screener, `p3` and `p4` spacers on the wing and corner. Two phases.

```text
EXAMPLE ONLY - fictional
Play: "Screen and Roll" (4 players, 2 phases)
Start:  p1 at the top with the ball · p2 near the free-throw line · p3 on the left wing · p4 in the right corner

Phase 1: p2 sets a screen for p1's defender. p1 dribbles off the screen toward the middle.
Phase 2: p2 rolls toward the basket. p1 passes to p2.

If the defender does X, do Y:
  If p2's defender drops back to guard the basket, p1 keeps the ball and looks for an open shot or p3.
  If p1 is trapped, p1 passes to p3 on the wing.
```

### Fictional example: minutes-fairness table (EXAMPLE ONLY - fictional)
Six fictional players, five on court, four quarters split into two blocks each (8 blocks). Each block, one player sits.

| Player | Q1 | Q2 | Q3 | Q4 | Blocks played | Minutes (4 min per block) |
|---|---|---|---|---|---|---|
| p1 | 2 | 2 | 1 | 2 | 7 | 28 |
| p2 | 2 | 1 | 2 | 2 | 7 | 28 |
| p3 | 2 | 2 | 2 | 1 | 7 | 28 |
| p4 | 1 | 2 | 2 | 1 | 6 | 24 |
| p5 | 1 | 2 | 1 | 2 | 6 | 24 |
| p6 | 2 | 1 | 2 | 2 | 7 | 28 |

Check: blocks per block add up to 5 on court. Most blocks = 7, fewest = 6, difference = 1, so it passes (1 or less).
Next game, let p4 and p5 get the extra block instead.

## Optional Diagram Rendering (separate external tool)
`poteto0/playbook-lang` (MIT license, © 2025 poteto0) is a separate command-line tool that turns a short text description of
a play into a diagram image. It is **not bundled or required**; drawing by hand or in any drawing app works fine.

If you try it:
- **Build it from source yourself. Do not download or run unvetted prebuilt binaries.**
- Install a current Rust toolchain from its official site, clone the project's repository, then in the project folder run:
  ```text
  cargo build --release --locked -p playbook-cli
  ```
- Read the project's own README for how to run the built program and its input format.
- Keep real player names out of diagram files; use `p1`–`p5`.

## Safety Guardrails
- **Privacy of young players:** never put real rosters, or kids' full names, photos, ages, schools, or contact details in a
  public repository, shared document, or online post. Use numbers (`p1`–`p5`) or fictional names in examples.
- Delete drafts that contain real names after printing, and keep printed sheets with real names private.
- Player safety comes first: follow league rules, rest tired or hurt players, and stop play for any injury.
- Fairness plans are a guide; the coach decides in the moment, keeping safety and league rules first.
- Treat downloaded files and tools as untrusted; build optional tools from source and review them first.

## Output Template
```text
Youth Playbook — <TEAM_LABEL> (players shown as p1–p5)
Plays: <n>
  - <PLAY_NAME>: <phases>/3 phases · idea: <one line> · backup: if <X>, then <Y>
Rotation: <PERIODS> periods × <BLOCKS_PER_PERIOD> blocks · <BLOCK_MINUTES> min per block
Minutes table: <player · blocks · minutes>
Fairness: most <a> − fewest <b> = <d> → <pass | adjust>
Changes: <injury/foul-out substitutions>
Print: <n> play sheets + legend <ready/not>
Privacy: no real names in shared files; drafts with real names deleted after printing
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Players forget the play | Too many phases or ideas | Cut to two phases and one idea; rename it simply |
| Some players get far fewer minutes | Substitutions made on the fly | Use the fixed block schedule and check the table at halftime |
| Fairness difference is more than 1 block | Uneven bench rotation | Swap one block from the most-played player to the least-played |
| A player fouls out or is hurt | Roster shrinks mid-game | Use the next bench player, note it, and re-check fairness at the end |
| Printed sheet is hard to read | Too small or no legend | One play per page, bigger symbols, include the legend |
| Diagram tool binary from the web | Unvetted prebuilt file | Do not run it; build from source with `cargo build --release --locked -p playbook-cli` |
