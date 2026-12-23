
`timescale 1ns/1ps

module wptr_full #(parameter ASIZE = 3) (
    input wire wclk,
    input wire wrst_n,
    input wire winc,
    input wire [ASIZE:0] wq2_rptr,

    output reg [ASIZE:0] wbin,
    output reg [ASIZE:0] wptr,
    output reg wfull
);

    wire [ASIZE:0] wbin_next;
    wire [ASIZE:0] wgray_next;
    wire wfull_val;

    // Binary pointer increment
    assign wbin_next = wbin + (winc & ~wfull);

    // Binary to Gray conversion
    assign wgray_next = (wbin_next >> 1) ^ wbin_next;

    // FIFO full detection
    assign wfull_val =
        (wgray_next == {~wq2_rptr[ASIZE:ASIZE-1],
                         wq2_rptr[ASIZE-2:0]});

    // Sequential logic
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin  <= 0;
            wptr  <= 0;
            wfull <= 1'b0;
        end
        else begin
            wbin  <= wbin_next;
            wptr  <= wgray_next;
            wfull <= wfull_val;
        end
    end

endmodule
