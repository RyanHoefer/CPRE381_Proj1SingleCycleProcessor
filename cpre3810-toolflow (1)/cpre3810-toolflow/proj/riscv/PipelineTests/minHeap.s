# minheap

.text
.globl _start
_start:
    addi x11, x0, 15
	lui x10, 0x10010
    addi x16, x0, 100
    addi x12, x0, 5
    sw x11, 0(x10)
    lw x13, 0(x10)
    nop
    nop
    add x14, x13, x12
    nop
    add x17, x11, x12
    sub x15, x14, x11
    nop
    sw x17, 4(x10)
    beq x14, x11, end_task
    nop
    addi x18, x14, 1
    lw x19, 4(x10)
    nop
    nop
    add x20, x19, x18

end_task:
    wfi