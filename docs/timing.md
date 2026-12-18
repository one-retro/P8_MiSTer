# Timing

The core clock is 100 MHz (Quartus 17.0.2 Lite, 5CSEBA6U23I7). Worst
setup slack of the core clock, in ns, over seeds 1-11: the RTL before the
timing work of 2026-11-23 (described below), after it, and with the
memory system of 2026-11-24 (D$ request with the miss and a write-back
buffer, radix-4 divider, the table unit's lookup cache, performance
counters; see the end), with `p8.fdiv` on the divider (that evening),
with `p8.stv` (2026-11-25), with sspr's DDAs stepping in 16.16 through
the divisor register (a divisor of 0 meaning 65536), with 16.16 steps
only and the circle without its repeated spans, with the CRT scale's
per-mode video timing (2026-11-26; seeds 1-6), with the pixel unit
(`p8.pset` / `p8.pget`) and the blitter's first line op, with the line
op's word address registered (seeds 1-6), with the pixel unit's bitplane
mask 0 fix (1.2's first release candidate), as released in 1.2
(`p8.fmul` on the divider), with the 64 KiB D$ (2026-12-08), and with
the changes of the RTL review (2026-12-11):

| seed       | 1      | 2      | 3      | 4      | 5      | 6      | 7      | 8      | 9      | 10     | 11     |
|------------|--------|--------|--------|--------|--------|--------|--------|--------|--------|--------|--------|
| before     | +0.028 | +0.029 | -0.214 | +0.007 | -0.488 | -0.013 | -0.405 | +0.132 | -0.327 | -0.101 | -0.589 |
| 2026-11-23 | +0.179 | -0.383 | +0.164 | +0.290 | +0.271 | +0.174 | +0.209 | +0.322 | -0.379 | -0.013 | -0.674 |
| 2026-11-24 | -0.190 | -0.085 | -0.065 | +0.072 | -0.137 | +0.080 | -0.062 | -0.210 | +0.149 | -0.017 | -0.172 |
| + p8.fdiv  | -0.507 | -0.089 | -0.213 | +0.207 | +0.364 | +0.183 | +0.287 | -0.385 | +0.181 | -0.099 | +0.189 |
| + p8.stv   | +0.043 | -0.258 | -0.204 | +0.122 | +0.267 | +0.149 | -0.780 | +0.211 | +0.364 | +0.022 | +0.291 |
| sspr 16.16 | -0.535 | -0.052 | -0.232 | -0.151 | -0.112 | +0.358 | +0.139 | -0.202 | -0.156 | -0.034 | +0.023 |
| circle     | -0.472 | -0.069 | +0.227 | +0.450 | -0.202 | -0.366 | +0.007 | -0.582 | -0.131 | +0.192 | -0.453 |
| CRT scale  | +0.087 | +0.216 | +0.339 | -0.127 | +0.164 | -0.189 |        |        |        |        |        |
| pixel unit | +0.079 | -0.364 | -0.425 | -0.537 | +0.074 | +0.434 |        |        |        |        |        |
| line op    | +0.192 | -0.369 | -0.711 | -0.294 | -0.134 | -0.283 |        |        |        |        |        |
| mask 0     | -0.204 | +0.321 | -0.274 | -0.598 | -0.039 | -0.289 | +0.126 | +0.173 | +0.175 | +0.277 | -0.217 |
| 1.2        | -0.050 | -0.461 | -0.034 | -0.319 | -0.199 | +0.435 | +0.418 | -0.145 | -0.565 | -0.205 | -0.236 |
| D$ 64 KiB  | -0.317 | -0.243 | -0.189 | +0.049 | -0.088 | -0.182 | -1.073 | -0.161 | -0.529 | -0.105 | +0.268 |
| review     | -0.134 | -0.842 | +0.117 | -0.184 | -0.294 | +0.017 | -0.229 | +0.222 | +0.178 | -0.502 | +0.024 |

The timing work took the mean from -0.18 to +0.02 ns (7 seeds of 11
passing instead of 4); the memory system gave back 0.07 ns of it (mean
-0.06 ns, 3 of 11 passing: the spread is narrower, its centre just under
0). `p8.fdiv` (the divider's start state for a 16.16 dividend, the
overflow check in its prep cycle, two more predecode terms) costs
nothing: mean +0.01 ns, 6 of 11 passing, the spread of any netlist
change. `p8.stv` neither (mean +0.02 ns, 8 of 11). The sspr DDAs in
16.16 cost about 0.1 ns (mean -0.09 ns, 3 of 11; the blitter's paths
showed up among the near-critical ones, though the worst stayed the
CPU's), and neither keeping the divisor register with its zero test done
when it is written (mean -0.17 ns over seeds 1-6) nor dropping it (16.16
only, the RTL now: mean -0.13 ns, 4 of 11) won it back; the circle's
fix, two spans fewer where dx = dy, is in both. The CRT scale (a mode
table latched each frame, a line-repeat accumulator, the syncs from
registers) costs nothing measurable: mean +0.08 ns over seeds 1-6
against -0.07 ns for the RTL before it, 4 of 6 passing (the studio Mac
at load 60-160: 4.9 hours a build). The pixel unit and the line op
cost about 0.3 ns: mean -0.13 ns with the first line op (3 of 6
passing), -0.27 ns with its word address registered (1 of 6); the
bitplane mask 0 fix moved it back to -0.02 ns over seeds 1-12, 6 passing
(seed 12 +0.295; 1.2's first release candidate is its seed 2). The worst
paths are still the CPU's (the I$ fetch loop, forwarding from W, the
PICO-8 RAM's write bypass into W), a different one at each seed.
`p8.fmul` on M's multiplier, a third word select on the late path into
W, cost 0.5 ns (mean -0.54 ns over seeds 1-12, none passing), and with
the select from registered one-hot terms 0.3 ns (-0.32 ns, none passing;
M's multiplier into W failed at 7 of 12 seeds against 1 before). On the
divider, with a multiplier of its own on the divider's registered
operands (a cycle more), it costs nothing measurable: mean -0.10 ns over
seeds 1-6 against -0.18 ns for the RTL before it, 1 of 6 passing; 1.2
over seeds 1-12: mean -0.10 ns, median -0.17 ns, 3 passing (seed 12
+0.214). The 64 KiB D$ (twice the sets, the set index a bit wider, a tag
bit less; 438 of 553 RAM blocks against 404) costs nothing measurable:
mean -0.22 ns over seeds 1-12, median -0.17 ns, 2 passing (seed 12
-0.119). The difference in the mean is seed 7 (-1.073 ns), the forwarding
loop through the ALU into M's result, which is 1.2's worst path too
(-0.565 ns at its seed 9). The D$ RAM's load data into W, near the top
in 1.2, drops out of the worst paths; forwarding from W into the D$ RAM
address reaches -0.42 ns. rv32sim: 1.9% fewer cycles on the 163 heavy
carts (101 better, none worse). With a way prediction like the I$'s (an
MRU bit per set read with the data, a replay when it is wrong): mean
-0.16 ns, median -0.11 ns, 3 passing, but only 1.2% fewer cycles, and
the framework's HDMI clock failed at seeds 5 and 6 (-0.291, -0.161 ns).
The RTL review's changes (2026-12-11: the D$ copies a dirty victim while
the fill's read is under way, 64-byte I$ lines in 8-beat bursts, the
DDR arbiter parked on the I$, 4K branch counters, the divider skipping a
quotient's leading zero digits, returns corrected in D by a return
stack, the APU's and the blitter's small RAMs in MLABs, BLT_CTRL stores
waiting for the blitter) cost nothing measurable either, if anything
the opposite: mean -0.13 ns over seeds 1-12 at BUILD_DATE 261205, median
-0.06 ns, 6 passing (seed 12 +0.049), against -0.22 ns, -0.17 ns and 2
for the 64 KiB D$. Two first versions added a path each, both through
retiming: the divider's bit lengths, from E's function bits, moved E's
registers into them (I$ RAM -> the bit length, -0.29 ns at 5 of 6
seeds; they now come from the divider's own operand registers, the skip
a cycle later), and the return stack's push and pop went through the D$
hit's replay (D$ tags -> the stack, -0.35 ns at 5 of 6; now registered
without it and applied a cycle later, the pending update forwarded to
the next return). The worst paths are the usual ones (the forwarding
loop through the ALU into M's result, -0.842 ns at seed 2; W into the
PICO-8 RAM address; the fetch redirect into E's operands). 429 of 553
RAM blocks (9 fewer: the I$ tags of 512 sets fit a block each), 45% of
the ALMs. rv32sim: 3.7% fewer cycles over 748 carts (3.0% on the 169
heavy ones), 727 better by over 1%, 1 worse.
1.2 builds with seed 6 (+0.435 ns setup, +0.160 ns hold, HDMI +0.613
ns setup) at BUILD_DATE 261205; the 64 KiB D$ with seed 23 (+0.093 ns
setup, +0.241 ns hold, HDMI +0.130 ns setup) at 261209, where 3 of seeds
1-24 pass (10, 21, 23; mean -0.29 ns); the RTL review's changes with
seed 3 (+0.361 ns setup, +0.150 ns hold, HDMI +0.541 ns setup) at
261212, where 4 of seeds 1-12 pass (1, 3, 4, 5; mean -0.12 ns, median
-0.12 ns); with the 128 KiB I$ and the blitter's draw palette seed 7
(+0.013 ns setup, +0.245 ns hold, HDMI +0.554 ns setup) at 261212, the
only one of seeds 1-12 that passes (mean -0.33 ns, median -0.35 ns: the
fetch loop into the I$ RAMs' addresses, 244 blocks, fails at 8 of 12;
it was -0.16 ns at 261205); with the audio unit's 128-sample
blocks (version 3) seed 1 (+0.008 ns setup, +0.244 ns hold, HDMI +0.794
ns setup) at 261212, again the only one of seeds 1-12 that passes (mean
-0.39 ns, median -0.33 ns); with the clock (CLOCK from MiSTer Main's
TIMESTAMP) and pset's page kickback seed 13 (+0.007 ns setup, +0.236 ns
hold, HDMI +0.551 ns setup) at 261217, the only one of seeds 1-18 that
passes (mean -0.28 ns, median -0.21 ns; the failing paths the CPU's E
stage and the D$, not the new logic). The date is in the netlist (the
framework's "V,v" config string): at 261204 seed 6 fails by 0.625 ns.
`make core` dates the core by its sources' last commit, so search seeds
with that date (the day the seed is committed) and the Makefile's flow.
Check every clock in the timing summary: at seed 4 of the 2026-11-23
RTL the core clock passed but the framework's HDMI clock missed by 0.018
ns.

Every change to the design moves the placement, so a single seed says
little: the worst path of one seed moves by about +-0.3 ns with any edit,
and compare a change over several seeds. A build is deterministic: a seed
gives the same result on any machine. Over these seeds the endpoints
within 0.5 ns of failing went from 23-375 (median 197) to 9-57 (median
16), within 1 ns from a median of about 1050 to about 460: what is left
near the edge is a few paths, a different one at each seed.

Register retiming (physical synthesis) is needed: without it the slack
falls by 1.1-1.6 ns (the multiply into W, the table unit, the blitter's
circle walk, the framework's scaler and Hq2x). It also moves logic across
the CPU's pipeline registers wherever one side looks longer: from D into E
(the immediate's way select) and from M into W (the end of the load data's
select), which lengthens the forwarding paths. So the RTL keeps every stage
short rather than relying on it. Quartus Lite has no LogicLock regions.

What keeps 100 MHz:

- No late signal drives a wide fanout. The I$ way prediction (a RAM output,
  which the fitter cannot duplicate) is kept in six copies, one per group
  of readers (fetch address, the immediate, the rs1 / rs2 read, `data`,
  the hit): one copy drove 168 loads, 2 ns of routing on the fetch loop.
  The I$ read enables come from registers: the load-use hazard is
  registered and the instruction waits in E (the same bubble), and a read
  on a miss is harmless (S_DONE re-reads d_pc); the I$ hit only enables
  q_addr and d_pc.
- The I$ RAMs are written 64 bits (two instructions) at a time and read
  32: the RAM selects the word by address bit 2, so the fetch loop, the
  decode and the register read have no word select after the RAM.
- The register file is four LUT RAMs (MLAB, one per read port: rs1 / rs2
  of each way): a read is a LUT's delay after the index from the I$ RAM,
  where registers needed a 32:1 mux whose selects drove 160 LUTs. Quartus
  infers an MLAB only with one asynchronous read port per array, and the
  indices are kept nodes (otherwise synthesis takes the I$ RAM's output
  register as the MLABs' address register, and the I$ RAMs cannot be
  inferred).
- The next fetch address: the early choices (reset, redirect, re-read,
  pc + 4) are made first, the predictions select last. `rd_pend` is one
  LUT after the branch compare (the terms from registers are combined
  first).
- E: the forwarded operands are copied (kept) for each kind of consumer:
  the D$ address add, the PICO-8 RAM address add, the shifter, the compare
  (`slt[u]`, min / max), the branch compare, the rest of the ALU. Shifts
  and compares enter the last select of the result; the order compares are
  a subtraction's carry chain (for `<` synthesis built a deeper LUT tree).
  A branch folds funct3[0] with the prediction and the static rule in D,
  so a mispredict is the selected compare ^ a register. CSR reads are
  decoded in D (which CSR, and whether the instruction ahead writes it).
  Zbb min / max take their compare from the ALU; the rotates enter the Zbb
  select last.
- M: the D$ store bypass is merged with the word select (one LUT after the
  RAM; the byte lanes are read raw, and the store's row compare is
  registered in its own cycle); the load alignment uses selects decoded in
  E; PICO-8 RAM and MMIO data have a select of their own in front of the
  last one, so the D$ data meets one select into w_val.
- The D$ has a tag compare for the CPU's request and one for the table
  unit's: the CPU's comes straight from its address register, not through
  a requester select. Its read address select is kept per way.
- The PICO-8 RAM has two copies with the same writes: the CPU reads its
  own (its own address add, no owner select), the blitter or the vblank
  copy the other (the blitter without the write bypass). Each copy has its
  own write select.
- The blitter: the pixel merges (tline, sspr) select the nibble one-hot;
  the map row's tile slots are written with enables decoded a stage
  earlier. Its cycles are unchanged. The DDR write data is a register (the
  D$ write-back buffer is a shift register).

The memory system of 2026-11-24 (D$ request with the miss and a
write-back buffer, radix-4 divider, the table unit's lookup cache,
performance counters) costs slack in the same places, not on paths of its
own: the forwarding loops above are pushed around by placement. What
helped: counter events from registers only (replay, the branch compare and
the I$ hit are late; another load on them showed), the counter CSRs
decoded as a flag and the CSR's low bits (a decode after the I$ RAM missed
by 0.17 ns), and the counters' totals in LUT RAM, added to by one 5-bit
count per cycle in turn (16 32-bit counters in registers and their 16:1
read mux into M cost the forwarding loop 0.15-0.4 ns). What did not:
going back to the radix-2 divider (every seed of 1-6 worse, by 0.5 ns on
average: the change moved the whole placement) and one PICO-8 RAM address
add per byte lane. A 128 KiB I$ (32-byte lines, `SB = 11`: twice the RAM
blocks on the fetch address, 525 of 553 in all) failed the fetch loop on every seed of
1-6, by 0.17-0.63 ns. With 64-byte lines (2026-12-12, `SB = 10`, 546 of
553 RAM blocks) it costs nothing measurable over seeds 1-6 at BUILD_DATE
261205: mean -0.16 ns, median -0.12 ns, 2 passing, against -0.22, -0.16
ns and 2 for the RTL review's changes (worst: the I$ RAM into E's
operand b, -0.485 ns; the branch counters' RAM into the I$ address),
for 3.7% fewer cycles over 748 carts (rv32sim with the way switches
charged).

Tried and dropped on 2026-11-24 (evening), to win back margin on the
forwarding loops: W's early results (ALU, jumps) in a register of their
own beside w_val, so retiming's move of w_val's register into the load
data's select would not reach them; operand b holding the I-type
immediate (selected in D), taking the immediate select off the shifter
and the compare; LUI / AUIPC through the link's path; a copy of the D$
tags without the write bypass for the hit compares, and four copies of
the hit way for the load data select; 2-bit encoded forward selects in
copies per consumer. Over seeds 1-6 it did not beat the RTL without it
(mean -0.075 ns, 3 passing, against -0.009 ns, 3 passing): the ALU loop
got shorter, but a load result's forward path stays retimed (the D$ hit
compare into W, then W's select in front of E), the operand registers'
hold select grew, and the encoded selects first sat a LUT deeper in D,
after the I$ way RAM (-0.20 ns mean; computed per I$ way, they needed
`keep` on the per-way compares, or synthesis compared the way-selected
word instead). The RTL is kept in the studio build area (rtl-build/t15).
What limits this RTL is the load-use loop (D$ tag RAM, hit, W, the
forwarding select, the ALU or the address add), which retiming balances
across M and E: a D$ way prediction (like the I$'s) would take the tag
compare off the load data.

Tried and dropped: retiming off (above); register copies of `rd_pend`
kept out of retiming, and the map row's tile table in LUT RAM (both worse
over the seeds); a result select for bit 0 of its own and a JALR target
add of its own (better on the seeds this RTL misses, worse on others).
What limits this RTL now is mostly the forwarding loop through the ALU
into bit 0 of the result, a different path at each seed within +-0.4 ns.

Faster clocks: at 110 MHz a few hundred endpoints of this RTL would fail,
about two thirds of them the I$ fetch loop (a RAM output, a LUT or two,
the address of about 125 RAM blocks); at 125 MHz thousands. The fetch
loop, the single-cycle forwarding loop through the ALU and the load data
loop (D$ RAM, W, forwarding, D$ address) would need more pipeline stages
(a registered I$ output, registered load data), at a cost in cycles per
instruction, and the framework's scaler input runs on the same clock.

Dual issue (a study, not in the RTL): rv32sim's `dual_issue` modes say
how much pairing an ALU instruction with the one before it would save on
the 31 benchmark carts: 8.1% of cycles with only an independent ALU op as
the second (8.6% once p8c orders code for it, `P8C_DUAL=1`), 11.1% /
11.7% when the second may also be a load or store, 15% with pairs at any
address (not only an even word and the next). A timing proxy of the
first mode (studio rtl-build/t22: lane 2's decode, the pairing check, a
second ALU with forwarding from both lanes into both, the fetch address
`d_pc + 8` when the decode pair issues; its results are only XORed into
a CSR) missed by 1.33 ns over seeds 1-6 (all failing; this RTL -0.07 ns,
2 passing), with 2% more ALMs. Nearly all its failing paths were the I$
fetch loop: the pairing decision, made on the word the I$ RAM just
delivered, chose the next fetch address (-1.0 to -1.6 ns); the doubled
forwarding into the ALUs came next (e2 operands into m2_result, -0.5 to
-0.7 ns). At 100 / (10 + 1.33) MHz the saving would be gone. A design
worth trying would take pairing off the fetch loop (predecoded pair bits
written into the I$ on a fill, or a fetch queue two words wide that runs
ahead of issue) and keep lane 2's forwarding to lane 1's results only.
