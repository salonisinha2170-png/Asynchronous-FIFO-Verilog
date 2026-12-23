`include "fifo_mem.v"
`include "sync_r2w.v"
`include "sync_w2r.v"
`include "wptr_full.v"
`include "rptr_empty.v"
`timescale 1ns/1ps

module async_fifo #(
    parameter DSIZE = 8,
    parameter ASIZE = 3
)(
    input wire wclk,
    input wire rclk,
    input wire wrst_n,
    input wire rrst_n,

    input wire winc,
    input wire rinc,

    input wire [DSIZE-1:0] wdata,

    output wire [DSIZE-1:0] rdata,
    output wire wfull,
    output wire rempty
);

    // Internal pointers
    wire [ASIZE:0] wbin;
    wire [ASIZE:0] wptr;

    wire [ASIZE:0] rbin;
    wire [ASIZE:0] rptr;

    // Synchronized pointers
    wire [ASIZE:0] wq2_rptr;
    wire [ASIZE:0] rq2_wptr;

    // Memory addresses
    wire [ASIZE-1:0] waddr;
    wire [ASIZE-1:0] raddr;

    assign waddr = wbin[ASIZE-1:0];
    assign raddr = rbin[ASIZE-1:0];

    // 1. Write pointer and Full detection
    wptr_full #(ASIZE) write_pointer (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .winc(winc),
        .wq2_rptr(wq2_rptr),
        .wbin(wbin),
        .wptr(wptr),
        .wfull(wfull)
    );

    // 2. Read pointer and Empty detection
    rptr_empty #(ASIZE) read_pointer (
        .rclk(rclk),
        .rrst_n(rrst_n),
        .rinc(rinc),
        .rq2_wptr(rq2_wptr),
        .rbin(rbin),
        .rptr(rptr),
        .rempty(rempty)
    );

    // 3. Read-to-Write synchronizer
    sync_r2w read_sync (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .rptr(rptr),
        .wq2_rptr(wq2_rptr)
    );

    // 4. Write-to-Read synchronizer
    sync_w2r write_sync (
        .rclk(rclk),
        .rrst_n(rrst_n),
        .wptr(wptr),
        .rq2_wptr(rq2_wptr)
    );

    // 5. FIFO memory
    fifo_mem #(DSIZE, ASIZE) memory (
        .wclk(wclk),
        .wclken(winc),
        .wfull(wfull),
        .waddr(waddr),
        .wdata(wdata),

        .rclk(rclk),
        .rclken(rinc),
        .rempty(rempty),
        .raddr(raddr),
        .rdata(rdata)
    );

endmodule
