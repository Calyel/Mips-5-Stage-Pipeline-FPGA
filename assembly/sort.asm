# ==============================================================================
# Programa de Validação: Ordenação em Vetor (sort e swap)
# Projeto: Processador MIPS com Pipeline de 5 Estágios (UFAM)
# Autores: Calyel Junio de Andrade dos Santos
#          Franklin Alex Ramos da Silva Junior
# ==============================================================================
# Mapeamento de Variáveis (Especificação do Projeto):
#   v (endereço-base) : $a0 (preservado em $s2 durante sort)
#   n (tamanho)       : $a1 (preservado em $s3 durante sort)
#   i (laço externo)  : $s0
#   j (laço interno)  : $s1
# ==============================================================================

.data
    v: .word 5, 4, 3, 2, 1    # Vetor de teste em 0x10010000 (5 palavras = 20 bytes)
    n: .word 5                # Número de elementos em 0x10010014 (offset 20)

.text
.globl main

# ------------------------------------------------------------------------------
# Bloco de inicialização e chamada principal (palavras 1 a 7 do binário)
# ------------------------------------------------------------------------------
main:
    la    $a0, v              # lui $at, 0x1001 ; ori $a0, $at, 0x0000
    lw    $a1, n              # lui $at, 0x1001 ; lw  $a1, 20($at)
    jal   sort                # Chama o procedimento sort(v, n)
    addiu $v0, $zero, 10      # Serviço 10 do MARS (exit)
    syscall                   # Encerra a simulação em software

# ------------------------------------------------------------------------------
# Procedimento folha: swap(int v[], int k) (palavras 8 a 14 do binário)
# ------------------------------------------------------------------------------
swap:
    sll  $t1, $a1, 2          # $t1 = k * 4
    add  $t1, $a0, $t1        # $t1 = &v[k]

    lw   $t0, 0($t1)          # temp ($t0) = v[k]
    lw   $t2, 4($t1)          # $t2 = v[k+1]

    sw   $t2, 0($t1)          # v[k] = v[k+1]
    sw   $t0, 4($t1)          # v[k+1] = temp

    jr   $ra                  # Retorna ao chamador

# ------------------------------------------------------------------------------
# Procedimento não-folha: sort(int v[], int n) (palavras 15 a 48 do binário)
# ------------------------------------------------------------------------------
sort:
    # Prólogo: reserva 20 bytes na pilha para preservar contexto
    addi $sp, $sp, -20
    sw   $ra, 16($sp)
    sw   $s3, 12($sp)
    sw   $s2,  8($sp)
    sw   $s1,  4($sp)
    sw   $s0,  0($sp)

    # Preserva parâmetros recebidos e inicializa i = 0
    addu $s2, $a0, $zero      # $s2 = endereço-base de v
    addu $s3, $a1, $zero      # $s3 = n
    addu $s0, $zero, $zero    # i ($s0) = 0

for1tst:
    slt  $t0, $s0, $s3        # $t0 = 1 se i < n, caso contrário 0
    beq  $t0, $zero, exit1    # Se i >= n, encerra o laço externo

    addi $s1, $s0, -1         # j ($s1) = i - 1

for2tst:
    slti $t0, $s1, 0          # $t0 = 1 se j < 0
    bne  $t0, $zero, exit2    # Se j < 0, encerra o laço interno

    sll  $t1, $s1, 2          # $t1 = j * 4
    add  $t2, $s2, $t1        # $t2 = &v[j]

    lw   $t3, 0($t2)          # $t3 = v[j]
    lw   $t4, 4($t2)          # $t4 = v[j+1]

    slt  $t0, $t4, $t3        # $t0 = 1 se v[j+1] < v[j]
    beq  $t0, $zero, exit2    # Se v[j+1] >= v[j], sai do laço interno

    addu $a0, $s2, $zero      # 1º argumento de swap: v
    addu $a1, $s1, $zero      # 2º argumento de swap: j
    jal  swap                 # swap(v, j)

    addi $s1, $s1, -1         # j -= 1
    j    for2tst              # Repete o laço interno

exit2:
    addi $s0, $s0, 1          # i += 1
    j    for1tst              # Repete o laço externo

exit1:
    # Epílogo: restaura registradores salvos e ponteiro de pilha
    lw   $s0,  0($sp)
    lw   $s1,  4($sp)
    lw   $s2,  8($sp)
    lw   $s3, 12($sp)
    lw   $ra, 16($sp)
    addi $sp, $sp, 20

    jr   $ra                  # Retorna ao chamador
