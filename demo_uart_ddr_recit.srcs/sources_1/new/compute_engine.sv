module compute_engine #(
    parameter IMG_W = 256,
    parameter IMG_H = 256,
    localparam TOTAL_PX = IMG_W * IMG_H
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    output reg         done,

    // Input BRAM read port (from ddr_to_bram)
    output reg  [15:0] in_bram_addr,
    input  wire [15:0] in_bram_data,

    // Output BRAM read port (exposed to UART FSM)
    input  wire [15:0] out_bram_addr,
    output wire [15:0] out_bram_data
);

    // --- Output BRAM write port (internal) ---
    reg [15:0] out_bram_wr_addr;
    reg [15:0] out_bram_wr_data;
    reg        out_bram_we;

    // --- Output BRAM (True Dual Port) ---
    // Port A: written by compute logic
    // Port B: read by UART FSM
    blk_mem_gen_1 output_bram (
        .clka  (clk),
        .ena   (1'b1),
        .wea   (out_bram_we),
        .addra (out_bram_wr_addr),
        .dina  (out_bram_wr_data),
        .douta (),

        .clkb  (clk),
        .enb   (1'b1),
        .web   (1'b0),
        .addrb (out_bram_addr),
        .dinb  (16'b0),          // add this
        .doutb (out_bram_data)
    );

    // --- Pipeline registers ---
    // BRAM has 1 cycle read latency so we need to delay
    // the write enable and address by 1 cycle
    reg [15:0] wr_addr_pipe;
    reg        wr_en_pipe;

    // --- Counters ---
    reg [16:0] rd_count;
    reg [16:0] wr_count;

    // --- FSM ---
    localparam IDLE   = 2'd0,
               RUN    = 2'd1,
               FINISH = 2'd2;
    reg [1:0] state;
logic [7:0] neg_in_bram_data;

assign neg_in_bram_data = 255 - in_bram_data[7:0];
                        
    always @(posedge clk) begin
        if (rst) begin
            state          <= IDLE;
            done           <= 0;
            rd_count       <= 0;
            wr_count       <= 0;
            in_bram_addr   <= 0;
            out_bram_we    <= 0;
            out_bram_wr_addr <= 0;
            out_bram_wr_data <= 0;
            wr_addr_pipe   <= 0;
            wr_en_pipe     <= 0;
        end else begin
            out_bram_we <= 1'b0; // default

            case (state)

                IDLE: begin
                    done     <= 0;
                    rd_count <= 0;
                    wr_count <= 0;
                    in_bram_addr <= 0;
                    if (start) state <= RUN;
                end

                RUN: begin
                    // --- Stage 1: Issue read address ---
                    if (rd_count < TOTAL_PX) begin
                        in_bram_addr <= rd_count[15:0];
                        rd_count     <= rd_count + 1;
                    end

                    // --- Stage 2: Data arrives 1 cycle later ---
                    // Multiply by 2 (left shift by 1), saturate at 0xFFFF
                    wr_en_pipe   <= (rd_count > 0 && rd_count <= TOTAL_PX);
                    wr_addr_pipe <= wr_count[15:0];

                    if (wr_en_pipe) begin
                        // Saturating multiply by 2:
                        // if MSB set, result would overflow → clamp to 0xFFFF
                        out_bram_wr_data <= {8'b0,neg_in_bram_data};
                        out_bram_wr_addr <= wr_addr_pipe;
                        out_bram_we      <= 1'b1;
                        wr_count         <= wr_count + 1;
                    end

                    if (wr_count == TOTAL_PX)
                        state <= FINISH;
                end

                FINISH: begin
                    done <= 1'b1;
                end

            endcase
        end
    end
endmodule