`timescale 1ns / 1ps
// ============================================================================
// Testbench   : tb_digital_controller
// Project     : Swynex Technologies VLSI Design Internship (Task 03: Simulate testbench)
// DUT         : digital_controller.v (reused unchanged from Task 02)
// Description : Modular self-checking Verilog-2001 testbench featuring an
//               independent 4-state golden reference model, reusable drive/check
//               tasks, and a scoreboard covering 28 checks:
//                 1. Exhaustive 16-row sweep (Input/practice-data.csv: T01-T16)
//                 2. Required validation cases (VAL-T01 to VAL-T03)
//                 3. Sequential transition, 4-state X-masking, recovery, and
//                    mid-cycle stability corner cases (SYN-T04 to SYN-T11B)
// Notes       : Simulation-only constructs remain strictly inside this file.
// ============================================================================

module tb_digital_controller;

    reg  clk;
    reg  reset;
    reg  enable;
    reg  input_a;
    reg  input_b;
    wire out;

    // Scoreboard counters
    integer i;
    integer total_checks;
    integer pass_count;
    integer fail_count;
    integer neg_caught;
    integer practice_pass;
    integer val_pass;
    integer corner_pass;

    // Instantiate Device Under Test (unchanged Task 02 RTL)
    digital_controller dut (
        .clk     (clk),
        .reset   (reset),
        .enable  (enable),
        .input_a (input_a),
        .input_b (input_b),
        .out     (out)
    );

    // 10 ns clock period (100 MHz synthetic clock assumption)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ------------------------------------------------------------------------
    // Independent 4-state Golden Reference Model
    // ------------------------------------------------------------------------
    function golden_model;
        input r;
        input e;
        input a;
        input b;
        begin
            if (r === 1'b1)
                golden_model = 1'b0;
            else if (e === 1'b0)
                golden_model = 1'b0;
            else
                golden_model = a & b;
        end
    endfunction

    // ------------------------------------------------------------------------
    // Shared Scoreboard Checker
    // group_id: 2'd0 = Practice | 2'd1 = Validation | 2'd2 = Corner cases
    // ------------------------------------------------------------------------
    task check_result;
        input [8*16-1:0] tag;
        input integer    p_idx;
        input [1:0]      group_id;
        input            exp_val;
        input            gold_val;
        input            is_neg;
        begin
            total_checks = total_checks + 1;
            if (!is_neg) begin
                if ((out === gold_val) && (out === exp_val)) begin
                    pass_count = pass_count + 1;
                    if (group_id == 2'd0)      practice_pass = practice_pass + 1;
                    else if (group_id == 2'd1) val_pass      = val_pass + 1;
                    else                       corner_pass   = corner_pass + 1;

                    if (p_idx > 0)
                        $display("[PRACTICE-T%02d] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | PASS",
                                 p_idx, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                    else
                        $display("[%0s] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | PASS",
                                 tag, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                end else begin
                    fail_count = fail_count + 1;
                    if (p_idx > 0)
                        $display("[PRACTICE-T%02d] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | FAIL",
                                 p_idx, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                    else
                        $display("[%0s] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | FAIL",
                                 tag, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                end
            end else begin
                // Negative test: DUT must match golden model AND disagree with bogus exp_val
                if ((out === gold_val) && (out !== exp_val)) begin
                    neg_caught = neg_caught + 1;
                    $display("[%0s] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | MISMATCH flagged (negative test PASS)",
                             tag, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                end else begin
                    fail_count = fail_count + 1;
                    $display("[%0s] time=%0t rst=%b en=%b a=%b b=%b | gold=%b exp=%b out=%b | FAIL (negative test missed)",
                             tag, $time, reset, enable, input_a, input_b, gold_val, exp_val, out);
                end
            end
        end
    endtask

    // ------------------------------------------------------------------------
    // Reusable Race-Free Stimulus Driver (drive negedge, check posedge + 1ns)
    // ------------------------------------------------------------------------
    task drive_and_check;
        input [8*16-1:0] tag;
        input integer    p_idx;
        input [1:0]      group_id;
        input            r;
        input            e;
        input            a;
        input            b;
        input            exp_val;
        input            is_neg;
        reg              gold_val;
        begin
            @(negedge clk);
            reset    = r;
            enable   = e;
            input_a  = a;
            input_b  = b;
            gold_val = golden_model(r, e, a, b);
            @(posedge clk);
            #1;
            check_result(tag, p_idx, group_id, exp_val, gold_val, is_neg);
        end
    endtask

    // ------------------------------------------------------------------------
    // Main Verification Sequence
    // ------------------------------------------------------------------------
    initial begin
        $timeformat(-9, 0, "ns", 1);

        // Portable VCD dump (works in Vivado XSim and Icarus Verilog / GTKWave)
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_digital_controller);

        // Initialize signals and scoreboard
        reset         = 1'b0;
        enable        = 1'b0;
        input_a       = 1'b0;
        input_b       = 1'b0;
        total_checks  = 0;
        pass_count    = 0;
        fail_count    = 0;
        neg_caught    = 0;
        practice_pass = 0;
        val_pass      = 0;
        corner_pass   = 0;

        $display("============================================================================");
        $display("Task 03: Simulate testbench - digital_controller Scoreboard Log");
        $display("============================================================================");

        // 1. Exhaustive 16-row sweep matching Input/practice-data.csv (16ns-166ns)
        for (i = 0; i < 16; i = i + 1) begin
            drive_and_check("PRACTICE", i + 1, 2'd0,
                            i[3], i[2], i[1], i[0],
                            (~i[3]) & i[2] & i[1] & i[0], 1'b0);
        end

        // 2. Required validation cases (176ns-196ns)
        drive_and_check("VAL-T01", 0, 2'd1, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0); // Normal active (T08)
        drive_and_check("VAL-T02", 0, 2'd1, 1'b0, 1'b1, 1'bx, 1'b1, 1'bx, 1'b0); // Missing input_a (SYN-T02)
        drive_and_check("VAL-T03", 0, 2'd1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1); // Constraint violation (SYN-T03)

        // 3. Sequential transition, 4-state X-masking, and recovery (206ns-266ns)
        drive_and_check("SYN-T04", 0, 2'd2, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0); // Prime out=1
        drive_and_check("SYN-T05", 0, 2'd2, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0); // Reset preemption (1 -> 0)
        drive_and_check("SYN-T06", 0, 2'd2, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0); // Prime out=1
        drive_and_check("SYN-T07", 0, 2'd2, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0); // Disable preemption (1 -> 0)
        drive_and_check("SYN-T08", 0, 2'd2, 1'b0, 1'b1, 1'bx, 1'b0, 1'b0, 1'b0); // X-masking (x & 0 = 0)
        drive_and_check("SYN-T09", 0, 2'd2, 1'b1, 1'b1, 1'bx, 1'b1, 1'b0, 1'b0); // Reset overrides x -> 0
        drive_and_check("SYN-T10", 0, 2'd2, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0); // Clean recovery -> 1

        // 4. Mid-cycle stability check proving registered synchronous behavior
        //    SYN-T10 finishes at 266ns with out=1. Toggle input_a=0 at 267ns.
        //    Check at 269ns (before posedge clk at 275ns): out MUST still hold 1.
        #1;
        input_a = 1'b0;
        #2;
        check_result("SYN-T11A", 0, 2'd2, 1'b1, 1'b1, 1'b0);

        //    Wait for posedge clk at 275ns, check at 276ns: out MUST update to 0.
        @(posedge clk);
        #1;
        check_result("SYN-T11B", 0, 2'd2, 1'b0, golden_model(reset, enable, input_a, input_b), 1'b0);

        // 5. Scoreboard summary & finish (286ns)
        #10;
        $display("----------------------------------------------------------------------------");
        $display("SUMMARY: Total=%0d | Practice=%0d/16 PASS | VAL-T01..T02=%0d/2 PASS | VAL-T03 neg_caught=%0d/1 | Corners=%0d/9 PASS | FAIL=%0d",
                 total_checks, practice_pass, val_pass, neg_caught, corner_pass, fail_count);
        $display("Simulation finished at time=%0t", $time);
        $display("============================================================================");
        $finish;
    end

endmodule