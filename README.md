# Parameterized Asynchronous Dual-Clock FIFO Buffer

A parameterized **Asynchronous Dual-Clock FIFO** implemented and verified in **SystemVerilog** for reliable Clock Domain Crossing (CDC) between independent write and read clock domains.

---

## Architecture & Verification Highlights

* **Gray-Code Pointer Synchronization**: Uses Gray-code write/read pointers to prevent multi-bit transition glitches across clock domains.
* **Two-Stage Flip-Flop Synchronizers**: Mitigates metastability when transferring pointer values between asynchronous clock domains.
* **Parameterized Design**: Configurable data width and FIFO depth for straightforward reuse across RTL projects.
* **Self-Checking Verification Environment**: Automated scoreboard testbench in **AMD Vivado / XSim** validating data integrity, full/empty flag generation, and pointer wrap-around corner cases.

---

## Repository Structure

```text
async-dual-clock-fifo/
├── cdc_axis_fifo_verif.srcs/   # SystemVerilog RTL, testbench, and constraints
├── cdc_axis_fifo_verif.xpr     # AMD Vivado project file
├── .gitattributes
└── README.md
