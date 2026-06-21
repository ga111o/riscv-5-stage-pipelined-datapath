[ 0] PC=0x00 addi x1, x0, 5
[ 1] PC=0x04 addi x2, x0, 7
[ 2] PC=0x08 add x3, x1, x2
[ 3] PC=0x0c add x4, x3, x1
[ 4] PC=0x10 add x6, x3, x2
[ 5] PC=0x14 addi x7, x0, 1
[ 6] PC=0x18 addi x7, x7, 2
[ 7] PC=0x1c add x8, x7, x1
[ 8] PC=0x20 addi x10, x0, 0
[ 9] PC=0x24 lw x9, 0(x10)
[10] PC=0x28 add x11, x9, x1
[11] PC=0x2c beq x1, x1, 8 (target=0x34)
[12] PC=0x30 sw x1, 8(x10)
[13] PC=0x34 addi x12, x0, 42
[14] PC=0x38 addi x13, x0, 55
[15] PC=0x3c sw x13, 4(x10)
[16] PC=0x40 beq x0, x0, 0 (target=0x40)
