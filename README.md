# Swynex Technologies — VLSI Design Internship (Curriculum V2 / Task 03: Simulate testbench)

> **Notice:** This submission uses a fictional, synthetic practice dataset (`Input/practice-data.csv`). Added corner-case stimuli (`SYN-*`) are synthetic. No client data, personal records, credentials, or production systems are used.

## 1. Overview & Lineage (Task 01 → Task 02 → Task 03)

This task verifies the synchronous digital controller (`Work/digital_controller.v`, reused **unchanged** from Task 02) using an upgraded, modular, self-checking **Verilog-2001 testbench** (`Work/tb_digital_controller.v`).

- **Task 01 ([SWYNEX-Specify-logic](https://github.com/Omkar2452/SWYNEX-Specify-logic)):** 16-row truth table (`(~reset) & enable & input_a & input_b`), active-high synchronous reset priority, forced-low disable (`enable = 0` drives `0`), no-silent-coercion missing-value policy, and synthetic `100 MHz` (`10 ns`) clock assumption.
- **Task 02 ([SWYNEX-Write-Verilog](https://github.com/Omkar2452/SWYNEX-Write-Verilog)):** Synthesizable Verilog-2001 RTL (`digital_controller.v`) verified through Vivado 2023.2 elaboration and synthesis (`2 LUT2`, `1 FDRE`, `0` inferred latches on `xc7a12ticsg325-1L`).
- **Task 03 (this repository):** Upgraded the verification environment from an inline loop into a **task-based testbench** with an independent 4-state `golden_model` function, shared scoreboard counters (`total_checks`, `pass_count`, `fail_count`, `neg_caught`), sequential preemption checks, 4-state `X`-masking/recovery tests, and mid-cycle hold verification (**28 checks total, 0 failures**).

## 2. Tools & Environment

- **Operating System:** Windows (64-bit)
- **Editor:** Visual Studio Code
- **EDA Tool:** Xilinx Vivado v2023.2 — XSim Behavioral Simulation
- **Language:** Verilog-2001 (`` `timescale 1ns / 1ps ``)
- **Portability:** Reproduction requires only the two Verilog files in `Work/`. Simulation runs in Vivado XSim or Icarus Verilog (`iverilog` / `vvp`) without local project paths.

## 3. Folder Structure (15 Files Total)

```text
swynex-task03-simulate-testbench/
├── Input/                         # 6 untouched original Task 03 files from Swynex
│   ├── data-dictionary.csv        # Field names, examples, and meanings
│   ├── learning-guide.pdf         # Walkthrough guide
│   ├── practice-data.csv          # 16 records, 6 fields (synthetic practice input)
│   ├── submission-checklist.pdf   # Pre-submission verification checklist
│   ├── task-brief.pdf             # Assignment brief and rubric
│   └── validation-template.csv    # Original blank validation template
├── Work/                          # 4 working files (baseline + DUT + upgraded TB)
│   ├── truth-table.csv            # Copied baseline (16 rows + behavior_note)
│   ├── synthetic-edge-cases.csv   # 12 labeled synthetic cases (SYN-T01 to SYN-T11B)
│   ├── digital_controller.v       # Unchanged synthesizable DUT from Task 02
│   └── tb_digital_controller.v    # Modular self-checking testbench (28 checks)
├── Output/                        # 1 results CSV + 3 evidence files
│   ├── validation-results.csv     # Completed validation table (T01-T06)
│   └── Evidence/
│       ├── sim_console.log        # Captured XSim scoreboard log (28 checks)
│       ├── waveform_overview.png  # Full run waveform (0-286 ns, 6 core signals)
│       └── waveform_corners.png   # Zoomed corner-case view (170-286 ns)
└── README.md                      # This report
```

### Original-to-Output Workflow
- **`Input/`:** Preserved unchanged (browser download suffixes such as `(1)` removed during staging).
- **`Work/digital_controller.v`:** Kept identical to Task 02 so Task 03 isolates testbench verification quality.
- **`Work/synthetic-edge-cases.csv`:** Extended from 3 to 12 labeled synthetic cases (`SYN-T01`–`SYN-T11B`), preserving blank `input_a` in `SYN-T02`.
- **`Work/tb_digital_controller.v`:** Separates all simulation-only constructs (`initial`, `#` delays, `1'bx`, `$dumpfile`, `$display`, `$finish`) from the RTL and compares DUT output (`out`) against both the independent `golden_model` (`gold`) and per-test expectation (`exp`) using 4-state case equality (`===` / `!==`).
- **`Output/validation-results.csv`:** Populated from `Input/validation-template.csv` (`T01`–`T03`) plus `T04`–`T06` covering the exhaustive sweep, corner cases, and mid-cycle hold check.

## 4. Data Dictionary & Modeling Assumptions

### Field Definitions (from `Input/data-dictionary.csv`)

| Field | Example | Type / Unit | Description |
| :--- | :---: | :--- | :--- |
| `case_id` | `T01` | Text identifier | Synthetic identifier; preserved as text (`T01`–`T16`) |
| `reset` | `0` | 1-bit logic `{0, 1}` | Active-high reset control; fictional practice value |
| `enable` | `0` | 1-bit logic `{0, 1}` | Active-high enable control; fictional practice value |
| `input_a` | `0` | 1-bit logic `{0, 1}` | Controller input A; fictional practice value |
| `input_b` | `0` | 1-bit logic `{0, 1}` | Controller input B; fictional practice value |
| `expected_output` | `0` | 1-bit logic `{0, 1}` | Expected controller output; fictional practice value |

### Testbench & Controller Assumptions
- **Logic function:** `out <= (~reset) & enable & input_a & input_b` evaluated on `posedge clk`.
- **Reset priority:** Active-high synchronous reset (`reset = 1` forces `out <= 1'b0`, overriding `enable`, `input_a`, and `input_b`, including unknown `1'bx`).
- **Disable behavior:** `enable = 0` drives `out <= 1'b0` rather than holding previous state (`T01`–`T04`, `SYN-T07`).
- **Clocking & race-free sampling:** Synthetic `10 ns` (`100 MHz`) rising-edge clock (`clk`). Standard vectors drive on `negedge clk`, register on `posedge clk`, and check `1 ns` later (`#1`).
- **Missing-value policy:** Blank/missing `input_a` (`SYN-T02`) is never coerced to `0`; it is modeled in simulation only as `1'bx` (with `input_b = 1'b1`) so `out` propagates to `1'bx`.

## 5. Truth Table Baseline (`Work/truth-table.csv`)

Exhaustive coverage of all $2^4 = 16$ input combinations from `Input/practice-data.csv` (1 row outputs `1`, 15 rows output `0`).

| case_id | reset | enable | input_a | input_b | expected_output | behavior_note |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| T01 | 0 | 0 | 0 | 0 | 0 | Disabled - output forced to 0 |
| T02 | 0 | 0 | 0 | 1 | 0 | Disabled - output forced to 0 |
| T03 | 0 | 0 | 1 | 0 | 0 | Disabled - output forced to 0 |
| T04 | 0 | 0 | 1 | 1 | 0 | Disabled - output forced to 0 |
| T05 | 0 | 1 | 0 | 0 | 0 | Enabled - AND evaluates to 0 |
| T06 | 0 | 1 | 0 | 1 | 0 | Enabled - AND evaluates to 0 |
| T07 | 0 | 1 | 1 | 0 | 0 | Enabled - AND evaluates to 0 |
| T08 | 0 | 1 | 1 | 1 | 1 | Enabled - AND evaluates to 1 |
| T09 | 1 | 0 | 0 | 0 | 0 | Active-high reset - output forced to 0 |
| T10 | 1 | 0 | 0 | 1 | 0 | Active-high reset - output forced to 0 |
| T11 | 1 | 0 | 1 | 0 | 0 | Active-high reset - output forced to 0 |
| T12 | 1 | 0 | 1 | 1 | 0 | Active-high reset - output forced to 0 |
| T13 | 1 | 1 | 0 | 0 | 0 | Active-high reset overrides enable - output forced to 0 |
| T14 | 1 | 1 | 0 | 1 | 0 | Active-high reset overrides enable - output forced to 0 |
| T15 | 1 | 1 | 1 | 0 | 0 | Active-high reset overrides enable - output forced to 0 |
| T16 | 1 | 1 | 1 | 1 | 0 | Active-high reset overrides enable - output forced to 0 |

## 6. Testbench Architecture & Coverage (28 Automated Checks)

| Group | Tags | Time Window | Checks | What Is Verified |
| :--- | :--- | :---: | :---: | :--- |
| Practice Sweep | `PRACTICE-T01`–`T16` | `16ns`–`166ns` | 16 | Exhaustive `practice-data.csv` match (`only T08 = 1`) |
| Validation Core | `VAL-T01`–`VAL-T03` | `176ns`–`196ns` | 3 | Normal active (`1`), missing `input_a=1'bx` (`x`), reset negative test (`MISMATCH` caught) |
| Sequential & X-Corners | `SYN-T04`–`SYN-T10` | `206ns`–`266ns` | 7 | Reset preemption, disable preemption, `x & 0 = 0`, reset over `x`, recovery to `1` |
| Synchronous Timing | `SYN-T11A`–`SYN-T11B` | `269ns`, `276ns` | 2 | Mid-cycle `input_a=0` at `267ns` holds `out=1` at `269ns` (`gold=1` pre-edge), updates to `0` after `275ns` edge |

Scoreboard result from `Output/Evidence/sim_console.log`:
```text
SUMMARY: Total=28 | Practice=16/16 PASS | VAL-T01..T02=2/2 PASS | VAL-T03 neg_caught=1/1 | Corners=9/9 PASS | FAIL=0
Simulation finished at time=286ns
```

## 7. How to Reproduce

### Option A: Xilinx Vivado 2023.2 (XSim)
1. Create an RTL project outside `Input/` targeting `xc7a12ticsg325-1L` (matching Task 02).
2. Add `Work/digital_controller.v` as a **Design Source**.
3. Add `Work/tb_digital_controller.v` as a **Simulation Source**, right-click it under `sim_1`, and click **Set as Top** (so `tb_digital_controller` is bold).
4. Click **Run Simulation → Run Behavioral Simulation**. Execution finishes at **`286 ns`**.
5. Keep the 6 core signals (`clk`, `reset`, `enable`, `input_a`, `input_b`, `out`) visible: use **Zoom Fit** (`0–286 ns`) for `waveform_overview.png` and zoom to `170–286 ns` for `waveform_corners.png`.

### Option B: Icarus Verilog
```bash
iverilog -o sim.out Work/digital_controller.v Work/tb_digital_controller.v
vvp sim.out
```
Generates `dump.vcd` for inspection in GTKWave or EPWave.

## 8. Validation Summary (`Output/validation-results.csv`)

Evidence files: [`Output/Evidence/sim_console.log`](Output/Evidence/sim_console.log), [`Output/Evidence/waveform_overview.png`](Output/Evidence/waveform_overview.png), and [`Output/Evidence/waveform_corners.png`](Output/Evidence/waveform_corners.png).

| test_id | test_case | Expected | Observed | Result | Evidence |
| :---: | :--- | :--- | :--- | :---: | :--- |
| T01 | Normal input | `out=1` for `rst=0 en=1 a=1 b=1` (practice `T08`) | `gold=1 exp=1 out=1 \| PASS` at `176ns` | Pass | `sim_console.log` `[VAL-T01]`, `waveform_overview.png` |
| T02 | Missing or empty input | Flagged missing (not coerced to `0`); `out=x` for `rst=0 en=1 a=x b=1` (`SYN-T02`) | `gold=x exp=x out=x \| PASS` at `186ns` | Pass | `sim_console.log` `[VAL-T02]`, `waveform_corners.png` |
| T03 | Constraint violation | Hardware forces `out=0`; bogus `exp=1` flagged as `MISMATCH` (`SYN-T03`) | `gold=0 exp=1 out=0 \| MISMATCH` flagged (negative test PASS) at `196ns` | Pass | `sim_console.log` `[VAL-T03]`, `waveform_corners.png` |
| T04 | Exhaustive practice sweep | All 16 rows `T01`–`T16` match `practice-data.csv` (only `T08` outputs `1`) | `16/16 PASS` from `16ns` to `166ns` (`gold=exp=out`) | Pass | `sim_console.log` `[PRACTICE-T01..T16]`, `waveform_overview.png` |
| T05 | Sequential preemption & 4-state corners | Reset/disable drop `out` `1→0`; `x` masked by `b=0` and `rst=1`; clean recovery to `1` (`SYN-T04`–`T10`) | `7/7 PASS` from `206ns` to `266ns` | Pass | `sim_console.log` `[SYN-T04..T10]`, `waveform_corners.png` |
| T06 | Mid-cycle stability & sync update | `out` holds `1` at `269ns` after `input_a=0` at `267ns`, then updates to `0` at `276ns` after `posedge clk` | `SYN-T11A out=1 PASS` (`269ns`), `SYN-T11B out=0 PASS` (`276ns`) | Pass | `sim_console.log` `[SYN-T11A..T11B]`, `waveform_corners.png` |

*Note on `T03`:* Marking `T03` as `Pass` verifies the negative test worked—the controller kept `out = 0` during active-high reset and the scoreboard caught the invalid `exp = 1` as a `MISMATCH`.

## 9. Limitations

- **Behavioral simulation scope:** This repository captures behavioral RTL simulation only. Post-synthesis functional/timing simulation and gate-level SDF back-annotation are outside this submission (and note that Vivado's `100 ns` default `glbl.GSR` pulse typically holds `FDRE` registers low across early vectors such as `T08` at `86 ns` unless vectors start after `100 ns`).
- **Hard-coded vectors (no CSV file I/O):** Stimuli are passed directly via `drive_and_check` calls inside `tb_digital_controller.v` rather than parsed dynamically from `Input/practice-data.csv` at runtime using `$fopen` / `$fscanf`.
- **Single-bit directed verification:** Functional coverage is verified through exhaustive directed input combinations (`16/16`) plus targeted corner cases rather than SystemVerilog constrained-randomization or SVA properties.
- **No physical constraints / STA:** No `.xdc` pin or timing constraints file is included; setup/hold budgets and board-level verification are out of scope.
- **Simulation-only `1'bx` model:** `input_a = 1'bx` models a missing CSV field in 4-state digital simulation, not analog floating-pin voltage or metastability.