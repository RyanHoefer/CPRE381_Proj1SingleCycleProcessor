.text
.globl _start

_start:

    addi x5, x0, 10
    addi x6, x0, 10
    addi x7, x0, 20
    addi x8, x0, -1
    addi x9, x0, 0

    # Test BEQ taken
    beq  x5, x6, beq_taken
    addi x9, x0, 1

beq_taken:
    bne  x9, x0, fail

    # Test BEQ not taken
    beq  x5, x7, fail

    # Test BNE taken
    bne  x5, x7, bne_taken
    addi x9, x0, 1

bne_taken:
    bne  x9, x0, fail

    # Test BNE not taken
    bne  x5, x6, fail

    # Test BLT taken
    blt  x8, x5, blt_taken
    addi x9, x0, 1

blt_taken:
    bne  x9, x0, fail

    # Test BLT not taken
    blt  x5, x8, fail

    # Test BGE taken
    bge  x5, x8, bge_taken
    addi x9, x0, 1

bge_taken:
    bne  x9, x0, fail

    # Test BGE not taken
    bge  x8, x5, fail

    # Test BLTU taken
    bltu x5, x8, bltu_taken
    addi x9, x0, 1

bltu_taken:
    bne  x9, x0, fail

    # Tariq: Test BLTU not taken
    bltu x8, x5, fail

    # Test BGEU taken
    bgeu x8, x5, bgeu_taken
    addi x9, x0, 1

bgeu_taken:
    bne  x9, x0, fail

    # Test BGEU not taken
    bgeu x5, x8, fail

    # Test a backward branch
    addi x12, x0, 3

loop:
    addi x12, x12, -1
    bne  x12, x0, loop

    bne  x12, x0, fail

pass:
    addi a0, x0, 1
    wfi

fail:
    addi a0, x0, 0
    wfi
