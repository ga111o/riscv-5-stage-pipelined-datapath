`timescale 1ns/1ps

// Testbench for the single-cycle datapath.
// - Generates clk and reset_n (active-low).
// - Releases reset so that the datapath starts executing sort.bin.
// - Waits long enough for the sorting program to finish, then prints the
//   contents of the data memory and a few key register values so we can
//   verify the result by inspecting the simulation log.
module tb_datapath;

    reg clk;
    reg reset_n;

    // Device under test
    datapath dut (
        .clk     (clk),
        .reset_n (reset_n)
    );

    // 10 ns clock period (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Reset + simulation control
    integer i;
    initial begin
        reset_n = 1'b0;
        #12;
        reset_n = 1'b1;

        // Run long enough for the sorting program to finish.
        // The program contains nested loops over 5 elements, so ~2000 cycles
        // (20000 ns) is plenty.
        #20000;

        $display("===== Final data memory (sorted array) =====");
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

    // Per-cycle trace: only print on positive clock edges after reset so we
    // can see PC progression and key write events when debugging.
    always @(posedge clk) begin
        if (reset_n) begin
            $display("t=%0t  PC=0x%08h  instr=0x%08h  opcode=0x%02h  ALUop=0x%01h  alu_out=0x%08h  Z=%b  Branch=%b  MemR=%b  MemW=%b  RegW=%b  rd=%0d  wb=0x%08h",
                     $time, dut.PC, dut.instruction, dut.opcode, dut.ALU_opcode,
                     dut.alu_out, dut.alu_Z, dut.Branch, dut.MemRead, dut.MemWrite,
                     dut.RegWrite, dut.rd, dut.wb_data);
        end
    end

    // Waveform dump for GTKWave.
    //   gtkwave waveform.vcd datapath.gtkw   (curated, grouped view)
    //   gtkwave waveform.vcd                 (raw: expand tb_datapath > dut)
    integer k;
    initial begin
        $dumpfile("waveform.vcd");
        // Dump the whole hierarchy: PC, instruction, decoded fields, control
        // signals, ALU, and all datapath wires.
        $dumpvars(0, tb_datapath);

        // $dumpvars does NOT capture memory arrays, so add them explicitly.
        // This makes the sorted array (data memory) and register write-backs
        // observable directly in the waveform, as required for verification,
        // instead of only in the end-of-run text log.
        for (k = 0; k < 8; k = k + 1)
            $dumpvars(0, dut.u_dmem.mem[k]);   // sorted array lives here
        for (k = 0; k < 16; k = k + 1)
            $dumpvars(0, dut.u_rf.regs[k]);    // register file write-backs
    end

endmodule
