| Culture: 1024 slime mould cells grow on a microscope slide. Each one looks
| ahead, left and right, turns to the freshest trail, steps, and leaves its own.
| How sharply they turn changes over time, so the network never settles.
| Keys pour cells on the slide, space scatters the colony.
| A needle falls through the culture and plays a note on every vein it touches.
|
| Fits in the boot block of an Amiga floppy: 1024 bytes, 12 of them the header.
| Needs no more than an A500: a 68000, the original chips, 512 KB.
|
| A 7 MHz 68000 has no time to blur and fade a screen, so nothing here does:
|  - a trail is a time stamp. Each 4 x 4 block of the slide remembers when a
|    cell last stood on it, and the freshest stamp is the strongest trail;
|  - the picture is four bitplanes that take turns. The cells draw in one of
|    them for four steps, then in the next, which the blitter wipes first. The
|    colours do the fading: each step the palette is written again, so that
|    every colour number shows the age of the newest plane it has a bit in.

        .set CELLS, 1024
        .set SPREAD, 32         | a key moves one cell in this many, each step
        .set TABLE, 384*8       | headings -64..319: junk, place, step x, step y
        .set CELLMEM, CELLS*8   | x, y (256 = a pixel, 65536 = the slide), junk, heading
        .set LISTMEM, 40        | copper list and one wave of sound
        .set PLANE, 8192        | 256 x 256 pixels
        .set OURS, TABLE+CELLMEM+LISTMEM+4*PLANE+65536

        .set FIRST, TABLE-512           | from heading 0 in the table: first cell
        .set PLANES, FIRST+CELLMEM+LISTMEM

        .set ALLOCMEM, -198     | exec.library
        .set DOIO, -456
        .set TD_MOTOR, 9        | trackdisk.device
        .set FRAMES, 0xbfe801   | CIA A: counts the frames
        .set KEYS, 0xbfec01     | CIA A: the last key, as the keyboard sent it

        .set DMACONR, 0x002     | the custom chips, from 0xdff000
        .set BLTCON0, 0x040
        .set BLTDPT, 0x054
        .set BLTSIZE, 0x058
        .set BLTDMOD, 0x066
        .set VHPOSR, 0x006
        .set COP1LC, 0x080
        .set DIWSTRT, 0x08e
        .set DDFSTRT, 0x092
        .set DMACON, 0x096
        .set AUD0LC, 0x0a0
        .set AUD0LEN, 0x0a4
        .set AUD0PER, 0x0a6
        .set AUD0VOL, 0x0a8
        .set AUD1LC, 0x0b0
        .set AUD1LEN, 0x0b4
        .set AUD1PER, 0x0b6
        .set AUD1VOL, 0x0b8
        .set BPL1PTH, 0x0e0
        .set BPLCON0, 0x100
        .set BPLCON3, 0x106
        .set BPL1MOD, 0x108
        .set COLOR00, 0x180
        .set FMODE, 0x1fc

        .text
        .ascii  "DOS\0"
        .long   0               | checksum, filled in by mkadf.py
        .long   880

| Kickstart jumps here with exec.library in a6 and the request that read this
| block in a1. It keeps running: it answers the keyboard and counts the frames.
        move.w  #TD_MOTOR,28(a1)
        clr.l   36(a1)          | drive motor off
        jsr     DOIO(a6)
        move.l  #OURS,d0
        move.l  #0x10002,d1     | chip memory, cleared
        jsr     ALLOCMEM(a6)
        move.l  d0,a3
        add.l   #OURS-32768,d0
        move.l  d0,a0           | middle of the time stamps
        lea     0xdff000,a5
        move.w  #0x7f8,d0       | a heading is 0..255, times 8
        move.w  #0xfcfc,d6      | a place is y * 256 + x; this makes it a block
        move.w  VHPOSR(a5),d1   | random: where the beam is now, so no two
                                | boots are alike
        move.l  #0x01000000,-(sp) | (sp): the time, in steps. 2(sp): in frames

| A sine and cosine for each heading, from a point that walks round a circle
| of 12 pixels. That is how far a cell looks; it steps an eighth of it.
        lea     512(a3),a2
        move.w  #-3072,d2
        moveq   #0,d3
        move.w  #TABLE/8-1,d7
