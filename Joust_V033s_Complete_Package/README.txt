AAMBER PEGASUS JOUST — V0.33s
Release candidate / cache corruption fix — 12 December 2026

PLAY THIS FILE: joust_v033s_cache_corruption_fix.bin
27,648 bytes ($6C00). Load and execute at $5000; last byte $BBFF.
Expanded 28K Pegasus configuration. Not a stock 4K ROM image.

MAME (Mac debugger)
Restart MAME if previously testing V0.33r. Use your existing working
Pegasus machine and monitor configuration. Extract the playable binary
into /Users/philip/Pegasus/JOUST (or adjust the path below):
  load /Users/philip/Pegasus/JOUST/joust_v033s_cache_corruption_fix.bin,5000
  do pc=0x5000
  g
A = left; S = right; Space = flap/start/restart; Esc = exit to monitor.
1 = advance one wave during active gameplay (temporary test key).

FEATURES
Approved 240x64 monochrome logo, original controls and Game Over font,
Space Invaders-style PRESS SPACE, 18-pixel control leading, Game Over
return to title after 400 frame waits (about 8 seconds at 50 Hz),
countdown, recessed spawn hatch, rise animation, troll hand and water,
egg bonuses 250/500/750/1000, respawn grace for up to 24 gameplay updates
or until leaving the hatch area.

V0.33s FIX
V0.33r placed executable instructions in writable sprite cache memory.
The reproduced overwrite at $A7A6 is addressed by relocating routines.
V0.33s retains the features and memory footprint of V0.33r.

BUILD
Python 3, standard library only for the restricted project assembler.
  python3 build.py
Rebuilds to a separate .rebuilt.bin and compares against the release.
Complete assembly source (.asm) includes all packed in-game artwork.
.lst is the generated address/byte listing; .sym is the symbol map.
No separate fonts or art are required for assembly.

REGRESSION
  python3 -m pip install Pillow
  python3 run_regression.py
Runs the archived V0.33s regression tests in a temporary directory.
See TEST_RESULTS.txt for actual packaging-time verification results.
The harness models selected instructions and hardware hooks; not full
6809 emulation or FIRQ/video timing verification.

STATUS
User reported this release looks very good in MAME. This archive is
not a new revision; the game binary and assembly source are unchanged.
Extended playtesting and physical Pegasus verification remain pending.
Occasional dynamic UDG capacity exhaustion is a separate known issue.
Remove the level skip only after approval for Gold Master.

FILES
Root: playable binary, source, listing, symbol map, assembler, build and
regression launchers, verification log and SHA256 checksums.
artwork/: approved title assets and historical layout previews.
regression/: tests, dependencies, cache map, historical patch generator,
and older comparison fixtures. V0.33r is faulty; do not play it.
