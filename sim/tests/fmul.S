// p8.fmul (custom-0 funct3 1, funct7 1, p8feat bit 64): the PICO-8
// multiplication of 16.16 numbers, bits 47-16 of the signed 64-bit
// product. Checks p8feat, the special cases (1.0, -1.0, rounding toward
// -inf, wrapping), operands from loads used at once, DIV / REM around it
// (it is on the divider), then 4000 pseudo-random pairs of every size
// against the MUL/MULH sequence compiled code used before it, the result
// used by the next instruction. On the first failure the program exits
// with the failing check number (gp; 1000 + the loop count for the random
// pairs); on success it prints "fmul ok\n" and exits with 0.
// (A copy of mister_p8 crates/rv32sim/tests/asm/fmul.S.)
#include "macros.h"

// p8.fmul rd, rs1, rs2
.macro FMUL rd, a, b
  .insn r 0x0b, 1, 1, \rd, \a, \b
.endm
// x * y == exp
.macro CHK x, y, exp
  addi gp, gp, 1
  li a0, \x
  li a1, \y
  FMUL t1, a0, a1
  li a3, \exp
  bne t1, a3, fail
.endm

.section .text.start
.globl _start
_start:
  li gp, 0
  li sp, 0x100000

  // ---- p8feat
  addi gp, gp, 1
  csrr a0, 0x7c1
  andi a0, a0, 64
  beqz a0, fail

  // ---- special cases
  CHK 0x00010000, 0x12345678, 0x12345678   // 1 * x = x
  CHK 0x12345678, 0x00010000, 0x12345678   // x * 1
  CHK 0xffff0000, 0x12345678, 0xedcba988   // -1 * x = -x
  CHK 0x00008000, 0x00008000, 0x00004000   // 0.5 * 0.5
  CHK 0xffffffff, 0x00000001, 0xffffffff   // -2^-16 * 2^-16: toward -inf
  CHK 0x00000001, 0x00000001, 0x00000000   // 2^-16 * 2^-16: 0
  CHK 0xffff8000, 0x00008000, 0xffffc000   // -0.5 * 0.5
  CHK 0x7fff0000, 0x00020000, 0xfffe0000   // 32767 * 2 wraps
  CHK 0x80000000, 0xffff0000, 0x80000000   // -32768 * -1 wraps
  CHK 0x80000000, 0x80000000, 0x00000000   // -32768 * -32768
  CHK 0x7fffffff, 0x7fffffff, 0xffff0000   // max * max
  CHK 0x00030000, 0xfffd0000, 0xfff70000   // 3 * -3
  CHK 0x0001a000, 0x00026000, 0x0003dc00   // 1.625 * 2.375
  CHK 0x00000000, 0x7fffffff, 0x00000000   // 0 * x
  CHK 0xfffeffff, 0x00018000, 0xfffe7ffe   // -1.0000153 * 1.5
  // the operands from loads, the result used at once
  addi gp, gp, 1
  la a2, words
  lw a0, 0(a2)
  lw a1, 4(a2)
  FMUL t1, a0, a1
  addi t1, t1, 1
  li a3, 0x60001
  bne t1, a3, fail
  // the same register for both operands and the result
  addi gp, gp, 1
  li a0, 0xfffd0000
  FMUL a0, a0, a0
  li a3, 0x90000
  bne a0, a3, fail

  // on the divider: fmul, div, fmul (of the first's result), rem back to back
  addi gp, gp, 1
  li a0, 0x30000
  li a1, 0x20000
  li a2, 100
  li a3, 7
  FMUL t1, a0, a1
  div t2, a2, a3
  FMUL t3, t1, a1
  rem t4, a2, a3
  li a4, 0x60000
  bne t1, a4, fail
  li a4, 14
  bne t2, a4, fail
  li a4, 0xc0000
  bne t3, a4, fail
  li a4, 2
  bne t4, a4, fail

  // ---- random pairs: r = xorshift32; x = r >> (r & 31), y likewise,
  // each negated half the time
  li s0, 0x2545f491         // state
  li s1, 4000               // pairs
  li s2, 0
1:
  slli t0, s0, 13
  xor s0, s0, t0
  srli t0, s0, 17
  xor s0, s0, t0
  slli t0, s0, 5
  xor s0, s0, t0
  andi t1, s0, 31
  srl s3, s0, t1
  andi t1, s0, 0x100
  beqz t1, 2f
  neg s3, s3
2:
  slli t0, s0, 13
  xor s0, s0, t0
  srli t0, s0, 17
  xor s0, s0, t0
  slli t0, s0, 5
  xor s0, s0, t0
  andi t1, s0, 31
  srl s4, s0, t1
  andi t1, s0, 0x100
  beqz t1, 3f
  neg s4, s4
3:
  FMUL s5, s3, s4
  xor s5, s5, s0            // (used at once)
  // the reference: low 32 bits of (x * y) >> 16
  mul t2, s3, s4
  mulh t3, s3, s4
  srli t2, t2, 16
  slli t3, t3, 16
  or a0, t2, t3
  xor a0, a0, s0
  bne a0, s5, 8f
  addi s2, s2, 1
  blt s2, s1, 1b
  j 10f
8:
  addi gp, s2, 1000
  j fail
10:

  // ---- console
  la s0, msg
  li t6, MMIO
11:
  lbu a0, 0(s0)
  beqz a0, 12f
  sw a0, R_CONSOLE(t6)
  addi s0, s0, 1
  j 11b
12:
  EXIT_IMM 0

fail:
  MMIO_W R_EXIT, gp
  ebreak

.section .rodata
.balign 4
words:
  .word 0x00020000, 0x00030000      // 2 * 3 = 6
msg:
  .asciz "fmul ok\n"
