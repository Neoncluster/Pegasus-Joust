JOUST V0.33e — renderer-only speed test
Load address $5000. V0.33d remains the fallback.
The gameplay, collision, troll, FIRQ, upload and frame wait routines remain unchanged.
The composite-cache experiment was rejected for this release: it saved 482 uploads over 3600 synthetic frames but increased work in overlap-heavy scenes.
Renderer-only version: 3,600 matched synthetic frames, 5,223,790 -> 4,999,536 interpreted rendering instructions, same 22,260 uploads. These are not full emulation or physical hardware speed measurements.
To profile, use the same MAME configuration with -debug -log that produced the V0.33d log.
Debugger commands:
load /Users/philip/Pegasus/JOUST/joust_v033e_speed_test.bin,5000
source /Users/philip/Pegasus/JOUST/joust_v033e_profile.cmd
do pc=0x5000
g
Play, break into debugger, bpclear, quit MAME and send error.log. Do not use the old V0.33d profile script because renderer addresses moved.
