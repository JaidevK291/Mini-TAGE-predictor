// Highest-history hit is provider. A provider with zero usefulness may defer
// to the next shorter matching table (or the base predictor).
module tage_selector (
    input wire base_prediction,
    input wire hit_1, input wire prediction_1, input wire [1:0] useful_1,
    input wire strong_1,
    input wire hit_2, input wire prediction_2, input wire [1:0] useful_2,
    input wire strong_2,
    input wire hit_3, input wire prediction_3, input wire [1:0] useful_3,
    input wire strong_3,
    output reg prediction,
    output reg provider_prediction,
    output reg alternate_prediction,
    output reg [1:0] provider,
    output reg [1:0] alternate_provider
);
    reg [1:0] provider_usefulness;
    reg provider_is_strong;
    always @(*) begin
        prediction = base_prediction;
        provider_prediction = base_prediction;
        alternate_prediction = base_prediction;
        provider = 2'b00;
        alternate_provider = 2'b00;
        provider_usefulness = 2'b00;
        provider_is_strong = 1'b1;

        if (hit_1) begin
            alternate_prediction = prediction_1;
            alternate_provider = 2'b01;
        end
        if (hit_2) begin
            alternate_prediction = prediction_2;
            alternate_provider = 2'b10;
        end
        if (hit_3) begin
            alternate_prediction = prediction_3;
            alternate_provider = 2'b11;
        end

        if (hit_3) begin
            provider = 2'b11;
            prediction = prediction_3;
            provider_prediction = prediction_3;
            provider_usefulness = useful_3;
            provider_is_strong = strong_3;
            if (hit_2) begin
                alternate_prediction = prediction_2;
                alternate_provider = 2'b10;
            end else if (hit_1) begin
                alternate_prediction = prediction_1;
                alternate_provider = 2'b01;
            end else begin
                alternate_prediction = base_prediction;
                alternate_provider = 2'b00;
            end
        end else if (hit_2) begin
            provider = 2'b10;
            prediction = prediction_2;
            provider_prediction = prediction_2;
            provider_usefulness = useful_2;
            provider_is_strong = strong_2;
            if (hit_1) begin
                alternate_prediction = prediction_1;
                alternate_provider = 2'b01;
            end else begin
                alternate_prediction = base_prediction;
                alternate_provider = 2'b00;
            end
        end else if (hit_1) begin
            provider = 2'b01;
            prediction = prediction_1;
            provider_prediction = prediction_1;
            provider_usefulness = useful_1;
            provider_is_strong = strong_1;
            alternate_prediction = base_prediction;
            alternate_provider = 2'b00;
        end

        // An unproven tagged entry uses its alternate until it gains utility.
        // Require repeated wins before a tagged prediction can override its
        // alternate. This filters isolated noisy history matches.
        if ((provider != 2'b00) &&
            ((provider_usefulness != 2'b11) || !provider_is_strong))
            prediction = alternate_prediction;
    end
endmodule
