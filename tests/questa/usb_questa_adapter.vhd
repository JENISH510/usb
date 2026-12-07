-- SPDX-FileCopyrightText: 2026 CoreTensor Inc.
-- SPDX-License-Identifier: CERN-OHL-S-2.0
--
-- Flat mixed-language wrapper for the VHDL usb_top and PIPE mock partner.

library ieee;
use ieee.std_logic_1164.all;

use work.axi4_pkg.all;
use work.axi4lite_pkg.all;

entity usb_questa_adapter is
    port (
        clk             : in  std_logic;
        rst             : in  std_logic;

        axil_awaddr     : in  std_logic_vector(31 downto 0);
        axil_awprot     : in  std_logic_vector(2 downto 0);
        axil_awvalid    : in  std_logic;
        axil_awready    : out std_logic;
        axil_wdata      : in  std_logic_vector(31 downto 0);
        axil_wstrb      : in  std_logic_vector(3 downto 0);
        axil_wvalid     : in  std_logic;
        axil_wready     : out std_logic;
        axil_bresp      : out std_logic_vector(1 downto 0);
        axil_bvalid     : out std_logic;
        axil_bready     : in  std_logic;
        axil_araddr     : in  std_logic_vector(31 downto 0);
        axil_arprot     : in  std_logic_vector(2 downto 0);
        axil_arvalid    : in  std_logic;
        axil_arready    : out std_logic;
        axil_rdata      : out std_logic_vector(31 downto 0);
        axil_rresp      : out std_logic_vector(1 downto 0);
        axil_rvalid     : out std_logic;
        axil_rready     : in  std_logic;

        link_state      : out std_logic_vector(4 downto 0);
        mock_link_up    : out std_logic;
        interrupt_req   : out std_logic
    );
end entity usb_questa_adapter;

architecture sim of usb_questa_adapter is
    signal s_axi_in  : axi4lite_slave_in_t := AXI4LITE_SLAVE_IN_INIT;
    signal s_axi_out : axi4lite_slave_out_t;

    signal m_axi_out   : axi4_m2s_t;
    signal m_axi_in    : axi4_s2m_t := AXI4_S2M_INIT;
    signal dma_axi_out : axi4_m2s_t;
    signal dma_axi_in  : axi4_s2m_t := AXI4_S2M_INIT;

    signal msi_axi_out : axi4lite_master_out_t;
    signal msi_axi_in  : axi4lite_master_in_t := AXI4LITE_MASTER_IN_INIT;

    signal pipe_tx_data      : std_logic_vector(31 downto 0);
    signal pipe_tx_datak     : std_logic_vector(3 downto 0);
    signal pipe_tx_valid     : std_logic;
    signal pipe_tx_ready     : std_logic;
    signal pipe_rx_data      : std_logic_vector(31 downto 0);
    signal pipe_rx_datak     : std_logic_vector(3 downto 0);
    signal pipe_rx_valid     : std_logic;
    signal pipe_rx_status    : std_logic_vector(2 downto 0);
    signal pipe_phy_status   : std_logic;
    signal pipe_power_down   : std_logic_vector(1 downto 0);
    signal pipe_tx_elec_idle : std_logic;

    signal mock_state : std_logic_vector(3 downto 0);
begin
    s_axi_in.awaddr  <= axil_awaddr;
    s_axi_in.awprot  <= axil_awprot;
    s_axi_in.awvalid <= axil_awvalid;
    s_axi_in.wdata   <= axil_wdata;
    s_axi_in.wstrb   <= axil_wstrb;
    s_axi_in.wvalid  <= axil_wvalid;
    s_axi_in.bready  <= axil_bready;
    s_axi_in.araddr  <= axil_araddr;
    s_axi_in.arprot  <= axil_arprot;
    s_axi_in.arvalid <= axil_arvalid;
    s_axi_in.rready  <= axil_rready;

    axil_awready <= s_axi_out.awready;
    axil_wready  <= s_axi_out.wready;
    axil_bresp   <= s_axi_out.bresp;
    axil_bvalid  <= s_axi_out.bvalid;
    axil_arready <= s_axi_out.arready;
    axil_rdata   <= s_axi_out.rdata;
    axil_rresp   <= s_axi_out.rresp;
    axil_rvalid  <= s_axi_out.rvalid;

    u_dut : entity work.usb_top
        generic map (
            CTX_ADDR_WIDTH => 10
        )
        port map (
            clk => clk,
            rst => rst,
            s_axi_in => s_axi_in,
            s_axi_out => s_axi_out,
            upp_halt => open,
            upp_dbg_pc => open,
            upp_dbg_instr => open,
            m_axi_out => m_axi_out,
            m_axi_in => m_axi_in,
            dma_axi_out => dma_axi_out,
            dma_axi_in => dma_axi_in,
            usb_fifo_rd_en => open,
            usb_fifo_rd_data => (others => '0'),
            usb_fifo_rd_empty => '1',
            usb_fifo_wr_en => open,
            usb_fifo_wr_data => open,
            usb_fifo_wr_full => '0',
            pipe_tx_data => pipe_tx_data,
            pipe_tx_datak => pipe_tx_datak,
            pipe_tx_valid => pipe_tx_valid,
            pipe_tx_ready => pipe_tx_ready,
            pipe_rx_data => pipe_rx_data,
            pipe_rx_datak => pipe_rx_datak,
            pipe_rx_valid => pipe_rx_valid,
            pipe_rx_status => pipe_rx_status,
            pipe_phy_status => pipe_phy_status,
            pipe_power_down => pipe_power_down,
            pipe_tx_elec_idle => pipe_tx_elec_idle,
            link_state => link_state,
            interrupt_req => interrupt_req,
            cmd_bus_master => '1',
            msix_enable => '0',
            msix_func_mask => '0',
            msix_tbl_addr => (others => '0'),
            msix_tbl_wr_en => '0',
            msix_tbl_wr_data => (others => '0'),
            msix_tbl_rd_data => open,
            msix_pba_rd_data => open,
            msi_axi_out => msi_axi_out,
            msi_axi_in => msi_axi_in
        );

    u_pipe_partner : entity work.usb_mock_pipe_phy
        port map (
            clk => clk,
            rst => rst,
            pipe_tx_data => pipe_tx_data,
            pipe_tx_datak => pipe_tx_datak,
            pipe_tx_valid => pipe_tx_valid,
            pipe_tx_ready => pipe_tx_ready,
            pipe_rx_data => pipe_rx_data,
            pipe_rx_datak => pipe_rx_datak,
            pipe_rx_valid => pipe_rx_valid,
            pipe_rx_status => pipe_rx_status,
            pipe_phy_status => pipe_phy_status,
            pipe_power_down => pipe_power_down,
            pipe_tx_elec_idle => pipe_tx_elec_idle,
            mock_state => mock_state,
            mock_link_up => mock_link_up
        );
end architecture sim;
