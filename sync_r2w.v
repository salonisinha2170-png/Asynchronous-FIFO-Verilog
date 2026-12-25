`timescale 1ns/1ps
module sync_r2w (
    input wire wclk,
    input wire wrst_n,
    input wire [3:0] rptr,
    output reg [3:0] wq2_rptr
);

    reg [3:0] wq1_rptr;

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wq1_rptr <= 4'b0000;
            wq2_rptr <= 4'b0000;
        end
        else begin
            wq1_rptr <= rptr;
            wq2_rptr <= wq1_rptr;
        end
    end

endmodule
