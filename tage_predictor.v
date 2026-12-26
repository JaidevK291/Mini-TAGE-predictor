// Educational Mini-TAGE. One prediction may be outstanding at a time:
// assert lookup_en for a branch, then update_en with its outcome. The PC and
// GHR used by that lookup are saved and reused for all update operations.
module tage_predictor (
    input wire clk,
    input wire rst,
    input wire lookup_en,
    input wire [7:0] pc,
    input wire update_en,
    input wire actual_outcome,
    output wire prediction,
    output wire [1:0] provider
);
    wire [7:0] history;
    wire [4:0] index_1, index_2, index_3;
    wire [5:0] tag_1, tag_2, tag_3;
    reg [7:0] saved_pc;
    reg [7:0] saved_history;
    reg saved_prediction;
    reg saved_provider_prediction;
    reg saved_alternate_prediction;
    reg [1:0] saved_provider;
    reg [1:0] saved_alternate_provider;

    wire [4:0] update_index_1, update_index_2, update_index_3;
    wire [5:0] update_tag_1, update_tag_2, update_tag_3;
    wire base_prediction;
    wire hit_1, hit_2, hit_3;
    wire prediction_1, prediction_2, prediction_3;
    wire [1:0] useful_1, useful_2, useful_3;
    wire strong_1, strong_2, strong_3;
    wire replaceable_1, replaceable_2, replaceable_3;
    wire alternate_prediction;
    wire provider_prediction;
    wire [1:0] alternate_provider;
    wire base_update, update_provider;
    wire useful_update_en, useful_inc;
    wire allocate_1, allocate_2, allocate_3;

    global_history GHR (
        .clk(clk), .rst(rst), .update_en(update_en),
        .actual_outcome(actual_outcome), .history(history)
    );

    tage_index LOOKUP_INDEX (
        .pc(pc), .history(history),
        .index_1(index_1), .index_2(index_2), .index_3(index_3),
        .tag_1(tag_1), .tag_2(tag_2), .tag_3(tag_3)
    );

    tage_index UPDATE_INDEX (
        .pc(saved_pc), .history(saved_history),
        .index_1(update_index_1), .index_2(update_index_2), .index_3(update_index_3),
        .tag_1(update_tag_1), .tag_2(update_tag_2), .tag_3(update_tag_3)
    );

    base_predictor BASE (
        .clk(clk), .rst(rst), .lookup_index(pc[3:0]),
        .update_en(base_update), .update_index(saved_pc[3:0]),
        .actual_outcome(actual_outcome), .prediction(base_prediction)
    );

    tagged_table TABLE_1 (
        .clk(clk), .rst(rst), .lookup_index(index_1), .lookup_tag(tag_1),
        .hit(hit_1), .prediction(prediction_1), .usefulness(useful_1),
        .provider_strong(strong_1),
        .update_replaceable(replaceable_1),
        .update_en(update_provider && saved_provider == 2'b01),
        .update_index(update_index_1), .update_tag(update_tag_1),
        .actual_outcome(actual_outcome), .allocate_en(allocate_1),
        .useful_update_en(useful_update_en && saved_provider == 2'b01),
        .useful_inc(useful_inc)
    );

    tagged_table TABLE_2 (
        .clk(clk), .rst(rst), .lookup_index(index_2), .lookup_tag(tag_2),
        .hit(hit_2), .prediction(prediction_2), .usefulness(useful_2),
        .provider_strong(strong_2),
        .update_replaceable(replaceable_2),
        .update_en(update_provider && saved_provider == 2'b10),
        .update_index(update_index_2), .update_tag(update_tag_2),
        .actual_outcome(actual_outcome), .allocate_en(allocate_2),
        .useful_update_en(useful_update_en && saved_provider == 2'b10),
        .useful_inc(useful_inc)
    );

    tagged_table TABLE_3 (
        .clk(clk), .rst(rst), .lookup_index(index_3), .lookup_tag(tag_3),
        .hit(hit_3), .prediction(prediction_3), .usefulness(useful_3),
        .provider_strong(strong_3),
        .update_replaceable(replaceable_3),
        .update_en(update_provider && saved_provider == 2'b11),
        .update_index(update_index_3), .update_tag(update_tag_3),
        .actual_outcome(actual_outcome), .allocate_en(allocate_3),
        .useful_update_en(useful_update_en && saved_provider == 2'b11),
        .useful_inc(useful_inc)
    );

    tage_selector SELECTOR (
        .base_prediction(base_prediction),
        .hit_1(hit_1), .prediction_1(prediction_1), .useful_1(useful_1), .strong_1(strong_1),
        .hit_2(hit_2), .prediction_2(prediction_2), .useful_2(useful_2), .strong_2(strong_2),
        .hit_3(hit_3), .prediction_3(prediction_3), .useful_3(useful_3), .strong_3(strong_3),
        .prediction(prediction), .provider_prediction(provider_prediction),
        .alternate_prediction(alternate_prediction), .provider(provider),
        .alternate_provider(alternate_provider)
    );

    tage_update_controller UPDATE_CONTROL (
        .update_en(update_en), .actual_outcome(actual_outcome),
        .final_prediction(saved_prediction),
        .provider_prediction(saved_provider_prediction),
        .alternate_prediction(saved_alternate_prediction),
        .provider(saved_provider), .alternate_provider(saved_alternate_provider),
        .replaceable_1(replaceable_1), .replaceable_2(replaceable_2),
        .replaceable_3(replaceable_3),
        .base_update(base_update), .update_provider(update_provider),
        .useful_update_en(useful_update_en), .useful_inc(useful_inc),
        .allocate_1(allocate_1), .allocate_2(allocate_2), .allocate_3(allocate_3)
    );

    always @(posedge clk) begin
        if (rst) begin
            saved_pc <= 8'b0;
            saved_history <= 8'b0;
            saved_prediction <= 1'b0;
            saved_provider_prediction <= 1'b0;
            saved_alternate_prediction <= 1'b0;
            saved_provider <= 2'b00;
            saved_alternate_provider <= 2'b00;
        end else if (lookup_en) begin
            saved_pc <= pc;
            saved_history <= history;
            saved_prediction <= prediction;
            saved_provider_prediction <= provider_prediction;
            saved_alternate_prediction <= alternate_prediction;
            saved_provider <= provider;
            saved_alternate_provider <= alternate_provider;
        end
    end
endmodule
