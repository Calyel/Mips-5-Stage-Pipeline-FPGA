module instruction_memory #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_DEPTH  = 256
)(
    input  wire [ADDR_WIDTH-1:0] address,
    output wire [DATA_WIDTH-1:0] instruction
);

    localparam INDEX_WIDTH = $clog2(MEM_DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_DEPTH; i = i + 1)
            mem[i] = {DATA_WIDTH{1'b0}};

        // Programa de validação do monociclo com desvio incondicional Jump (j):
        // PC = 0x00 (word 0): addi $t1, $zero, 15  -> 0x2009000F (ou add $t1, $zero, $zero -> 0x00004820)
        // Mantendo exatamente a sequência documentada na 2ª Entrega:
        // PC 0x00 (mem[0]): add $t1, $zero, $zero  -> 0x00004820
        // PC 0x04 (mem[1]): add $t2, $zero, $zero  -> 0x00005020
        // PC 0x08 (mem[2]): j 0x00000010 (word 4)  -> 0x08000004
        // PC 0x0C (mem[3]): add $t3, $t1, $t2      -> 0x012A5820 (instrução ignorada pelo jump)
        // PC 0x10 (mem[4]): add $t4, $zero, $zero  -> 0x00006020 (alvo do jump)
        mem[0] = 32'h00004820; // add $t1, $zero, $zero
        mem[1] = 32'h00005020; // add $t2, $zero, $zero
        mem[2] = 32'h08000004; // j 0x10 (word address 4)
        mem[3] = 32'h012A5820; // add $t3, $t1, $t2 (deve ser pulada)
        mem[4] = 32'h00006020; // add $t4, $zero, $zero (endereço alcançado via jump)
    end

    // Alinhamento por palavra de 32 bits (descarta os 2 LSBs do PC e limita à profundidade da memória)
    assign instruction = mem[address[INDEX_WIDTH+1:2]];

endmodule
