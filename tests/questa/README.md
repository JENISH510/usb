<!--
SPDX-FileCopyrightText: 2026 CoreTensor Inc.
SPDX-License-Identifier: CERN-OHL-S-2.0
-->

# Questa UVM smoke environment

This is a mixed-language smoke environment for the repository's VHDL-2008
`usb_top`. A flat VHDL adapter connects the xHCI AXI4-Lite register interface
to a SystemVerilog UVM agent and pairs the actual DUT PIPE ports with the
existing `usb_mock_pipe_phy`.

The current test reads xHCI capability registers and verifies the halted
status, writes `USBCMD.RUN`, and waits for both the mock partner and the DUT
LTSSM to report U0. It then checks the RUN readback, running status, and that
no interrupt is asserted during startup. The two 128-bit AXI masters are tied
to inactive responses, and the FIFO input is empty; command rings, host
memory, DMA transfers, enumeration, and USB 2.0/USB4 behavior are not covered.
The RTL is not changed.

## Requirements and run

- Questa with VHDL-2008, SystemVerilog, and UVM support plus a valid simulator
  license.
- Initialized `common` submodule (`git submodule update --init`).
- `UVM_SRC` set to the simulator's UVM source directory containing
  `uvm_pkg.sv` and `uvm_macros.svh`.

From the repository root in PowerShell:

```powershell
$env:UVM_SRC = 'C:\path\to\questa\verilog_src\uvm-1.2\src'
vsim -c -do "do tests/questa/run.do"
```

The outer `vsim -c` selects command-line mode. `run.do` creates the separate
`work_questa` library, compiles the necessary shared and USB VHDL sources in
manifest order, compiles UVM and the SV testbench, then loads and runs
`usb_questa_smoke_test` with the Tcl `vsim` command. It deliberately does not
alter the normal GHDL/VUnit or FPGA build targets.

The `usb_questa_if` and AXI-Lite agent are intended as extension points for
additional register sequences. Add memory responders before testing command
ring/event DMA; expand the PIPE model and protocol scoreboard before making
claims about packet, transfer-type, or USB compliance coverage.
