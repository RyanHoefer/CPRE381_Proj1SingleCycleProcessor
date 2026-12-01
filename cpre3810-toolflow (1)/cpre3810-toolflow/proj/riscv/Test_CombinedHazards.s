.text
.globl _start

_start:

    lui  x20, 0x10010
    addi x9, x0, 0

    # Test ALU result followed by a taken branch
    addi x5, x0, 10
    addi x6, x0, 10
    beq  x5, x6, branch1
    addi x9, x0, 1

branch1:
    bne  x9, x0, fail

    # Test ALU result followed by a not taken branch
    addi x5, x0, 20
    beq  x5, x6, fail

    # Test load followed by a taken branch
    addi x5, x0, 30
    sw   x5, 0(x20)

    addi x6, x0, 30
    lw   x7, 0(x20)
    beq  x7, x6, branch2
    addi x9, x0, 1

branch2:
    bne  x9, x0, fail

    # Test load followed by a not taken branch
    addi x6, x0, 40
    lw   x7, 0(x20)
    beq  x7, x6, fail

    # Test flushing a wrong-path store
    sw   x0, 4(x20)
    addi x5, x0, 99

    beq  x0, x0, branch3
    sw   x5, 4(x20)

branch3:
    lw   x7, 4(x20)
    bne  x7, x0, fail

    # Test ALU dependency followed by JALR
    auipc x5, 0
    addi  x5, x5, 16
    jalr  x0, 0(x5)
    addi  x9, x0, 1

jump_target:
    bne  x9, x0, fail

    # Test multiple consecutive control hazards
    beq  x0, x0, branch4
    addi x9, x0, 1

branch4:
    jal  x0, branch5
    addi x9, x0, 1

branch5:
    bne  x9, x0, fail

    # Test a loop with consecutive dependencies
    addi x12, x0, 5
    addi x13, x0, 0

loop:
    addi x13, x13, 2
    addi x12, x12, -1
    bne  x12, x0, loop

    addi x28, x0, 10
    bne  x13, x28, fail

pass:
    addi a0, x0, 1
    wfi

fail:
    addi a0, x0, 0
    wfi