1:      move.w  d3,d4
        clr.b   d4
        move.w  d2,d5
        asr.w   #8,d5
        add.w   d5,d4
        move.l  d4,(a3)+        | the place 12 pixels ahead, from here
        move.w  d2,d5
        asr.w   #3,d5
        move.w  d5,(a3)+
        move.w  d3,d5
        asr.w   #3,d5
        move.w  d5,(a3)+
        move.w  d3,d5
        muls    #1608,d5        | 65536 * 2 pi / 256
        swap    d5
        add.w   d5,d2
        move.w  d2,d5
        muls    #1608,d5
        swap    d5
        sub.w   d5,d3
        dbf     d7,1b

| cells: all start in one drop, facing every way
        move.w  #CELLS-1,d7
1:      move.l  #0x80008000,(a3)+
        move.w  d7,d2
        lsl.w   #3,d2
        and.w   d0,d2
        move.l  d2,(a3)+
        dbf     d7,1b

| a copper list that points at the four bitplanes, each frame
        move.l  a3,COP1LC(a5)
        lea     LISTMEM(a3),a1
        move.w  #BPL1PTH,d3
        moveq   #3,d7
1:      move.w  d3,(a3)+
        move.l  a1,(a3)
        addq.l  #2,a3
        addq.w  #2,d3
        move.w  d3,(a3)+
        move.w  a1,(a3)+
        addq.w  #2,d3
        lea     PLANE(a1),a1
        dbf     d7,1b
        moveq   #-2,d2
        move.l  d2,(a3)+

        move.w  #0x7f80,(a3)    | a square wave, for both speakers
        move.l  a3,AUD0LC(a5)
        move.l  a3,AUD1LC(a5)
        moveq   #1,d2
        move.w  d2,AUD0LEN(a5)
        move.w  d2,AUD1LEN(a5)
        move.w  d3,AUD0PER(a5)  | any pitch will do, but not 0: Kickstart 1.3
        move.w  d3,AUD1PER(a5)  | leaves that, and the first sample would hang

| the screen: 256 x 256 pixels in the middle, 16 colours
        move.l  #0x2ca12ca1,DIWSTRT(a5)
        move.l  #0x004800c0,DDFSTRT(a5)
        move.l  #0x42000000,BPLCON0(a5)
        moveq   #0,d2
        move.l  d2,BPL1MOD(a5)
        move.w  d2,BPLCON3(a5)  | these two for the A1200 and A4000
        move.w  d2,FMODE(a5)
        move.w  #0x0ffe,COLOR00(a5)
        move.l  #0x01000000,BLTCON0(a5) | the blitter only clears
        move.w  d2,BLTDMOD(a5)
        move.w  #0x0020,DMACON(a5)      | no sprites
        move.w  #0x83c3,DMACON(a5)      | bitplanes, copper, blitter, sound

frame:
        addq.w  #1,(sp)
        move.w  (sp),d2
        moveq   #3,d4
        and.w   d2,d4           | steps the newest plane has had
        lsr.w   #2,d2
        and.w   #3,d2           | the newest plane
        moveq   #0x22,d5
        rol.b   d2,d5           | its bit, in twice a colour number
        ror.w   #3,d2
        lea     PLANES(a2),a1
        add.w   d2,a1
        tst.w   d4
        bne.s   1f
        move.l  a1,BLTDPT(a5)   | it was the oldest until now: wipe it
        move.w  #0x4010,BLTSIZE(a5)

| three frames to a step. A faster Amiga waits here, a slower one goes on.
1:      move.b  FRAMES,d3
        sub.b   2(sp),d3
        subq.b  #3,d3
        bcs.s   1b
        addq.b  #3,d3
        add.b   d3,2(sp)

| palette: a stained slide, indigo - violet - pink - cream. From the oldest
| plane to the newest, give its colour to every number with its bit set.
        add.w   d4,d4
        lea     stain+24(pc),a4
        add.w   d4,a4
        lea     COLOR00(a5),a6
        moveq   #3,d2
1:      rol.b   #1,d5
        moveq   #30,d3
2:      move.b  d3,d4
        and.b   d5,d4
        beq.s   3f
        move.w  (a4),(a6,d3.w)
3:      subq.w  #2,d3
        bne.s   2b
        subq.l  #8,a4           | the next plane is four steps younger
        dbf     d2,1b

