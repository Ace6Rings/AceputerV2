module ALU (
    input wire [3:0]      alu_op,
    input wire [15:0]       val1,
    input wire [15:0]       val2,
    input wire       curr_flag_c,

    output reg [15:0]     result,
    output reg       next_flag_c,
);


always @(*) begin
    case (alu_op)
        ALU_ADD: begin

        end

        

    endcase


end


endmodule