`timescale 1ps/1ps

module design_1_wrapper_tb;

    // -------------------------------------------------------------------------
    // Clock and reset
    // -------------------------------------------------------------------------
    reg sys_clk_i = 0;
    reg reset     = 1;

    always #5000 sys_clk_i = ~sys_clk_i; // 100MHz (10ns period in ps)

    // -------------------------------------------------------------------------
    // AXI4 signal declarations (64-bit data width)
    // -------------------------------------------------------------------------

    // Write address channel
    reg  [26:0] m_awaddr  = 0;
    reg         m_awvalid = 0;
    wire        m_awready;

    // Write data channel
    reg  [63:0] m_wdata   = 0;
    reg  [7:0]  m_wstrb   = 8'hFF;
    reg         m_wvalid  = 0;
    reg         m_wlast   = 0;
    wire        m_wready;

    // Write response channel
    wire [1:0]  m_bresp;
    wire        m_bvalid;
    reg         m_bready  = 1;

    // Read address channel
    reg  [26:0] m_araddr  = 0;
    reg         m_arvalid = 0;
    wire        m_arready;

    // Read data channel
    wire [63:0] m_rdata;
    wire [1:0]  m_rresp;
    wire        m_rvalid;
    wire        m_rlast;
    reg         m_rready  = 1;

    // -------------------------------------------------------------------------
    // DDR2 physical interface
    // -------------------------------------------------------------------------
    wire [12:0] ddr2_sdram_addr;
    wire [2:0]  ddr2_sdram_ba;
    wire        ddr2_sdram_cas_n;
    wire [0:0]  ddr2_sdram_ck_n;
    wire [0:0]  ddr2_sdram_ck_p;
    wire [0:0]  ddr2_sdram_cke;
    wire [0:0]  ddr2_sdram_cs_n;
    wire [1:0]  ddr2_sdram_dm;
    wire [15:0] ddr2_sdram_dq;
    wire [1:0]  ddr2_sdram_dqs_n;
    wire [1:0]  ddr2_sdram_dqs_p;
    wire [0:0]  ddr2_sdram_odt;
    wire        ddr2_sdram_ras_n;
    wire        ddr2_sdram_we_n;

    // -------------------------------------------------------------------------
    // MIG status
    // -------------------------------------------------------------------------
    wire        init_calib_complete_0;
    wire        ui_clk_0;
    wire        ui_clk_sync_rst_0;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    design_1_wrapper dut (
        .sys_clk_i              (sys_clk_i),
        .reset                  (reset),
        .init_calib_complete_0  (init_calib_complete_0),
        .ui_clk_0               (ui_clk_0),
        .ui_clk_sync_rst_0      (ui_clk_sync_rst_0),

        // Write address
        .S_AXI_0_awaddr         (m_awaddr),
        .S_AXI_0_awvalid        (m_awvalid),
        .S_AXI_0_awready        (m_awready),
        .S_AXI_0_awburst        (2'b01),        // INCR
        .S_AXI_0_awlen          (8'd0),         // 1 beat
        .S_AXI_0_awsize         (3'b011),       // 8 bytes
        .S_AXI_0_awcache        (4'b0011),      // normal non-cacheable bufferable
        .S_AXI_0_awid           (4'b0),
        .S_AXI_0_awlock         (1'b0),
        .S_AXI_0_awprot         (3'b0),
        .S_AXI_0_awqos          (4'b0),

        // Write data
        .S_AXI_0_wdata          (m_wdata),
        .S_AXI_0_wstrb          (m_wstrb),
        .S_AXI_0_wvalid         (m_wvalid),
        .S_AXI_0_wready         (m_wready),
        .S_AXI_0_wlast          (m_wlast),

        // Write response
        .S_AXI_0_bid            (),
        .S_AXI_0_bresp          (m_bresp),
        .S_AXI_0_bvalid         (m_bvalid),
        .S_AXI_0_bready         (m_bready),

        // Read address
        .S_AXI_0_araddr         (m_araddr),
        .S_AXI_0_arvalid        (m_arvalid),
        .S_AXI_0_arready        (m_arready),
        .S_AXI_0_arburst        (2'b01),
        .S_AXI_0_arlen          (8'd0),
        .S_AXI_0_arsize         (3'b011),
        .S_AXI_0_arcache        (4'b0011),
        .S_AXI_0_arid           (4'b0),
        .S_AXI_0_arlock         (1'b0),
        .S_AXI_0_arprot         (3'b0),
        .S_AXI_0_arqos          (4'b0),

        // Read data
        .S_AXI_0_rdata          (m_rdata),
        .S_AXI_0_rid            (),
        .S_AXI_0_rresp          (m_rresp),
        .S_AXI_0_rvalid         (m_rvalid),
        .S_AXI_0_rlast          (m_rlast),
        .S_AXI_0_rready         (m_rready),

        // DDR2 physical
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
    // DDR2 Micron simulation model
    // Found in: <proj>/design_1_wrapper_ex/imports/ddr2_model.v
    // -------------------------------------------------------------------------
    ddr2_model ddr2_mem (
        .ck      (ddr2_sdram_ck_p),
        .ck_n    (ddr2_sdram_ck_n),
        .cke     (ddr2_sdram_cke),
        .cs_n    (ddr2_sdram_cs_n),
        .ras_n   (ddr2_sdram_ras_n),
        .cas_n   (ddr2_sdram_cas_n),
        .we_n    (ddr2_sdram_we_n),
        .dm_rdqs (ddr2_sdram_dm),
        .ba      (ddr2_sdram_ba),
        .addr    (ddr2_sdram_addr),
        .dq      (ddr2_sdram_dq),
        .dqs     (ddr2_sdram_dqs_p),
        .dqs_n   (ddr2_sdram_dqs_n),
        .rdqs_n  (),
        .odt     (ddr2_sdram_odt)
    );

    // -------------------------------------------------------------------------
    // Task: single beat AXI write (64-bit)
    // -------------------------------------------------------------------------
    task axi_write;
        input [26:0] addr;
        input [63:0] data;
        input [7:0]  strb;
        integer timeout;
        begin
            timeout = 0;
            @(posedge ui_clk_0);
            m_awaddr  <= addr;
            m_awvalid <= 1;
            m_wdata   <= data;
            m_wstrb   <= strb;
            m_wvalid  <= 1;
            m_wlast   <= 1;

            // Wait for awready
            @(posedge ui_clk_0);
            while (!m_awready) begin
                @(posedge ui_clk_0);
                timeout = timeout + 1;
                if (timeout > 10000) begin
                    $display("[TB] TIMEOUT waiting for awready @ addr=0x%07h", addr);
                    $finish;
                end
            end
            m_awvalid <= 0;

            // Wait for wready
            timeout = 0;
            while (!m_wready) begin
                @(posedge ui_clk_0);
                timeout = timeout + 1;
                if (timeout > 10000) begin
                    $display("[TB] TIMEOUT waiting for wready @ addr=0x%07h", addr);
                    $finish;
                end
            end
            m_wvalid <= 0;
            m_wlast  <= 0;

            // Wait for bvalid
            timeout = 0;
            while (!m_bvalid) begin
                @(posedge ui_clk_0);
                timeout = timeout + 1;
                if (timeout > 10000) begin
                    $display("[TB] TIMEOUT waiting for bvalid @ addr=0x%07h", addr);
                    $finish;
                end
            end

            if (m_bresp !== 2'b00)
                $display("[TB] WRITE ERROR resp=%02b @ addr=0x%07h", m_bresp, addr);
            else
                $display("[TB] WRITE OK @ addr=0x%07h data=0x%016h", addr, data);

            @(posedge ui_clk_0);
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: single beat AXI read (64-bit)
    // -------------------------------------------------------------------------
    task axi_read;
        input  [26:0] addr;
        output [63:0] data;
        integer timeout;
        begin
            timeout = 0;
            @(posedge ui_clk_0);
            m_araddr  <= addr;
            m_arvalid <= 1;

            // Wait for arready
            @(posedge ui_clk_0);
            while (!m_arready) begin
                @(posedge ui_clk_0);
                timeout = timeout + 1;
                if (timeout > 10000) begin
                    $display("[TB] TIMEOUT waiting for arready @ addr=0x%07h", addr);
                    $finish;
                end
            end
            m_arvalid <= 0;

            // Wait for rvalid
            timeout = 0;
            while (!m_rvalid) begin
                @(posedge ui_clk_0);
                timeout = timeout + 1;
                if (timeout > 10000) begin
                    $display("[TB] TIMEOUT waiting for rvalid @ addr=0x%07h", addr);
                    $finish;
                end
            end
            data = m_rdata;

            if (m_rresp !== 2'b00)
                $display("[TB] READ ERROR resp=%02b @ addr=0x%07h", m_rresp, addr);
            else
                $display("[TB] READ  OK @ addr=0x%07h data=0x%016h", addr, data);

            @(posedge ui_clk_0);
        end
    endtask

    // -------------------------------------------------------------------------
    // Timeout watchdog (50ms wall clock)
    // -------------------------------------------------------------------------
    initial begin
        #50_000_000_000;
        $display("[TB] GLOBAL TIMEOUT at 50ms - hung waiting for calibration or AXI response");
        $finish;
    end

    // -------------------------------------------------------------------------
    // Main stimulus
    // -------------------------------------------------------------------------
    reg [63:0] rd_data;
    integer    pass_count = 0;
    integer    fail_count = 0;

    initial begin
        $display("[TB] ==============================");
        $display("[TB] design_1_wrapper AXI DDR2 TB");
        $display("[TB] ==============================");

        // Hold reset for 20 cycles
        repeat(20) @(posedge sys_clk_i);
        reset <= 0;
        $display("[TB] Reset released");

        // Wait for MIG calibration complete
        $display("[TB] Waiting for init_calib_complete...");
        wait(init_calib_complete_0 === 1'b1);
        $display("[TB] Calibration complete");

        // Wait for reset to deassert on ui_clk domain
        wait(ui_clk_sync_rst_0 === 1'b0);
        $display("[TB] ui_clk_sync_rst deasserted, AXI bus ready");

        // Extra settling
        repeat(200) @(posedge ui_clk_0);

        // ------------------------------------------------------------------
        // Test 1: basic write / readback
        // ------------------------------------------------------------------
        $display("[TB] --- Test 1: basic write/readback ---");
        axi_write(27'h0010000, 64'hAABBCCDDEEFF0011, 8'hFF);
        axi_read (27'h0010000, rd_data);
        if (rd_data === 64'hAABBCCDDEEFF0011) begin
            $display("[TB] PASS T1"); pass_count = pass_count + 1;
        end else begin
            $display("[TB] FAIL T1: expected AABBCCDDEEFF0011 got %016h", rd_data);
            fail_count = fail_count + 1;
        end

        // ------------------------------------------------------------------
        // Test 2: different address (+8 bytes = next 64-bit word)
        // ------------------------------------------------------------------
        $display("[TB] --- Test 2: adjacent address ---");
        axi_write(27'h0010008, 64'hDEADBEEFCAFEBABE, 8'hFF);
        axi_read (27'h0010008, rd_data);
        if (rd_data === 64'hDEADBEEFCAFEBABE) begin
            $display("[TB] PASS T2"); pass_count = pass_count + 1;
        end else begin
            $display("[TB] FAIL T2: expected DEADBEEFCAFEBABE got %016h", rd_data);
            fail_count = fail_count + 1;
        end

        // ------------------------------------------------------------------
        // Test 3: verify first address not corrupted by second write
        // ------------------------------------------------------------------
        $display("[TB] --- Test 3: first address still intact ---");
        axi_read(27'h0010000, rd_data);
        if (rd_data === 64'hAABBCCDDEEFF0011) begin
            $display("[TB] PASS T3"); pass_count = pass_count + 1;
        end else begin
            $display("[TB] FAIL T3: expected AABBCCDDEEFF0011 got %016h", rd_data);
            fail_count = fail_count + 1;
        end

        // ------------------------------------------------------------------
        // Test 4: byte strobe - write only lower 4 bytes
        // ------------------------------------------------------------------
        $display("[TB] --- Test 4: byte strobe lower 4 bytes ---");
        axi_write(27'h0010010, 64'h0000000011223344, 8'h0F); // only low 4 bytes
        axi_read (27'h0010010, rd_data);
        if (rd_data[31:0] === 32'h11223344) begin
            $display("[TB] PASS T4 lower bytes: %08h", rd_data[31:0]);
            pass_count = pass_count + 1;
        end else begin
            $display("[TB] FAIL T4: lower bytes expected 11223344 got %08h", rd_data[31:0]);
            fail_count = fail_count + 1;
        end

        // ------------------------------------------------------------------
        // Results
        // ------------------------------------------------------------------
        $display("[TB] ==============================");
        $display("[TB] PASSED: %0d / FAILED: %0d", pass_count, fail_count);
        $display("[TB] ==============================");

        #10000;
        $finish;
    end

    // -------------------------------------------------------------------------
    // Monitor key signals
    // -------------------------------------------------------------------------
    initial begin
        $monitor("[TB] t=%0t calib=%b ui_rst=%b",
                 $time,
                 init_calib_complete_0,
                 ui_clk_sync_rst_0);
    end

endmodule