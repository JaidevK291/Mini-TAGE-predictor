module base_predictor (
    input wire clk,
    input wire rst,
    input wire [3:0] lookup_index,
    input wire update_en,
    input wire [3:0] update_index,
    input wire actual_outcome,
    output wire prediction
);
    reg [1:0] counter [0:15];
    integer i;

    assign prediction = counter[lookup_index][1];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1)
                counter[i] <= 2'b01;
        end else if (update_en) begin
            if (actual_outcome) begin
                if (counter[update_index] != 2'b11)
                    counter[update_index] <= counter[update_index] + 1'b1;
            end else begin
                if (counter[update_index] != 2'b00)
                    counter[update_index] <= counter[update_index] - 1'b1;
            end
        end
    end
endmodule
