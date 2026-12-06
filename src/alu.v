module ALU (
    input wire [3:0]      alu_op,
    input wire [15:0]       val1,
    input wire [15:0]       val2,
    input wire [3:0]  curr_flags,

    output reg [15:0]     result,
    output reg [3:0]   next_flags
);


always @(*) begin
    case (alu_op)
        ALU_ADD: begin
            {next_flags[FLAG_C], result} = {1'b0, val1} + {1'b0, val2};
        end

        ALU_ADC: begin
            {next_flags[FLAG_C], result} = {1'b0, val1} + {1'b0, val2} + curr_flag_c;
        end

        ALU_SUB: begin
            result = val1 + ~val2 + 1;
        end

        ALU_CMP: begin

        end

        ALU_AND: begin

        end

        ALU_OR: begin

        end

        ALU_XOR: begin

        end

        ALU_NOT: begin

        end

        ALU_SHL: begin

        end

        ALU_SHR: begin

        end

        ALU_ASR: begin

        end

    endcase


end


endmodule