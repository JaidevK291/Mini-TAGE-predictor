
module global_history (
    input wire clk,
    input wire rst,

    input wire update_en,
    input wire actual_outcome,

    output reg [7:0] history
);

    always @(posedge clk) begin

        if (rst) begin
            history <= 8'b00000000;
        end

        else if (update_en) begin
            history <= {history[6:0], actual_outcome};
        end

    end

endmodule

