`timescale 1ns/1ps

module tb_uart_fsm;

    // ----------------------------
    // Clock + Reset
    // ----------------------------
    reg ui_clk;
    reg ui_rst;

    initial ui_clk = 0;
    always #5 ui_clk = ~ui_clk;  // 100 MHz

    // ----------------------------
    // DUT signals
    // ----------------------------
    reg        done;
    wire       tx;
    wire       tx_busy;

    wire       led_uart_done;

    // BRAM interface
    wire [15:0] bram_rd_addr;
    reg  [63:0] bram_rd_data;

    // UART inputs
    wire [7:0] uart_data_in;
    wire       uart_data_en;

    // ----------------------------
    // Instantiate DUT (cut-down wrapper assumed)
    // ----------------------------
    uart_fsm dut (
        .ui_clk(ui_clk),
        .ui_rst(ui_rst),
        .done(done),

        .tx(tx),
        .tx_busy(tx_busy),

        .bram_rd_addr(bram_rd_addr),
        .bram_rd_data(bram_rd_data),

        .uart_data_in(uart_data_in),
        .uart_data_en(uart_data_en),

        .led_uart_done(led_uart_done)
    );

    // ----------------------------
    // Fake BRAM model
    // ----------------------------
    reg [63:0] memory [0:255];

    initial begin
        integer i;
        for (i = 0; i < 256; i = i + 1) begin
            // deterministic pattern for debugging
            memory[i] = {8'h00 + i, 8'h01 + i, 8'h02 + i, 8'h03 + i,
                         8'h04 + i, 8'h05 + i, 8'h06 + i, 8'h07 + i};
        end
    end

    always @(posedge ui_clk) begin
        bram_rd_data <= memory[bram_rd_addr];
    end

    // ----------------------------
    // Fake UART transmitter
    // ----------------------------
    reg busy;

    assign tx_busy = busy;

    initial busy = 0;

    always @(posedge ui_clk) begin
        if (uart_data_en) begin
            busy <= 1'b1;
        end else begin
            // simulate UART transmission delay
            busy <= 1'b0;
        end
    end

    // ----------------------------
    // Stimulus
    // ----------------------------
    initial begin
        ui_rst = 1;
        done   = 0;

        #50;
        ui_rst = 0;

        // trigger FSM
        #20;
        done = 1;

        #10;
        done = 0;

        // run long enough
        #5000;

        $display("Test complete");
        $finish;
    end

    // ----------------------------
    // Monitor UART output
    // ----------------------------
    always @(posedge ui_clk) begin
        if (uart_data_en) begin
            $display("TX BYTE = %h | ADDR=%h | IDX=%0d",
                     uart_data_in, bram_rd_addr, dut.byte_idx);
        end
    end

endmodule
`timescale 1ns/1ps

