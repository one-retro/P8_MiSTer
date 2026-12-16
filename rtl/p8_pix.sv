// p8.pset / p8.pget: one pixel of the PICO-8 screen at (x >> 16, y >> 16)
// while the draw state is plain (mister_p8 p8_gfx::pset_plain /
// pget_plain), else rd says "call the runtime" (1 / -1).
//
// The draw state it needs is kept here, written with PICO-8 RAM (the
// SoC's write port: the blitter's writes and the CPU's stores, a cycle
// late): the draw palette's low nibbles (0x5f00-0x5f0f), the clip
// rectangle (0x5f20-0x5f23), the pen (0x5f25), the camera (0x5f28-0x5f2b),
// whether there is a fill pattern (0x5f31-0x5f32, 0x5f33 bit 2), 0x5f34
// bit 0 (a colour argument may hold a pattern: compiled code stores pset's
// colour to 0x5f25 itself), the screen's page (0x5f55 with the map's,
// 0x5f56, mapped as p8_gfx::screen_page) and whether the bitplane mask (0x5f5e) is 0xff (0
// writes no plane: the software's path, as any other mask).
// They start as for RAM of zeros and have no reset (neither has the RAM).
//
// An operation starts in M once the blitter is done (hold) and no write
// to the draw state waits to be copied (s_v), then: the camera, the pen's
// colour, whether pset may draw (registers); the clip test and the
// screen word; its read (the PICO-8 RAM copy the blitter and the vblank
// copy read: the SoC gives this unit its address while rd); the nibble
// (pget) or the merged byte, written in the next cycle, with done. 5
// cycles; 3 when pset is clipped or either defers.
module p8_pix (
	input             clk,
	input             reset,
	input             start,       // M holds p8.pset / p8.pget (held until done)
	input             get,         // ... p8.pget
	input      [31:0] x,           // 16.16
	input      [31:0] y,
	input             hold,        // the blitter owns PICO-8 RAM
	input             off,         // PIX_OFF: pset defers
	// PICO-8 RAM writes (word address, byte enables), for the copies
	input             sn_we,
	input      [13:0] sn_wa,
	input       [3:0] sn_be,
	input      [31:0] sn_wd,
	// the read port while rd (data the cycle after)
	output reg        rd,
	output reg [13:0] raddr,
	input      [31:0] rdata,
	// the write port while we
	output reg        we,
	output reg [13:0] waddr,
	output reg  [3:0] wbe,
	output reg [31:0] wdata,
	output reg        done,        // a pulse: result valid
	output reg [31:0] result
);

// ---------------------------------------------------------------- draw state

// writes to 0x5f00-0x5f7f, registered
reg        s_v;
reg  [4:0] s_wi;
reg  [3:0] s_be;
reg [31:0] s_wd;
always @(posedge clk) begin
	s_v  <= sn_we && sn_wa[13:5] == 9'h0be;
	s_wi <= sn_wa[4:0];
	s_be <= sn_be;
	s_wd <= sn_wd;
end

reg  [3:0] pal [0:15];
reg  [7:0] cx0 = 8'd0, cy0 = 8'd0, cx1 = 8'd0, cy1 = 8'd0;
reg  [3:0] pen = 4'd0;
reg [15:0] camx = 16'd0, camy = 16'd0;
reg        fp_a = 1'b0, fp_b = 1'b0, fp_t = 1'b0, f34 = 1'b0;   // pattern bytes non-zero, 0x5f33 bit 2, 0x5f34 bit 0
reg  [2:0] sp = 3'd0;                                           // screen page >> 5
reg  [7:0] sbyte = 8'd0, mbyte = 8'd0;                          // 0x5f55, 0x5f56 as written
reg        bp = 1'b1;                                           // 0x5f5e not 0xff (RAM of zeros: 0)
integer pi;
initial for (pi = 0; pi < 16; pi = pi + 1) pal[pi] = 4'd0;

