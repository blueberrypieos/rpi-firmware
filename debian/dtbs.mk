# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 The Blueberry Pie OS Authors
#
# usage: make -f debian/dtbs.mk [DTC=dtc] [CPP=cpp] [O=dtbs] [all|check]
#   all    builds the DTBs and overlays from linux/ into O.
#   check  builds them and compares them with the shipped files.
#          With dtc 1.7.2 they are identical.

DTC ?= dtc
ifneq ($(filter default undefined,$(origin CPP)),)
CPP := cpp
endif
O ?= dtbs
LINUX := linux
ARM := $(LINUX)/arch/arm/boot/dts/broadcom
ARM64 := $(LINUX)/arch/arm64/boot/dts/broadcom
OVERLAYS := $(LINUX)/arch/arm/boot/dts/overlays

DTBS_ARM := bcm2711-rpi-4-b bcm2711-rpi-400 bcm2711-rpi-cm4
DTBS_ARM64 := bcm2712-rpi-5-b bcm2712d0-rpi-5-b bcm2712-d-rpi-5-b bcm2712-rpi-500 \
	bcm2712-rpi-cm5-cm5io bcm2712-rpi-cm5-cm4io bcm2712-rpi-cm5l-cm5io bcm2712-rpi-cm5l-cm4io
DTBOS := disable-bt vc4-kms-v3d-pi4 vc4-kms-v3d-pi5 gpio-fan pwm pwm-2chan \
	uart2 uart3 uart4 uart5 uart1-pi5 uart2-pi5 uart3-pi5 uart4-pi5

CPPFLAGS := -nostdinc -I $(LINUX)/include -undef -D__DTS__ -x assembler-with-cpp
DTC_WARN := -Wno-unique_unit_address -Wno-unit_address_vs_reg -Wno-avoid_unnecessary_addr_size \
	-Wno-alias_paths -Wno-graph_child_address -Wno-interrupt_map -Wno-simple_bus_reg
DTCO_WARN := -Wno-avoid_default_addr_size -Wno-gpios_property -Wno-i2c_bus_reg \
	-Wno-interrupt_provider -Wno-interrupts_property -Wno-label_is_string \
	-Wno-pci_device_bus_num -Wno-reg_format -Wno-spi_bus_reg

all: $(DTBS_ARM:%=$(O)/%.dtb) $(DTBS_ARM64:%=$(O)/%.dtb) $(O)/overlays/overlay_map.dtb \
	$(DTBOS:%=$(O)/overlays/%.dtbo)

$(O)/%.dtb: $(ARM)/%.dts
	mkdir -p $(@D)
	$(CPP) $(CPPFLAGS) -o $@.tmp $<
	$(DTC) -@ -o $@ -b 0 -i $(<D)/ $(DTC_WARN) $@.tmp
	rm -f $@.tmp

$(O)/%.dtb: $(ARM64)/%.dts
	mkdir -p $(@D)
	$(CPP) $(CPPFLAGS) -o $@.tmp $<
	$(DTC) -@ -o $@ -b 0 -i $(<D)/ $(DTC_WARN) $@.tmp
	rm -f $@.tmp

$(O)/overlays/overlay_map.dtb: $(OVERLAYS)/overlay_map.dts
	mkdir -p $(@D)
	$(CPP) $(CPPFLAGS) -o $@.tmp $<
	$(DTC) -o $@ -b 0 -i $(<D)/ $(DTC_WARN) $@.tmp
	rm -f $@.tmp

$(O)/overlays/%.dtbo: $(OVERLAYS)/%-overlay.dts
	mkdir -p $(@D)
	$(CPP) $(CPPFLAGS) -o $@.tmp $<
	$(DTC) -@ -H epapr -O dtb -o $@ -b 0 -i $(<D)/ $(DTC_WARN) $(DTCO_WARN) $@.tmp
	rm -f $@.tmp

check: all
	set -e; for f in $(DTBS_ARM) $(DTBS_ARM64); do cmp $(O)/$$f.dtb $$f.dtb; done
	set -e; for f in overlay_map.dtb $(DTBOS:%=%.dtbo); do cmp $(O)/overlays/$$f overlays/$$f; done

.PHONY: all check