| keyboard: space scatters the colony, any other key pours cells on the slide
| at the place that key has on the keyboard
        move.b  KEYS,d2
        not.b   d2
        ror.b   #1,d2
        cmp.b   #0x40,d2
        bhi.s   3f              | no key, or none with a place
        bne.s   1f
        or.w    #0xf0,(sp)      | space: skip to the next round. They walk
        add.w   #0x10,(sp)      | straight on for a while.
        bra.s   3f
| (eight notes, here to be in reach: F6 D6 C6 A5 F5 D5 C5 A4)
notes:  .byte   79, 94, 106, 126, 159, 189, 212, 252
1:      move.w  d2,d3
        ror.w   #4,d3
        add.w   #0x0800,d3      | x: 16 pixels a key
        and.w   #0x30,d2
        addq.w  #8,d2
        ror.w   #6,d2           | y: 64 pixels a row
        move.w  d1,d4
        and.w   #SPREAD*8-8,d4
        lea     FIRST(a2),a3
        add.w   d4,a3
        moveq   #CELLS/SPREAD-1,d5
2:      move.w  d3,(a3)+
        move.w  d2,(a3)
        lea     SPREAD*8-2(a3),a3
        dbf     d5,2b
3:

| needle: 12 lines down and 3 pixels right each step
        move.w  (sp),d3
        mulu    #0x0c03,d3
        move.w  d3,d4
        and.w   d6,d4
        move.w  (sp),d5
        sub.w   (a0,d4.w),d5    | how long ago was a cell here?
        swap    d7              | the other half of d7 is how loud
        subq.w  #8,d5
        bcc.s   1f
        rol.w   #3,d3           | eight notes, down the slide
        and.w   #7,d3
        moveq   #0,d5
        move.b  notes(pc,d3.w),d5
        lsl.w   #4,d5
        move.w  d5,AUD0PER(a5)
        move.w  d5,AUD1PER(a5)
        moveq   #64,d7
1:      move.w  d7,AUD0VOL(a5)
        move.w  d7,AUD1VOL(a5)
        lsr.w   #1,d7           | and the note dies away
        swap    d7

        move.w  (sp),d2
        add.w   d2,d2
        and.w   #0x1e0,d2
        move.w  d2,a4           | how far they turn: 0..60, 16 steps each

| d4 = the place, d2 = a heading: is the trail there fresher than d5?
        .macro  look
        move.w  2(a2,d2.w),d3
        add.w   d4,d3
        and.w   d6,d3
        move.w  (a0,d3.w),d3
        cmp.w   d5,d3
        bls.s   9f
        move.w  d3,d5
        move.w  d2,a6           | then turn that way
9:
        .endm

1:      btst    #6,DMACONR(a5)  | the wipe must be done before they draw
        bne.s   1b
        lea     FIRST(a2),a3
        move.w  #CELLS-1,d7
cell:   move.w  2(a3),d4
        move.b  (a3),d4
        move.w  6(a3),d2
        move.w  d2,a6           | straight on, with the trail there in d5
        move.w  2(a2,d2.w),d3
        add.w   d4,d3
        and.w   d6,d3
        move.w  (a0,d3.w),d5
        add.w   a4,d2
        look
        sub.w   a4,d2
        sub.w   a4,d2
        look
        add.w   d4,d1           | random: the sum of all places so far
        moveq   #0x78,d3
        and.w   d1,d3           | a wobble
        add.w   a6,d3
        sub.w   #0x38,d3
        and.w   d0,d3
        move.w  4(a2,d3.w),d2
        add.w   d2,(a3)+
        move.w  (a3),d4
        add.w   6(a2,d3.w),d4
        move.w  d4,(a3)+
        move.l  d3,(a3)+
        move.b  -8(a3),d4       | the new place
        move.b  d4,d2
        not.b   d2
        move.w  d4,d3
        and.w   d6,d3
        move.w  (sp),(a0,d3.w)  | the time
        lsr.w   #3,d4
        bset    d2,(a1,d4.w)    | and a dot
        dbf     d7,cell
        bra.w   frame

| colours of the planes by age, 0..15 steps: a new one is drawn in for four
stain:  .word   0x006, 0x006, 0x006, 0x006, 0x207, 0x407, 0x618, 0x818
        .word   0x929, 0xb3a, 0xc4a, 0xd6b, 0xe7b, 0xe9c, 0xfbc, 0xfdd
