// SPDX-FileCopyrightText: 2026 CoreTensor Inc.
// SPDX-License-Identifier: CERN-OHL-S-2.0

interface usb_questa_if(input logic clk);
    logic rst;

    logic [31:0] axil_awaddr = '0;
    logic [2:0]  axil_awprot = '0;
    logic        axil_awvalid = 1'b0;
    logic        axil_awready;
    logic [31:0] axil_wdata = '0;
    logic [3:0]  axil_wstrb = '0;
    logic        axil_wvalid = 1'b0;
    logic        axil_wready;
    logic [1:0]  axil_bresp;
    logic        axil_bvalid;
    logic        axil_bready = 1'b0;
    logic [31:0] axil_araddr = '0;
    logic [2:0]  axil_arprot = '0;
    logic        axil_arvalid = 1'b0;
    logic        axil_arready;
    logic [31:0] axil_rdata;
    logic [1:0]  axil_rresp;
    logic        axil_rvalid;
    logic        axil_rready = 1'b0;

    logic [4:0] link_state;
    logic       mock_link_up;
    logic       interrupt_req;

    task automatic wait_for_u0(output bit ok);
        ok = 1'b0;
        for (int i = 0; i < 1_000_000; i++) begin
            @(posedge clk);
            if (mock_link_up === 1'b1 && link_state === 5'b01001) begin
                ok = 1'b1;
                return;
            end
        end
    endtask

    task automatic axil_read(
        input logic [31:0] addr,
        output logic [31:0] data,
        output logic [1:0] resp,
        output bit ok
    );
        bit accepted;

        data = '0;
        resp = '0;
        ok = 1'b0;
        accepted = 1'b0;
        @(negedge clk);
        axil_araddr = addr;
        axil_arprot = '0;
        axil_arvalid = 1'b1;
        axil_rready = 1'b0;
        for (int i = 0; i < 200; i++) begin
            @(posedge clk);
            if (axil_arready === 1'b1) begin
                accepted = 1'b1;
                break;
            end
        end
        @(negedge clk);
        axil_arvalid = 1'b0;
        if (!accepted)
            return;

        axil_rready = 1'b1;
        for (int i = 0; i < 200; i++) begin
            @(posedge clk);
            if (axil_rvalid === 1'b1) begin
                data = axil_rdata;
                resp = axil_rresp;
                ok = 1'b1;
                break;
            end
        end
        @(negedge clk);
        axil_rready = 1'b0;
    endtask

    task automatic axil_write(
        input logic [31:0] addr,
        input logic [31:0] data,
        output logic [1:0] resp,
        output bit ok
    );
        bit aw_done;
        bit w_done;
        bit b_done;

        resp = '0;
        ok = 1'b0;
        aw_done = 1'b0;
        w_done = 1'b0;
        b_done = 1'b0;
        @(negedge clk);
        axil_awaddr = addr;
        axil_awprot = '0;
        axil_awvalid = 1'b1;
        axil_wdata = data;
        axil_wstrb = 4'b1111;
        axil_wvalid = 1'b1;
        axil_bready = 1'b0;

        for (int i = 0; i < 200 && !(aw_done && w_done); i++) begin
            @(posedge clk);
            if (!aw_done && axil_awready === 1'b1)
                aw_done = 1'b1;
            if (!w_done && axil_wready === 1'b1)
                w_done = 1'b1;
            @(negedge clk);
            if (aw_done)
                axil_awvalid = 1'b0;
            if (w_done)
                axil_wvalid = 1'b0;
        end
        if (!(aw_done && w_done)) begin
            axil_awvalid = 1'b0;
            axil_wvalid = 1'b0;
            return;
        end

        axil_bready = 1'b1;
        for (int i = 0; i < 200; i++) begin
            @(posedge clk);
            if (axil_bvalid === 1'b1) begin
                resp = axil_bresp;
                b_done = 1'b1;
                break;
            end
        end
        @(negedge clk);
        axil_bready = 1'b0;
        ok = b_done;
    endtask
endinterface
