.text
.globl _start

_start:

    # Set the data memory base address
    lui x20, 0x10010

    # Test store data forwarding
    addi x5, x0, 25
    sw   x5, 0(x20)

    # Test immediate load-use dependency
    lw   x6, 0(x20)
    addi x7, x6, 10

    addi x28, x0, 35
    bne  x7, x28, fail

    # Test load followed by an ALU instruction
    lw   x6, 0(x20)
    add  x7, x6, x6

    addi x28, x0, 50
    bne  x7, x28, fail

    # Test load followed by a store
    lw   x6, 0(x20)
    sw   x6, 4(x20)
    lw   x7, 4(x20)

    addi x28, x0, 25
    bne  x7, x28, fail

    # Test forwarding a memory address
    addi x8, x20, 8
    sw   x5, 0(x8)
    lw   x9, 0(x8)

    addi x28, x0, 25
    bne  x9, x28, fail

    # Test load-use with one instruction in between
    lw   x6, 0(x20)
    addi x9, x0, 5
    add  x7, x6, x9

    addi x28, x0, 30
    bne  x7, x28, fail

pass:
    addi a0, x0, 1
    wfi

fail:
    addi a0, x0, 0
    wfi
