
`timescale 1ns / 1ps

module nco_tb;
    localparam int  PHASE_WIDTH = 8;
    localparam time CLK_PERIOD  = 10ns;

    logic                          clk;
    logic                          rst;
    logic [PHASE_WIDTH-1:0]        tuning_word;
    logic signed [PHASE_WIDTH-1:0] mod_offset;
    logic                          rf_out;
    logic [PHASE_WIDTH-1:0]        phase_top;
    logic [PHASE_WIDTH-1:0]        phase_acc;

    nco #(
        .PHASE_WIDTH(PHASE_WIDTH)
    ) dut (
        .clk        (clk),
        .rst        (rst),
        .tuning_word(tuning_word),
        .mod_offset (mod_offset),
        .rf_out     (rf_out),
        .phase_top  (phase_top),
        .phase_acc  (phase_acc)
    );

    // Generator zegara 100 MHz
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    task automatic reset();
        mod_offset  = '0;
        tuning_word = '0;
        for (int i = 0; i < 2; i++) begin
            @(negedge clk);
            rst = ~i[0];
        end
    endtask

    task automatic check_reset();
        rst         = 1'b0;
        tuning_word = '0;
        mod_offset  = '0;

        @(negedge clk);
        rst = 1'b1;

        @(negedge clk);
        assert (rf_out == 1'b0 && phase_top == '0 && phase_acc == '0)
            else $error("Blad resetu! rf_out=%b, phase_top=%h, phase_acc=%h", rf_out, phase_top, phase_acc);

        rst = 1'b0;
    endtask

    // 1. Sprawdzenie każdego z 256 kroków (0..127 -> rf_out=0, 128..255 -> rf_out=1)
    task automatic rf_out_check();
        tuning_word = 8'd1;
        mod_offset  = 8'sd0;

        for (int i = 0; i < 256; i++) begin
            if (i < 128) begin
                assert (rf_out == 1'b0)
                    else $error("Blad kroku i = %0d: oczekiwano rf_out = 0, jest = %b", i, rf_out);
            end else begin
                assert (rf_out == 1'b1)
                    else $error("Blad kroku i = %0d: oczekiwano rf_out = 1, jest = %b", i, rf_out);
            end

            assert (phase_top == 8'(i))
                else $error("Blad fazy w i=%0d: oczekiwano %0d, jest %0d", i, i, phase_top);

            @(negedge clk);
        end
    endtask

    // 2. Przepełnienie przy mod_offset = 0 (256 / 64 = 4 takty)
    task automatic mod_offset_check();
        tuning_word = 8'd1 << 6; // 2^6 = 64 -> 256 / 64 = 4 takty
        mod_offset  = 8'sd0;

        for (int i = 0; i < 4; i++) begin
            @(negedge clk);
        end

        assert (phase_acc == 8'd0)
            else $error("Po 4 cyklach licznik phase_acc powinien zostac przepelniony, jest %0d", phase_acc);
    endtask

    // 3. Dodatni offset: 64 + 64 = 128 -> przepełnienie po 2 taktach (256 / 128 = 2)
    task automatic check_positive_offset();
        tuning_word = 8'd1 << 6;  // +64
        mod_offset  = 8'sd1 << 6; // +64 -> suma = 128

        for (int i = 0; i < 2; i++) begin
            @(negedge clk);
        end

        assert (phase_acc == 8'd0)
            else $error("Po 2 cyklach licznik phase_acc powinien zostac przepelniony, jest %0d", phase_acc);
    endtask

    // 4. Ujemny offset U2: 64 - 32 = 32 -> przepełnienie po 8 taktach (256 / 32 = 8)
    task automatic check_negative_offset();
        tuning_word = 8'd1 << 6;     // +64
        mod_offset  = -(8'sd1 << 5); // -32 -> różnica = 32

        for (int i = 0; i < 8; i++) begin
            @(negedge clk);
        end

        assert (phase_acc == 8'd0)
            else $error("Po 8 cyklach licznik phase_acc powinien zostac przepelniony, jest %0d", phase_acc);
    endtask

    initial begin
        reset();
        check_reset();

        reset();
        rf_out_check();

        reset();
        mod_offset_check();

        reset();
        check_positive_offset();

        reset();
        check_negative_offset();

        $display("--- Wszystkie testy NCO (8-bit) zakonczone sukcesem ---");
        $finish;
    end

endmodule