# ==============================================================================
# Procedimento: swap
# Projeto: Processador MIPS com Pipeline de 5 Estágios (UFAM)
# Autores: Calyel Junio de Andrade dos Santos
#          Franklin Alex Ramos da Silva Junior
# ==============================================================================
# Descrição:
#   Procedimento folha que realiza a troca (permutação) entre dois elementos
#   adjacentes de 32 bits em um vetor na memória: v[k] e v[k+1].
#
# Equivalente em C:
#   void swap(int v[], int k) {
#       int temp;
#       temp = v[k];
#       v[k] = v[k+1];
#       v[k+1] = temp;
#   }
#
# Convenção de Registradores:
#   $a0 : Endereço-base do vetor v
#   $a1 : Índice k do elemento a ser trocado com k+1
#   $t1 : Endereço efetivo de v[k] (calculado como base + k * 4)
#   $t0 : Valor temporário de v[k] (temp)
#   $t2 : Valor temporário de v[k+1]
#   $ra : Endereço de retorno para o procedimento chamador (sort)
# ==============================================================================

.text
.globl swap

swap:
    sll  $t1, $a1, 2      # $t1 = k * 4 (converte índice de palavra para deslocamento em bytes)
    add  $t1, $a0, $t1    # $t1 = endereço-base de v ($a0) + deslocamento ($t1) -> &v[k]

    lw   $t0, 0($t1)      # $t0 (temp) = v[k]
    lw   $t2, 4($t1)      # $t2 = v[k+1]

    sw   $t2, 0($t1)      # v[k]   = $t2 (antigo v[k+1])
    sw   $t0, 4($t1)      # v[k+1] = $t0 (antigo v[k])

    jr   $ra              # Retorna ao procedimento chamador
