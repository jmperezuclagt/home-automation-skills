---
name: bambu-3d-printer
description: Headless CAD-to-print workflow for a Bambu Lab printer: generate or edit parametric models with CadQuery/OpenSCAD, validate meshes, export STL/3MF, hand off to the slicer on a desktop Mac, and manage printer power safely. Use for designing, repairing, or preparing 3D-print files.
category: home
platforms: [cloud-agent, macOS, Linux]
provenance: battle-tested
safety: read-write-with-confirmation
---

# Bambu 3D Printer Toolchain

## Purpose
Let an agent design and prepare print-ready geometry in a reproducible, scriptable way, while keeping the physical steps
(power, slicing, starting a print) under human control.

## Prerequisites
- Sandbox/agent box with a Python virtual environment containing `cadquery`, `trimesh`, `numpy`, `numpy-stl`, `manifold3d`, `shapely`,
  plus `openscad` (headless: `openscad -o out.stl in.scad`).
- A desktop with the printer's slicer (Bambu Studio) signed into the printer's cloud/LAN mode, reachable from the agent box for file drops.
- If the printer is powered through a portable power station or smart plug: know which controls are remote-capable.

## Placeholders / Config
| Placeholder | Meaning |
|---|---|
| `<MAC_HOST>` | Desktop that runs the slicer |
| `<PRINTER_MODEL>` | Printer model and nozzle/build-plate constraints |
| `<POWER_STATION_MODEL>` | Optional power station / smart plug |
| `<OUTPUT_DIR>` | Where STL/3MF exports are written |

## Step-by-Step Workflow
1. **Environment check:** activate the venv, run the smoke tests (export a CadQuery box to STL and 3MF, an OpenSCAD cube to STL).
2. **Model:** write parametric CadQuery (preferred; BREP, fillets, exact booleans) or OpenSCAD (quick CSG). Keep dimensions as named
   parameters; add tolerance variables (e.g. 0.2–0.4 mm clearance for fits) and orientation notes.
3. **Validate:** load with `trimesh`; check watertight, manifold, positive volume, no inverted normals, bounding box within the build volume;
   repair with `manifold3d` booleans or `trimesh.repair`; measure overhang angles and thin walls.
4. **Export** STL for geometry or 3MF for multi-part/colour metadata; name files with version and date.
5. **Hand off:** copy to the slicer machine (file transfer tool), then the *human* slices and sends the plate. The agent can provide
   recommended settings (layer height, walls, infill, supports, material) as text.
6. **Power handling (physical safety).** Portable power stations commonly cannot be woken remotely when fully off (their radio is off),
   and their vendor APIs may not expose an AC-output toggle for every model. If so, the supported pattern is: keep the unit on wall power,
   set "device timeout"/"AC timeout" to *Never* so it stays reachable, and have the owner toggle AC in the vendor app before a print.
   Do not attempt workarounds that bypass the vendor's safety logic.
7. **Print log:** record part name, material, settings, result, and any iteration notes in a text file.

## Safety Guardrails
- The agent never starts a print, heats a printer, or switches mains power by itself; a human confirms each physical action.
- Never leave a printer running unattended without a smoke detector/thermal safeguards per the manufacturer's guidance.
- Models intended for load-bearing or safety use need an explicit disclaimer and owner review.
- Cloud printer credentials are never stored in files or logs.
- Do not reproduce copyrighted designs; use original or properly licensed models.

## Disclaimer
- **Physical-safety and warranty risk.** 3D printers use high temperatures and mains power; fire, burn, and fume hazards are real. Follow the manufacturer's instructions, never bypass built-in safety features, and note that unsupported power or firmware setups may void warranties. Printed parts are not certified for load-bearing, medical, or safety-critical use.
- Respect copyright and design licenses on any model you print or share. Provided as-is, without warranty.

## Output Template
```text
Print Job Prep — <date>
Part: <name> v<n> · Material: <type> · Build volume check: <pass/fail>
Mesh: watertight <y/n> · volume <cm³> · thin-wall warnings <n> · overhangs >45°: <n>
Files: <OUTPUT_DIR>/<name>_v<n>.stl | .3mf (copied to <MAC_HOST>: yes/no)
Suggested slicer settings: layer <mm> · walls <n> · infill <%> · supports <y/n>
Human steps remaining: 1) power on printer/AC 2) slice 3) start print
```

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Mesh not manifold | Coincident faces / tiny gaps from booleans | Union with small overlap; re-run repair |
| Parts don't fit | Zero clearance | Add tolerance parameters; print a test coupon |
| Slicer rejects 3MF | Metadata mismatch | Export STL and re-assemble in the slicer |
| Printer unreachable after outage | Power station off, radio asleep | Physical power-on; set timeouts to Never |
| CadQuery import errors | Wrong interpreter | Use the venv's Python explicitly |
