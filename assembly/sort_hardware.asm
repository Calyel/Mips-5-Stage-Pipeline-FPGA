# ==============================================================================
# Programa de Validação Embarcada em Hardware (FPGA DE2-115 / RTL): sort e swap
# Projeto: Processador MIPS com Pipeline de 5 Estágios (UFAM)
# Autores: Calyel Junio de Andrade dos Santos
#          Franklin Alex Ramos da Silva Junior
# ==============================================================================
# Mapa de Memória em Hardware (INIT_SORT = 1):
#   - Memória de Instruções (ROM): Base PC = 0x00000000 (48 palavras: 0x00..0xBC)
#   - Memória de Dados (RAM):
#       dmem[0..4] (bytes 0..16) : Vetor inicial v = {5, 4, 3, 2, 1}
#       dmem[5]    (byte 20)     : Tamanho n = 5
#       dmem[59..63] (bytes 236..252): Quadro de pilha ($sp inicial = 0x00000100)
# Mapeamento Obrigatório de Registradores (Especificação do Projeto):
#   v (endereço-base) : $a0 ($4)  (preservado em $s2 durante sort)
#   n (tamanho)       : $a1 ($5)  (preservado em $s3 durante sort)
#   i (laço externo)  : $s0 ($16)
#   j (laço interno)  : $s1 ($17)
# ==============================================================================

.text
.globl main

# ------------------------------------------------------------------------------
# Inicialização em bare-metal (Words 0 a 6 | PC = 0x00 a 0x18)
# ------------------------------------------------------------------------------
main:
    addi $sp, $zero, 256      # PC=0x00 (word 0): Inicializa ponteiro de pilha $sp = 0x100
    addi $a0, $zero, 0        # PC=0x04 (word 1): $a0 = endereço-base de v (0x00000000)
    lw   $a1, 20($a0)         # PC=0x08 (word 2): $a1 = n = 5 (carregado de dmem[5])
    jal  sort                 # PC=0x0C (word 3): Chama sort(v, n) em PC=0x38 ($ra = 0x10)
    addi $a0, $zero, 0        # PC=0x10 (word 4): Restaura $a0 = &v[0] após ordenação
    lw   $a1, 20($a0)         # PC=0x14 (word 5): Restaura $a1 = n = 5 após ordenação
halt:
    j    halt                 # PC=0x18 (word 6): Loop de parada limpa pós-ordenação

# ------------------------------------------------------------------------------
# Procedimento folha: swap(int v[], int k) (Words 7 a 13 | PC = 0x1C a 0x34)
# ------------------------------------------------------------------------------
swap:
    sll  $t1, $a1, 2          # PC=0x1C (word 7):  $t1 = k * 4
    add  $t1, $a0, $t1        # PC=0x20 (word 8):  $t1 = &v[k]
    lw   $t0, 0($t1)          # PC=0x24 (word 9):  temp ($t0) = v[k]
    lw   $t2, 4($t1)          # PC=0x28 (word 10): $t2 = v[k+1]
    sw   $t2, 0($t1)          # PC=0x2C (word 11): v[k] = v[k+1] (Load-Use Stall + Fwd!)
    sw   $t0, 4($t1)          # PC=0x30 (word 12): v[k+1] = temp
    jr   $ra                  # PC=0x34 (word 13): Retorna para sort

# ------------------------------------------------------------------------------
# Procedimento não-folha: sort(int v[], int n) (Words 14 a 47 | PC = 0x38 a 0xBC)
# ------------------------------------------------------------------------------
sort:
    addi $sp, $sp, -20        # PC=0x38 (word 14): Reserva 20 bytes na pilha
    sw   $ra, 16($sp)         # PC=0x3C (word 15)
    sw   $s3, 12($sp)         # PC=0x40 (word 16)
    sw   $s2,  8($sp)         # PC=0x44 (word 17)
    sw   $s1,  4($sp)         # PC=0x48 (word 18)
    sw   $s0,  0($sp)         # PC=0x4C (word 19)

    addu $s2, $a0, $zero      # PC=0x50 (word 20): $s2 = v
    addu $s3, $a1, $zero      # PC=0x54 (word 21): $s3 = n
    addu $s0, $zero, $zero    # PC=0x58 (word 22): i ($s0) = 0

for1tst:
    slt  $t0, $s0, $s3        # PC=0x5C (word 23): $t0 = 1 se i < n
    beq  $t0, $zero, exit1    # PC=0x60 (word 24): Se i >= n, desvia para exit1
    addi $s1, $s0, -1         # PC=0x64 (word 25): j ($s1) = i - 1

for2tst:
    slti $t0, $s1, 0          # PC=0x68 (word 26): $t0 = 1 se j < 0
    bne  $t0, $zero, exit2    # PC=0x6C (word 27): Se j < 0, desvia para exit2
    sll  $t1, $s1, 2          # PC=0x70 (word 28): $t1 = j * 4
    add  $t2, $s2, $t1        # PC=0x74 (word 29): $t2 = &v[j]
    lw   $t3, 0($t2)          # PC=0x78 (word 30): $t3 = v[j]
    lw   $t4, 4($t2)          # PC=0x7C (word 31): $t4 = v[j+1]
    slt  $t0, $t4, $t3        # PC=0x80 (word 32): $t0 = 1 se v[j+1] < v[j] (Load-Use Stall!)
    beq  $t0, $zero, exit2    # PC=0x84 (word 33): Se v[j+1] >= v[j], sai do laço interno
    addu $a0, $s2, $zero      # PC=0x88 (word 34): 1º argumento: v
    addu $a1, $s1, $zero      # PC=0x8C (word 35): 2º argumento: j
    jal  swap                 # PC=0x90 (word 36): Chama swap(v, j)
    addi $s1, $s1, -1         # PC=0x94 (word 37): j -= 1
    j    for2tst              # PC=0x98 (word 38): Repete laço interno

exit2:
    addi $s0, $s0, 1          # PC=0x9C (word 39): i += 1
    j    for1tst              # PC=0xA0 (word 40): Repete laço externo

exit1:
    lw   $s0,  0($sp)         # PC=0xA4 (word 41)
    lw   $s1,  4($sp)         # PC=0xA8 (word 42)
    lw   $s2,  8($sp)         # PC=0xAC (word 43)
    lw   $s3, 12($sp)         # PC=0xB0 (word 44)
    lw   $ra, 16($sp)         # PC=0xB4 (word 45)
    addi $sp, $sp, 20         # PC=0xB8 (word 46)
    jr   $ra                  # PC=0xBC (word 47): Retorna para main (PC=0x10) com Fwd MEM/WB!
