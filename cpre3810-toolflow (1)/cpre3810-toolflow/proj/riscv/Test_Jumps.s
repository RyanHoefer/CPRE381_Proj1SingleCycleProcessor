.text
.globl _start

_start:

    addi x9, x0, 0

    # Calculate the expected JAL return address
    auipc x28, 0
    addi  x28, x28, 12

    # Test JAL and flushing
    jal  x5, jal_target
    addi x9, x0, 1

jal_target:
    bne  x9, x0, fail
    bne  x5, x28, fail

    # Calculate the JALR target address
    auipc x6, 0
    addi  x6, x6, 17

    # Calculate the expected JALR return address
    addi x28, x6, -1

    # Test JALR and clearing bit zero
    jalr x7, 0(x6)

jalr_target:
    bne  x7, x28, fail

    # Test a function call and return
    jal  x1, function

return_point:
    addi x28, x0, 50
    bne  x12, x28, fail

    jal  x0, pass

function:
    addi x12, x0, 50
    jalr x0, 0(x1)
    addi x12, x0, 0

pass:
    addi a0, x0, 1
    wfi

fail:
    addi a0, x0, 0
    wfi
