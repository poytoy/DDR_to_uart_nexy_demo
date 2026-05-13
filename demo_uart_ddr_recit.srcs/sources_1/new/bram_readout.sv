module bram_readout #(
    parameter TOTAL_PX = 512 * 512   // 262144 pixels
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        start,        // pulse to begin readout

    // BRAM read port
    output reg  [17:0] bram_rd_addr,
    input  wire [63:0] bram_rd_data,

    // Output - drive pixel data to IO pins each cycle
    output reg  [63:0] pixel_out,
    output reg         pixel_valid   // high when pixel_out is valid
);

    // FSM
    localparam IDLE    = 2'd0,
               WAIT    = 2'd1,   // 1 cycle BRAM read latency
               READ    = 2'd2,
               FINISH  = 2'd3;

    reg [1:0]  state;
    reg [17:0] read_count;
    reg        done;

    assign led_done = done;

    always @(posedge clk) begin
        if (rst) begin
            state        <= IDLE;
            bram_rd_addr <= 18'b0;
            pixel_out    <= 63'b0;
            pixel_valid  <= 1'b0;
            read_count   <= 18'b0;
            done         <= 1'b0;
        end else begin
            pixel_valid <= 1'b0;  // default

            case (state)

                // ── Wait for start ───────────────────────────────
                IDLE: begin
                    done         <= 1'b0;
                    read_count   <= 18'b0;
                    bram_rd_addr <= 18'b0;
                    if (start) begin
                        state <= WAIT;
                    end
                end

                // ── One cycle latency for first BRAM read ────────
                // BRAM output is registered - address must be stable
                // one cycle before data appears on bram_rd_data
                WAIT: begin
                    bram_rd_addr <= 18'b0;
                    state        <= READ;
                end

                // ── Sequential read loop ─────────────────────────
                READ: begin
                    // Capture data from previous address
                    pixel_out    <= bram_rd_data;
                    pixel_valid  <= 1'b1;

                    // Advance to next address
                    bram_rd_addr <= bram_rd_addr + 1;
                    read_count   <= read_count + 1;

                    if (read_count == TOTAL_PX - 1) begin
                        state <= FINISH;
                    end
                end

                // ── Done ─────────────────────────────────────────
                FINISH: begin
                    pixel_valid  <= 1'b0;
                    done         <= 1'b1;
                    if (!start) state <= IDLE;
                end

            endcase
        end
    end

endmodule