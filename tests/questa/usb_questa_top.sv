// SPDX-FileCopyrightText: 2026 CoreTensor Inc.
// SPDX-License-Identifier: CERN-OHL-S-2.0

module usb_questa_top;
    import uvm_pkg::*;
    import usb_questa_uvm_pkg::*;

    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    usb_questa_if bus(clk);

    always #5ns clk = ~clk;

    usb_questa_adapter u_adapter (
        .clk(clk),
        .rst(bus.rst),
        .axil_awaddr(bus.axil_awaddr),
        .axil_awprot(bus.axil_awprot),
        .axil_awvalid(bus.axil_awvalid),
        .axil_awready(bus.axil_awready),
        .axil_wdata(bus.axil_wdata),
        .axil_wstrb(bus.axil_wstrb),
        .axil_wvalid(bus.axil_wvalid),
        .axil_wready(bus.axil_wready),
        .axil_bresp(bus.axil_bresp),
        .axil_bvalid(bus.axil_bvalid),
        .axil_bready(bus.axil_bready),
        .axil_araddr(bus.axil_araddr),
        .axil_arprot(bus.axil_arprot),
        .axil_arvalid(bus.axil_arvalid),
        .axil_arready(bus.axil_arready),
        .axil_rdata(bus.axil_rdata),
        .axil_rresp(bus.axil_rresp),
        .axil_rvalid(bus.axil_rvalid),
        .axil_rready(bus.axil_rready),
        .link_state(bus.link_state),
        .mock_link_up(bus.mock_link_up),
        .interrupt_req(bus.interrupt_req)
    );

    initial begin
        bus.rst = 1'b1;
        repeat (10) @(negedge clk);
        bus.rst = 1'b0;
    end

    initial begin
        uvm_config_db#(virtual usb_questa_if)::set(null, "*", "vif", bus);
        run_test("usb_questa_smoke_test");
    end

    initial begin
        #20ms;
        $fatal(1, "Global USB UVM smoke timeout");
    end
endmodule
