#!/usr/bin/env python3
"""Make a bootable Amiga floppy image from boot block code.

usage: mkadf.py <code.bin> <disk.adf>

The code starts with the 12 byte header ("DOS\\0", checksum, root block). It
is padded to the two sectors of a boot block, the checksum is filled in, and
the rest of the 880 KB disk stays empty: there is no file system on it.
"""
import struct
import sys

BOOT = 1024
DISK = 80 * 2 * 11 * 512

code = open(sys.argv[1], "rb").read()
print(f"{sys.argv[1]}: {len(code)} of {BOOT} bytes")
if len(code) > BOOT:
    sys.exit("too big for the boot block")
boot = bytearray(code.ljust(BOOT, b"\0"))
boot[4:8] = bytes(4)
total = 0
for (word,) in struct.iter_unpack(">L", boot):
    total += word
    if total > 0xFFFFFFFF:  # the carry goes round
        total -= 0xFFFFFFFF
boot[4:8] = struct.pack(">L", 0xFFFFFFFF - total)
open(sys.argv[2], "wb").write(bytes(boot).ljust(DISK, b"\0"))
