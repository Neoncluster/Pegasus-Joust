# Joust

**Aamber Pegasus · 28 KB RAM · Motorola 6809 · v72**

Ride into the arena and knock rival riders from their mounts. Flap to gain height, aim to be above your opponent when you meet, then collect the egg before it hatches. Stay alert for the pterodactyl if a wave runs long.

![Joust title screen and first wave on the Aamber Pegasus](Screenshots/joust.gif)

## Controls

| Key | Action |
| --- | --- |
| Space | Start the game |
| A / S | Move left / right |
| Space | Tap to flap |

## Play on an expanded Pegasus

Download [AP_Joust_5000h.bin](AP_Joust_5000h.bin?raw=true). Load the raw binary at **$5000** and execute at **$5000**. The 28,002-byte image ends at $BD61.

[Assembly source](AP_Joust_5000h.asm) · Build with LWASM 4.26

```bat
lwasm --6809 --format=raw --output=AP_Joust_5000h.bin AP_Joust_5000h.asm
```

By Philip Lord. The animation was captured in the Pegasus FIRQ emulator with MON 3.0a.
