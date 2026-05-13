module fpga_top (
    input  wire        clk,          // 100MHz board clock
    input  wire        rst,          // active high (CPU_RESETN inverted)
    input  wire        start_btn,
    output wire        uart_tx_pin,
    output wire        led_done,
    output wire        led_calib,

    output wire [12:0] ddr2_sdram_addr,
    output wire [2:0]  ddr2_sdram_ba,
    output wire        ddr2_sdram_cas_n,
    output wire [0:0]  ddr2_sdram_ck_n,
    output wire [0:0]  ddr2_sdram_ck_p,
    output wire [0:0]  ddr2_sdram_cke,
    output wire [0:0]  ddr2_sdram_cs_n,
    output wire [1:0]  ddr2_sdram_dm,
    inout  wire [15:0] ddr2_sdram_dq,
    inout  wire [1:0]  ddr2_sdram_dqs_n,
    inout  wire [1:0]  ddr2_sdram_dqs_p,
    output wire [0:0]  ddr2_sdram_odt,
    output wire        ddr2_sdram_ras_n,
    output wire        ddr2_sdram_we_n
);

    // -------------------------------------------------------------------------
    // MIG status signals
    // -------------------------------------------------------------------------
    wire ui_clk;
    wire ui_rst;
    wire init_calib_complete;

    assign led_calib = init_calib_complete;

    // -------------------------------------------------------------------------
    // System reset - async assert, sync deassert on ui_clk
    // Waits for MIG calibration before releasing RTL logic
    // rst is active HIGH (board CPU_RESETN inverted in XDC or at input)
    // -------------------------------------------------------------------------
    wire sys_rst_comb = ~(init_calib_complete & ~rst);
    reg  sys_rst;

    always @(posedge ui_clk or posedge sys_rst_comb) begin
        if (sys_rst_comb) sys_rst <= 1'b0;
        else                 sys_rst <= 1'b1;
    end

    // -------------------------------------------------------------------------
    // Start button - 2FF sync into ui_clk domain
    // -------------------------------------------------------------------------
    reg [1:0] btn_sync;
    always @(posedge ui_clk or posedge sys_rst_comb) begin
        if (sys_rst_comb) btn_sync <= 2'b00;
        else                 btn_sync <= {btn_sync[0], start_btn};
    end
    wire start_btn_s = btn_sync[1];

    // -------------------------------------------------------------------------
    // AXI4 signals - Read channel (used by ddr_to_bram)
    // -------------------------------------------------------------------------
    wire [26:0]  m_axi_araddr;
    wire [1:0]   m_axi_arburst;
    wire [3:0]   m_axi_arcache;
    wire [3:0]   m_axi_arid    = 4'b0;
    wire [7:0]   m_axi_arlen;
    wire [0:0]   m_axi_arlock  = 1'b0;
    wire [2:0]   m_axi_arprot  = 3'b0;
    wire [3:0]   m_axi_arqos   = 4'b0;
    wire         m_axi_arready;
    wire [2:0]   m_axi_arsize;
    wire         m_axi_arvalid;

    wire [127:0] m_axi_rdata;
    wire [3:0]   m_axi_rid;
    wire         m_axi_rlast;
    wire         m_axi_rready;
    wire [1:0]   m_axi_rresp;
    wire         m_axi_rvalid;

    // -------------------------------------------------------------------------
    // AXI4 signals - Write channel (tied off, writes done via JTAG-to-AXI)
    // -------------------------------------------------------------------------
    wire [26:0]  m_axi_awaddr  = 27'b0;
    wire [1:0]   m_axi_awburst = 2'b01;
    wire [3:0]   m_axi_awcache = 4'b0;
    wire [3:0]   m_axi_awid    = 4'b0;
    wire [7:0]   m_axi_awlen   = 8'b0;
    wire [0:0]   m_axi_awlock  = 1'b0;
    wire [2:0]   m_axi_awprot  = 3'b0;
    wire [3:0]   m_axi_awqos   = 4'b0;
    wire [2:0]   m_axi_awsize  = 3'b0;
    wire         m_axi_awvalid = 1'b0;
    wire [127:0] m_axi_wdata   = 128'b0;
    wire         m_axi_wlast   = 1'b0;
    wire [15:0]  m_axi_wstrb   = 16'b0;
    wire         m_axi_wvalid  = 1'b0;
    wire         m_axi_bready  = 1'b1;

    // -------------------------------------------------------------------------
    // Block Design Wrapper
    // clk_wiz inside BD generates 200MHz clk_ref_i for MIG IDELAY
    // sys_clk_i accepts 100MHz directly from board
    // JTAG-to-AXI is inside BD, no ports needed here for it
    // -------------------------------------------------------------------------
    design_1_wrapper bd_inst (
        .sys_clk_i              (clk),           // 100MHz → BD clk_wiz → MIG
        .ui_clk_0               (ui_clk),        // 100MHz out from MIG
        .ui_clk_sync_rst_0      (ui_rst),        // MIG sync reset out
        .init_calib_complete_0  (init_calib_complete),
        .reset                  (sys_rst),           // active HIGH → MIG sys_rst

        // AXI Read - driven by ddr_to_bram
        .S_AXI_0_araddr         (m_axi_araddr),
        .S_AXI_0_arburst        (m_axi_arburst),
        .S_AXI_0_arcache        (m_axi_arcache),
        .S_AXI_0_arid           (m_axi_arid),
        .S_AXI_0_arlen          (m_axi_arlen),
        .S_AXI_0_arlock         (m_axi_arlock),
        .S_AXI_0_arprot         (m_axi_arprot),
        .S_AXI_0_arqos          (m_axi_arqos),
        .S_AXI_0_arready        (m_axi_arready),
        .S_AXI_0_arsize         (m_axi_arsize),
        .S_AXI_0_arvalid        (m_axi_arvalid),

        // AXI Read Data
        .S_AXI_0_rdata          (m_axi_rdata),
        .S_AXI_0_rid            (m_axi_rid),
        .S_AXI_0_rlast          (m_axi_rlast),
        .S_AXI_0_rready         (m_axi_rready),
        .S_AXI_0_rresp          (m_axi_rresp),
        .S_AXI_0_rvalid         (m_axi_rvalid),

        // AXI Write - tied off (JTAG-to-AXI handles writes internally in BD)
        .S_AXI_0_awaddr         (m_axi_awaddr),
        .S_AXI_0_awburst        (m_axi_awburst),
        .S_AXI_0_awcache        (m_axi_awcache),
        .S_AXI_0_awid           (m_axi_awid),
        .S_AXI_0_awlen          (m_axi_awlen),
        .S_AXI_0_awlock         (m_axi_awlock),
        .S_AXI_0_awprot         (m_axi_awprot),
        .S_AXI_0_awqos          (m_axi_awqos),
        .S_AXI_0_awready        (),
        .S_AXI_0_awsize         (m_axi_awsize),
        .S_AXI_0_awvalid        (m_axi_awvalid),

        // AXI Write Data - tied off
        .S_AXI_0_wdata          (m_axi_wdata),
        .S_AXI_0_wlast          (m_axi_wlast),
        .S_AXI_0_wready         (),
        .S_AXI_0_wstrb          (m_axi_wstrb),
        .S_AXI_0_wvalid         (m_axi_wvalid),

        // AXI Write Response - tied off
        .S_AXI_0_bid            (),
        .S_AXI_0_bready         (m_axi_bready),
        .S_AXI_0_bresp          (),
        .S_AXI_0_bvalid         (),

        // DDR2 physical pins
        .ddr2_sdram_addr        (ddr2_sdram_addr),
        .ddr2_sdram_ba          (ddr2_sdram_ba),
        .ddr2_sdram_cas_n       (ddr2_sdram_cas_n),
        .ddr2_sdram_ck_n        (ddr2_sdram_ck_n),
        .ddr2_sdram_ck_p        (ddr2_sdram_ck_p),
        .ddr2_sdram_cke         (ddr2_sdram_cke),
        .ddr2_sdram_cs_n        (ddr2_sdram_cs_n),
        .ddr2_sdram_dm          (ddr2_sdram_dm),
        .ddr2_sdram_dq          (ddr2_sdram_dq),
        .ddr2_sdram_dqs_n       (ddr2_sdram_dqs_n),
        .ddr2_sdram_dqs_p       (ddr2_sdram_dqs_p),
        .ddr2_sdram_odt         (ddr2_sdram_odt),
        .ddr2_sdram_ras_n       (ddr2_sdram_ras_n),
        .ddr2_sdram_we_n        (ddr2_sdram_we_n)
    );

    // -------------------------------------------------------------------------
    // DDR to BRAM Fetch
    // Reads image data from DDR2 starting at DDR_BASE_ADDR
    // Triggered by start button after MIG calibration
    // -------------------------------------------------------------------------
    wire        fetch_done;
    wire [15:0] input_bram_rd_addr;
    wire [15:0] input_bram_rd_data;

    ddr_to_bram #(
        .IMG_W         (256),
        .IMG_H         (256),
        .DDR_BASE_ADDR (32'h8000_0000),
        .BURST_LEN     (256)
    ) fetch_inst (
        .clk            (ui_clk),
        .rst          (sys_rst),
        .start          (start_btn_s),
        .done           (fetch_done),

        .m_axi_araddr   (m_axi_araddr),
        .m_axi_arlen    (m_axi_arlen),
        .m_axi_arsize   (m_axi_arsize),
        .m_axi_arburst  (m_axi_arburst),
        .m_axi_arcache  (m_axi_arcache),
        .m_axi_arvalid  (m_axi_arvalid),
        .m_axi_arready  (m_axi_arready),
        .m_axi_rdata    (m_axi_rdata),
        .m_axi_rvalid   (m_axi_rvalid),
        .m_axi_rlast    (m_axi_rlast),
        .m_axi_rresp    (m_axi_rresp),
        .m_axi_rready   (m_axi_rready),

        .bram_rd_addr   (input_bram_rd_addr),
        .bram_rd_data   (input_bram_rd_data)
    );

    // -------------------------------------------------------------------------
    // Compute Engine
    // Starts automatically when fetch completes
    // -------------------------------------------------------------------------
    wire        compute_done;
    wire [15:0] output_bram_rd_addr;
    wire [15:0] output_bram_rd_data;

    compute_engine #(
        .IMG_W (256),
        .IMG_H (256)
    ) compute_inst (
        .clk           (ui_clk),
        .rst         (sys_rst),
        .start         (fetch_done),
        .done          (compute_done),

        .in_bram_addr  (input_bram_rd_addr),
        .in_bram_data  (input_bram_rd_data),

        .out_bram_addr (output_bram_rd_addr),
        .out_bram_data (output_bram_rd_data)
    );

    // -------------------------------------------------------------------------
    // UART Transmitter
    // ui_clk = 100MHz → CLOCKS_PER_PULSE = 868 → 115200 baud
    // -------------------------------------------------------------------------
    reg        tx_start;
    reg  [7:0] tx_byte;
    wire       tx_busy;
    wire       tx_ready = !tx_busy;
    reg [16:0] tx_addr;

    assign output_bram_rd_addr = tx_addr[15:0];

    transmitter #(.CLOCKS_PER_PULSE(868)) uart_inst (
        .clk     (ui_clk),
        .rst    (sys_rst),
        .data_in (tx_byte),
        .data_en (tx_start),
        .tx      (uart_tx_pin),
        .tx_busy (tx_busy)
    );

    // -------------------------------------------------------------------------
    // UART TX FSM
    // Sends output BRAM contents over UART after compute completes
    // Each 16-bit word sent as 2 bytes: high byte first, then low byte
    // -------------------------------------------------------------------------
    localparam TX_IDLE      = 3'd0,
               TX_WAIT_PROC = 3'd1,
               TX_FETCH     = 3'd2,
               TX_SEND_HIGH = 3'd3,
               TX_SEND_LOW  = 3'd4,
               TX_NEXT      = 3'd5;
    reg [2:0] tx_state;

    always @(posedge ui_clk or posedge sys_rst) begin
        if (sys_rst) begin
            tx_state <= TX_IDLE;
            tx_addr  <= 17'd0;
            tx_start <= 1'b0;
            tx_byte  <= 8'd0;
        end else begin
            case (tx_state)
                TX_IDLE: begin
                    tx_addr  <= 17'd0;
                    tx_start <= 1'b0;
                    if (start_btn_s) tx_state <= TX_WAIT_PROC;
                end
                TX_WAIT_PROC: begin
                    if (compute_done) tx_state <= TX_FETCH;
                end
                TX_FETCH: begin
                    if (tx_ready) tx_state <= TX_SEND_HIGH;
                end
                TX_SEND_HIGH: begin
                    if (tx_ready && !tx_start) begin
                        tx_byte  <= output_bram_rd_data[15:8];
                        tx_start <= 1'b1;
                        tx_state <= TX_SEND_LOW;
                    end else begin
                        tx_start <= 1'b0;
                    end
                end
                TX_SEND_LOW: begin
                    if (tx_busy)  tx_start <= 1'b0;
                    if (tx_ready && !tx_start) begin
                        tx_byte  <= output_bram_rd_data[7:0];
                        tx_start <= 1'b1;
                        tx_state <= TX_NEXT;
                    end
                end
                TX_NEXT: begin
                    if (tx_busy) tx_start <= 1'b0;
                    if (tx_ready && !tx_start) begin
                        if (tx_addr < 17'd65535) begin
                            tx_addr  <= tx_addr + 1'b1;
                            tx_state <= TX_FETCH;
                        end else begin
                            tx_start <= 1'b0;
                            tx_state <= TX_IDLE;
                        end
                    end
                end
                default: tx_state <= TX_IDLE;
            endcase
        end
    end

    assign led_done = compute_done;

endmodule