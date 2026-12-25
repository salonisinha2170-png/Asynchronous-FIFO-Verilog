`timescale 1ns/1ps
module fifo_mem #(
    parameter DSIZE = 8,
    parameter ASIZE = 3
)(
    input wire wclk,
    input wire wclken,
    input wire wfull,
    input wire [ASIZE-1:0] waddr,
    input wire [DSIZE-1:0] wdata,

    input wire rclk,
    input wire rclken,
    input wire rempty,
    input wire [ASIZE-1:0] raddr,

    output reg [DSIZE-1:0] rdata
);

    reg [DSIZE-1:0] mem [0:(1<<ASIZE)-1];

    // Write operation
    always @(posedge wclk) begin
        if (wclken && !wfull) begin
            mem[waddr] <= wdata;
        end
    end

    // Read operation
    always @(posedge rclk) begin
        if (rclken && !rempty) begin
            rdata <= mem[raddr];
        end
    end

endmodule
