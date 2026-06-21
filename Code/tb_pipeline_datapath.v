`timescale 1ns/1ps

// Testbench for the 5-stage pipelined datapath.
//   * 10 ns clock, active-low reset.
//   * Runs sort.bin / data.hex by default; compile with -DHAZARD to run
//     hazard_test.bin / hazard_data.hex (Instruction_memory and Data_memory
//     switch their $readmem targets on the same define).
//   * Prints final data memory + register file, traces PC and the stall/flush
//     signals, and dumps waveform.vcd (memory + regs added explicitly because
//     $dumpvars does not capture array contents).
module tb_pipeline_datapath;

    reg clk;
    reg reset_n;

    Pipeline_datapath dut (
        .clk     (clk),
        .reset_n (reset_n)
    );

    // 10 ns clock period (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer i;
    initial begin
        reset_n = 1'b0;
        #12;
        reset_n = 1'b1;

`ifdef HAZARD
        // 17-instruction hazard program ends in a self-branch; a few hundred ns
        // is plenty for the pipeline to drain and the stores to commit.
        #1000;
        $display("===== HAZARD TEST =====");
`else
        // The sorting program nests loops over 5 elements; give it the same
        // generous budget the single-cycle reference used, plus pipeline slack.
        #40000;
        $display("===== SORT TEST =====");
`endif

        $display("===== Final data memory =====");
        for (i = 0; i < 8; i = i + 1) begin
            $display("  dmem[%0d] (addr 0x%02h) = 0x%08h (%0d)",
                     i, i*4, dut.u_dmem.mem[i], dut.u_dmem.mem[i]);
        end

        $display("===== Selected register file contents =====");
        for (i = 0; i < 16; i = i + 1) begin
            $display("  x%0d = 0x%08h (%0d)",
                     i, dut.u_rf.regs[i], dut.u_rf.regs[i]);
        end

        $display("===== Final PC = 0x%08h =====", dut.PC);
        $finish;
    end

    // Per-cycle trace: PC progression plus the hazard-control signals so stalls
    // and flushes are directly observable in the log.
    always @(posedge clk) begin
        if (reset_n) begin
            $display("t=%0t PC=0x%08h IFIDinstr=0x%08h | PCWrite=%b IF_IDWrite=%b IF_ID_Flush=%b ID_EX_Flush=%b BranchTaken=%b | FwdA=%b FwdB=%b",
                     $time, dut.PC, dut.ifid_instr,
                     dut.PCWrite, dut.IF_IDWrite, dut.IF_ID_Flush,
                     dut.ID_EX_Flush, dut.BranchTaken,
                     dut.ForwardA, dut.ForwardB);
        end
    end

    // Waveform dump for GTKWave.
    integer k;
    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_pipeline_datapath);

        // $dumpvars does not capture memory arrays; add them explicitly so the
        // sorted array and register write-backs are observable in the wave view.
        for (k = 0; k < 8; k = k + 1)
            $dumpvars(0, dut.u_dmem.mem[k]);
        for (k = 0; k < 16; k = k + 1)
            $dumpvars(0, dut.u_rf.regs[k]);
    end

endmodule
