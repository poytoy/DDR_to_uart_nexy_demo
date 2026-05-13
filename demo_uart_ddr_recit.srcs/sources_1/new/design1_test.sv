module fpga_top_test (
    input  wire        clk,
    input  wire        rst_btn,
    input  wire        start,
    output wire        led_calib,
    output wire        led_heartbeat,
    output wire        led_done,
    output wire        led_uart_done,
    output wire        tx,

    // DDR2 physical pins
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
    // MIG outputs
    // -------------------------------------------------------------------------
    wire        done;
    wire        ui_clk;
    wire        ui_rst;
    wire        init_calib_complete;

    assign led_calib = init_calib_complete;
    assign led_done  = done;

    // Heartbeat
    reg [26:0] heartbeat_cnt;
    always @(posedge ui_clk) begin
        if (ui_rst) heartbeat_cnt <= 27'd0;
        else        heartbeat_cnt <= heartbeat_cnt + 1'b1;
    end
    assign led_heartbeat = heartbeat_cnt[26];

    // -------------------------------------------------------------------------
    // AXI wires
    // -------------------------------------------------------------------------
    wire [31:0] m_axi_araddr;
    wire [7:0]  m_axi_arlen;
    wire [2:0]  m_axi_arsize;
    wire [1:0]  m_axi_arburst;
    wire [3:0]  m_axi_arcache;
    wire        m_axi_arvalid;
    wire        m_axi_arready;
    wire [63:0] m_axi_rdata;
    wire        m_axi_rvalid;
    wire        m_axi_rlast;
    wire [1:0]  m_axi_rresp;
    wire        m_axi_rready;

    // -------------------------------------------------------------------------
    // BRAM read port - driven by UART serializer FSM
    // -------------------------------------------------------------------------
    reg  [15:0] bram_rd_addr;
    wire [63:0] bram_rd_data;

    // -------------------------------------------------------------------------
    // Block Design
    // -------------------------------------------------------------------------
    design_1_wrapper bd_inst (
        .sys_clk_i              (clk),
        .ui_clk_0               (ui_clk),
        .ui_clk_sync_rst_0      (ui_rst),
        .init_calib_complete_0  (init_calib_complete),
        .reset                  (rst_btn),

        .S01_AXI_0_araddr       (m_axi_araddr),
        .S01_AXI_0_arlen        (m_axi_arlen),
        .S01_AXI_0_arsize       (m_axi_arsize),
        .S01_AXI_0_arburst      (m_axi_arburst),
        .S01_AXI_0_arcache      (m_axi_arcache),
        .S01_AXI_0_arvalid      (m_axi_arvalid),
        .S01_AXI_0_arready      (m_axi_arready),
        .S01_AXI_0_arlock       (1'b0),
        .S01_AXI_0_arprot       (3'b000),
        .S01_AXI_0_arqos        (4'b0000),

        .S01_AXI_0_rdata        (m_axi_rdata),
        .S01_AXI_0_rvalid       (m_axi_rvalid),
        .S01_AXI_0_rlast        (m_axi_rlast),
        .S01_AXI_0_rresp        (m_axi_rresp),
        .S01_AXI_0_rready       (m_axi_rready),

        .S01_AXI_0_awaddr       (32'b0),
        .S01_AXI_0_awlen        (8'b0),
        .S01_AXI_0_awsize       (3'b0),
        .S01_AXI_0_awburst      (2'b01),
        .S01_AXI_0_awcache      (4'b0),
        .S01_AXI_0_awvalid      (1'b0),
        .S01_AXI_0_awlock       (1'b0),
        .S01_AXI_0_awprot       (3'b0),
        .S01_AXI_0_awqos        (4'b0),
        .S01_AXI_0_wdata        (64'b0),
        .S01_AXI_0_wstrb        (8'b0),
        .S01_AXI_0_wlast        (1'b0),
        .S01_AXI_0_wvalid       (1'b0),
        .S01_AXI_0_bready       (1'b1),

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
    // ddr_to_bram
    // -------------------------------------------------------------------------
    ddr_to_bram #(
        .IMG_W         (512),
        .IMG_H         (512),
        .DDR_BASE_ADDR (32'h8000_0000),
        .BURST_LEN     (256)
    ) ddr_to_bram_inst (
        .clk            (ui_clk),
        .rst            (ui_rst),
        .start          (start & init_calib_complete),
        .done           (done),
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
        .bram_rd_addr   (bram_rd_addr),
        .bram_rd_data   (bram_rd_data)
    );



// Extract current byte from word_buf based on byte_idx
// byte 0 = bits[7:0], byte 1 = bits[15:8], ..., byte 7 = bits[63:56]

localparam UART_IDLE        = 4'd0,
           UART_BRAM_REQ    = 4'd1,
           UART_BRAM_LATCH  = 4'd2,
           UART_BRAM_LATCH2 = 4'd3,
           UART_SEND_BYTE   = 4'd4,
           UART_WAIT_HIGH   = 4'd5,   // wait tx_busy asserts
           UART_WAIT_LOW    = 4'd6,   // wait tx_busy deasserts
           UART_NEXT_BYTE   = 4'd7,
           UART_FINISH      = 4'd8;

reg [3:0]  uart_state;
reg [63:0] word_buf;
reg [2:0]  byte_idx;
reg [15:0] word_addr;
reg        uart_done;
reg        uart_data_en;
reg [7:0]  uart_data_in;
assign led_uart_done = uart_done;
wire [7:0] current_byte = word_buf[(7 - byte_idx) * 8 +: 8];

always @(posedge ui_clk) begin
    if (ui_rst) begin
        uart_state   <= UART_IDLE;
        bram_rd_addr <= 16'b0;
        word_buf     <= 64'b0;
        byte_idx     <= 3'b0;
        word_addr    <= 16'b0;
        uart_done    <= 1'b0;
        uart_data_en <= 1'b0;
        uart_data_in <= 8'b0;
    end else begin
        uart_data_en <= 1'b0;  // default - pulse for one cycle only

        case (uart_state)

            // ── Wait for DDR load to complete ─────────────────────
            UART_IDLE: begin
                uart_done    <= 1'b0;
                word_addr    <= 16'b0;
                byte_idx     <= 3'b0;
                bram_rd_addr <= 16'b0;
                if (done)
                    uart_state <= UART_BRAM_REQ;
            end

            // ── Present address to BRAM ───────────────────────────
            UART_BRAM_REQ: begin
//                bram_rd_addr <= word_addr;
                uart_state   <= UART_BRAM_LATCH;
            end

            // ── Latch BRAM output (1 cycle latency) ───────────────
            UART_BRAM_LATCH: begin
                word_buf   <= bram_rd_data;
                uart_state <= UART_SEND_BYTE;
            end


            // ── Pulse data_en for one cycle ───────────────────────
            UART_SEND_BYTE: begin
            
                uart_data_in <= current_byte;
                uart_data_en <= 1'b1;
                uart_state   <= UART_WAIT_HIGH;
            end

            // ── Wait for tx_busy to assert (transmitter started) ──
            // Without this, 0x00 bytes get skipped because tx_busy
            // hasn't gone high yet when we check it
            UART_WAIT_HIGH: begin
                if (tx_busy)
                    uart_state <= UART_WAIT_LOW;
            end

            // ── Wait for tx_busy to deassert (byte complete) ──────
            UART_WAIT_LOW: begin
                if (!tx_busy)
                    uart_state <= UART_NEXT_BYTE;
            end

            // ── Advance byte index or BRAM address ────────────────
            UART_NEXT_BYTE: begin
                if (byte_idx == 3'd7) begin
                    byte_idx <= 3'b0;
                    if (word_addr == 16'hFFFF) begin
                        uart_state <= UART_FINISH;
                    end else begin
                        word_addr  <= word_addr + 1;
                        bram_rd_addr <= word_addr + 1;
                        uart_state <= UART_BRAM_REQ;
                    end
                end else begin
                    byte_idx   <= byte_idx + 1;
                    uart_state <= UART_SEND_BYTE;
                end
            end

            // ── All words sent ────────────────────────────────────
            UART_FINISH: begin
                uart_done <= 1'b1;
            end

        endcase
    end
end

    // -------------------------------------------------------------------------
    // UART Transmitter
    // CLOCKS_PER_PULSE = ui_clk_freq / baud
    // ui_clk is typically 100MHz from MIG → 100M/115200 ≈ 868
    // -------------------------------------------------------------------------
    transmitter #(
        .CLOCKS_PER_PULSE(868)
    ) uart_tx_inst (
        .clk      (ui_clk),
        .rst      (ui_rst),
        .data_in  (uart_data_in),
        .data_en  (uart_data_en),
        .tx       (tx),
        .tx_busy  (tx_busy)
    );

endmodule