// the screen's page (p8_gfx::screen_page): 0x00, 0x60; 0x80 / 0xa0 / 0xc0 /
// 0xe0 unless the map (0x5f56 at 0x80 or above, which reaches to 0xffff)
// overlaps it; any other value 0x60
wire [7:0] sb_n  = s_be[1] ? s_wd[15:8] : sbyte;
wire [7:0] mb_n  = s_be[2] ? s_wd[23:16] : mbyte;
wire       up_ok = (sb_n & 8'h9f) == 8'h80 && !(mb_n[7] && {1'b0, mb_n} < {1'b0, sb_n} + 9'h20);
always @(posedge clk) begin
	if (s_v) begin
		for (pi = 0; pi < 4; pi = pi + 1)
			if (s_wi[4:2] == 3'd0 && s_be[pi]) pal[{s_wi[1:0], pi[1:0]}] <= s_wd[8 * pi +: 4];
		case (s_wi)
			5'd8: begin
				if (s_be[0]) cx0 <= s_wd[7:0];
				if (s_be[1]) cy0 <= s_wd[15:8];
				if (s_be[2]) cx1 <= s_wd[23:16];
				if (s_be[3]) cy1 <= s_wd[31:24];
			end
			5'd9: if (s_be[1]) pen <= s_wd[11:8];
			5'd10: begin
				if (s_be[0]) camx[7:0]  <= s_wd[7:0];
				if (s_be[1]) camx[15:8] <= s_wd[15:8];
				if (s_be[2]) camy[7:0]  <= s_wd[23:16];
				if (s_be[3]) camy[15:8] <= s_wd[31:24];
			end
			5'd12: begin
				if (s_be[1]) fp_a <= s_wd[15:8] != 8'd0;
				if (s_be[2]) fp_b <= s_wd[23:16] != 8'd0;
				if (s_be[3]) fp_t <= s_wd[26];
			end
			5'd13: if (s_be[0]) f34 <= s_wd[0];
			5'd21: if (s_be[1] || s_be[2]) begin
				sbyte <= sb_n;
				mbyte <= mb_n;
				sp    <= (sb_n == 8'h00 || sb_n == 8'h60 || up_ok) ? sb_n[7:5] : 3'd3;
			end
			5'd23: if (s_be[2]) bp <= s_wd[23:16] != 8'hff;
			default: ;
		endcase
	end
end

// ---------------------------------------------------------------- operation

localparam P_IDLE = 3'd0, P_CLIP = 3'd1, P_READ = 3'd2, P_DATA = 3'd3, P_DONE = 3'd4;
reg   [2:0] ps;
reg         p_get, p_plain;
reg  signed [16:0] px, py;
reg   [3:0] p_col;
reg   [1:0] p_lane;
reg         p_hi;
wire  [7:0] p_byte = rdata[8 * p_lane +: 8];

always @(posedge clk) begin
	rd   <= 1'b0;
	we   <= 1'b0;
	done <= 1'b0;
	if (reset) begin
		ps <= P_IDLE;
	end else case (ps)
		P_IDLE: if (start && !hold && !s_v) begin
			p_get   <= get;
			px      <= {x[31], x[31:16]} - {camx[15], camx};
			py      <= {y[31], y[31:16]} - {camy[15], camy};
			p_col   <= pal[pen];
			p_plain <= get || !(fp_a || fp_b || fp_t || f34 || bp || off);
			ps      <= P_CLIP;
		end
		P_CLIP: begin
			raddr  <= {sp, py[6:0], px[6:3]};
			p_lane <= px[2:1];
			p_hi   <= px[0];
			if (!p_plain || px[16:7] != 10'd0 || py[16:7] != 10'd0
			    || {1'b0, px[6:0]} < cx0 || {1'b0, px[6:0]} >= cx1 || {1'b0, py[6:0]} < cy0 || {1'b0, py[6:0]} >= cy1) begin
				// pget: Gfx::pget (0x5f36 decides); pset: clipped (0) or the call (1)
				result <= p_get ? 32'hffff_ffff : {31'd0, !p_plain};
				done   <= 1'b1;
				ps     <= P_DONE;
			end else begin
				rd <= 1'b1;
				ps <= P_READ;
			end
		end
		P_READ: ps <= P_DATA;
		P_DATA: begin
			result <= p_get ? {12'd0, p_hi ? p_byte[7:4] : p_byte[3:0], 16'd0} : 32'd0;
			we     <= !p_get;
			waddr  <= raddr;
			wbe    <= 4'b0001 << p_lane;
			wdata  <= {4{p_hi ? {p_col, p_byte[3:0]} : {p_byte[7:4], p_col}}};
			done   <= 1'b1;
			ps     <= P_DONE;
		end
		default: ps <= P_IDLE;   // P_DONE: M takes the result
	endcase
end

endmodule
