// 32-entry table indices and 6-bit tags. The independent mixes retain more
// history information than the original 4-bit folded index/tag pair.
module tage_index (
    input wire [7:0] pc,
    input wire [7:0] history,
    output wire [4:0] index_1,
    output wire [4:0] index_2,
    output wire [4:0] index_3,
    output wire [5:0] tag_1,
    output wire [5:0] tag_2,
    output wire [5:0] tag_3
);
    // Shortest history: two bits.
    assign index_1 = pc[4:0] ^ {3'b000, history[1:0]};
    assign tag_1 = {pc[7:5], pc[1:0], 1'b0} ^ {4'b0000, history[1:0]};

    // Medium history: four bits, spread across the index and tag.
    assign index_2 = pc[4:0] ^ {1'b0, history[3:0]};
    assign tag_2 = {pc[7:5], pc[2:0]} ^ {2'b00, history[3:0]};

    // Long history: all eight bits participate in both hashes.
    assign index_3 = pc[4:0] ^ history[4:0] ^ {history[7:5], 2'b00};
    assign tag_3 = {pc[7:5], pc[2:0]} ^ {history[5:0]} ^
                   {history[7:6], history[3:2]};
endmodule
