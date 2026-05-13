module ddr_to_bram #(
    parameter IMG_W         = 512,
    parameter IMG_H         = 512,
    parameter DDR_BASE_ADDR = 32'h8000_0000,
    parameter BURST_LEN     = 256,
    localparam TOTAL_PX         = IMG_W * IMG_H,              // 262144 pixels
    localparam PIXELS_PER_BEAT  = 4,                          // 64bit / 16bit = 4 pixels
    localparam TOTAL_BEATS      = TOTAL_PX / PIXELS_PER_BEAT, // 65536 beats
    localparam NUM_BURSTS       = TOTAL_BEATS / BURST_LEN     // 256 bursts
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    output reg         done,

    // --- AXI4 Master --> MIG ---
    output reg  [31:0] m_axi_araddr,
    output reg  [7:0]  m_axi_arlen,
    output reg  [2:0]  m_axi_arsize,
    output reg  [1:0]  m_axi_arburst,
    output reg  [3:0]  m_axi_arcache,
    output reg         m_axi_arvalid,
    input  wire        m_axi_arready,

    input  wire [63:0] m_axi_rdata,
    input  wire        m_axi_rvalid,
    input  wire        m_axi_rlast,
    input  wire [1:0]  m_axi_rresp,
    output reg         m_axi_rready,

    // --- BRAM Read Port (for compute engine) ---
    input  wire [15:0] bram_rd_addr,   // 65536 locations (one per 64-bit word)
    output wire [63:0] bram_rd_data
);

    // --- BRAM Write Port (internal) ---
    reg [15:0] bram_wr_addr;           // 65536 locations
    reg [63:0] bram_wr_data;
    reg        bram_we;

    blk_mem_gen_0 input_bram (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (bram_we),
        .addra (bram_wr_addr),
        .dina  (bram_wr_data),
        //.douta (),

        .clkb  (clk),
        .enb   (1'b1),
        //.web   (1'b0),
        .addrb (bram_rd_addr),
        //.dinb  (64'b0),
        .doutb (bram_rd_data)
    );

    // --- Counters ---
    reg [17:0] burst_count;
    reg [15:0] write_count;            // counts 64-bit words, max 65536

    // --- FSM ---
    localparam IDLE   = 2'd0,
               ADDR   = 2'd1,
               DATA   = 2'd2,
               FINISH = 2'd3;
    reg [1:0] state;

    always @(posedge clk) begin
        if (rst) begin
            state         <= IDLE;
            burst_count   <= 0;
            write_count   <= 0;
            done          <= 0;
            bram_we       <= 0;
            bram_wr_addr  <= 0;
            bram_wr_data  <= 0;
            m_axi_arvalid <= 0;
            m_axi_rready  <= 0;
            m_axi_araddr  <= DDR_BASE_ADDR;
            m_axi_arlen   <= BURST_LEN - 1;
            m_axi_arsize  <= 3'b011;
            m_axi_arburst <= 2'b01;
            m_axi_arcache <= 4'b0010;
        end else begin
            bram_we <= 1'b0; // default

            case (state)

                // ----------------------------------------------------------
                IDLE: begin
                    done        <= 0;
                    burst_count <= 0;
                    write_count <= 0;
                    if (start) state <= ADDR;
                end

                // ----------------------------------------------------------
                ADDR: begin
                    m_axi_arvalid <= 1'b1;
                    m_axi_arlen   <= BURST_LEN - 1;
                    m_axi_arsize  <= 3'b011;
                    m_axi_arburst <= 2'b01;
                    m_axi_arcache <= 4'b0010;
                    // Each burst = BURST_LEN beats x 8 bytes = 2048 bytes
                    m_axi_araddr  <= DDR_BASE_ADDR + (burst_count * BURST_LEN * 8);

                    if (m_axi_arvalid && m_axi_arready) begin
                        m_axi_arvalid <= 1'b0;
                        m_axi_rready  <= 1'b1;
                        burst_count   <= burst_count + 1;
                        state         <= DATA;
                    end
                end

                // ----------------------------------------------------------
                // One beat = one BRAM write, no depacking needed.
                // rready stays high - we can absorb every beat directly.
                // ----------------------------------------------------------
                DATA: begin
                    if (m_axi_rvalid && m_axi_rready) begin

                        // ── Direct beat → BRAM write ──────────────────────
                        bram_wr_data <= m_axi_rdata;
                        bram_wr_addr <= write_count;
                        bram_we      <= 1'b1;
                        write_count  <= write_count + 1;

                        if (m_axi_rlast) begin
                            m_axi_rready <= 1'b0;
                            if (burst_count == NUM_BURSTS)
                                state <= FINISH;
                            else
                                state <= ADDR;
                        end
                    end
                end

                // ----------------------------------------------------------
                FINISH: begin
                    done <= 1'b1;
                    if (!start) state <= FINISH;
                end

            endcase
        end
    end
endmodule