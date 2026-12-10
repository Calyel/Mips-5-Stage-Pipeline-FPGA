module control_unit #(
    parameter OPCODE_WIDTH = 6,
    parameter ALU_OP_WIDTH = 2
)(
    input  wire [OPCODE_WIDTH-1:0] opcode,
    output reg                     reg_dst,
    output reg                     branch,
    output reg                     branch_ne,
    output reg                     mem_read,
    output reg                     mem_to_reg,
    output reg  [ALU_OP_WIDTH-1:0] alu_op,
    output reg                     mem_write,
    output reg                     alu_src,
    output reg                     reg_write,
    output reg                     jump,
    output reg                     jal
);

    always @(*) begin
        reg_dst    = 1'b0;
        branch     = 1'b0;
        branch_ne  = 1'b0;
        mem_read   = 1'b0;
        mem_to_reg = 1'b0;
        alu_op     = {ALU_OP_WIDTH{1'b0}};
        mem_write  = 1'b0;
        alu_src    = 1'b0;
        reg_write  = 1'b0;
        jump       = 1'b0;
        jal        = 1'b0;

        case (opcode)
            6'b000000: begin // Instruções Tipo R (add, addu, sub, subu, and, or, nor, slt, sll, jr)
                reg_dst    = 1'b1;
                reg_write  = 1'b1;
                alu_op     = 2'b10;
            end
            6'b100011: begin // lw
                alu_src    = 1'b1;
                mem_to_reg = 1'b1;
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                alu_op     = 2'b00;
            end
            6'b101011: begin // sw
                alu_src    = 1'b1;
                mem_write  = 1'b1;
                alu_op     = 2'b00;
            end
            6'b000100: begin // beq (desvia se igual: Zero == 1)
                branch     = 1'b1;
                branch_ne  = 1'b0;
                alu_op     = 2'b01;
            end
            6'b000101: begin // bne (desvia se diferente: Zero == 0)
                branch     = 1'b1;
                branch_ne  = 1'b1;
                alu_op     = 2'b01;
            end
            6'b001000: begin // addi
                alu_src    = 1'b1;
                reg_write  = 1'b1;
                alu_op     = 2'b00;
            end
            6'b001001: begin // addiu
                alu_src    = 1'b1;
                reg_write  = 1'b1;
                alu_op     = 2'b00;
            end
            6'b001010: begin // slti
                alu_src    = 1'b1;
                reg_write  = 1'b1;
                alu_op     = 2'b11;
            end
            6'b000010: begin // j (Jump incondicional)
                jump       = 1'b1;
            end
            6'b000011: begin // jal (Jump and Link: $ra = PC + 4)
                jump       = 1'b1;
                jal        = 1'b1;
                reg_write  = 1'b1;
            end
            default: begin
                // Mantém sinais de controle zerados (NOP seguro)
            end
        endcase
    end

endmodule
