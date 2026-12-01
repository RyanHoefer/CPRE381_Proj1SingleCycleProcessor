.text
.globl _start

_start:

    # Test consecutive ALU dependencies
    addi x5, x0, 10
    addi x6, x5, 5
    add  x7, x5, x6
    sub  x8, x7, x6

    addi x28, x0, 10
    bne  x5, x28, fail

    addi x28, x0, 15
    bne  x6, x28, fail

    addi x28, x0, 25
    bne  x7, x28, fail

    addi x28, x0, 10
    bne  x8, x28, fail

    # Test forwarding to both ALU operands
    addi x5, x0, 7
    add  x6, x5, x5

    addi x28, x0, 14
    bne  x6, x28, fail

    # Test dependency with one instruction in between
    addi x5, x0, 20
    addi x9, x0, 3
    add  x6, x5, x9

    addi x28, x0, 23
    bne  x6, x28, fail

    # Test dependency with two instructions in between
    addi x5, x0, 30
    addi x9, x0, 4
    addi x11, x0, 5
    add  x6, x5, x11

    addi x28, x0, 35
    bne  x6, x28, fail

    # Test multiple writes to the same register
    addi x5, x0, 10
    addi x5, x5, 20
    addi x6, x5, 5

    addi x28, x0, 35
    bne  x6, x28, fail

    # Test that x0 stays zero
    addi x0, x0, 50
    addi x6, x0, 5

    addi x28, x0, 5
    bne  x6, x28, fail

pass:
    addi a0, x0, 1
    wfi

fail:
    addi a0, x0, 0
    wfi
