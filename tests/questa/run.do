# SPDX-FileCopyrightText: 2026 CoreTensor Inc.
# SPDX-License-Identifier: CERN-OHL-S-2.0
#
# Invoke from the repository root with:
#   vsim -c -do "do tests/questa/run.do"

set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir .. ..]]
set common_dir [file join $repo_root common]
set rtl_dir [file join $repo_root rtl]
set work_dir [file join $repo_root work_questa]

if {![info exists ::env(UVM_SRC)]} {
    error "Set UVM_SRC to the Questa UVM source directory containing uvm_pkg.sv and uvm_macros.svh"
}
set uvm_src [file normalize $::env(UVM_SRC)]
if {![file exists [file join $uvm_src uvm_pkg.sv]] ||
    ![file exists [file join $uvm_src uvm_macros.svh]]} {
    error "UVM_SRC must contain uvm_pkg.sv and uvm_macros.svh: $uvm_src"
}
if {![file exists [file join $common_dir rtl safe_numeric_pkg.vhd]]} {
    error "Shared dependencies are missing; initialize the common submodule first"
}

if {![file exists $work_dir]} {
    vlib $work_dir
}
vmap work $work_dir

# Keep these lists in the compile order declared by common/sources.mk and sources.mk.
set common_sources [list \
    [file join $common_dir rtl safe_numeric_pkg.vhd] \
    [file join $common_dir rtl axi4_pkg.vhd] \
    [file join $common_dir rtl axi4lite_pkg.vhd] \
    [file join $common_dir rtl axi_dma_pkg.vhd] \
    [file join $common_dir rtl rv32i_base_pkg.vhd] \
    [file join $common_dir rtl dmem_dma_engine.vhd] \
    [file join $common_dir rtl dma_arbiter.vhd] \
    [file join $common_dir rtl msix_engine.vhd]]

set usb_sources [list \
    [file join $rtl_dir pci_xhci_pkg.vhd] \
    [file join $rtl_dir usb_crc_pkg.vhd] \
    [file join $rtl_dir usb_ss_pkg.vhd] \
    [file join $rtl_dir xhci_pkg.vhd] \
    [file join $rtl_dir usb_app_isa_pkg.vhd] \
    [file join $rtl_dir usb_app_dmem_pkg.vhd] \
    [file join $rtl_dir usb_app_ucode_pkg.vhd] \
    [file join $rtl_dir usb_context_ram.vhd] \
    [file join $rtl_dir usb_ss_phy.vhd] \
    [file join $rtl_dir usb_ss_dpkt_framer.vhd] \
    [file join $rtl_dir usb_ss_link_layer.vhd] \
    [file join $rtl_dir usb_dma_engine.vhd] \
    [file join $rtl_dir usb_dmem_dma.vhd] \
    [file join $rtl_dir xhci_axi_lite_slave.vhd] \
    [file join $rtl_dir usb_app_core.vhd] \
    [file join $rtl_dir usb_mock_pipe_phy.vhd] \
    [file join $rtl_dir usb_top.vhd] \
    [file join $script_dir usb_questa_adapter.vhd]]

foreach source [concat $common_sources $usb_sources] {
    if {![file exists $source]} {
        error "Required source file is missing: $source"
    }
    vcom -2008 -work work $source
}

vlog -sv -work work "+incdir+$uvm_src" [file join $uvm_src uvm_pkg.sv]
vlog -sv -work work "+incdir+$uvm_src" \
    [file join $script_dir usb_questa_if.sv] \
    [file join $script_dir usb_questa_uvm_pkg.sv] \
    [file join $script_dir usb_questa_top.sv]

vsim work.usb_questa_top
run -all
quit -f
