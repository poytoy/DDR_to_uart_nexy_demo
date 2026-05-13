// Behavioral DDR2 stub - enough for AXI transaction testing
// Does not model timing, just stores and returns data

module ddr2_model (
    input        ck,
    input        ck_n,
    input        cke,
    input        cs_n,
    input        ras_n,
    input        cas_n,
    input        we_n,
    inout  [1:0] dm_rdqs,
    input  [2:0] ba,
    input  [12:0] addr,
    inout  [15:0] dq,
    inout  [1:0]  dqs,
    inout  [1:0]  dqs_n,
    output [1:0]  rdqs_n,
    input  [0:0]  odt
);

    // 8MB memory (enough for test addresses)
    reg [15:0] mem [0:524287];

    // Internal state
    reg [2:0]  bank_r;
    reg [12:0] row_r;
    reg [9:0]  col_r;
    reg [23:0] full_addr;

    // DQ drive
    reg [15:0] dq_out;
    reg        dq_oe = 0;

    reg [1:0]  dqs_out;
    reg        dqs_oe = 0;

    assign dq     = dq_oe  ? dq_out  : 16'hzzzz;
    assign dqs    = dqs_oe ? dqs_out : 2'bzz;
    assign dqs_n  = dqs_oe ? ~dqs_out : 2'bzz;
    assign rdqs_n = 2'bzz;
    assign dm_rdqs = 2'bzz;

    // Command decode
    localparam CMD_MRS  = 3'b000;
    localparam CMD_REF  = 3'b001;
    localparam CMD_PRE  = 3'b010;
    localparam CMD_ACT  = 3'b011;
    localparam CMD_WR   = 3'b100;
    localparam CMD_RD   = 3'b101;
    localparam CMD_NOP  = 3'b111;

    wire [2:0] cmd = {ras_n, cas_n, we_n};

    // CL=3 read latency pipeline
    reg [2:0]  rd_pipe_valid = 0;
    reg [23:0] rd_pipe_addr  [0:2];
    integer i;

    initial begin
        for (i = 0; i < 524288; i = i + 1)
            mem[i] = 16'h0000;
        dq_out  = 0;
        dq_oe   = 0;
        dqs_out = 0;
        dqs_oe  = 0;
    end

    always @(posedge ck) begin
        if (!cke || cs_n) begin
            // NOP
        end else begin
            case (cmd)
                CMD_ACT: begin
                    row_r  <= addr;
                    bank_r <= ba;
                end

                CMD_WR: begin
                    col_r     = {addr[9:3], addr[1:0]};
                    full_addr = {bank_r, row_r[10:0], col_r};
                    // Write happens on DQS strobe - simplified: latch dq 1 cycle later
                end

                CMD_RD: begin
                    col_r     = {addr[9:3], addr[1:0]};
                    full_addr = {bank_r, row_r[10:0], col_r};
                    rd_pipe_valid <= {rd_pipe_valid[1:0], 1'b1};
                    rd_pipe_addr[0] <= full_addr;
                end

                CMD_NOP: begin
                    rd_pipe_valid <= {rd_pipe_valid[1:0], 1'b0};
                end

                default: begin
                    rd_pipe_valid <= {rd_pipe_valid[1:0], 1'b0};
                end
            endcase

            // Shift read pipeline
            rd_pipe_addr[2] <= rd_pipe_addr[1];
            rd_pipe_addr[1] <= rd_pipe_addr[0];

            // Drive read data after CL=3
            if (rd_pipe_valid[2]) begin
                dq_out <= mem[rd_pipe_addr[2][17:0]];
                dq_oe  <= 1;
                dqs_out <= 2'b11;
                dqs_oe  <= 1;
            end else begin
                dq_oe  <= 0;
                dqs_oe <= 0;
            end
        end
    end

    // Write: capture on DQS strobe
    always @(posedge dqs[0]) begin
        if (dq_oe == 0) begin // only capture during write
            mem[full_addr[17:0]] <= dq;
        end
    end

endmodule