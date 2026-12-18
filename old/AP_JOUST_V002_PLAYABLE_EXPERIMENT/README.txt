AAMBER PEGASUS JOUST V0.02 — PLAYABLE EXPERIMENT
Independent native MC6809 game, using the approved 34x24 monochrome sprite sheet.
Target: expanded Pegasus (pegasusm), monitor with F818 PCG transfer and F822 menu vectors.
No replacement ROMs required. Do not replace the original V0.01 or any MON or Defender files.

MAME debugger, from the monitor:
  load /absolute/path/to/joust_v002.bin,5000,4bc9
  g
At the monitor prompt: G 5000
The load length is also listed in validation.txt (use that if rebuilding).

Controls: A = left, S = right, SPACE = flap (release and press again), Esc = exit.
Land on platforms, hit enemy riders from above, collect eggs before they hatch.
100 points for defeating a rider; 250 for collecting an egg. Three lives.
Avoid the lava at the sides of the bottom platform. After GAME OVER release and press SPACE.
Wave 1 has two enemies; later waves have three. Wave display caps at 9.

34x24 art is preserved exactly, rendered at four-pixel subcell phases. 8 poses and both directions.
27 static PCG patterns and 60 reserved actor slots (15 each). Cached patterns upload only on change.
Rendering uses shared tile background and a shadow screen. Overlapping actors or platforms may
obscure part of a sprite; player has drawing priority. Riders use the same art at present.
Actual speed, keyboard mapping, monitor ROM compatibility and flicker are not verified on MAME
or hardware. Target tick interval is 2 monitor clock ticks; if rendering overruns this, play slows.
No sound, pterodactyl, lava troll, special enemy types, cassette WAV, or title screen yet.
This is a playable-core experiment, not a finished arcade-accurate conversion.

Build: python3 build.py (requires Pillow); test: python3 test_cpu.py.
The test is a limited instruction-level simulator of the emitted 6809 binary, with the monitor
PCG transfer, clock and keyboard stubbed. It is NOT a cycle-accurate machine emulator.
The preview is reconstructed from the startup screen and PCG contents produced by that harness.
