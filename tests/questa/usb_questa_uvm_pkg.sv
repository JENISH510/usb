// SPDX-FileCopyrightText: 2026 CoreTensor Inc.
// SPDX-License-Identifier: CERN-OHL-S-2.0

package usb_questa_uvm_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    typedef enum bit [1:0] {
        AXIL_READ,
        AXIL_WRITE,
        WAIT_FOR_U0
    } usb_questa_op_t;

    class usb_questa_item extends uvm_sequence_item;
        usb_questa_op_t op;
        bit [31:0] addr;
        bit [31:0] data;
        bit [31:0] read_data;
        bit [1:0] response;
        bit ok;

        `uvm_object_utils(usb_questa_item)

        function new(string name = "usb_questa_item");
            super.new(name);
        endfunction
    endclass

    class usb_questa_sequencer extends uvm_sequencer #(usb_questa_item);
        `uvm_component_utils(usb_questa_sequencer)

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
    endclass

    class usb_questa_driver extends uvm_driver #(usb_questa_item);
        `uvm_component_utils(usb_questa_driver)

        virtual usb_questa_if vif;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual usb_questa_if)::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "usb_questa_if was not configured for the driver")
        endfunction

        task run_phase(uvm_phase phase);
            usb_questa_item req;
            usb_questa_item rsp;
            bit link_ok;

            forever begin
                seq_item_port.get_next_item(req);
                rsp = usb_questa_item::type_id::create("rsp");
                rsp.set_id_info(req);
                rsp.op = req.op;
                rsp.ok = 1'b0;
                case (req.op)
                    WAIT_FOR_U0: begin
                        vif.wait_for_u0(link_ok);
                        rsp.ok = link_ok;
                    end
                    AXIL_READ: begin
                        vif.axil_read(req.addr, rsp.read_data, rsp.response, rsp.ok);
                    end
                    AXIL_WRITE: begin
                        vif.axil_write(req.addr, req.data, rsp.response, rsp.ok);
                    end
                    default: `uvm_fatal("BADOP", "Unsupported USB UVM operation")
                endcase
                seq_item_port.item_done(rsp);
            end
        endtask
    endclass

    class usb_questa_monitor extends uvm_monitor;
        `uvm_component_utils(usb_questa_monitor)

        virtual usb_questa_if vif;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual usb_questa_if)::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "usb_questa_if was not configured for the monitor")
        endfunction

        task run_phase(uvm_phase phase);
            for (int i = 0; i < 1_000_000; i++) begin
                @(posedge vif.clk);
                if (vif.mock_link_up === 1'b1 && vif.link_state === 5'b01001) begin
                    `uvm_info("PIPE", "Mock PIPE partner and DUT reached U0", UVM_LOW)
                    return;
                end
            end
            `uvm_error("PIPE_TIMEOUT", "DUT did not reach U0 with the mock PIPE partner")
        endtask
    endclass

    class usb_questa_agent extends uvm_agent;
        `uvm_component_utils(usb_questa_agent)

        usb_questa_sequencer sequencer;
        usb_questa_driver driver;
        usb_questa_monitor monitor;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            sequencer = usb_questa_sequencer::type_id::create("sequencer", this);
            driver = usb_questa_driver::type_id::create("driver", this);
            monitor = usb_questa_monitor::type_id::create("monitor", this);
        endfunction

        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            driver.seq_item_port.connect(sequencer.seq_item_export);
        endfunction
    endclass

    class usb_questa_env extends uvm_env;
        `uvm_component_utils(usb_questa_env)

        usb_questa_agent agent;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agent = usb_questa_agent::type_id::create("agent", this);
        endfunction
    endclass

    class usb_questa_smoke_seq extends uvm_sequence #(usb_questa_item);
        `uvm_object_utils(usb_questa_smoke_seq)

        function new(string name = "usb_questa_smoke_seq");
            super.new(name);
        endfunction

        task send_op(
            input usb_questa_op_t op,
            input bit [31:0] addr,
            input bit [31:0] data,
            output usb_questa_item rsp
        );
            usb_questa_item req;

            req = usb_questa_item::type_id::create("req");
            req.op = op;
            req.addr = addr;
            req.data = data;
            start_item(req);
            finish_item(req);
            get_response(rsp);
            if (!rsp.ok)
                `uvm_fatal("BUS_TIMEOUT", $sformatf("Operation %0d timed out at %08h", op, addr))
            if (op != WAIT_FOR_U0 && rsp.response != 2'b00)
                `uvm_fatal("BUS_RESP", $sformatf("AXI-Lite response %0b at %08h", rsp.response, addr))
        endtask

        task check_read(input bit [31:0] addr, input bit [31:0] expected);
            usb_questa_item rsp;

            send_op(AXIL_READ, addr, '0, rsp);
            if (rsp.read_data !== expected)
                `uvm_error("MMIO_MISMATCH",
                    $sformatf("Read %08h: expected %08h, got %08h",
                              addr, expected, rsp.read_data))
        endtask

        task body();
            usb_questa_item rsp;

            check_read(32'h00000000, 32'h01100080);
            check_read(32'h00000004, 32'h01000120);
            check_read(32'h00000014, 32'h00000800);
            check_read(32'h00000018, 32'h00001000);
            check_read(32'h00000084, 32'h00000001);

            send_op(AXIL_WRITE, 32'h00000080, 32'h00000001, rsp);
            send_op(WAIT_FOR_U0, '0, '0, rsp);
            check_read(32'h00000080, 32'h00000001);
            check_read(32'h00000084, 32'h00000000);
        endtask
    endclass

    class usb_questa_smoke_test extends uvm_test;
        `uvm_component_utils(usb_questa_smoke_test)

        usb_questa_env env;
        virtual usb_questa_if vif;

        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual usb_questa_if)::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "usb_questa_if was not configured for the test")
            env = usb_questa_env::type_id::create("env", this);
        endfunction

        task run_phase(uvm_phase phase);
            usb_questa_smoke_seq seq;

            phase.raise_objection(this);
            seq = usb_questa_smoke_seq::type_id::create("seq");
            seq.start(env.agent.sequencer);
            if (vif.interrupt_req !== 1'b0)
                `uvm_error("UNEXPECTED_IRQ", "No interrupt is expected during the startup smoke")
            if (uvm_report_server::get_server().get_severity_count(UVM_ERROR) != 0)
                `uvm_fatal("SMOKE_FAILED", "USB Questa UVM smoke reported errors")
            `uvm_info("USB_SMOKE", "Link and xHCI MMIO smoke passed", UVM_LOW)
            phase.drop_objection(this);
        endtask
    endclass
endpackage
