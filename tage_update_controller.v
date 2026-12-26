// Per-branch training policy. Allocation is attempted in only the first
// longer-history table; the table itself refuses to evict a useful entry.
module tage_update_controller (
    input wire update_en,
    input wire actual_outcome,
    input wire final_prediction,
    input wire provider_prediction,
    input wire alternate_prediction,
    input wire [1:0] provider,
    input wire [1:0] alternate_provider,
    input wire replaceable_1,
    input wire replaceable_2,
    input wire replaceable_3,
    output reg base_update,
    output reg update_provider,
    output reg useful_update_en,
    output reg useful_inc,
    output reg allocate_1,
    output reg allocate_2,
    output reg allocate_3
);
    always @(*) begin
        base_update = 1'b0;
        update_provider = 1'b0;
        useful_update_en = 1'b0;
        useful_inc = 1'b0;
        allocate_1 = 1'b0;
        allocate_2 = 1'b0;
        allocate_3 = 1'b0;

        if (update_en) begin
            // Keep the base predictor trained as a reliable fallback.
            base_update = 1'b1;
            update_provider = (provider != 2'b00);

            // Compare the tagged provider's raw vote with its alternate.
            if ((provider != 2'b00) && (provider != alternate_provider) &&
                (provider_prediction != alternate_prediction)) begin
                useful_update_en = 1'b1;
                useful_inc = (provider_prediction == actual_outcome);
            end

            if (final_prediction != actual_outcome) begin
                case (provider)
                    2'b00: begin
                        if (replaceable_1) allocate_1 = 1'b1;
                        else if (replaceable_2) allocate_2 = 1'b1;
                        else if (replaceable_3) allocate_3 = 1'b1;
                    end
                    2'b01: begin
                        if (replaceable_2) allocate_2 = 1'b1;
                        else if (replaceable_3) allocate_3 = 1'b1;
                    end
                    2'b10: if (replaceable_3) allocate_3 = 1'b1;
                    default: begin end
                endcase
            end
        end
    end
endmodule
