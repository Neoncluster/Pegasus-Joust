AAMBER PEGASUS JOUST V0.33d — MAME PERFORMANCE PROFILE
====================================================

Purpose
-------
Measure actual elapsed emulated 6809 CPU cycles during normal gameplay,
without injecting diagnostic instructions into the game. Use the exact
V0.33d binary (load address $5000). The included binary and source are
unchanged, and the source was rebuilt byte-for-byte with the existing
restricted assembler. No FIRQ, video, movement, rendering or upload limit
changes have been made.

Setup on your Mac
-----------------
1. Extract these files into /Users/philip/Pegasus/JOUST/ (or another directory
   and adjust paths accordingly).
2. Start your existing Pegasus MAME build using your usual arguments, adding
   -debug -log if not already present. Keep the same machine, MON ROM and
   hardware/FIRQ configuration as your normal playtest. The -log option is
   required for error.log; the file normally appears in MAME's working directory.
3. Load V0.33d and start it as usual. If already loaded, do not reload in the
   middle of gameplay. Enter the debugger when the game is ready or playing.
   The following debugger load command is provided for a fresh session:

   load /Users/philip/Pegasus/JOUST/joust_v033d_speed_test.bin,5000

   Start the game at $5000 using your usual Pegasus launch procedure.
4. In the MAME debugger console, enter:

   source /Users/philip/Pegasus/JOUST/joust_v033d_profile.cmd
   g

   The script clears existing execution breakpoints and installs 16 automatic
   logging breakpoints. Use a fresh debugger session if you need to preserve
   other breakpoints. It does not modify emulated RAM or registers. If MAME
   reports a command error, stop and send the exact error instead of assuming
   the capture succeeded.
5. Play for around 30–60 seconds, preferably across both quieter and busier
   screens. A restart is not necessary. Host-side debugger overhead may make
   the game feel slower; do not judge gameplay speed by this capture.
6. Break into the debugger, type bpclear to stop profiling, then quit MAME
   normally so the log is closed. Send error.log back. If you wish, rename it
   joust_v033d_profile.log to distinguish it from other MAME logs.

Optional local analysis (Python 3, standard library only):
   python3 analyze_joust_v033d_profile.py /path/to/error.log

The script reports elapsed emulated cycles, per-phase breakdowns, cache
hits/misses, uploads, dirty cells, wait counts, full-screen rebuilds and
results grouped by active enemy count. It writes a per-update CSV. It
rejects incomplete frames and inconsistent counters. No actual gameplay
profile is included yet; the parser was tested with synthetic events only.

Measurement boundaries
----------------------
P -> R: game logic and actor physics/AI
R -> Q: sprite construction, cache lookup, background restoration, HUD
Q -> D: queued UDG transfers, wait time, keyboard polling
D -> E: screen writes, full-screen copy when needed and dirty-list compaction
E -> next P: return and next-loop input handling (including any waits)
W/w: FRAMEWAIT entry and pre-RTS end
U1/u1 and U2/u2: single and paired UDG upload entry and pre-RTS end
S/s: keyboard polling entry and pre-RTS end
M/H/C: cache miss, mapped tile, and composite bitmap events

Subroutine measurements exclude the final RTS and caller instructions.
Phase measurements include elapsed FIRQ activity in MAME. Wait, upload and
scan measurements are subdivisions of those phase totals, not additional
costs. These are not physical Pegasus measurements; they depend on the
accuracy of the MAME build and ROM. Debugger compatibility has not been
verified by running MAME in this environment.

MAME reference: https://docs.mamedev.org/debugger/breakpoint.html
https://docs.mamedev.org/debugger/general.html
