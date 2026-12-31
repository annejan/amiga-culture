# GNU binutils for the 68000. The prefix differs: m68k-linux-gnu- on Debian
# and Fedora, m68k-suse-linux- on openSUSE, m68k-elf- when built by hand.
CROSS ?= $(firstword $(foreach p,m68k-linux-gnu- m68k-suse-linux- m68k-elf-,\
           $(if $(shell command -v $(p)as),$(p))) m68k-linux-gnu-)

all: culture.adf

%.o: %.s
	$(CROSS)as -m68000 --register-prefix-optional -o $@ $<

# code only, as Kickstart loads it
%.bin: %.o
	$(CROSS)ld --oformat binary -Ttext 0 -e 0 -o $@ $<

# 880 KB disk image: the boot block with its checksum, and nothing else
%.adf: %.bin mkadf.py
	python3 mkadf.py $< $@

clean:
	rm -f culture.o culture.bin culture.adf

.PHONY: all clean
.DELETE_ON_ERROR:

# keep culture.bin: its size is the point
.SECONDARY:
