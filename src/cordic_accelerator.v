module cordic_accelerator (
    //operands and outputs
    input wire         clk,
    input wire       rst_n,
    input wire   cordic_en,

    input wire [15:0] VAL1,
    input wire [15:0] VAL2,
    input wire [15:0] VAL3,

    output reg [15:0] OUT_A,
    output reg [15:0] OUT_B,

    //flags
    input wire         cordic_linear,
    input wire         cordic_vector,
    input wire        cordic_scale_k,
    input wire [1:0]    cordic_x_sel,
    input wire [1:0]    cordic_y_sel,
    input wire [1:0]    cordic_z_sel,
    input wire [1:0] cordic_res1_sel,
    input wire [1:0] cordic_res2_sel,

    output reg            cordic_rdy,
    output reg            cordic_out,
);
//welcome to states brother
reg [1:0] state;

localparam IDLE    = 1'b0,
           EXECUTE = 1'b1;

//general purpose registers
reg signed [19:0] OP_A, OP_B, OP_C; //to calculate and stuff
reg [4:0] counter; //for 32 total iterations, usually 16 tho


always @(posedge clk) begin
    if (!rst_n) begin
        //reset 
    end
    case (state)
        IDLE: begin
            //do nothing
            if (cordic_en == 1'b1) begin
                
            end

        end



    endcase


end


endmodule