# P8 core. Quartus and Verilator run in Docker (see README.md).
#
#   make          the core: output_files/p8.rbf, compiled again when a source changes
#   make core     the core as released: dist/P8_<date>.rbf, if it meets timing
#   make bios     the BIOS from a mister_p8 checkout (MISTER_P8): dist/boot.rom
#   make sim      the Verilator model: sim/obj_dir/Vp8_soc
#   make test     RV32IM and Zbb self-tests on the model
#   make splash   a new rtl/splash.hex into the last compile, without a new fit
#   make release VERSION=1.1 [DRY=1]
#                 tag, push and publish v1.1 with the core, the BIOS and
#                 docs/release-notes-1.1.md (scripts/release.sh); DRY=1 only checks
#   make clean    remove Quartus, Verilator and dist output

SIM_IMAGE := mister-p8-verilator
QUARTUS := scripts/quartus.sh .
# the BIOS is not part of this repository: it is built in its own
MISTER_P8 ?= ../mister_p8

CORE_TOP := p8.qpf p8.qsf p8.sdc p8.srf p8.sv files.qip
CORE_SRC := $(CORE_TOP) $(shell git ls-files rtl sys)
# the released core's date is its sources' last commit, so the same sources
# always give the same name
DATE := $(shell git log -1 --format=%cd --date=format:%Y%m%d -- $(CORE_TOP) rtl sys)
CORE := dist/P8_$(DATE).rbf
BIOS := dist/boot.rom
NOTES = docs/release-notes-$(VERSION).md

ifneq ($(filter release,$(MAKECMDGOALS)),)
ifeq ($(VERSION),)
$(error make release needs VERSION, e.g. make release VERSION=1.1)
endif
endif

.DELETE_ON_ERROR:

rbf: output_files/p8.rbf

core: $(CORE)

bios: $(BIOS)

# Step by step rather than quartus_sh --flow compile, whose parallel
# synthesis crashes or hangs under Rosetta (Docker on Apple Silicon)
output_files/p8.rbf: $(CORE_SRC) build_id.v
	$(QUARTUS) quartus_map --parallel=1 --read_settings_files=on --write_settings_files=off p8 -c p8
	$(QUARTUS) quartus_cdb --read_settings_files=off --write_settings_files=off p8 -c p8 --merge=on
	$(QUARTUS) quartus_fit --read_settings_files=off --write_settings_files=off p8 -c p8
	$(QUARTUS) quartus_asm --read_settings_files=off --write_settings_files=off p8 -c p8
	$(QUARTUS) quartus_sta p8 -c p8

# The date the core reports (BUILD_DATE): its sources' last commit, as in
# its name, rather than the day it is compiled (the flow's sys/build_id.tcl),
# so the same sources compile to the same core. Written only when it
# changes; Quartus in Docker leaves it owned by root, hence rm.
BUILD_ID := `define BUILD_DATE "$(patsubst 20%,%,$(DATE))"
build_id.v: FORCE
	@[ "$$(cat $@ 2>/dev/null)" = '$(BUILD_ID)' ] || { rm -f $@; printf '%s' '$(BUILD_ID)' > $@; }

$(CORE): output_files/p8.rbf | dist
	scripts/check-timing.sh output_files/p8.sta.rpt
	cp $< $@

# cargo knows whether the BIOS needs building again, so this always asks it
$(BIOS): FORCE | dist
	$(MISTER_P8)/scripts/build-bios.sh $(abspath $@)

dist:
	mkdir -p $@

release: $(CORE) $(BIOS) $(NOTES)
	scripts/release.sh $(if $(DRY),-n) $(VERSION) $^ $(MISTER_P8)

sim-image:
	docker build -q -t $(SIM_IMAGE) sim > /dev/null

sim: sim-image
	$(MAKE) -C sim docker

test: sim-image
	sim/cpu-tests.sh

splash:
	scripts/update-splash.sh

# Quartus runs as root in its container, so its output is removed there too
clean:
	$(MAKE) -C sim clean
	$(QUARTUS) rm -rf db incremental_db output_files greybox_tmp hc_output simulation \
		build_id.v c5_pin_model_dump.txt PLLJ_PLLSPE_INFO.txt jtag.cdf
	rm -rf dist

FORCE:

.PHONY: rbf core bios release sim-image sim test splash clean FORCE
