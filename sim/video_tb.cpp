// p8_video alone: the raster of each CRT scale (`scale` 0-5), measured
// on the outputs. Prints line and frame rates, sync widths, the active
// area and where it sits after the syncs, and how many lines each source
// row gets; writes the active picture as video_<scale>.ppm (the splash).
// usage: obj_dir/video/Vp8_video [scale...]   (default: all)
#include "Vp8_video.h"
#include "Vp8_video___024root.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <map>
#include <vector>

static const double CLK_MHZ = 100.0;

int main(int argc, char **argv) {
	Verilated::commandArgs(argc, argv);
	std::vector<int> scales;
	for (int i = 1; i < argc; i++) scales.push_back(atoi(argv[i]));
	if (scales.empty()) scales = {0, 1, 2, 3, 4, 5};
	static const char *names[] = {"1x", "1.5x", "1.75x", "2x", "3x", "4x"};
	int fails = 0;
	for (int sc : scales) {
		Vp8_video *v = new Vp8_video;
		v->scale = sc;
		v->cp_gnt = 0;
		v->present = 0;
		v->show_fps = 0;
		v->reset = 1;
		for (int i = 0; i < 4; i++) { v->clk = 0; v->eval(); v->clk = 1; v->eval(); }
		v->reset = 0;
		// frame 0 runs in; measure frame 2 (vs rising edge to rising edge)
		long clk = 0, vs_rise[4] = {0}, nvs = 0;
		int pvs = 0, phs = 0;
		long hs_rise = -1, line_clk = -1, hs_w = 0, hs_start = 0;
		int line = 0, line_vs = -1, vs_lines = 0;
		long act_start_in_line = -1;   // clocks from hs rise to the first active ce
		int first_act_line = -1, act_lines = 0, act_px = 0, cur_px = 0;
		int vs_start_line = -1;
		std::map<int, int> rows;       // source row -> lines
		std::vector<int> row_order;
		std::vector<unsigned> pic;
		int pic_w = 0;
		bool in_frame = false;
		while (nvs < 3) {
			v->clk = 0; v->eval(); v->clk = 1; v->eval(); clk++;
			int hs = v->hs, vs = v->vs;
			if (hs && !phs) {
				if (in_frame) {
					if (hs_rise >= 0) line_clk = clk - hs_rise;
					if (cur_px) { act_lines++; if (act_px == 0) act_px = cur_px; else if (act_px != cur_px) act_px = -1; }
					cur_px = 0;
					line++;
				}
				hs_rise = clk; hs_start = clk;
			}
			if (!hs && phs && in_frame) hs_w = clk - hs_start;
			if (vs && !pvs) {
				vs_rise[nvs++] = clk;
				if (nvs == 2) { in_frame = true; line = 0; vs_start_line = 0; }
				else if (nvs == 3) { vs_lines = line; break; }
			}
			if (!vs && pvs && in_frame && line_vs < 0) line_vs = line;
			if (in_frame && v->ce_pix && !v->hblank && !v->vblank) {
				if (cur_px == 0) {
					if (first_act_line < 0) first_act_line = line;
					if (act_start_in_line < 0) act_start_in_line = clk - hs_rise;
					int sy = v->rootp->p8_video__DOT__src_y;
					if (rows.find(sy) == rows.end()) row_order.push_back(sy);
					rows[sy]++;
				}
				cur_px++;
				pic.push_back((unsigned)v->r << 16 | (unsigned)v->g << 8 | v->b);
			}
			phs = hs; pvs = vs;
		}
		pic_w = act_px > 0 ? act_px : 128;
		double frame_clk = vs_rise[2] - vs_rise[1];
		double hz = CLK_MHZ * 1e6 / frame_clk, khz = CLK_MHZ * 1e3 / line_clk;
		int lines_total = (int)(frame_clk / line_clk + 0.5);
		// rows' line counts: a pattern summary
		std::map<int, int> hist;
		for (auto &r : rows) hist[r.second]++;
		printf("%-6s %6.3f Hz  %6.2f kHz  %3d lines  hsync %4.2f us  vsync %d lines  active %d x %d lines, from line %d after vsync, %5.2f us after hsync  rows %d-%d:",
		       names[sc], hz, khz, lines_total, hs_w / CLK_MHZ, line_vs, act_px, act_lines, first_act_line,
		       act_start_in_line / CLK_MHZ, row_order.empty() ? -1 : row_order.front(), row_order.empty() ? -1 : row_order.back());
		for (auto &h : hist) printf(" %d rows x %d lines", h.second, h.first);
		printf("\n");
		if (act_px != 128 || hz < 59.8 || hz > 60.1) { printf("  FAIL\n"); fails++; }
		// the picture
		char fn[32];
		snprintf(fn, sizeof fn, "video_%d.ppm", sc);
		FILE *f = fopen(fn, "wb");
		int h = (int)(pic.size() / pic_w);
		fprintf(f, "P6\n%d %d\n255\n", pic_w, h);
		for (size_t i = 0; i < (size_t)pic_w * h; i++) { unsigned c = pic[i]; fputc(c >> 16, f); fputc(c >> 8 & 255, f); fputc(c & 255, f); }
		fclose(f);
		delete v;
	}
	return fails ? 1 : 0;
}
