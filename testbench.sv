// Code your testbench here
// or browse Examples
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
  
    // DUT INSTANTIATION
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

      // SCOREBOARD VARIABLES
    reg [7:0] expected_q[$];
    reg [7:0] expected_data;
 
     integer write_count;
     integer read_count;
     integer pass_count;
     integer fail_count;
     integer max_q;
     integer full_cycles;
     integer empty_cycles;
     integer drain_timeout;

    //RANDOM TEST CONTROL
    reg random_done;
    reg random_mode;
    reg directed_done;
    reg random_write_done;

    integer random_cycles;
    integer random_pass_count;
    integer random_fail_count;
    integer random_write_count;
    integer random_read_count;
    integer seed;
    integer random_value;
   

    // Write clock: 100 MHz
    initial begin
        wclk = 0;
        forever #20 wclk = ~wclk;
    end

    // Read clock: 100 MHz
    initial begin
        rclk = 0;
        #1.25
        forever #1.25 rclk = ~rclk;
    end

    initial begin

        $dumpfile("async_fifo.vcd");
        $dumpvars(0, tb_async_fifo);

        // INITIALIZATION
        write_count = 0;
        read_count = 0;
        pass_count = 0;
        fail_count = 0;
        random_done = 0;
        random_mode = 0;
        max_q = 0;
        full_cycles = 0;
        empty_cycles = 0;
        seed = 54321;
        directed_done = 0;
        random_write_done = 0;

        random_cycles = 100;
        random_pass_count = 0;
        random_fail_count = 0;
        random_write_count = 0;
        random_read_count = 0;

        expected_q.delete();

        wrst_n = 0;
        rrst_n = 0;
        winc = 0;
        rinc = 0;
        wdata = 0;

        // RESET
        #27;
        wrst_n = 1;
        rrst_n = 1;

        // TEST 1: WRITE 8 DATA
        repeat (8) begin
            @(negedge wclk);
            winc = 1;
            wdata = wdata + 1;

           expected_q.push_back(wdata);
           write_count = write_count + 1;
        end

        @(negedge wclk);
        winc = 0;

        repeat (3)
            @(negedge wclk);

        $display("\nFULL TEST: wfull = %b", wfull);

        if (wfull == 1'b1)
            $display("PASS: FIFO is FULL");
        else
            $display("FAIL: FIFO did not become FULL");


        // TEST 2: OVERFLOW PROTECTION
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

           // Wait until new writes become visible in read domain
           wait (rempty == 0);

        // TEST 3: READ AND SCOREBOARD VERIFICATION
        wait (rempty == 0);

        @(negedge rclk);
        rinc = 1;

        repeat (8) begin
            @(posedge rclk);
            #1;

           if (expected_q.size() > 0) begin
           expected_data = expected_q.pop_front();

           if (rdata === expected_data) begin
           $display("PASS: Expected=%h Actual=%h",
             expected_data, rdata);
            pass_count = pass_count + 1;
           end
        else begin
          $display("FAIL: Expected=%h Actual=%h",
             expected_data, rdata);
         fail_count = fail_count + 1;
          end
         end
       else begin
         $display("FAIL: Queue is empty but FIFO produced data");
          fail_count = fail_count + 1;
       end

            read_count = read_count + 1;
        end

        @(negedge rclk);
        rinc = 0;

        // SCOREBOARD SUMMARY
        $display("\nSCOREBOARD SUMMARY");
        $display("Total writes = %0d", write_count);
        $display("Total reads  = %0d", read_count);
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);

        if (pass_count == 8 && fail_count == 0)
            $display("PASS: Scoreboard verification successful");
        else
            $display("FAIL: Scoreboard verification failed");


        // TEST 4: EMPTY TEST
        repeat (4)
            @(negedge rclk);

        $display("\nEMPTY TEST: rempty = %b", rempty);

        if (rempty == 1'b1)
            $display("PASS: FIFO is EMPTY");
        else
            $display("FAIL: FIFO is NOT EMPTY");


        // TEST 5: UNDERFLOW PROTECTION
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


        // TEST 6: POINTER WRAP-AROUND

        // Wait for read pointer synchronization into write domain
       wait (wfull == 0);  

        // Write 3 more data
        $display("Before wrap writes: wbin=%b rbin=%b",
         dut.wbin, dut.rbin);
        repeat (3) begin
            @(negedge wclk);
            winc = 1;
            wdata = wdata + 1;
         $display("WRITE: winc=%b wfull=%b wbin=%b",
         winc, wfull, dut.wbin);
        end

        @(negedge wclk);
        winc = 0;
         $display("After wrap writes: wbin=%b wfull=%b",
         dut.wbin, wfull);

        // Wait until new data reaches read domain
        wait (rempty == 0);

        // Read 3 data
        @(negedge rclk);
        rinc = 1;

        repeat (3)
            @(negedge rclk);

        @(negedge rclk);
        rinc = 0;

        // Allow pointer synchronization
        repeat (3)
            @(negedge rclk);

      $display("DEBUG wbin = %b", dut.wbin);
      $display("DEBUG rbin = %b", dut.rbin);
      $display("DEBUG wfull = %b", wfull);
      $display("DEBUG rempty = %b", rempty);

        $display("\nWRAP TEST:");
        $display("Write binary pointer = %b", dut.wbin);
        $display("Read binary pointer = %b", dut.rbin);

        if (dut.wbin == 4'b1011 && dut.rbin == 4'b1011)
            $display("PASS: Pointer wrap-around working");
        else
            $display("FAIL: Pointer wrap-around issue");


        // FINISH SIMULATION
        directed_done = 1;
        wait (random_done == 1);

         // RESET TEST: PRE-RESET DATA

        $display("\nRESET TEST STARTED");

        // Write 3 data before reset
        @(negedge wclk);
        winc = 1;
        wdata = 8'hA1;

        @(negedge wclk);
        wdata = 8'hB2;

        @(negedge wclk);
        wdata = 8'hC3;

        @(negedge wclk);
        winc = 0;

        // Allow write pointer synchronization
        repeat (3)
            @(posedge rclk);

        @(negedge rclk);

        $display("Before reset: rempty = %b", rempty);
// ASSERT RESET

        @(negedge wclk);

        wrst_n = 0;
        rrst_n = 0;

        winc = 0;
        rinc = 0;

        expected_q.delete();

        #1;

        $display("\nRESET ASSERTED");

        $display("Write pointer = %b", dut.wbin);
        $display("Read pointer  = %b", dut.rbin);
        $display("wfull         = %b", wfull);
        $display("rempty        = %b", rempty);
        $display("Queue size    = %0d", expected_q.size());

  // HOLD RESET
        repeat (2)
            @(negedge wclk);

        repeat (2)
            @(negedge rclk);

        // RELEASE RESET
        @(negedge wclk);
        wrst_n = 1;

        @(negedge rclk);
        rrst_n = 1;

        // Allow synchronizers to settle
        repeat (3)
            @(posedge wclk);

        repeat (3)
            @(posedge rclk);

        #1;

        $display("\nRESET RELEASED");
        $display("Write pointer = %b", dut.wbin);
        $display("Read pointer  = %b", dut.rbin);
        $display("wfull         = %b", wfull);
        $display("rempty        = %b", rempty);
  // POST-RESET WRITE TEST

        @(negedge wclk);
        winc = 1;
        wdata = 8'h11;

        @(negedge wclk);
        wdata = 8'h22;

        @(negedge wclk);
        winc = 0;

        // Wait for synchronization
        repeat (3)
            @(posedge rclk);

        @(negedge rclk);

        $display("\nPOST RESET WRITE");
        $display("rempty = %b", rempty);

 // POST-RESET READ TEST

        @(negedge rclk);
        rinc = 1;

        @(posedge rclk);
        #1;

        if (rdata == 8'h11)
            $display("PASS: Post-reset data 11 read correctly");
        else
            $display("FAIL: Expected 11, Actual %h", rdata);

        @(posedge rclk);
        #1;

        if (rdata == 8'h22)
            $display("PASS: Post-reset data 22 read correctly");
        else
            $display("FAIL: Expected 22, Actual %h", rdata);

        @(negedge rclk);
        rinc = 0;

        repeat (3)
            @(posedge rclk);

        @(negedge rclk);

        $display("Final rempty = %b", rempty);

        #50;
// INDEPENDENT WRITE-DOMAIN RESET TEST

        $display("\nINDEPENDENT WRITE RESET TEST");

        // Keep read reset released
        rrst_n = 1;

        // Assert only write reset
        @(negedge wclk);
        wrst_n = 0;

        #1;

        $display("wrst_n = %b", wrst_n);
        $display("rrst_n = %b", rrst_n);
        $display("Write pointer = %b", dut.wbin);
        $display("Read pointer  = %b", dut.rbin);

        if (dut.wbin == 4'b0000 && rrst_n == 1)
            $display("PASS: Independent write reset");
        else
            $display("FAIL: Independent write reset");

        // Release write reset
        @(negedge wclk);
        wrst_n = 1;

        repeat (3)
            @(posedge wclk);

        $display("Write reset released");


        // INDEPENDENT READ-DOMAIN RESET TEST

        $display("\nINDEPENDENT READ RESET TEST");

        // Keep write reset released
        wrst_n = 1;

        // Assert only read reset
        @(negedge rclk);
        rrst_n = 0;

        #1;

        $display("wrst_n = %b", wrst_n);
        $display("rrst_n = %b", rrst_n);
        $display("Write pointer = %b", dut.wbin);
        $display("Read pointer  = %b", dut.rbin);

        if (dut.rbin == 4'b0000 && wrst_n == 1)
            $display("PASS: Independent read reset");
        else
            $display("FAIL: Independent read reset");

        // Release read reset
        @(negedge rclk);
        rrst_n = 1;

        repeat (3)
            @(posedge rclk);

        $display("Read reset released");

        // RESET RECOVERY TEST
$display("\nRESET RECOVERY TEST");

wrst_n = 0;
rrst_n = 0;

repeat (2) @(posedge wclk);

wrst_n = 1;
rrst_n = 1;

repeat (3) @(posedge wclk);
repeat (3) @(posedge rclk);

if (dut.wbin == 4'b0000 &&
    dut.rbin == 4'b0000 &&
    rempty == 1'b1) begin
    $display("PASS: FIFO recovered after reset");
end
else begin
    $display("FAIL: FIFO reset recovery");
end

// POST-RESET WRITE/READ RECOVERY TEST
$display("\nPOST-RESET WRITE/READ TEST");

@(negedge wclk);
wdata = 8'hA5;
winc = 1;

@(negedge wclk);
winc = 0;

      repeat (5) @(posedge rclk);
   #1;

$display("DEBUG: rempty = %b", rempty);
$display("DEBUG: wbin = %b", dut.wbin);
$display("DEBUG: rbin = %b", dut.rbin);

if (rempty == 0)
    $display("PASS: Data available after reset");
else
    $display("FAIL: FIFO still empty");

@(negedge rclk);
rinc = 1;

@(posedge rclk);
#1;

if (rdata === 8'hA5)
    $display("PASS: Post-reset data A5 read correctly");
else
    $display("FAIL: Expected A5, Actual %h", rdata);

@(negedge rclk);
rinc = 0;

repeat (2) @(posedge rclk);
$display("Final rempty = %b", rempty);

$display("DEBUG: Reached finish block");
$display("Wbin = %b", dut.wbin);
$display("Rbin = %b", dut.rbin);
$display("Wfull = %b", wfull);
$display("Rempty = %b", rempty);
$display("Queue = %0d", expected_q.size());
        $finish;

    end
     

    // RANDOM TEST CONTROL
    initial begin

        wait (directed_done == 1);

        $display("\nRANDOM TEST STARTED");
        if (expected_q.size() != 0) begin
            $display("ERROR: Queue is not empty");
            random_fail_count = random_fail_count + 1;

            random_done = 1;
        end
        else begin

            random_mode = 1;
            random_write_done = 0;

            // Generate random traffic for 100 write clock cycles
            repeat (100)
                @(negedge wclk);

            // Stop new writes
            #1
            random_write_done = 1;

            // Allow any pending write to complete
            @(posedge wclk);
            #1;
            winc = 0;

           // Allow write pointer to synchronize into read domain
            repeat (3)
           @(posedge rclk);

           // Wait for the current clock edge updates to settle
          @(negedge rclk);

         // Wait until scoreboard confirms all writes are read
// BOUNDED RANDOM FIFO DRAIN
drain_timeout = 0;

while ((expected_q.size() != 0) &&
       (drain_timeout < 200)) begin

    @(posedge rclk);
    #2;
    drain_timeout = drain_timeout + 1;

end

@(negedge rclk);
rinc = 0;

if (expected_q.size() == 0)
    $display("PASS: Random scoreboard completely drained");
else
    $display("FAIL: Random drain timeout, remaining queue = %0d",
             expected_q.size());

            random_mode = 0;

            #2;
         $display("\nFINAL RANDOM CHECK");
        $display("Write pointer binary = %b", dut.wbin);
        $display("Read pointer binary  = %b", dut.rbin);

        $display("Write pointer decimal = %0d", dut.wbin);
        $display("Read pointer decimal  = %0d", dut.rbin);

        $display("FIFO full  = %b", wfull);
        $display("FIFO empty = %b", rempty);

        $display("Random writes = %0d", random_write_count);
        $display("Random reads  = %0d", random_read_count);


         $display("Queue size = %0d", expected_q.size());
         $display("FIFO empty = %b", rempty);
         $display("Write count = %0d", random_write_count);
         $display("Read count = %0d", random_read_count);

            if (expected_q.size() == 0)
                $display("PASS: Random queue empty");
            else begin
                $display("FAIL: Random queue not empty");
                random_fail_count = random_fail_count + 1;
            end

           // RANDOM VERIFICATION SUMMARY
            $display("\nRANDOM VERIFICATION SUMMARY");
            $display("Total Random Writes = %0d", random_write_count);
            $display("Total Random Reads  = %0d", random_read_count);
            $display("Random PASS Count   = %0d", random_pass_count);
            $display("Random FAIL Count   = %0d", random_fail_count);
            $display("\nRANDOM COVERAGE SUMMARY");
            $display("Maximum Queue Depth = %0d", max_q);
            $display("FIFO Full Cycles    = %0d", full_cycles);
            $display("FIFO Empty Cycles   = %0d", empty_cycles);

            if (random_fail_count == 0 &&
                random_write_count == random_read_count)
                $display("PASS: Random Verification Successful");
            else
                $display("FAIL: Random Verification Failed");


            random_done = 1;

        end
    end


    // RANDOM WRITE DRIVER
        always @(negedge wclk) begin
       if (random_mode && !random_write_done) begin
        if (!wfull) begin
            winc = $urandom_range(0, 1);
            random_value = $urandom(seed);
            wdata = random_value % 256;
        end
        else begin
            winc = 0;
        end
    end
end


    // RANDOM READ DRIVER
     integer read_div = 0;

always @(negedge rclk) begin
    if (random_mode) begin
        read_div = read_div + 1;

        if ((read_div % 40 == 0) && !rempty)
            rinc = 1;
        else
            rinc = 0;
    end
end
    // RANDOM WRITE MONITOR
    always @(posedge wclk) begin

        if (random_mode && winc && !wfull) begin
        $display("WRITE ACCEPTED: data=%h time=%0t", wdata, $time);
            expected_q.push_back(wdata);
           
            if (expected_q.size() > max_q)
            max_q = expected_q.size();
 
            random_write_count = random_write_count + 1;

        end

    end

         // RANDOM OVERFLOW TEST
          initial begin
    wait(random_mode == 1);
    wait(wfull == 1);

    $display("\nRANDOM OVERFLOW TEST");

    @(negedge wclk);

    random_write_done = 1;
    winc = 0;

    wdata = 8'hAA;
    winc = 1;

    @(posedge wclk);
    #1;

    if (wfull == 1)
        $display("PASS: FIFO remains FULL after extra write");
    else
        $display("FAIL: FIFO full flag changed");

    @(negedge wclk);
    winc = 0;
end


    // RANDOM READ MONITOR
    always @(posedge rclk) begin
      // Tumhara existing read monitor code
if (random_mode && rinc && !rempty) begin

        #1;

        $display("READ EVENT: data=%h time=%0t queue_size=%0d",
                 rdata, $time, expected_q.size());

        if (expected_q.size() > 0) begin

            expected_data = expected_q.pop_front();

            if (rdata === expected_data) begin
                $display("RANDOM PASS: Expected=%h Actual=%h",
                         expected_data, rdata);
                random_pass_count = random_pass_count + 1;
            end
            else begin
                $display("RANDOM FAIL: Expected=%h Actual=%h",
                         expected_data, rdata);
                random_fail_count = random_fail_count + 1;
            end

            random_read_count = random_read_count + 1;

        end
        else begin
            $display("RANDOM FAIL: Queue is empty");
            random_fail_count = random_fail_count + 1;
        end

    end
    end


    // QUEUE DEPTH MONITOR

// FULL CYCLE MONITOR
always @(negedge wclk) begin
    if (random_mode && wfull)
        full_cycles = full_cycles + 1;
end


// EMPTY CYCLE MONITOR
always @(negedge rclk) begin
    if (random_mode && rempty)
        empty_cycles = empty_cycles + 1;
end

   

    initial begin
    #1300;
    $display("\nDEBUG STATUS");
    $display("random_mode = %b", random_mode);
    $display("random_write_done = %b", random_write_done);
    $display("winc = %b", winc);
    $display("rinc = %b", rinc);
    $display("wfull = %b", wfull);
    $display("rempty = %b", rempty);
    $display("wbin = %b", dut.wbin);
    $display("rbin = %b", dut.rbin);
    $display("Queue size = %0d", expected_q.size());
end

endmodule
