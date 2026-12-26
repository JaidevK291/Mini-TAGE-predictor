`timescale 1ns / 1ps

module tage_predictor_tb;
    reg clk, rst, lookup_en, update_en;
    reg [7:0] pc;
    reg actual_outcome;
    wire prediction;
    wire [1:0] provider;
    integer correct, total, mispredictions;
    integer seed;
    integer bias_taken;

    tage_predictor DUT (
        .clk(clk), .rst(rst), .lookup_en(lookup_en), .pc(pc),
        .update_en(update_en), .actual_outcome(actual_outcome),
        .prediction(prediction), .provider(provider)
    );

    always #5 clk = ~clk;

    task reset_predictor;
        begin
            @(negedge clk);
            rst = 1'b1;
            lookup_en = 1'b0;
            update_en = 1'b0;
            repeat (2) @(negedge clk);
            rst = 1'b0;
        end
    endtask

    // One outstanding prediction: sample, save context, then resolve it.
    task transact;
        input [7:0] branch_pc;
        input branch_outcome;
        begin
            @(negedge clk);
            pc = branch_pc;
            actual_outcome = branch_outcome;
            lookup_en = 1'b1;
            #1;
            total = total + 1;
            if (prediction == branch_outcome)
                correct = correct + 1;
            else
                mispredictions = mispredictions + 1;
            $display("PC=%02h pred=%b actual=%b provider=%0d", branch_pc,
                     prediction, branch_outcome, provider);
            @(posedge clk); // predictor captures PC/history/provider context
            @(negedge clk);
            lookup_en = 1'b0;
            update_en = 1'b1;
            @(posedge clk); // train using the saved context
            @(negedge clk);
            update_en = 1'b0;
        end
    endtask

    task begin_case;
        begin
            correct = 0;
            total = 0;
            mispredictions = 0;
        end
    endtask

    task report_case;
        input [8*32-1:0] label_text;
        begin
            $display("\n%s: total=%0d correct=%0d mispredictions=%0d accuracy=%0d%%",
                     label_text, total, correct, mispredictions,
                     (total == 0) ? 0 : (correct * 100) / total);
        end
    endtask

    integer i;
    reg outcome;
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        lookup_en = 1'b0;
        update_en = 1'b0;
        pc = 8'h00;
        actual_outcome = 1'b0;
        seed = 32'h13579bdf;
        repeat (2) @(negedge clk);
        rst = 1'b0;

        begin_case;
        for (i = 0; i < 64; i = i + 1) transact(8'h20, 1'b1);
        report_case("Always taken");

        reset_predictor;
        begin_case;
        for (i = 0; i < 64; i = i + 1) transact(8'h24, 1'b0);
        report_case("Always not taken");

        reset_predictor;
        begin_case;
        for (i = 0; i < 64; i = i + 1) transact(8'h28, i[0]);
        report_case("Alternating outcomes");

        reset_predictor;
        begin_case;
        for (i = 0; i < 128; i = i + 1)
            transact(8'h30, ((i % 8) != 7));
        report_case("Repeated loop (128 iterations)");

        reset_predictor;
        begin_case;
        // Longer run shows steady-state loop accuracy after warm-up.
        for (i = 0; i < 1024; i = i + 1)
            transact(8'h30, ((i % 8) != 7));
        report_case("Repeated loop steady state (1024 iterations)");

        reset_predictor;
        begin_case;
        for (i = 0; i < 128; i = i + 1) begin
            case (i % 4)
                0: begin pc = 8'h40; outcome = 1'b1; end
                1: begin pc = 8'h44; outcome = 1'b0; end
                2: begin pc = 8'h48; outcome = 1'b1; end
                default: begin pc = 8'h4c; outcome = 1'b0; end
            endcase
            transact(pc, outcome);
        end
        report_case("Multiple branch addresses");

        reset_predictor;
        begin_case;
        // Unbiased random is intentionally not predictable from past history.
        for (i = 0; i < 1024; i = i + 1) begin
            outcome = $random(seed) & 1;
            transact(8'h60, outcome);
        end
        report_case("Random outcomes");

        reset_predictor;
        begin_case;
        // A biased random stream is still noisy, but has a learnable 75/25 bias.
        bias_taken = 0;
        for (i = 0; i < 512; i = i + 1) begin
            outcome = (($random(seed) & 3) != 0);
            if (outcome) bias_taken = bias_taken + 1;
            transact(8'h64, outcome);
        end
        report_case("Biased random (75% taken)");
        $display("Biased stream taken outcomes=%0d/512", bias_taken);

        $finish;
    end
endmodule
