`timescale 1ns/1ps
module sync_w2r (
    input wire rclk,
    input wire rrst_n,
    input wire [3:0] wptr,
    output reg [3:0] rq2_wptr
);

    reg [3:0] rq1_wptr;

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rq1_wptr <= 4'b0000;
            rq2_wptr <= 4'b0000;
        end
        else begin
            rq1_wptr <= wptr;
            rq2_wptr <= rq1_wptr;
        end
    end

endmodule
