module instruction_memory #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_DEPTH  = 256,
    parameter INIT_SORT  = 0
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

        if (INIT_SORT != 0) begin
            // =================================================================
            // Programa Completo de Ordenação Bubble Sort (main + swap + sort)
            // Relocado para execução em hardware a partir de PC = 0x00000000
            // Convenção da especificação:
            //   v (endereço-base) em $a0 ($4) = 0x00000000
            //   n (tamanho)       em $a1 ($5) = 5 (lido de dmem[5] = byte 20)
            //   i (laço externo)  em $s0 ($16)
            //   j (laço interno)  em $s1 ($17)
            //   $sp ($29) inicializado em 0x00000100 (quadro de pilha em words 59..63)
            // =================================================================

            // --- main (Words 0..6 | PC = 0x00..0x18) ---
            mem[0]  = 32'h201D0100; // PC=0x00: addi $sp, $zero, 256     ($sp = 0x00000100)
            mem[1]  = 32'h20040000; // PC=0x04: addi $a0, $zero, 0       ($a0 = &v[0] = 0)
            mem[2]  = 32'h8C850014; // PC=0x08: lw   $a1, 20($a0)        ($a1 = n = 5)
            mem[3]  = 32'h0C00000E; // PC=0x0C: jal  sort                (salta p/ PC=0x38 [word 14], $ra=0x10)
            mem[4]  = 32'h20040000; // PC=0x10: addi $a0, $zero, 0       (restaura $a0 = &v[0] após retorno)
            mem[5]  = 32'h8C850014; // PC=0x14: lw   $a1, 20($a0)        (restaura $a1 = n = 5 após retorno)
            mem[6]  = 32'h08000006; // PC=0x18: halt: j 0x00000018       (parada limpa pós-ordenação)

            // --- swap(int v[], int k) (Words 7..13 | PC = 0x1C..0x34) ---
            mem[7]  = 32'h00054880; // PC=0x1C: sll  $t1, $a1, 2         ($t1 = k * 4)
            mem[8]  = 32'h00894820; // PC=0x20: add  $t1, $a0, $t1       ($t1 = &v[k])
            mem[9]  = 32'h8D280000; // PC=0x24: lw   $t0, 0($t1)         (temp = v[k])
            mem[10] = 32'h8D2A0004; // PC=0x28: lw   $t2, 4($t1)         ($t2 = v[k+1])
            mem[11] = 32'hAD2A0000; // PC=0x2C: sw   $t2, 0($t1)         (v[k] = v[k+1])
            mem[12] = 32'hAD280004; // PC=0x30: sw   $t0, 4($t1)         (v[k+1] = temp)
            mem[13] = 32'h03E00008; // PC=0x34: jr   $ra                 (retorna para sort)

            // --- sort(int v[], int n) (Words 14..47 | PC = 0x38..0xBC) ---
            mem[14] = 32'h23BDFFEC; // PC=0x38: addi $sp, $sp, -20       (reserva 5 palavras na pilha)
            mem[15] = 32'hAFBF0010; // PC=0x3C: sw   $ra, 16($sp)
            mem[16] = 32'hAFB3000C; // PC=0x40: sw   $s3, 12($sp)
            mem[17] = 32'hAFB20008; // PC=0x44: sw   $s2,  8($sp)
            mem[18] = 32'hAFB10004; // PC=0x48: sw   $s1,  4($sp)
            mem[19] = 32'hAFB00000; // PC=0x4C: sw   $s0,  0($sp)
            mem[20] = 32'h00809021; // PC=0x50: addu $s2, $a0, $zero     ($s2 = v)
            mem[21] = 32'h00A09821; // PC=0x54: addu $s3, $a1, $zero     ($s3 = n)
            mem[22] = 32'h00008021; // PC=0x58: addu $s0, $zero, $zero   (i = 0)
            // for1tst (Word 23 | PC = 0x5C):
            mem[23] = 32'h0213402A; // PC=0x5C: slt  $t0, $s0, $s3       ($t0 = (i < n))
            mem[24] = 32'h11000010; // PC=0x60: beq  $t0, $zero, exit1   (se i >= n, desvia +16 -> word 41)
            mem[25] = 32'h2211FFFF; // PC=0x64: addi $s1, $s0, -1        (j = i - 1)
            // for2tst (Word 26 | PC = 0x68):
            mem[26] = 32'h2A280000; // PC=0x68: slti $t0, $s1, 0         ($t0 = (j < 0))
            mem[27] = 32'h1500000B; // PC=0x6C: bne  $t0, $zero, exit2   (se j < 0, desvia +11 -> word 39)
            mem[28] = 32'h00114880; // PC=0x70: sll  $t1, $s1, 2         ($t1 = j * 4)
            mem[29] = 32'h02495020; // PC=0x74: add  $t2, $s2, $t1       ($t2 = &v[j])
            mem[30] = 32'h8D4B0000; // PC=0x78: lw   $t3, 0($t2)         ($t3 = v[j])
            mem[31] = 32'h8D4C0004; // PC=0x7C: lw   $t4, 4($t2)         ($t4 = v[j+1])
            mem[32] = 32'h018B402A; // PC=0x80: slt  $t0, $t4, $t3       ($t0 = (v[j+1] < v[j]))
            mem[33] = 32'h11000005; // PC=0x84: beq  $t0, $zero, exit2   (se v[j+1] >= v[j], +5 -> word 39)
            mem[34] = 32'h02402021; // PC=0x88: addu $a0, $s2, $zero     (1º arg: v)
            mem[35] = 32'h02202821; // PC=0x8C: addu $a1, $s1, $zero     (2º arg: j)
            mem[36] = 32'h0C000007; // PC=0x90: jal  swap                (chama swap em word 7 = PC=0x1C)
            mem[37] = 32'h2231FFFF; // PC=0x94: addi $s1, $s1, -1        (j -= 1)
            mem[38] = 32'h0800001A; // PC=0x98: j    for2tst             (repete for2tst em word 26 = PC=0x68)
            // exit2 (Word 39 | PC = 0x9C):
            mem[39] = 32'h22100001; // PC=0x9C: addi $s0, $s0, 1         (i += 1)
            mem[40] = 32'h08000017; // PC=0xA0: j    for1tst             (repete for1tst em word 23 = PC=0x5C)
            // exit1 (Word 41 | PC = 0xA4):
            mem[41] = 32'h8FB00000; // PC=0xA4: lw   $s0,  0($sp)
            mem[42] = 32'h8FB10004; // PC=0xA8: lw   $s1,  4($sp)
            mem[43] = 32'h8FB20008; // PC=0xAC: lw   $s2,  8($sp)
            mem[44] = 32'h8FB3000C; // PC=0xB0: lw   $s3, 12($sp)
            mem[45] = 32'h8FBF0010; // PC=0xB4: lw   $ra, 16($sp)
            mem[46] = 32'h23BD0014; // PC=0xB8: addi $sp, $sp, 20
            mem[47] = 32'h03E00008; // PC=0xBC: jr   $ra                 (retorna para main em PC=0x10)
        end else begin
            // Programa padrão de validação do monociclo com Jump (2ª Entrega):
            mem[0] = 32'h00004820; // add $t1, $zero, $zero
            mem[1] = 32'h00005020; // add $t2, $zero, $zero
            mem[2] = 32'h08000004; // j 0x10 (word address 4)
            mem[3] = 32'h012A5820; // add $t3, $t1, $t2 (deve ser pulada)
            mem[4] = 32'h00006020; // add $t4, $zero, $zero (alvo do jump)
        end
    end

    // Alinhamento por palavra de 32 bits (descarta os 2 LSBs do PC e limita à profundidade da memória)
    assign instruction = mem[address[INDEX_WIDTH+1:2]];

endmodule
