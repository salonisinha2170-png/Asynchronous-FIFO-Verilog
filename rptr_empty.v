`timescale 1ns/1ps

module rptr_empty #(parameter ASIZE = 3) (
    input wire rclk,
    input wire rrst_n,
    input wire rinc,
    input wire [ASIZE:0] rq2_wptr,

    output reg [ASIZE:0] rbin,
    output reg [ASIZE:0] rptr,
    output reg rempty
);

    wire [ASIZE:0] rbin_next;
    wire [ASIZE:0] rgray_next;
    wire rempty_val;

    assign rbin_next = rbin + (rinc & ~rempty);

    assign rgray_next = (rbin_next >> 1) ^ rbin_next;

    assign rempty_val = (rgray_next == rq2_wptr);

    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rbin <= 0;
            rptr <= 0;
            rempty <= 1'b1;
        end
        else begin
            rbin <= rbin_next;
            rptr <= rgray_next;
            rempty <= rempty_val;
        end
    end

endmodule
