# Culture for the Amiga

1024 slime mould cells grow on a microscope slide, in a floppy boot block of
720 bytes.

![The network on an Amiga 500](culture.png)

Each cell looks ahead, left and right, turns to the freshest trail, steps, and
leaves its own trail. How sharply the cells turn changes over time, so the
network never settles. An invisible needle falls through the culture and plays
a note on every vein it touches.

This is an Amiga version of `culture.s`, a 446 byte PC boot sector from
[mbr-demos](https://github.com/annejan/mbr-demos). There is also a
[C64 version](https://github.com/annejan/c64-culture).

## Keys

- Space scatters the colony.
- Any other letter or digit drops cells on the slide, at the place that key has
  on the keyboard: Q lands on the left and P on the right.

## Run

`culture.adf` is ready to run: put it in the first drive of an emulator and
start the machine. With FS-UAE:

    fs-uae --amiga_model=A500 --floppy_drive_0=culture.adf

An Amiga 500 with 512 KB is enough. There is no file system on the disk, only
the boot block. If you write the image to a real floppy, all data on that floppy
is lost.

Tested in FS-UAE 3.2.35 as a PAL Amiga 500 (Kickstart 1.3, 512 KB) and Amiga
1200 (Kickstart 3.1), not yet on real hardware. Both run at the full speed of
16.7 steps per second.

## How it fits a 7 MHz 68000

There is no time to blur and fade a screen, so nothing here does:

- A trail is a time stamp. Each block of 4 x 4 pixels remembers when a cell last
  stood on it. The freshest stamp is the strongest trail.
- The picture is four bitplanes that take turns. The cells draw in one of them
  for four steps, then in the next one, which the blitter wipes first. The
  palette does the fading: each step it is written again, so that every colour
  shows the age of the newest dot.

## Build

You need `make`, Python 3 and GNU binutils for the 68000
(`cross-m68k-binutils` on openSUSE, `binutils-m68k-linux-gnu` on Debian):

    make

The build fails if the code is larger than the 1024 bytes of a boot block.
