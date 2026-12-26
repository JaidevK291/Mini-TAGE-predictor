// Small educational tagged table. Lookup is combinational; all state changes
// happen on the rising edge. Update indices/tags come from saved lookup context.
module tagged_table (
    input wire clk,
    input wire rst,
    input wire [4:0] lookup_index,
    input wire [5:0] lookup_tag,
    output wire hit,
    output wire prediction,
    output wire [1:0] usefulness,
    output wire provider_strong,
    output wire update_replaceable,
    input wire update_en,
    input wire [4:0] update_index,
    input wire [5:0] update_tag,
    input wire actual_outcome,
    input wire allocate_en,
    input wire useful_update_en,
    input wire useful_inc
);
    reg [5:0] tag [0:31];
    reg [1:0] counter [0:31];
    reg [1:0] useful [0:31];
    reg valid [0:31];
    integer i;

    assign hit = valid[lookup_index] && (tag[lookup_index] == lookup_tag);
    assign prediction = counter[lookup_index][1];
    assign usefulness = useful[lookup_index];
    assign provider_strong = (counter[lookup_index] == 2'b00) ||
                             (counter[lookup_index] == 2'b11);
    assign update_replaceable = !valid[update_index] ||
                                (useful[update_index] == 2'b00);

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                tag[i] <= 6'b000000;
                counter[i] <= 2'b01;
                useful[i] <= 2'b00;
                valid[i] <= 1'b0;
            end
        end else begin
            // Train only the table selected as provider for this prediction.
            if (update_en && valid[update_index] &&
                (tag[update_index] == update_tag)) begin
                if (actual_outcome) begin
                    if (counter[update_index] != 2'b11)
                        counter[update_index] <= counter[update_index] + 1'b1;
                end else begin
                    if (counter[update_index] != 2'b00)
                        counter[update_index] <= counter[update_index] - 1'b1;
                end

                // Usefulness saturates in both directions.
                if (useful_update_en) begin
                    if (useful_inc && useful[update_index] != 2'b11)
                        useful[update_index] <= useful[update_index] + 1'b1;
                    else if (!useful_inc && useful[update_index] != 2'b00)
                        useful[update_index] <= useful[update_index] - 1'b1;
                end
            end else if (allocate_en) begin
                // Never evict a useful entry. The controller tries one
                // candidate table at a time; an unuseful entry is replaceable.
                if (!valid[update_index] || useful[update_index] == 2'b00) begin
                    tag[update_index] <= update_tag;
                    valid[update_index] <= 1'b1;
                    useful[update_index] <= 2'b00;
                    counter[update_index] <= actual_outcome ? 2'b10 : 2'b01;
                end
            end
        end
    end
endmodule
