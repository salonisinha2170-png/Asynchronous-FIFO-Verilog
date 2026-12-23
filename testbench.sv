`timescale 1ns/1ps

module tb_async_fifo;

    parameter DSIZE = 8;
    parameter ASIZE = 3;

    reg wclk, rclk;
    reg wrst_n, rrst_n;
    reg winc, rinc;
    reg [DSIZE-1:0] wdata;

    wire [DSIZE-1:0] rdata;
    wire wfull, rempty;

    async_fifo #(DSIZE, ASIZE) dut (
        .wclk(wclk),
        .rclk(rclk),
        .wrst_n(wrst_n),
        .rrst_n(rrst_n),
        .winc(winc),
        .rinc(rinc),
        .wdata(wdata),
        .rdata(rdata),
        .wfull(wfull),
        .rempty(rempty)
    );

    // Write clock: 100 MHz
    initial begin
        wclk = 0;
        forever #5 wclk = ~wclk;
    end

    // Read clock: 50 MHz
    initial begin
        rclk = 0;
        forever #10 rclk = ~rclk;
    end

    initial begin
        $dumpfile("async_fifo.vcd");
        $dumpvars(0, tb_async_fifo);

        // Reset
        wrst_n = 0;
        rrst_n = 0;
        winc = 0;
        rinc = 0;
        wdata = 0;

        #25;
        wrst_n = 1;
        rrst_n = 1;

        // TEST 1: Write 8 data
        repeat (8) begin
            @(negedge wclk);
            winc = 1;
            wdata = wdata + 1;
        end

        @(negedge wclk);
        winc = 0;

        repeat (3) @(negedge wclk);

        $display("\nFULL TEST: wfull = %b", wfull);

        if (wfull == 1'b1)
            $display("PASS: FIFO is FULL");
        else
            $display("FAIL: FIFO did not become FULL");

        // TEST 2: Overflow protection
        @(negedge wclk);
        winc = 1;
        wdata = 8'hFF;

        @(negedge wclk);
        winc = 0;

        $display("\nOverflow Test: wfull = %b", wfull);
        $display("Memory location 0 = %h", dut.memory.mem[0]);

        if (dut.memory.mem[0] == 8'h01)
            $display("PASS: Extra write blocked");
        else
            $display("FAIL: Extra write occurred");

        // TEST 3: Read all 8 data
        @(negedge rclk);
        rinc = 1;

        repeat (8)
            @(negedge rclk);

        rinc = 0;

        repeat (3)
            @(negedge rclk);

        $display("\nEMPTY TEST: rempty = %b", rempty);

        if (rempty == 1'b1)
            $display("PASS: FIFO is EMPTY");
        else
            $display("FAIL: FIFO is NOT EMPTY");

        // TEST 4: Underflow protection
        @(negedge rclk);
        rinc = 1;

        @(negedge rclk);
        rinc = 0;

        #1;

        $display("\nUnderflow Test: rempty = %b", rempty);
        $display("Read pointer = %d", dut.rbin);

        if (dut.rempty == 1'b1 && dut.rbin == 4'b1000)
            $display("PASS: Extra read blocked");
        else
            $display("FAIL: Underflow protection failed");

        // TEST 5: Pointer wrap-around
        // Write 3 more data
        repeat (3) begin
            @(negedge wclk);
            winc = 1;
            wdata = wdata + 1;
        end

        @(negedge wclk);
        winc = 0;

        $display("\nAfter writes: wbin = %b, wfull = %b",
                 dut.wbin, wfull);

        // Wait until new data reaches read domain
        wait (rempty == 0);

        @(negedge rclk);
        rinc = 1;

        repeat (3)
            @(negedge rclk);

        rinc = 0;

        repeat (3)
            @(negedge rclk);

        $display("\nWRAP TEST:");
        $display("Write binary pointer = %b", dut.wbin);
        $display("Read binary pointer = %b", dut.rbin);

        if (dut.wbin == 4'b1011 && dut.rbin == 4'b1011)
            $display("PASS: Pointer wrap-around working");
        else
            $display("FAIL: Pointer wrap-around issue");

        #50;
        $finish;
    end

endmodule