module tb_uart_inline;

    // =========================================================
    // CLOCK + RESET
    // =========================================================
    reg ui_clk;
    reg ui_rst;

    initial ui_clk = 0;
    always #5 ui_clk = ~ui_clk; // 100 MHz

    // =========================================================
    // INPUTS
    // =========================================================
    reg done;

    // UART outputs
    wire tx;
    wire tx_busy;

    // =========================================================
    // BRAM INTERFACE (mock)
    // =========================================================
    reg  [15:0] bram_rd_addr;
    reg  [63:0] bram_rd_data;

    // =========================================================
    // UART OUTPUT SIGNALS (from FSM)
    // =========================================================
    reg  [7:0] uart_data_in;
    reg        uart_data_en;
    reg        led_uart_done;

    // =========================================================
    // FAKE BRAM MEMORY
    // =========================================================
    reg [63:0] memory [0:255];

    initial begin
        integer i;
        for (i = 0; i < 256; i = i + 1) begin
            memory[i] = {8'h00+i, 8'h01+i, 8'h02+i, 8'h03+i,
                         8'h04+i, 8'h05+i, 8'h06+i, 8'h07+i};
        end
    end

    always @(posedge ui_clk) begin
        bram_rd_data <= memory[bram_rd_addr];
    end

    // =========================================================
    // FAKE UART TX (always ready after 1 cycle)
    // =========================================================
    reg busy;
    assign tx_busy = busy;

    always @(posedge ui_clk) begin
        if (uart_data_en)
            busy <= 1'b1;
        else
            busy <= 1'b0;
    end

    assign tx = uart_data_in[0]; // dummy

    // =========================================================
    // FSM (COPIED FROM YOUR DESIGN)
    // =========================================================

    localparam UART_IDLE        = 4'd0,
               UART_BRAM_REQ    = 4'd1,
               UART_BRAM_LATCH  = 4'd2,
               UART_BRAM_LATCH2 = 4'd3,
               UART_SEND_BYTE   = 4'd4,
               UART_WAIT_HIGH   = 4'd5,
               UART_WAIT_LOW    = 4'd6,
               UART_NEXT_BYTE   = 4'd7,
               UART_FINISH      = 4'd8;

    reg [3:0]  uart_state;
    reg [63:0] word_buf;
    reg [2:0]  byte_idx;
    reg [15:0] word_addr;

    wire [7:0] current_byte =
        word_buf[(7 - byte_idx) * 8 +: 8];

    // =========================================================
    // MAIN FSM
    // =========================================================
    always @(posedge ui_clk) begin
        if (ui_rst) begin
            uart_state   <= UART_IDLE;
            bram_rd_addr <= 0;
            word_buf     <= 0;
            byte_idx     <= 0;
            word_addr    <= 0;
            uart_data_en <= 0;
            uart_data_in <= 0;
            led_uart_done <= 0;
        end else begin

            uart_data_en <= 0;

            case (uart_state)

                UART_IDLE: begin
                    led_uart_done <= 0;
                    word_addr <= 0;
                    byte_idx  <= 0;
                    if (done)
                        uart_state <= UART_BRAM_REQ;
                end

                UART_BRAM_REQ: begin
                    //bram_rd_addr <= word_addr;
                    uart_state   <= UART_BRAM_LATCH;
                end

                UART_BRAM_LATCH: begin
                    word_buf   <= bram_rd_data;
                    uart_state <= UART_SEND_BYTE;
                end

                UART_SEND_BYTE: begin
                
                    uart_data_in <= current_byte;
                    uart_data_en <= 1;
                    uart_state   <= UART_WAIT_HIGH;
                end

                UART_WAIT_HIGH: begin
                    if (tx_busy)
                        uart_state <= UART_WAIT_LOW;
                end

                UART_WAIT_LOW: begin
                    if (!tx_busy)
                        uart_state <= UART_NEXT_BYTE;
                end

                UART_NEXT_BYTE: begin
                    if (byte_idx == 3'd7) begin
                        byte_idx <= 0;
                        if (word_addr == 16'h00FF)
                            uart_state <= UART_FINISH;
                        else begin
                            word_addr <= word_addr + 1;
                            bram_rd_addr <= word_addr+1;
                            uart_state <= UART_BRAM_REQ;
                        end
                    end else begin
                        byte_idx <= byte_idx + 1;
                        uart_state <= UART_SEND_BYTE;
                    end
                end

                UART_FINISH: begin
                    led_uart_done <= 1;
                end

            endcase
        end
    end

    // =========================================================
    // STIMULUS
    // =========================================================
    initial begin
        $dumpfile("uart_inline.vcd");
        $dumpvars(0, tb_uart_inline);

        ui_rst = 1;
        done   = 0;

        #50;
        ui_rst = 0;

        #20;
        done = 1;

        #10;
        done = 0;

        #5000;

        $display("DONE");
        $finish;
    end

    // =========================================================
    // MONITOR
    // =========================================================
    always @(posedge ui_clk) begin
        if (uart_data_en)
            $display("TX BYTE = %h | ADDR=%h | IDX=%0d",
                     uart_data_in, bram_rd_addr, byte_idx);
    end

endmodule