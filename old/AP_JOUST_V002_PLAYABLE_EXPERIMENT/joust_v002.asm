; AP Joust experimental native 6809
        ORG $5000
START:
        ORCC #$10
        ANDCC #$BF
        LDA #$FF
        STA >$BDD7
        CLR >$BDD5
        CLR >$BDE0
        LDA #$10
        STA >$BDF8
        LDX #STATIC
        CLR >PATNO
UPLOAD:
        LDA >PATNO
        JSR [$F818]
        INC >PATNO
        LDA >PATNO
        CMPA #$1B
        LBLO UPLOAD
        LDA >$E602
        ORA #$02
        STA >$E602
        LDX #CACHE
        LDB #$78
CACHE_RESET:
        CLR ,X+
        DECB
        LBNE CACHE_RESET
NEWGAME:
        LDA #$03
        STA >LIVES
        LDA #$01
        STA >WAVE
        CLR >SCOREHI
        CLR >SCORELO
        CLR >FLAPOLD
        CLR >TICK
        CLR >OVER
        JSR RESPAWN
        JSR NEW_WAVE
        JSR RENDER
        LDA >$BDC2
        STA >LAST
LOOP:
        LDA >$BDC2
        SUBA >LAST
        CMPA #$02
        LBLO LOOP
        LDA >$BDC2
        STA >LAST
        JSR SCAN
        LDA >KEYS
        BITA #$08
        LBNE EXIT
        TST >OVER
        LBEQ PLAY
        LDA >KEYS
        BITA #$04
        LBEQ OVER_RELEASE
        TST >FLAPOLD
        LBEQ NEWGAME
        LBRA LOOP
OVER_RELEASE:
        CLR >FLAPOLD
        LBRA LOOP
PLAY:
        INC >TICK
        TST >INVUL
        LBEQ NOINV
        DEC >INVUL
NOINV:
        LDX #PLAYER
        LDA >KEYS
        ANDA #$03
        CMPA #$01
        LBEQ LEFT
        CMPA #$02
        LBEQ RIGHT
        LDA 2,X
        LBEQ H_DONE
        LBMI FRIC_NEG
        DECA
        LBRA SAVEVX
FRIC_NEG:
        INCA
        LBRA SAVEVX
LEFT:
        CLR 4,X
        LDA 2,X
        CMPA #$FC
        LBEQ H_DONE
        DECA
        LBRA SAVEVX
RIGHT:
        LDA #$01
        STA 4,X
        LDA 2,X
        CMPA #$04
        LBEQ H_DONE
        INCA
SAVEVX:
        STA 2,X
H_DONE:
        LDA >KEYS
        BITA #$04
        LBEQ RELEASE
        TST >FLAPOLD
        LBNE PMOVE
        LDA #$01
        STA >FLAPOLD
        JSR FLAP
        LBRA PMOVE
RELEASE:
        CLR >FLAPOLD
PMOVE:
        JSR PHYS
        LDA 1,X
        CMPA #$D8
        LBLO ENEMIES
        JSR DEATH
        TST >OVER
        LBNE FRAME
ENEMIES:
        LDX #ENEMY0
        LDA #$00
        STA >AIOFF
        JSR ENEMY_STEP
        TST >OVER
        LBNE FRAME
        LDX #ENEMY1
        LDA #$0D
        STA >AIOFF
        JSR ENEMY_STEP
        TST >OVER
        LBNE FRAME
        LDX #ENEMY2
        LDA #$1A
        STA >AIOFF
        JSR ENEMY_STEP
        TST >OVER
        LBNE FRAME
        TST >ENEMY0_STATE
        LBNE FRAME
        TST >ENEMY1_STATE
        LBNE FRAME
        TST >ENEMY2_STATE
        LBNE FRAME
        LDA >WAVE
        CMPA #$09
        LBEQ WAVECAP
        INC >WAVE
WAVECAP:
        JSR NEW_WAVE
FRAME:
        JSR RENDER
        LBRA LOOP
EXIT:
        LDA >$E602
        ANDA #$FD
        STA >$E602
        JMP [$F822]
RESPAWN:
        LDX #PLAYER
        LDA #$68
        STA 0,X
        LDA #$B8
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        LDA #$01
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDA #$2D
        STA >INVUL
        RTS
NEW_WAVE:
        LDX #ENEMY0
        LDA #$10
        STA 0,X
        LDA #$28
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        LDA #$01
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDX #ENEMY1
        LDA #$C2
        STA 0,X
        LDA #$58
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        LDA #$00
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDX #ENEMY2
        LDA #$64
        STA 0,X
        LDA #$78
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        LDA #$00
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDA >WAVE
        CMPA #$01
        LBNE NW_DONE
        CLR >ENEMY2_STATE
NW_DONE:
        RTS
DEATH:
        DEC >LIVES
        LBEQ DEAD
        JSR RESPAWN
        RTS
DEAD:
        LDA #$01
        STA >OVER
        LDA #$01
        STA >FLAPOLD
        CLR >PLAYER_STATE
        RTS
FLAP:
        LDA #$F8
        STA 3,X
        LDA #$06
        STA 5,X
        RTS
PHYS:
        LDA 0,X
        ADDA 2,X
        STA 0,X
        TST 5,X
        LBEQ NOSTROKE
        DEC 5,X
NOSTROKE:
        LDA >TICK
        BITA #$01
        LBNE GRAVDONE
        LDA 3,X
        CMPA #$06
        LBGE GRAVDONE
        INC 3,X
GRAVDONE:
        LDA 1,X
        STA >OLDY
        CLR 7,X
        LDA 3,X
        LBMI UP
        ADDA 1,X
        CMPA #$D8
        LBLO STOREY
        LDA #$D8
        LBRA STOREY
UP:
        ADDA 1,X
        LBLO STOREY
        CLRA
        CLR 3,X
STOREY:
        STA 1,X
        LDA 3,X
        LBMI PHYS_DONE
        LDA 0,X
        ADDA #$11
        STA >CENTER
        LDA >OLDY
        CMPA #$28
        LBHI PLAT0
        LDA 1,X
        CMPA #$28
        LBLO PLAT0
        LDA >CENTER
        CMPA #$28
        LBHS PLAT0
        LDA #$28
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT0:
        LDA >OLDY
        CMPA #$28
        LBHI PLAT1
        LDA 1,X
        CMPA #$28
        LBLO PLAT1
        LDA >CENTER
        CMPA #$48
        LBLO PLAT1
        CMPA #$A0
        LBHS PLAT1
        LDA #$28
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT1:
        LDA >OLDY
        CMPA #$28
        LBHI PLAT2
        LDA 1,X
        CMPA #$28
        LBLO PLAT2
        LDA >CENTER
        CMPA #$E0
        LBLO PLAT2
        LDA #$28
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT2:
        LDA >OLDY
        CMPA #$58
        LBHI PLAT3
        LDA 1,X
        CMPA #$58
        LBLO PLAT3
        LDA >CENTER
        CMPA #$30
        LBHS PLAT3
        LDA #$58
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT3:
        LDA >OLDY
        CMPA #$58
        LBHI PLAT4
        LDA 1,X
        CMPA #$58
        LBLO PLAT4
        LDA >CENTER
        CMPA #$B8
        LBLO PLAT4
        CMPA #$F8
        LBHS PLAT4
        LDA #$58
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT4:
        LDA >OLDY
        CMPA #$78
        LBHI PLAT5
        LDA 1,X
        CMPA #$78
        LBLO PLAT5
        LDA >CENTER
        CMPA #$58
        LBLO PLAT5
        CMPA #$98
        LBHS PLAT5
        LDA #$78
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT5:
        LDA >OLDY
        CMPA #$B8
        LBHI PLAT6
        LDA 1,X
        CMPA #$B8
        LBLO PLAT6
        LDA >CENTER
        CMPA #$28
        LBLO PLAT6
        CMPA #$D8
        LBHS PLAT6
        LDA #$B8
        STA 1,X
        CLR 3,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
PLAT6:
PHYS_DONE:
        RTS
ENEMY_STEP:
        LDA 6,X
        LBEQ ESTEP_DONE
        CMPA #$02
        LBEQ EGG_STEP
        LDA >PLAYER
        SUBA 0,X
        LBMI AI_LEFT
        LDA #$01
        STA 4,X
        LDA #$02
        LBRA AI_VX
AI_LEFT:
        CLR 4,X
        LDA #$FE
AI_VX:
        STA 2,X
        LDA >TICK
        ADDA >AIOFF
        ANDA #$0F
        LBNE AI_MOVE
        LDA 1,X
        CMPA >PLAYER_Y
        LBHI AI_FLAP
        CMPA #$64
        LBLO AI_MOVE
AI_FLAP:
        JSR FLAP
AI_MOVE:
        JSR PHYS
        LDA 1,X
        CMPA #$D8
        LBLO COMBAT
        LDA #$90
        STA 1,X
        JSR FLAP
COMBAT:
        TST >INVUL
        LBNE ESTEP_DONE
        JSR NEAR_X
        LBHS ESTEP_DONE
        LDA >PLAYER_Y
        SUBA 1,X
        LBMI PLAYER_ABOVE
        CMPA #$13
        LBHS ESTEP_DONE
        CMPA #$05
        LBLO BOUNCE
        JSR DEATH
        RTS
PLAYER_ABOVE:
        CMPA #$ED
        LBLO ESTEP_DONE
        CMPA #$FB
        LBHI BOUNCE
        LDA #$02
        STA 6,X
        CLR 2,X
        CLR 3,X
        CLR 8,X
        LDA #$10
        JSR ADD_SCORE
        RTS
BOUNCE:
        LDA 2,X
        NEGA
        STA 2,X
        LDA >PLAYER_VX
        NEGA
        STA >PLAYER_VX
        RTS
EGG_STEP:
        JSR PHYS
        LDA 1,X
        CMPA #$D8
        LBLO EGG_NEAR
        LDA #$B8
        STA 1,X
        LDA #$68
        STA 0,X
        CLR 3,X
EGG_NEAR:
        JSR NEAR_X
        LBHS EGG_TIMER
        LDA >PLAYER_Y
        SUBA 1,X
        LBPL EGG_ABS
        NEGA
EGG_ABS:
        CMPA #$14
        LBHS EGG_TIMER
        CLR 6,X
        LDA #$25
        JSR ADD_SCORE
        RTS
EGG_TIMER:
        INC 8,X
        LDA 8,X
        CMPA #$7D
        LBLO ESTEP_DONE
        LDA #$01
        STA 6,X
        JSR FLAP
ESTEP_DONE:
        RTS
NEAR_X:
        LDA >PLAYER
        SUBA 0,X
        LBPL NX_POS
        NEGA
NX_POS:
        CMPA #$15
        RTS
ADD_SCORE:
        PSHS A
        ANDA #$0F
        ASLA
        ASLA
        ASLA
        ASLA
        ADDA >SCORELO
        DAA
        STA >SCORELO
        LBHS SCORE_NOCARRY
        LDA #$01
        LBRA SCORE_CARRY
SCORE_NOCARRY:
        CLRA
SCORE_CARRY:
        STA >SCORECARRY
        PULS A
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA >SCORECARRY
        ADDA >SCOREHI
        DAA
        STA >SCOREHI
        RTS
SCAN:
        PSHS CC
        ORCC #$50
        LDA >$E602
        ANDA #$07
        STA >CTRL
        CLR >KEYS
        LDA #$BF
        STA >$E600
        LDA >CTRL
        ORA #$08
        STA >$E602
        LDA >$E602
        COMA
        STA >KEYRAW
        BITA #$20
        LBEQ NOLEFT
        LDA #$01
        STA >KEYS
NOLEFT:
        LDA >KEYRAW
        BITA #$80
        LBEQ NOESC
        LDA >KEYS
        ORA #$08
        STA >KEYS
NOESC:
        LDA >CTRL
        STA >$E602
        LDA >$E602
        COMA
        BITA #$10
        LBEQ NOFLAP
        LDA >KEYS
        ORA #$04
        STA >KEYS
NOFLAP:
        LDA #$7F
        STA >$E600
        LDA >CTRL
        ORA #$08
        STA >$E602
        LDA >$E602
        COMA
        BITA #$20
        LBEQ NORIGHT
        LDA >KEYS
        ORA #$02
        STA >KEYS
NORIGHT:
        LDA >CTRL
        STA >$E602
        LDA #$00
        STA >$E600
        PULS CC,PC
RENDER:
        LDX #BACKGROUND
        LDY #SHADOW
BGLOOP:
        LDD ,X++
        STD ,Y++
        CMPY #SHADOW_END
        LBLO BGLOOP
        LDA >SCOREHI
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$84
        STA >HUD486
        LDA >SCOREHI
        ANDA #$0F
        ADDA #$84
        STA >HUD487
        LDA >SCORELO
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$84
        STA >HUD488
        LDA >SCORELO
        ANDA #$0F
        ADDA #$84
        STA >HUD489
        LDA >LIVES
        ADDA #$84
        STA >HUD495
        LDA >WAVE
        ADDA #$84
        STA >HUD501
        LDX #ENEMY0
        LDA #$A0
        STA >SLOT
        LDD #$0000
        STD >CACHEOFF
        JSR DRAW_ACTOR
        LDX #ENEMY1
        LDA #$AF
        STA >SLOT
        LDD #$001E
        STD >CACHEOFF
        JSR DRAW_ACTOR
        LDX #ENEMY2
        LDA #$BE
        STA >SLOT
        LDD #$003C
        STD >CACHEOFF
        JSR DRAW_ACTOR
        LDX #PLAYER
        LDA #$CD
        STA >SLOT
        LDD #$005A
        STD >CACHEOFF
        JSR DRAW_ACTOR
        TST >OVER
        LBEQ SHOW
        LDX #OVER_TEXT
        LDY #SHADOW
        LEAY 202,Y
        LDB #$09
OVERLOOP:
        LDA ,X+
        STA ,Y+
        DECB
        LBNE OVERLOOP
SHOW:
        LDX #SHADOW
        LDY #$BE00
SHOWLOOP:
        LDD ,X++
        CMPD ,Y
        LBEQ SAME
        STD ,Y
SAME:
        LEAY 2,Y
        CMPY #$C000
        LBLO SHOWLOOP
        RTS
DRAW_ACTOR:
        LDA 6,X
        LBEQ DRAW_RETURN
        LDA 0,X
        STA >DX
        LSRA
        LSRA
        LSRA
        STA >COL0
        LDA 1,X
        STA >DY
        ANDA #$F0
        TFR A,B
        CLRA
        ASLB
        ROLA
        STD >ROWOFF
        LDA 6,X
        CMPA #$02
        LBEQ DRAW_EGG
        LDA 7,X
        LBEQ AIR
        LDA 2,X
        LBEQ IDLE
        LDA >TICK
        ANDA #$04
        LSRA
        LSRA
        INCA
        LBRA POSE
IDLE:
        CLRA
        LBRA POSE
AIR:
        LDA 5,X
        LBEQ GLIDE
        CMPA #$05
        LBHS WUP
        CMPA #$03
        LBHS WMID
        LDA #$05
        LBRA POSE
WUP:
        LDA #$03
        LBRA POSE
WMID:
        LDA #$04
        LBRA POSE
GLIDE:
        LDA 3,X
        CMPA #$04
        LBGE LANDPOSE
        LDA #$06
        LBRA POSE
LANDPOSE:
        LDA #$07
POSE:
        STA >POSEID
        LDA 4,X
        LBEQ FACE_OK
        LDA >POSEID
        ADDA #$08
        STA >POSEID
FACE_OK:
        LDA >POSEID
        ASLA
        ASLA
        ASLA
        STA >PHASE
        LDA >DY
        ANDA #$0C
        LSRA
        ADDA >PHASE
        STA >PHASE
        LDA >DX
        ANDA #$04
        LSRA
        LSRA
        ADDA >PHASE
        LDB #$1E
        MUL
        LDX #PHASES
        LEAX D,X
        STX >PTR
        LDD >CACHEOFF
        LDX #CACHE
        LEAX D,X
        STX >CPTR
        LDA #$03
        STA >ROWS
DRAWROW:
        LDA >COL0
        STA >COL
        LDA #$05
        STA >COLS
DRAWCELL:
        LDX >PTR
        LDD ,X++
        STX >PTR
        STD >PATPTR
        CMPD #0
        LBEQ NEXTCELL
        LDX >CPTR
        CMPD ,X
        LBEQ CACHED
        STD ,X
        LDX >PATPTR
        LDA >SLOT
        ANDA #$7F
        JSR [$F818]
CACHED:
        LDD >ROWOFF
        ADDB >COL
        ADCA #0
        LDX #SHADOW
        LEAX D,X
        LDA >SLOT
        STA ,X
NEXTCELL:
        INC >SLOT
        LDX >CPTR
        LEAX 2,X
        STX >CPTR
        LDA >COL
        INCA
        ANDA #$1F
        STA >COL
        DEC >COLS
        LBNE DRAWCELL
        LDD >ROWOFF
        ADDD #$0020
        STD >ROWOFF
        DEC >ROWS
        LBNE DRAWROW
DRAW_RETURN:
        RTS
DRAW_EGG:
        LDA >DX
        ADDA #$10
        LSRA
        LSRA
        LSRA
        STA >COL
        LDA >DY
        ADDA #$10
        ANDA #$F0
        TFR A,B
        CLRA
        ASLB
        ROLA
        ADDB >COL
        ADCA #0
        LDX #SHADOW
        LEAX D,X
        LDA #$83
        STA ,X
        RTS
PATNO:
        FCB $00
LIVES:
        FCB $00
WAVE:
        FCB $00
SCOREHI:
        FCB $00
SCORELO:
        FCB $00
SCORECARRY:
        FCB $00
FLAPOLD:
        FCB $00
TICK:
        FCB $00
OVER:
        FCB $00
INVUL:
        FCB $00
LAST:
        FCB $00
KEYS:
        FCB $00
OLDY:
        FCB $00
CENTER:
        FCB $00
AIOFF:
        FCB $00
CTRL:
        FCB $00
KEYRAW:
        FCB $00
SLOT:
        FCB $00
DX:
        FCB $00
DY:
        FCB $00
COL0:
        FCB $00
COL:
        FCB $00
ROWS:
        FCB $00
COLS:
        FCB $00
POSEID:
        FCB $00
PHASE:
        FCB $00
CACHEOFF:
        FCB $00,$00
ROWOFF:
        FCB $00,$00
PTR:
        FCB $00,$00
CPTR:
        FCB $00,$00
PATPTR:
        FCB $00,$00
PLAYER:
PLAYER_X:
        FCB $00
PLAYER_Y:
        FCB $00
PLAYER_VX:
        FCB $00
PLAYER_VY:
        FCB $00
PLAYER_FACE:
        FCB $00
PLAYER_FLAP:
        FCB $00
PLAYER_STATE:
        FCB $00
PLAYER_GROUND:
        FCB $00
PLAYER_TIMER:
        FCB $00
ENEMY0:
ENEMY0_X:
        FCB $00
ENEMY0_Y:
        FCB $00
ENEMY0_VX:
        FCB $00
ENEMY0_VY:
        FCB $00
ENEMY0_FACE:
        FCB $00
ENEMY0_FLAP:
        FCB $00
ENEMY0_STATE:
        FCB $00
ENEMY0_GROUND:
        FCB $00
ENEMY0_TIMER:
        FCB $00
ENEMY1:
ENEMY1_X:
        FCB $00
ENEMY1_Y:
        FCB $00
ENEMY1_VX:
        FCB $00
ENEMY1_VY:
        FCB $00
ENEMY1_FACE:
        FCB $00
ENEMY1_FLAP:
        FCB $00
ENEMY1_STATE:
        FCB $00
ENEMY1_GROUND:
        FCB $00
ENEMY1_TIMER:
        FCB $00
ENEMY2:
ENEMY2_X:
        FCB $00
ENEMY2_Y:
        FCB $00
ENEMY2_VX:
        FCB $00
ENEMY2_VY:
        FCB $00
ENEMY2_FACE:
        FCB $00
ENEMY2_FLAP:
        FCB $00
ENEMY2_STATE:
        FCB $00
ENEMY2_GROUND:
        FCB $00
ENEMY2_TIMER:
        FCB $00
CACHE:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00
BACKGROUND:
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $81,$81,$81,$81,$81,$80,$80,$80,$80,$81,$81,$81,$81,$81,$81,$81
        FCB $81,$81,$81,$81,$80,$80,$80,$80,$80,$80,$80,$80,$81,$81,$81,$81
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $81,$81,$81,$81,$81,$81,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$81,$81,$81,$81,$81,$81,$81,$81,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$81,$81,$81,$81,$81
        FCB $81,$81,$81,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        FCB $80,$80,$80,$80,$80,$81,$81,$81,$81,$81,$81,$81,$81,$81,$81,$81
        FCB $81,$81,$81,$81,$81,$81,$81,$81,$81,$81,$81,$80,$80,$80,$80,$80
        FCB $82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82
        FCB $82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82,$82
        FCB $8E,$8F,$90,$91,$92,$80,$84,$84,$84,$84,$80,$80,$80,$93,$80,$87
        FCB $80,$80,$80,$94,$80,$85,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
SHADOW:
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
HUD486:
        FCB $80
HUD487:
        FCB $80
HUD488:
        FCB $80
HUD489:
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
HUD495:
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
HUD501:
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
        FCB $80
SHADOW_END:
OVER_TEXT:
        FCB $95,$96,$97,$92,$80,$90,$98,$92,$91
STATIC:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $FF,$FF,$AA,$55,$92,$44,$28,$10,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $10,$38,$14,$2A,$5A,$7D,$FF,$DB,$10,$38,$14,$2A,$5A,$7D,$FF,$DB
        FCB $00,$00,$00,$00,$18,$24,$42,$42,$42,$24,$18,$00,$00,$00,$00,$00
        FCB $00,$38,$38,$44,$44,$4C,$4C,$54,$54,$64,$64,$44,$44,$38,$38,$00
        FCB $00,$10,$10,$30,$30,$10,$10,$10,$10,$10,$10,$10,$10,$38,$38,$00
        FCB $00,$38,$38,$44,$44,$04,$04,$08,$08,$10,$10,$20,$20,$7C,$7C,$00
        FCB $00,$78,$78,$04,$04,$04,$04,$38,$38,$04,$04,$04,$04,$78,$78,$00
        FCB $00,$08,$08,$18,$18,$28,$28,$48,$48,$7C,$7C,$08,$08,$08,$08,$00
        FCB $00,$7C,$7C,$40,$40,$40,$40,$78,$78,$04,$04,$04,$04,$78,$78,$00
        FCB $00,$38,$38,$40,$40,$40,$40,$78,$78,$44,$44,$44,$44,$38,$38,$00
        FCB $00,$7C,$7C,$04,$04,$08,$08,$10,$10,$20,$20,$20,$20,$20,$20,$00
        FCB $00,$38,$38,$44,$44,$44,$44,$38,$38,$44,$44,$44,$44,$38,$38,$00
        FCB $00,$38,$38,$44,$44,$44,$44,$3C,$3C,$04,$04,$04,$04,$38,$38,$00
        FCB $00,$3C,$3C,$40,$40,$40,$40,$38,$38,$04,$04,$04,$04,$78,$78,$00
        FCB $00,$3C,$3C,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$3C,$3C,$00
        FCB $00,$38,$38,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$38,$38,$00
        FCB $00,$78,$78,$44,$44,$44,$44,$78,$78,$50,$50,$48,$48,$44,$44,$00
        FCB $00,$7C,$7C,$40,$40,$40,$40,$78,$78,$40,$40,$40,$40,$7C,$7C,$00
        FCB $00,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$7C,$7C,$00
        FCB $00,$44,$44,$44,$44,$44,$44,$54,$54,$54,$54,$6C,$6C,$44,$44,$00
        FCB $00,$3C,$3C,$40,$40,$40,$40,$5C,$5C,$44,$44,$44,$44,$3C,$3C,$00
        FCB $00,$38,$38,$44,$44,$44,$44,$7C,$7C,$44,$44,$44,$44,$44,$44,$00
        FCB $00,$44,$44,$6C,$6C,$54,$54,$54,$54,$44,$44,$44,$44,$44,$44,$00
        FCB $00,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$28,$28,$10,$10,$00
        FCB $00,$78,$78,$44,$44,$44,$44,$78,$78,$40,$40,$40,$40,$40,$40,$00
        FCB $00,$7C,$7C,$40,$40,$40,$40,$78,$78,$40,$40,$40,$40,$40,$40,$00
PHASES:
        FDB PATTERNS+16
        FDB PATTERNS+32
        FDB PATTERNS+48
        FDB PATTERNS+64
        FDB 0
        FDB 0
        FDB PATTERNS+80
        FDB PATTERNS+96
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+112
        FDB PATTERNS+128
        FDB PATTERNS+144
        FDB PATTERNS+160
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+176
        FDB PATTERNS+192
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+208
        FDB PATTERNS+224
        FDB PATTERNS+240
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+256
        FDB PATTERNS+272
        FDB PATTERNS+288
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+304
        FDB PATTERNS+320
        FDB PATTERNS+336
        FDB PATTERNS+352
        FDB 0
        FDB 0
        FDB PATTERNS+368
        FDB PATTERNS+384
        FDB PATTERNS+400
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+416
        FDB PATTERNS+432
        FDB PATTERNS+448
        FDB 0
        FDB 0
        FDB PATTERNS+464
        FDB PATTERNS+480
        FDB PATTERNS+496
        FDB PATTERNS+512
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+528
        FDB PATTERNS+544
        FDB PATTERNS+560
        FDB 0
        FDB PATTERNS+576
        FDB PATTERNS+592
        FDB PATTERNS+608
        FDB PATTERNS+624
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+640
        FDB 0
        FDB 0
        FDB PATTERNS+656
        FDB PATTERNS+672
        FDB PATTERNS+688
        FDB PATTERNS+704
        FDB 0
        FDB 0
        FDB PATTERNS+720
        FDB PATTERNS+736
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+752
        FDB PATTERNS+768
        FDB 0
        FDB PATTERNS+784
        FDB PATTERNS+800
        FDB PATTERNS+816
        FDB PATTERNS+832
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+848
        FDB 0
        FDB 0
        FDB PATTERNS+16
        FDB PATTERNS+864
        FDB PATTERNS+880
        FDB PATTERNS+896
        FDB 0
        FDB 0
        FDB PATTERNS+912
        FDB PATTERNS+928
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+112
        FDB PATTERNS+944
        FDB PATTERNS+960
        FDB PATTERNS+976
        FDB 0
        FDB 0
        FDB PATTERNS+992
        FDB PATTERNS+1008
        FDB PATTERNS+1024
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+208
        FDB PATTERNS+1040
        FDB PATTERNS+1056
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1072
        FDB PATTERNS+1088
        FDB PATTERNS+1104
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+304
        FDB PATTERNS+1120
        FDB PATTERNS+1136
        FDB PATTERNS+1152
        FDB 0
        FDB 0
        FDB PATTERNS+1168
        FDB PATTERNS+1184
        FDB PATTERNS+1200
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+416
        FDB PATTERNS+1216
        FDB PATTERNS+1232
        FDB 0
        FDB 0
        FDB PATTERNS+464
        FDB PATTERNS+1248
        FDB PATTERNS+1264
        FDB PATTERNS+1280
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+528
        FDB PATTERNS+1296
        FDB PATTERNS+1312
        FDB 0
        FDB PATTERNS+576
        FDB PATTERNS+1328
        FDB PATTERNS+1344
        FDB PATTERNS+1360
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1376
        FDB 0
        FDB 0
        FDB PATTERNS+656
        FDB PATTERNS+1392
        FDB PATTERNS+1408
        FDB PATTERNS+1424
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1440
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1456
        FDB PATTERNS+1472
        FDB 0
        FDB PATTERNS+784
        FDB PATTERNS+1488
        FDB PATTERNS+1504
        FDB PATTERNS+1520
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1536
        FDB PATTERNS+1552
        FDB 0
        FDB PATTERNS+16
        FDB PATTERNS+1568
        FDB PATTERNS+1584
        FDB PATTERNS+1600
        FDB 0
        FDB 0
        FDB PATTERNS+1616
        FDB PATTERNS+1632
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+112
        FDB PATTERNS+1648
        FDB PATTERNS+1664
        FDB PATTERNS+1680
        FDB 0
        FDB 0
        FDB PATTERNS+1696
        FDB PATTERNS+1712
        FDB PATTERNS+1728
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+208
        FDB PATTERNS+1744
        FDB PATTERNS+1760
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1776
        FDB PATTERNS+1792
        FDB PATTERNS+1808
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+304
        FDB PATTERNS+1824
        FDB PATTERNS+1840
        FDB PATTERNS+1856
        FDB 0
        FDB 0
        FDB PATTERNS+1872
        FDB PATTERNS+1888
        FDB PATTERNS+1904
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+416
        FDB PATTERNS+1920
        FDB PATTERNS+1936
        FDB 0
        FDB 0
        FDB PATTERNS+464
        FDB PATTERNS+1952
        FDB PATTERNS+1968
        FDB PATTERNS+1984
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+528
        FDB PATTERNS+2000
        FDB PATTERNS+2016
        FDB 0
        FDB PATTERNS+576
        FDB PATTERNS+2032
        FDB PATTERNS+2048
        FDB PATTERNS+2064
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2080
        FDB 0
        FDB 0
        FDB PATTERNS+656
        FDB PATTERNS+2096
        FDB PATTERNS+2112
        FDB PATTERNS+2128
        FDB 0
        FDB 0
        FDB PATTERNS+2144
        FDB PATTERNS+2160
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1456
        FDB PATTERNS+768
        FDB 0
        FDB PATTERNS+784
        FDB PATTERNS+2176
        FDB PATTERNS+2192
        FDB PATTERNS+2208
        FDB 0
        FDB 0
        FDB PATTERNS+2224
        FDB 0
        FDB PATTERNS+2240
        FDB 0
        FDB PATTERNS+2256
        FDB PATTERNS+2272
        FDB PATTERNS+2288
        FDB PATTERNS+2304
        FDB 0
        FDB 0
        FDB PATTERNS+2320
        FDB PATTERNS+2336
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2352
        FDB PATTERNS+2368
        FDB PATTERNS+2384
        FDB PATTERNS+2400
        FDB PATTERNS+2416
        FDB 0
        FDB 0
        FDB PATTERNS+2432
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2464
        FDB PATTERNS+2480
        FDB PATTERNS+2496
        FDB PATTERNS+2512
        FDB 0
        FDB 0
        FDB PATTERNS+2528
        FDB PATTERNS+2544
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2560
        FDB PATTERNS+2576
        FDB PATTERNS+2592
        FDB PATTERNS+2608
        FDB PATTERNS+2624
        FDB 0
        FDB PATTERNS+2640
        FDB PATTERNS+2656
        FDB PATTERNS+2672
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2688
        FDB PATTERNS+2704
        FDB PATTERNS+2720
        FDB PATTERNS+2736
        FDB 0
        FDB 0
        FDB PATTERNS+2752
        FDB PATTERNS+2768
        FDB PATTERNS+2784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2800
        FDB PATTERNS+2816
        FDB PATTERNS+2832
        FDB PATTERNS+2848
        FDB PATTERNS+2864
        FDB 0
        FDB PATTERNS+2880
        FDB PATTERNS+2896
        FDB PATTERNS+2912
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+2928
        FDB PATTERNS+2944
        FDB PATTERNS+2960
        FDB 0
        FDB PATTERNS+2976
        FDB PATTERNS+2992
        FDB PATTERNS+3008
        FDB PATTERNS+3024
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3040
        FDB PATTERNS+3056
        FDB 0
        FDB PATTERNS+3072
        FDB PATTERNS+3088
        FDB PATTERNS+3104
        FDB PATTERNS+3120
        FDB PATTERNS+3136
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3152
        FDB PATTERNS+3168
        FDB PATTERNS+3184
        FDB PATTERNS+3200
        FDB 0
        FDB 0
        FDB PATTERNS+3216
        FDB PATTERNS+3232
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+112
        FDB PATTERNS+3248
        FDB PATTERNS+3264
        FDB PATTERNS+3280
        FDB PATTERNS+3296
        FDB 0
        FDB 0
        FDB PATTERNS+3312
        FDB PATTERNS+3328
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3344
        FDB PATTERNS+3360
        FDB PATTERNS+3376
        FDB PATTERNS+3392
        FDB 0
        FDB 0
        FDB PATTERNS+3408
        FDB PATTERNS+3424
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+304
        FDB PATTERNS+3440
        FDB PATTERNS+3456
        FDB PATTERNS+3472
        FDB PATTERNS+3488
        FDB 0
        FDB PATTERNS+3504
        FDB PATTERNS+3520
        FDB PATTERNS+3536
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3552
        FDB PATTERNS+3568
        FDB PATTERNS+3584
        FDB PATTERNS+3600
        FDB 0
        FDB PATTERNS+464
        FDB PATTERNS+3616
        FDB PATTERNS+3632
        FDB PATTERNS+3648
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3664
        FDB PATTERNS+3680
        FDB PATTERNS+3696
        FDB PATTERNS+3712
        FDB PATTERNS+576
        FDB PATTERNS+3728
        FDB PATTERNS+3744
        FDB PATTERNS+3760
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3776
        FDB 0
        FDB 0
        FDB PATTERNS+3792
        FDB PATTERNS+3808
        FDB PATTERNS+3824
        FDB PATTERNS+3840
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3856
        FDB PATTERNS+768
        FDB 0
        FDB PATTERNS+784
        FDB PATTERNS+3872
        FDB PATTERNS+3888
        FDB PATTERNS+3904
        FDB PATTERNS+3920
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+3936
        FDB PATTERNS+3952
        FDB PATTERNS+3968
        FDB PATTERNS+3984
        FDB 0
        FDB 0
        FDB PATTERNS+4000
        FDB PATTERNS+4016
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+112
        FDB PATTERNS+4032
        FDB PATTERNS+4048
        FDB PATTERNS+4064
        FDB 0
        FDB 0
        FDB PATTERNS+4080
        FDB PATTERNS+4096
        FDB PATTERNS+4112
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4128
        FDB PATTERNS+4144
        FDB PATTERNS+4160
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4176
        FDB PATTERNS+4192
        FDB PATTERNS+4208
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+304
        FDB PATTERNS+4224
        FDB PATTERNS+4240
        FDB PATTERNS+4256
        FDB 0
        FDB 0
        FDB PATTERNS+4272
        FDB PATTERNS+4288
        FDB PATTERNS+4304
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4320
        FDB PATTERNS+4336
        FDB PATTERNS+4352
        FDB 0
        FDB 0
        FDB PATTERNS+464
        FDB PATTERNS+4368
        FDB PATTERNS+4384
        FDB PATTERNS+4400
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4416
        FDB PATTERNS+4432
        FDB PATTERNS+1312
        FDB 0
        FDB PATTERNS+576
        FDB PATTERNS+4448
        FDB PATTERNS+4464
        FDB PATTERNS+4480
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1376
        FDB 0
        FDB 0
        FDB PATTERNS+4496
        FDB PATTERNS+4512
        FDB PATTERNS+4528
        FDB PATTERNS+4544
        FDB 0
        FDB 0
        FDB PATTERNS+4560
        FDB PATTERNS+4576
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1456
        FDB PATTERNS+1472
        FDB 0
        FDB PATTERNS+784
        FDB PATTERNS+4592
        FDB PATTERNS+4608
        FDB PATTERNS+4624
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4640
        FDB 0
        FDB 0
        FDB PATTERNS+4656
        FDB PATTERNS+4672
        FDB PATTERNS+4688
        FDB PATTERNS+4704
        FDB 0
        FDB 0
        FDB PATTERNS+4720
        FDB PATTERNS+4736
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4752
        FDB PATTERNS+4768
        FDB PATTERNS+4784
        FDB PATTERNS+4800
        FDB PATTERNS+4816
        FDB 0
        FDB 0
        FDB PATTERNS+4832
        FDB PATTERNS+4848
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4864
        FDB PATTERNS+4880
        FDB PATTERNS+4896
        FDB PATTERNS+4912
        FDB 0
        FDB PATTERNS+4928
        FDB PATTERNS+4944
        FDB PATTERNS+4960
        FDB PATTERNS+4976
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4992
        FDB PATTERNS+5008
        FDB PATTERNS+5024
        FDB PATTERNS+5040
        FDB PATTERNS+5056
        FDB 0
        FDB PATTERNS+5072
        FDB PATTERNS+5088
        FDB PATTERNS+5104
        FDB PATTERNS+3328
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5120
        FDB PATTERNS+5136
        FDB PATTERNS+1232
        FDB 0
        FDB 0
        FDB PATTERNS+5152
        FDB PATTERNS+5168
        FDB PATTERNS+5184
        FDB PATTERNS+5200
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5216
        FDB PATTERNS+5232
        FDB PATTERNS+1312
        FDB 0
        FDB PATTERNS+5248
        FDB PATTERNS+5264
        FDB PATTERNS+5280
        FDB PATTERNS+5296
        FDB PATTERNS+5312
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1376
        FDB 0
        FDB 0
        FDB PATTERNS+5328
        FDB PATTERNS+5344
        FDB PATTERNS+5360
        FDB PATTERNS+5376
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1456
        FDB PATTERNS+1472
        FDB 0
        FDB PATTERNS+5392
        FDB PATTERNS+5408
        FDB PATTERNS+5424
        FDB PATTERNS+5440
        FDB PATTERNS+5456
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5472
        FDB PATTERNS+5488
        FDB PATTERNS+5504
        FDB PATTERNS+5520
        FDB 0
        FDB 0
        FDB PATTERNS+5536
        FDB PATTERNS+5552
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4752
        FDB PATTERNS+5568
        FDB PATTERNS+5584
        FDB PATTERNS+5600
        FDB PATTERNS+5616
        FDB 0
        FDB PATTERNS+5632
        FDB PATTERNS+5648
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4864
        FDB PATTERNS+5664
        FDB PATTERNS+5680
        FDB PATTERNS+5696
        FDB 0
        FDB 0
        FDB PATTERNS+5712
        FDB PATTERNS+5728
        FDB PATTERNS+5744
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4992
        FDB PATTERNS+5760
        FDB PATTERNS+5776
        FDB PATTERNS+5040
        FDB PATTERNS+768
        FDB 0
        FDB PATTERNS+5792
        FDB PATTERNS+5808
        FDB PATTERNS+5824
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5120
        FDB PATTERNS+5840
        FDB PATTERNS+1232
        FDB 0
        FDB 0
        FDB PATTERNS+5856
        FDB PATTERNS+5872
        FDB PATTERNS+5888
        FDB PATTERNS+5904
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5216
        FDB PATTERNS+5920
        FDB PATTERNS+1312
        FDB 0
        FDB PATTERNS+5248
        FDB PATTERNS+5936
        FDB PATTERNS+5952
        FDB PATTERNS+5968
        FDB PATTERNS+5984
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1376
        FDB 0
        FDB 0
        FDB PATTERNS+6000
        FDB PATTERNS+6016
        FDB PATTERNS+6032
        FDB PATTERNS+6048
        FDB 0
        FDB 0
        FDB PATTERNS+6064
        FDB PATTERNS+6080
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+1456
        FDB PATTERNS+1472
        FDB 0
        FDB PATTERNS+5392
        FDB PATTERNS+6096
        FDB PATTERNS+6112
        FDB PATTERNS+6128
        FDB PATTERNS+6144
        FDB 0
        FDB PATTERNS+6160
        FDB PATTERNS+6176
        FDB 0
        FDB 0
        FDB PATTERNS+6192
        FDB PATTERNS+6208
        FDB PATTERNS+6224
        FDB PATTERNS+6240
        FDB PATTERNS+6256
        FDB 0
        FDB PATTERNS+6272
        FDB PATTERNS+6288
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6304
        FDB PATTERNS+6320
        FDB PATTERNS+6336
        FDB PATTERNS+6352
        FDB 0
        FDB 0
        FDB PATTERNS+6368
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6384
        FDB PATTERNS+6400
        FDB PATTERNS+6416
        FDB PATTERNS+6432
        FDB PATTERNS+6448
        FDB PATTERNS+6464
        FDB PATTERNS+6480
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5120
        FDB PATTERNS+6496
        FDB PATTERNS+6512
        FDB PATTERNS+6528
        FDB 0
        FDB PATTERNS+6544
        FDB PATTERNS+6560
        FDB PATTERNS+6576
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6592
        FDB PATTERNS+6608
        FDB PATTERNS+6624
        FDB 0
        FDB PATTERNS+6640
        FDB PATTERNS+6656
        FDB PATTERNS+6672
        FDB PATTERNS+6688
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6704
        FDB PATTERNS+6720
        FDB 0
        FDB 0
        FDB PATTERNS+6736
        FDB PATTERNS+6752
        FDB PATTERNS+6768
        FDB PATTERNS+6784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6800
        FDB PATTERNS+6816
        FDB 0
        FDB 0
        FDB PATTERNS+6832
        FDB PATTERNS+6848
        FDB PATTERNS+6864
        FDB PATTERNS+6880
        FDB PATTERNS+6896
        FDB 0
        FDB PATTERNS+6912
        FDB PATTERNS+6928
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6944
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6960
        FDB PATTERNS+6976
        FDB PATTERNS+6992
        FDB PATTERNS+7008
        FDB 0
        FDB 0
        FDB PATTERNS+7024
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7040
        FDB PATTERNS+7056
        FDB PATTERNS+7072
        FDB PATTERNS+6256
        FDB 0
        FDB PATTERNS+7088
        FDB PATTERNS+7104
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7120
        FDB PATTERNS+7136
        FDB PATTERNS+7152
        FDB PATTERNS+6352
        FDB 0
        FDB PATTERNS+2640
        FDB PATTERNS+7168
        FDB PATTERNS+7184
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7200
        FDB PATTERNS+7216
        FDB PATTERNS+7232
        FDB PATTERNS+6432
        FDB 0
        FDB PATTERNS+7248
        FDB PATTERNS+7264
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6192
        FDB PATTERNS+7280
        FDB PATTERNS+7296
        FDB PATTERNS+6528
        FDB 0
        FDB PATTERNS+7312
        FDB PATTERNS+7328
        FDB PATTERNS+7344
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7360
        FDB PATTERNS+7376
        FDB PATTERNS+6624
        FDB 0
        FDB 0
        FDB PATTERNS+7392
        FDB PATTERNS+7408
        FDB PATTERNS+7424
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7440
        FDB PATTERNS+7456
        FDB 0
        FDB 0
        FDB PATTERNS+7472
        FDB PATTERNS+7488
        FDB PATTERNS+7504
        FDB PATTERNS+6784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4320
        FDB PATTERNS+7520
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7536
        FDB PATTERNS+7552
        FDB PATTERNS+7568
        FDB PATTERNS+6896
        FDB 0
        FDB PATTERNS+7584
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7600
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7616
        FDB PATTERNS+7632
        FDB PATTERNS+7648
        FDB PATTERNS+7008
        FDB 0
        FDB 0
        FDB PATTERNS+7664
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7680
        FDB PATTERNS+7696
        FDB PATTERNS+7712
        FDB PATTERNS+6256
        FDB 0
        FDB PATTERNS+7728
        FDB PATTERNS+7744
        FDB PATTERNS+5984
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7760
        FDB PATTERNS+7776
        FDB PATTERNS+7792
        FDB PATTERNS+6352
        FDB 0
        FDB PATTERNS+7808
        FDB PATTERNS+7824
        FDB PATTERNS+7840
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7856
        FDB PATTERNS+7872
        FDB PATTERNS+7888
        FDB PATTERNS+6432
        FDB 0
        FDB PATTERNS+7904
        FDB PATTERNS+7920
        FDB PATTERNS+7936
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+6192
        FDB PATTERNS+7952
        FDB PATTERNS+7968
        FDB PATTERNS+6528
        FDB 0
        FDB PATTERNS+7984
        FDB PATTERNS+8000
        FDB PATTERNS+8016
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8032
        FDB PATTERNS+8048
        FDB PATTERNS+6624
        FDB 0
        FDB 0
        FDB PATTERNS+8064
        FDB PATTERNS+8080
        FDB PATTERNS+8096
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8112
        FDB PATTERNS+7456
        FDB 0
        FDB 0
        FDB PATTERNS+8128
        FDB PATTERNS+8144
        FDB PATTERNS+8160
        FDB PATTERNS+6784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8176
        FDB PATTERNS+7520
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8192
        FDB PATTERNS+8208
        FDB PATTERNS+8224
        FDB PATTERNS+6896
        FDB 0
        FDB PATTERNS+8240
        FDB PATTERNS+2640
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8256
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8272
        FDB PATTERNS+8288
        FDB PATTERNS+8304
        FDB PATTERNS+7008
        FDB 0
        FDB PATTERNS+8320
        FDB PATTERNS+8336
        FDB PATTERNS+8352
        FDB 0
        FDB PATTERNS+8368
        FDB PATTERNS+8384
        FDB PATTERNS+8400
        FDB PATTERNS+8416
        FDB PATTERNS+8432
        FDB 0
        FDB PATTERNS+576
        FDB PATTERNS+8448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8464
        FDB PATTERNS+8480
        FDB PATTERNS+8496
        FDB PATTERNS+8512
        FDB 0
        FDB 0
        FDB PATTERNS+8528
        FDB PATTERNS+8544
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8560
        FDB PATTERNS+8576
        FDB PATTERNS+8592
        FDB PATTERNS+8608
        FDB PATTERNS+8624
        FDB 0
        FDB PATTERNS+8640
        FDB PATTERNS+8656
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8672
        FDB PATTERNS+8688
        FDB PATTERNS+8704
        FDB PATTERNS+8720
        FDB 0
        FDB 0
        FDB PATTERNS+8736
        FDB PATTERNS+8752
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8768
        FDB PATTERNS+8784
        FDB PATTERNS+8800
        FDB PATTERNS+8816
        FDB PATTERNS+1472
        FDB PATTERNS+2640
        FDB PATTERNS+8832
        FDB PATTERNS+8848
        FDB PATTERNS+8864
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8880
        FDB PATTERNS+8896
        FDB PATTERNS+8912
        FDB PATTERNS+8928
        FDB 0
        FDB PATTERNS+8944
        FDB PATTERNS+8960
        FDB PATTERNS+8976
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+8992
        FDB PATTERNS+9008
        FDB PATTERNS+9024
        FDB 0
        FDB 0
        FDB PATTERNS+9040
        FDB PATTERNS+9056
        FDB PATTERNS+9072
        FDB PATTERNS+9088
        FDB PATTERNS+9104
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9120
        FDB PATTERNS+9136
        FDB PATTERNS+1472
        FDB 0
        FDB 0
        FDB PATTERNS+9152
        FDB PATTERNS+9168
        FDB PATTERNS+9184
        FDB PATTERNS+9200
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9216
        FDB PATTERNS+9232
        FDB PATTERNS+9248
        FDB PATTERNS+9264
        FDB PATTERNS+6256
        FDB 0
        FDB PATTERNS+9280
        FDB PATTERNS+9296
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9312
        FDB PATTERNS+9328
        FDB PATTERNS+9344
        FDB PATTERNS+6352
        FDB 0
        FDB 0
        FDB PATTERNS+9360
        FDB PATTERNS+9376
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9392
        FDB PATTERNS+9408
        FDB PATTERNS+9424
        FDB PATTERNS+9440
        FDB PATTERNS+6432
        FDB 0
        FDB PATTERNS+9456
        FDB PATTERNS+9472
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9488
        FDB PATTERNS+9504
        FDB PATTERNS+9520
        FDB PATTERNS+6528
        FDB 0
        FDB 0
        FDB PATTERNS+9536
        FDB PATTERNS+9552
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9568
        FDB PATTERNS+9584
        FDB PATTERNS+9600
        FDB PATTERNS+9616
        FDB 0
        FDB PATTERNS+9632
        FDB PATTERNS+9648
        FDB PATTERNS+9664
        FDB PATTERNS+9680
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9696
        FDB PATTERNS+9712
        FDB PATTERNS+3664
        FDB 0
        FDB 0
        FDB PATTERNS+9728
        FDB PATTERNS+9744
        FDB PATTERNS+9760
        FDB PATTERNS+6784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9776
        FDB PATTERNS+3984
        FDB 0
        FDB 0
        FDB PATTERNS+9792
        FDB PATTERNS+9808
        FDB PATTERNS+9824
        FDB PATTERNS+9840
        FDB PATTERNS+6896
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9856
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9872
        FDB PATTERNS+9888
        FDB PATTERNS+9904
        FDB PATTERNS+7008
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+9920
        FDB PATTERNS+9936
        FDB PATTERNS+9952
        FDB PATTERNS+6256
        FDB 0
        FDB PATTERNS+9968
        FDB PATTERNS+9984
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10000
        FDB PATTERNS+10016
        FDB PATTERNS+10032
        FDB PATTERNS+10048
        FDB 0
        FDB PATTERNS+4928
        FDB PATTERNS+10064
        FDB PATTERNS+10080
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10096
        FDB PATTERNS+10112
        FDB PATTERNS+10128
        FDB PATTERNS+6432
        FDB 0
        FDB PATTERNS+10144
        FDB PATTERNS+10160
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10176
        FDB PATTERNS+10192
        FDB PATTERNS+10208
        FDB 0
        FDB PATTERNS+10224
        FDB PATTERNS+10240
        FDB PATTERNS+10256
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7360
        FDB PATTERNS+10272
        FDB PATTERNS+10288
        FDB 0
        FDB 0
        FDB PATTERNS+10304
        FDB PATTERNS+10320
        FDB PATTERNS+10336
        FDB PATTERNS+2448
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10352
        FDB PATTERNS+10368
        FDB PATTERNS+1472
        FDB 0
        FDB PATTERNS+10384
        FDB PATTERNS+10400
        FDB PATTERNS+10416
        FDB PATTERNS+6784
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4320
        FDB PATTERNS+7520
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10432
        FDB PATTERNS+10448
        FDB PATTERNS+10464
        FDB PATTERNS+6896
        FDB 0
        FDB 0
        FDB PATTERNS+10480
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7600
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10496
        FDB PATTERNS+10512
        FDB PATTERNS+10528
        FDB PATTERNS+10544
        FDB 0
        FDB 0
        FDB PATTERNS+10560
        FDB PATTERNS+3136
        FDB 0
        FDB PATTERNS+10576
        FDB PATTERNS+10592
        FDB PATTERNS+10608
        FDB PATTERNS+10624
        FDB PATTERNS+2624
        FDB 0
        FDB PATTERNS+10640
        FDB PATTERNS+10656
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10672
        FDB PATTERNS+10688
        FDB PATTERNS+10704
        FDB PATTERNS+10720
        FDB PATTERNS+10736
        FDB 0
        FDB 0
        FDB PATTERNS+10752
        FDB PATTERNS+3328
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+10768
        FDB PATTERNS+10784
        FDB PATTERNS+10800
        FDB PATTERNS+10816
        FDB PATTERNS+2864
        FDB PATTERNS+10832
        FDB PATTERNS+10848
        FDB PATTERNS+10864
        FDB PATTERNS+10880
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+5120
        FDB PATTERNS+4912
        FDB PATTERNS+10896
        FDB PATTERNS+10912
        FDB PATTERNS+10928
        FDB 0
        FDB PATTERNS+10944
        FDB PATTERNS+10960
        FDB PATTERNS+10976
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7360
        FDB PATTERNS+10992
        FDB PATTERNS+11008
        FDB 0
        FDB PATTERNS+11024
        FDB PATTERNS+11040
        FDB PATTERNS+11056
        FDB PATTERNS+11072
        FDB PATTERNS+3136
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11088
        FDB PATTERNS+11104
        FDB 0
        FDB PATTERNS+11120
        FDB PATTERNS+11136
        FDB PATTERNS+11152
        FDB PATTERNS+11168
        FDB PATTERNS+11184
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4320
        FDB PATTERNS+7520
        FDB 0
        FDB 0
        FDB PATTERNS+11200
        FDB PATTERNS+11216
        FDB PATTERNS+11232
        FDB PATTERNS+11248
        FDB PATTERNS+2416
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7600
        FDB 0
        FDB 0
        FDB PATTERNS+11264
        FDB PATTERNS+11280
        FDB PATTERNS+11296
        FDB PATTERNS+11312
        FDB PATTERNS+11328
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11344
        FDB PATTERNS+11360
        FDB PATTERNS+11376
        FDB PATTERNS+11392
        FDB PATTERNS+2624
        FDB 0
        FDB PATTERNS+4080
        FDB PATTERNS+11408
        FDB PATTERNS+4400
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11424
        FDB PATTERNS+11440
        FDB PATTERNS+11456
        FDB PATTERNS+10736
        FDB 0
        FDB 0
        FDB PATTERNS+11472
        FDB PATTERNS+11488
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11504
        FDB PATTERNS+10784
        FDB PATTERNS+11520
        FDB PATTERNS+10816
        FDB PATTERNS+2864
        FDB PATTERNS+3504
        FDB PATTERNS+11536
        FDB PATTERNS+11552
        FDB PATTERNS+11568
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4912
        FDB PATTERNS+11584
        FDB PATTERNS+11600
        FDB PATTERNS+10928
        FDB 0
        FDB PATTERNS+11616
        FDB PATTERNS+11632
        FDB PATTERNS+11648
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7360
        FDB PATTERNS+11664
        FDB PATTERNS+11008
        FDB 0
        FDB PATTERNS+11680
        FDB PATTERNS+11696
        FDB PATTERNS+11712
        FDB PATTERNS+11728
        FDB PATTERNS+3136
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11744
        FDB PATTERNS+11104
        FDB 0
        FDB 0
        FDB PATTERNS+11760
        FDB PATTERNS+11776
        FDB PATTERNS+11792
        FDB PATTERNS+11184
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+4320
        FDB PATTERNS+7520
        FDB 0
        FDB 0
        FDB PATTERNS+11808
        FDB PATTERNS+11824
        FDB PATTERNS+11840
        FDB PATTERNS+11856
        FDB PATTERNS+2416
        FDB 0
        FDB 0
        FDB PATTERNS+11872
        FDB PATTERNS+4208
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+7600
        FDB 0
        FDB 0
        FDB 0
        FDB PATTERNS+11888
        FDB PATTERNS+11904
        FDB PATTERNS+11920
        FDB PATTERNS+11328
        FDB 0
        FDB 0
        FDB PATTERNS+11936
        FDB PATTERNS+11952
        FDB 0
PATTERNS:
PAT_0:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_1:
        FCB $00,$00,$00,$00,$00,$00,$01,$03,$7F,$00,$00,$00,$00,$00,$00,$00
PAT_2:
        FCB $00,$00,$00,$00,$01,$61,$F1,$F9,$3F,$3A,$71,$32,$7B,$3D,$1F,$07
PAT_3:
        FCB $00,$00,$70,$7C,$E4,$E0,$E0,$70,$F0,$F0,$70,$FF,$FF,$FF,$1E,$C6
PAT_4:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$C0,$C0,$60
PAT_5:
        FCB $03,$01,$01,$01,$01,$01,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_6:
        FCB $F0,$B8,$98,$90,$90,$90,$B0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_7:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$07,$00,$00,$00,$00,$00,$00,$00
PAT_8:
        FCB $00,$00,$00,$00,$00,$06,$1F,$3F,$F3,$03,$07,$03,$07,$03,$01,$00
PAT_9:
        FCB $00,$00,$07,$07,$1E,$1E,$1E,$97,$FF,$AF,$17,$2F,$BF,$DF,$F1,$7C
PAT_10:
        FCB $00,$00,$00,$C0,$40,$00,$00,$00,$00,$00,$00,$F0,$FC,$FC,$EC,$66
PAT_11:
        FCB $3F,$1B,$19,$19,$19,$19,$3B,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_12:
        FCB $00,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_13:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$7F,$00,$00,$00
PAT_14:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$61,$F1,$F9,$3F,$3A,$71,$32
PAT_15:
        FCB $00,$00,$00,$00,$00,$00,$70,$7C,$E4,$E0,$E0,$70,$F0,$F0,$70,$FF
PAT_16:
        FCB $7B,$3D,$1F,$07,$03,$01,$01,$01,$01,$01,$03,$00,$00,$00,$00,$00
PAT_17:
        FCB $FF,$FF,$1E,$C6,$F0,$B8,$98,$90,$90,$90,$B0,$00,$00,$00,$00,$00
PAT_18:
        FCB $C0,$C0,$C0,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_19:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$00,$00,$00
PAT_20:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$1F,$3F,$F3,$03,$07,$03
PAT_21:
        FCB $00,$00,$00,$00,$00,$00,$07,$07,$1E,$1E,$1E,$97,$FF,$AF,$17,$2F
PAT_22:
        FCB $00,$00,$00,$00,$00,$00,$00,$C0,$40,$00,$00,$00,$00,$00,$00,$F0
PAT_23:
        FCB $07,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_24:
        FCB $BF,$DF,$F1,$7C,$3F,$1B,$19,$19,$19,$19,$3B,$00,$00,$00,$00,$00
PAT_25:
        FCB $FC,$FC,$EC,$66,$00,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_26:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03
PAT_27:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$61,$F1,$F9
PAT_28:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$70,$7C,$E4,$E0,$E0,$70
PAT_29:
        FCB $7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_30:
        FCB $3F,$3A,$71,$32,$7B,$3D,$1F,$07,$03,$01,$01,$01,$01,$01,$03,$00
PAT_31:
        FCB $F0,$F0,$70,$FF,$FF,$FF,$1E,$C6,$F0,$B8,$98,$90,$90,$90,$B0,$00
PAT_32:
        FCB $00,$00,$00,$00,$C0,$C0,$C0,$60,$00,$00,$00,$00,$00,$00,$00,$00
PAT_33:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$1F,$3F
PAT_34:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$07,$1E,$1E,$1E,$97
PAT_35:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$40,$00,$00,$00
PAT_36:
        FCB $07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_37:
        FCB $F3,$03,$07,$03,$07,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_38:
        FCB $FF,$AF,$17,$2F,$BF,$DF,$F1,$7C,$3F,$1B,$19,$19,$19,$19,$3B,$00
PAT_39:
        FCB $00,$00,$00,$F0,$FC,$FC,$EC,$66,$00,$80,$80,$00,$00,$00,$00,$00
PAT_40:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$70,$7C
PAT_41:
        FCB $00,$00,$01,$03,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_42:
        FCB $01,$61,$F1,$F9,$3F,$3A,$71,$32,$7B,$3D,$1F,$07,$03,$01,$01,$01
PAT_43:
        FCB $E4,$E0,$E0,$70,$F0,$F0,$70,$FF,$FF,$FF,$1E,$C6,$F0,$B8,$98,$90
PAT_44:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$C0,$C0,$C0,$60,$00,$00,$00,$00
PAT_45:
        FCB $01,$01,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_46:
        FCB $90,$90,$B0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_47:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$07
PAT_48:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0
PAT_49:
        FCB $00,$00,$00,$00,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_50:
        FCB $00,$06,$1F,$3F,$F3,$03,$07,$03,$07,$03,$01,$00,$00,$00,$00,$00
PAT_51:
        FCB $1E,$1E,$1E,$97,$FF,$AF,$17,$2F,$BF,$DF,$F1,$7C,$3F,$1B,$19,$19
PAT_52:
        FCB $40,$00,$00,$00,$00,$00,$00,$F0,$FC,$FC,$EC,$66,$00,$80,$80,$00
PAT_53:
        FCB $19,$19,$3B,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_54:
        FCB $00,$00,$00,$00,$01,$60,$F3,$F1,$37,$30,$73,$F2,$7F,$3F,$06,$00
PAT_55:
        FCB $00,$00,$60,$F8,$98,$C0,$C0,$E0,$F0,$F0,$E0,$FE,$FF,$FF,$3D,$0D
PAT_56:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$80,$C0
PAT_57:
        FCB $0F,$18,$30,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_58:
        FCB $E2,$30,$18,$18,$08,$0C,$1C,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_59:
        FCB $00,$00,$00,$00,$00,$06,$1F,$3F,$F3,$03,$07,$0F,$07,$03,$00,$00
PAT_60:
        FCB $00,$00,$06,$0F,$19,$0C,$3C,$1E,$7F,$0F,$3E,$2F,$FF,$FF,$63,$00
PAT_61:
        FCB $00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$E0,$F8,$F8,$D8,$DC
PAT_62:
        FCB $00,$01,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_63:
        FCB $FE,$83,$01,$81,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_64:
        FCB $20,$00,$80,$80,$80,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_65:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$60,$F3,$F1,$37,$30,$73,$F2
PAT_66:
        FCB $00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$E0,$F0,$F0,$E0,$FE
PAT_67:
        FCB $7F,$3F,$06,$00,$0F,$18,$30,$18,$00,$00,$00,$00,$00,$00,$00,$00
PAT_68:
        FCB $FF,$FF,$3D,$0D,$E2,$30,$18,$18,$08,$0C,$1C,$00,$00,$00,$00,$00
PAT_69:
        FCB $80,$80,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_70:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$1F,$3F,$F3,$03,$07,$0F
PAT_71:
        FCB $00,$00,$00,$00,$00,$00,$06,$0F,$19,$0C,$3C,$1E,$7F,$0F,$3E,$2F
PAT_72:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$E0
PAT_73:
        FCB $07,$03,$00,$00,$00,$01,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00
PAT_74:
        FCB $FF,$FF,$63,$00,$FE,$83,$01,$81,$00,$00,$01,$00,$00,$00,$00,$00
PAT_75:
        FCB $F8,$F8,$D8,$DC,$20,$00,$80,$80,$80,$C0,$C0,$00,$00,$00,$00,$00
PAT_76:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$60,$F3,$F1
PAT_77:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$E0
PAT_78:
        FCB $37,$30,$73,$F2,$7F,$3F,$06,$00,$0F,$18,$30,$18,$00,$00,$00,$00
PAT_79:
        FCB $F0,$F0,$E0,$FE,$FF,$FF,$3D,$0D,$E2,$30,$18,$18,$08,$0C,$1C,$00
PAT_80:
        FCB $00,$00,$00,$00,$80,$80,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_81:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$19,$0C,$3C,$1E
PAT_82:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$00,$00,$00
PAT_83:
        FCB $F3,$03,$07,$0F,$07,$03,$00,$00,$00,$01,$03,$01,$00,$00,$00,$00
PAT_84:
        FCB $7F,$0F,$3E,$2F,$FF,$FF,$63,$00,$FE,$83,$01,$81,$00,$00,$01,$00
PAT_85:
        FCB $00,$00,$00,$E0,$F8,$F8,$D8,$DC,$20,$00,$80,$80,$80,$C0,$C0,$00
PAT_86:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$F8
PAT_87:
        FCB $01,$60,$F3,$F1,$37,$30,$73,$F2,$7F,$3F,$06,$00,$0F,$18,$30,$18
PAT_88:
        FCB $98,$C0,$C0,$E0,$F0,$F0,$E0,$FE,$FF,$FF,$3D,$0D,$E2,$30,$18,$18
PAT_89:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$80,$C0,$00,$00,$00,$00
PAT_90:
        FCB $08,$0C,$1C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_91:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F
PAT_92:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80
PAT_93:
        FCB $00,$06,$1F,$3F,$F3,$03,$07,$0F,$07,$03,$00,$00,$00,$01,$03,$01
PAT_94:
        FCB $19,$0C,$3C,$1E,$7F,$0F,$3E,$2F,$FF,$FF,$63,$00,$FE,$83,$01,$81
PAT_95:
        FCB $80,$00,$00,$00,$00,$00,$00,$E0,$F8,$F8,$D8,$DC,$20,$00,$80,$80
PAT_96:
        FCB $00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_97:
        FCB $80,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_98:
        FCB $00,$00,$00,$00,$01,$61,$F3,$F1,$77,$31,$73,$F2,$7F,$3F,$06,$00
PAT_99:
        FCB $00,$00,$60,$FC,$9C,$E0,$E0,$D0,$F0,$F0,$E0,$FE,$FF,$FE,$3B,$0F
PAT_100:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$80,$C0
PAT_101:
        FCB $07,$06,$3C,$E0,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_102:
        FCB $F2,$38,$1C,$04,$06,$06,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_103:
        FCB $00,$00,$00,$00,$00,$06,$1F,$3F,$F7,$03,$07,$0F,$07,$03,$00,$00
PAT_104:
        FCB $00,$00,$06,$0F,$19,$1E,$3E,$1D,$7F,$1F,$3E,$2F,$FF,$FF,$63,$00
PAT_105:
        FCB $00,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00,$E0,$F8,$EC,$B8,$FC
PAT_106:
        FCB $00,$00,$03,$0E,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_107:
        FCB $7F,$63,$C1,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_108:
        FCB $20,$80,$C0,$40,$60,$60,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_109:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$61,$F3,$F1,$77,$31,$73,$F2
PAT_110:
        FCB $00,$00,$00,$00,$00,$00,$60,$FC,$9C,$E0,$E0,$D0,$F0,$F0,$E0,$FE
PAT_111:
        FCB $7F,$3F,$06,$00,$07,$06,$3C,$E0,$60,$00,$00,$00,$00,$00,$00,$00
PAT_112:
        FCB $FF,$FE,$3B,$0F,$F2,$38,$1C,$04,$06,$06,$06,$00,$00,$00,$00,$00
PAT_113:
        FCB $80,$C0,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_114:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$1F,$3F,$F7,$03,$07,$0F
PAT_115:
        FCB $00,$00,$00,$00,$00,$00,$06,$0F,$19,$1E,$3E,$1D,$7F,$1F,$3E,$2F
PAT_116:
        FCB $00,$00,$00,$00,$00,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00,$E0
PAT_117:
        FCB $07,$03,$00,$00,$00,$00,$03,$0E,$06,$00,$00,$00,$00,$00,$00,$00
PAT_118:
        FCB $FF,$FF,$63,$00,$7F,$63,$C1,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_119:
        FCB $F8,$EC,$B8,$FC,$20,$80,$C0,$40,$60,$60,$60,$00,$00,$00,$00,$00
PAT_120:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$61,$F3,$F1
PAT_121:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$FC,$9C,$E0,$E0,$D0
PAT_122:
        FCB $77,$31,$73,$F2,$7F,$3F,$06,$00,$07,$06,$3C,$E0,$60,$00,$00,$00
PAT_123:
        FCB $F0,$F0,$E0,$FE,$FF,$FE,$3B,$0F,$F2,$38,$1C,$04,$06,$06,$06,$00
PAT_124:
        FCB $00,$00,$00,$00,$80,$C0,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_125:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$19,$1E,$3E,$1D
PAT_126:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$C0,$00,$00,$00
PAT_127:
        FCB $F7,$03,$07,$0F,$07,$03,$00,$00,$00,$00,$03,$0E,$06,$00,$00,$00
PAT_128:
        FCB $7F,$1F,$3E,$2F,$FF,$FF,$63,$00,$7F,$63,$C1,$00,$00,$00,$00,$00
PAT_129:
        FCB $00,$00,$00,$E0,$F8,$EC,$B8,$FC,$20,$80,$C0,$40,$60,$60,$60,$00
PAT_130:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$FC
PAT_131:
        FCB $01,$61,$F3,$F1,$77,$31,$73,$F2,$7F,$3F,$06,$00,$07,$06,$3C,$E0
PAT_132:
        FCB $9C,$E0,$E0,$D0,$F0,$F0,$E0,$FE,$FF,$FE,$3B,$0F,$F2,$38,$1C,$04
PAT_133:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$80,$C0,$00,$00,$00,$00
PAT_134:
        FCB $60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_135:
        FCB $06,$06,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_136:
        FCB $00,$06,$1F,$3F,$F7,$03,$07,$0F,$07,$03,$00,$00,$00,$00,$03,$0E
PAT_137:
        FCB $19,$1E,$3E,$1D,$7F,$1F,$3E,$2F,$FF,$FF,$63,$00,$7F,$63,$C1,$00
PAT_138:
        FCB $C0,$00,$00,$00,$00,$00,$00,$E0,$F8,$EC,$B8,$FC,$20,$80,$C0,$40
PAT_139:
        FCB $06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_140:
        FCB $60,$60,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_141:
        FCB $00,$00,$00,$00,$00,$07,$07,$7F,$00,$00,$00,$00,$00,$00,$00,$00
PAT_142:
        FCB $00,$00,$03,$07,$C7,$F0,$F1,$37,$30,$F1,$F3,$7F,$1F,$0D,$03,$0F
PAT_143:
        FCB $00,$F8,$81,$C3,$47,$DF,$FF,$BF,$7F,$7F,$FF,$FE,$F0,$F0,$30,$18
PAT_144:
        FCB $00,$60,$D0,$B0,$E0,$D8,$F0,$E0,$E0,$C0,$00,$00,$00,$00,$00,$00
PAT_145:
        FCB $08,$0C,$04,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_146:
        FCB $38,$C0,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_147:
        FCB $00,$00,$00,$00,$00,$00,$00,$07,$00,$00,$00,$00,$00,$00,$00,$00
PAT_148:
        FCB $00,$00,$00,$00,$0C,$7F,$7F,$F3,$03,$0F,$0F,$07,$01,$00,$00,$00
PAT_149:
        FCB $00,$0F,$38,$7C,$74,$0D,$1F,$7B,$07,$17,$3F,$FF,$FF,$DF,$33,$F1
PAT_150:
        FCB $00,$86,$1D,$3B,$7E,$FD,$FF,$FE,$FE,$FC,$F0,$E0,$00,$00,$00,$80
PAT_151:
        FCB $00,$00,$00,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_152:
        FCB $83,$CC,$48,$0C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_153:
        FCB $80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_154:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$07,$7F,$00,$00,$00,$00
PAT_155:
        FCB $00,$00,$00,$00,$00,$00,$03,$07,$C7,$F0,$F1,$37,$30,$F1,$F3,$7F
PAT_156:
        FCB $00,$00,$00,$00,$00,$F8,$81,$C3,$47,$DF,$FF,$BF,$7F,$7F,$FF,$FE
PAT_157:
        FCB $00,$00,$00,$00,$00,$60,$D0,$B0,$E0,$D8,$F0,$E0,$E0,$C0,$00,$00
PAT_158:
        FCB $1F,$0D,$03,$0F,$08,$0C,$04,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_159:
        FCB $F0,$F0,$30,$18,$38,$C0,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_160:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$00,$00,$00,$00
PAT_161:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$0C,$7F,$7F,$F3,$03,$0F,$0F,$07
PAT_162:
        FCB $00,$00,$00,$00,$00,$0F,$38,$7C,$74,$0D,$1F,$7B,$07,$17,$3F,$FF
PAT_163:
        FCB $00,$00,$00,$00,$00,$86,$1D,$3B,$7E,$FD,$FF,$FE,$FE,$FC,$F0,$E0
PAT_164:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$00,$00,$00,$00,$00
PAT_165:
        FCB $01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_166:
        FCB $FF,$DF,$33,$F1,$83,$CC,$48,$0C,$00,$00,$00,$00,$00,$00,$00,$00
PAT_167:
        FCB $00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_168:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$07,$7F
PAT_169:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$C7,$F0,$F1,$37
PAT_170:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$F8,$81,$C3,$47,$DF,$FF,$BF
PAT_171:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$D0,$B0,$E0,$D8,$F0,$E0
PAT_172:
        FCB $30,$F1,$F3,$7F,$1F,$0D,$03,$0F,$08,$0C,$04,$00,$00,$00,$00,$00
PAT_173:
        FCB $7F,$7F,$FF,$FE,$F0,$F0,$30,$18,$38,$C0,$80,$C0,$00,$00,$00,$00
PAT_174:
        FCB $E0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_175:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07
PAT_176:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$7F,$7F,$F3
PAT_177:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$38,$7C,$74,$0D,$1F,$7B
PAT_178:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$86,$1D,$3B,$7E,$FD,$FF,$FE
PAT_179:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$00
PAT_180:
        FCB $03,$0F,$0F,$07,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_181:
        FCB $07,$17,$3F,$FF,$FF,$DF,$33,$F1,$83,$CC,$48,$0C,$00,$00,$00,$00
PAT_182:
        FCB $FE,$FC,$F0,$E0,$00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$00
PAT_183:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07
PAT_184:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F8,$81,$C3
PAT_185:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$D0,$B0
PAT_186:
        FCB $00,$07,$07,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_187:
        FCB $C7,$F0,$F1,$37,$30,$F1,$F3,$7F,$1F,$0D,$03,$0F,$08,$0C,$04,$00
PAT_188:
        FCB $47,$DF,$FF,$BF,$7F,$7F,$FF,$FE,$F0,$F0,$30,$18,$38,$C0,$80,$C0
PAT_189:
        FCB $E0,$D8,$F0,$E0,$E0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_190:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$38,$7C
PAT_191:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$86,$1D,$3B
PAT_192:
        FCB $00,$00,$00,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_193:
        FCB $0C,$7F,$7F,$F3,$03,$0F,$0F,$07,$01,$00,$00,$00,$00,$00,$00,$00
PAT_194:
        FCB $74,$0D,$1F,$7B,$07,$17,$3F,$FF,$FF,$DF,$33,$F1,$83,$CC,$48,$0C
PAT_195:
        FCB $7E,$FD,$FF,$FE,$FE,$FC,$F0,$E0,$00,$00,$00,$80,$80,$00,$00,$00
PAT_196:
        FCB $00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_197:
        FCB $00,$00,$00,$00,$00,$01,$03,$03,$7F,$00,$00,$00,$00,$00,$00,$00
PAT_198:
        FCB $00,$00,$00,$00,$03,$E3,$F3,$F1,$37,$70,$F2,$F3,$7F,$3F,$03,$01
PAT_199:
        FCB $00,$60,$F0,$1C,$C0,$C0,$80,$FF,$FF,$FF,$FF,$EF,$F8,$E0,$F0,$7C
PAT_200:
        FCB $00,$00,$00,$00,$00,$04,$7C,$F8,$F8,$E0,$E0,$00,$00,$00,$00,$00
PAT_201:
        FCB $0F,$0C,$06,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_202:
        FCB $9C,$30,$40,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_203:
        FCB $00,$00,$00,$00,$00,$1E,$3F,$3F,$F3,$07,$0F,$0F,$07,$03,$00,$00
PAT_204:
        FCB $00,$06,$0F,$01,$3C,$3C,$38,$1F,$7F,$0F,$2F,$3E,$FF,$FE,$3F,$17
PAT_205:
        FCB $00,$00,$00,$C0,$00,$00,$07,$FF,$FF,$FE,$FE,$F0,$80,$00,$00,$C0
PAT_206:
        FCB $00,$00,$00,$00,$00,$40,$C0,$80,$80,$00,$00,$00,$00,$00,$00,$00
PAT_207:
        FCB $F9,$C3,$64,$66,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_208:
        FCB $C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_209:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$03,$7F,$00,$00,$00
PAT_210:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$03,$E3,$F3,$F1,$37,$70,$F2,$F3
PAT_211:
        FCB $00,$00,$00,$00,$00,$60,$F0,$1C,$C0,$C0,$80,$FF,$FF,$FF,$FF,$EF
PAT_212:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$7C,$F8,$F8,$E0,$E0,$00
PAT_213:
        FCB $7F,$3F,$03,$01,$0F,$0C,$06,$06,$00,$00,$00,$00,$00,$00,$00,$00
PAT_214:
        FCB $F8,$E0,$F0,$7C,$9C,$30,$40,$60,$00,$00,$00,$00,$00,$00,$00,$00
PAT_215:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$3F,$3F,$F3,$07,$0F,$0F
PAT_216:
        FCB $00,$00,$00,$00,$00,$06,$0F,$01,$3C,$3C,$38,$1F,$7F,$0F,$2F,$3E
PAT_217:
        FCB $00,$00,$00,$00,$00,$00,$00,$C0,$00,$00,$07,$FF,$FF,$FE,$FE,$F0
PAT_218:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$40,$C0,$80,$80,$00,$00,$00
PAT_219:
        FCB $07,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_220:
        FCB $FF,$FE,$3F,$17,$F9,$C3,$64,$66,$00,$00,$00,$00,$00,$00,$00,$00
PAT_221:
        FCB $80,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_222:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$03
PAT_223:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$E3,$F3,$F1
PAT_224:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$F0,$1C,$C0,$C0,$80,$FF
PAT_225:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$7C,$F8
PAT_226:
        FCB $37,$70,$F2,$F3,$7F,$3F,$03,$01,$0F,$0C,$06,$06,$00,$00,$00,$00
PAT_227:
        FCB $FF,$FF,$FF,$EF,$F8,$E0,$F0,$7C,$9C,$30,$40,$60,$00,$00,$00,$00
PAT_228:
        FCB $F8,$E0,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_229:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$3F,$3F
PAT_230:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$01,$3C,$3C,$38,$1F
PAT_231:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$00,$00,$07,$FF
PAT_232:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$40,$C0,$80
PAT_233:
        FCB $F3,$07,$0F,$0F,$07,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_234:
        FCB $7F,$0F,$2F,$3E,$FF,$FE,$3F,$17,$F9,$C3,$64,$66,$00,$00,$00,$00
PAT_235:
        FCB $FF,$FE,$FE,$F0,$80,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00,$00
PAT_236:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$F0,$1C
PAT_237:
        FCB $00,$01,$03,$03,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_238:
        FCB $03,$E3,$F3,$F1,$37,$70,$F2,$F3,$7F,$3F,$03,$01,$0F,$0C,$06,$06
PAT_239:
        FCB $C0,$C0,$80,$FF,$FF,$FF,$FF,$EF,$F8,$E0,$F0,$7C,$9C,$30,$40,$60
PAT_240:
        FCB $00,$04,$7C,$F8,$F8,$E0,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_241:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$01
PAT_242:
        FCB $00,$1E,$3F,$3F,$F3,$07,$0F,$0F,$07,$03,$00,$00,$00,$00,$00,$00
PAT_243:
        FCB $3C,$3C,$38,$1F,$7F,$0F,$2F,$3E,$FF,$FE,$3F,$17,$F9,$C3,$64,$66
PAT_244:
        FCB $00,$00,$07,$FF,$FF,$FE,$FE,$F0,$80,$00,$00,$C0,$C0,$00,$00,$00
PAT_245:
        FCB $00,$40,$C0,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_246:
        FCB $00,$00,$00,$00,$00,$00,$01,$07,$7F,$00,$00,$00,$00,$00,$00,$00
PAT_247:
        FCB $00,$00,$00,$00,$01,$01,$E3,$F2,$77,$35,$71,$F2,$7D,$3F,$06,$02
PAT_248:
        FCB $00,$00,$60,$F8,$98,$C0,$C0,$20,$F0,$F0,$60,$F0,$FF,$FB,$FD,$F6
PAT_249:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$00
PAT_250:
        FCB $06,$0E,$19,$31,$03,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_251:
        FCB $FE,$FE,$F8,$F8,$40,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_252:
        FCB $00,$00,$00,$00,$00,$00,$1E,$7F,$F7,$03,$07,$0F,$07,$03,$00,$00
PAT_253:
        FCB $00,$00,$06,$0F,$19,$1C,$3C,$22,$7F,$5F,$16,$2F,$DF,$FF,$6F,$2F
PAT_254:
        FCB $00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$00,$F0,$B8,$DC,$60
PAT_255:
        FCB $00,$00,$01,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_256:
        FCB $6F,$EF,$9F,$1F,$34,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_257:
        FCB $E0,$E0,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_258:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$07,$7F,$00,$00,$00
PAT_259:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$E3,$F2,$77,$35,$71,$F2
PAT_260:
        FCB $00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$20,$F0,$F0,$60,$F0
PAT_261:
        FCB $7D,$3F,$06,$02,$06,$0E,$19,$31,$03,$06,$00,$00,$00,$00,$00,$00
PAT_262:
        FCB $FF,$FB,$FD,$F6,$FE,$FE,$F8,$F8,$40,$00,$00,$00,$00,$00,$00,$00
PAT_263:
        FCB $00,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_264:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$7F,$F7,$03,$07,$0F
PAT_265:
        FCB $00,$00,$00,$00,$00,$00,$06,$0F,$19,$1C,$3C,$22,$7F,$5F,$16,$2F
PAT_266:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$00
PAT_267:
        FCB $07,$03,$00,$00,$00,$00,$01,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_268:
        FCB $DF,$FF,$6F,$2F,$6F,$EF,$9F,$1F,$34,$60,$00,$00,$00,$00,$00,$00
PAT_269:
        FCB $F0,$B8,$DC,$60,$E0,$E0,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00
PAT_270:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$07
PAT_271:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$E3,$F2
PAT_272:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$20
PAT_273:
        FCB $77,$35,$71,$F2,$7D,$3F,$06,$02,$06,$0E,$19,$31,$03,$06,$00,$00
PAT_274:
        FCB $F0,$F0,$60,$F0,$FF,$FB,$FD,$F6,$FE,$FE,$F8,$F8,$40,$00,$00,$00
PAT_275:
        FCB $00,$00,$00,$00,$00,$80,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_276:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$7F
PAT_277:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$19,$1C,$3C,$22
PAT_278:
        FCB $F7,$03,$07,$0F,$07,$03,$00,$00,$00,$00,$01,$03,$00,$00,$00,$00
PAT_279:
        FCB $7F,$5F,$16,$2F,$DF,$FF,$6F,$2F,$6F,$EF,$9F,$1F,$34,$60,$00,$00
PAT_280:
        FCB $00,$00,$00,$00,$F0,$B8,$DC,$60,$E0,$E0,$80,$80,$00,$00,$00,$00
PAT_281:
        FCB $00,$00,$01,$07,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_282:
        FCB $01,$01,$E3,$F2,$77,$35,$71,$F2,$7D,$3F,$06,$02,$06,$0E,$19,$31
PAT_283:
        FCB $98,$C0,$C0,$20,$F0,$F0,$60,$F0,$FF,$FB,$FD,$F6,$FE,$FE,$F8,$F8
PAT_284:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$00,$00,$00,$00,$00
PAT_285:
        FCB $03,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_286:
        FCB $40,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_287:
        FCB $00,$00,$1E,$7F,$F7,$03,$07,$0F,$07,$03,$00,$00,$00,$00,$01,$03
PAT_288:
        FCB $19,$1C,$3C,$22,$7F,$5F,$16,$2F,$DF,$FF,$6F,$2F,$6F,$EF,$9F,$1F
PAT_289:
        FCB $80,$00,$00,$00,$00,$00,$00,$00,$F0,$B8,$DC,$60,$E0,$E0,$80,$80
PAT_290:
        FCB $34,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_291:
        FCB $00,$00,$00,$00,$00,$00,$00,$03,$00,$7F,$00,$00,$01,$01,$00,$00
PAT_292:
        FCB $00,$00,$00,$00,$01,$01,$63,$F3,$71,$37,$33,$67,$EF,$FF,$FF,$3D
PAT_293:
        FCB $00,$00,$60,$F8,$98,$C0,$C0,$E0,$E0,$E0,$E0,$FF,$FF,$FF,$60,$A0
PAT_294:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF,$FC,$B0,$00,$00
PAT_295:
        FCB $0E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_296:
        FCB $FC,$CC,$D0,$D0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_297:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$00,$00,$00,$00,$00,$00
PAT_298:
        FCB $00,$00,$00,$00,$00,$00,$06,$3F,$07,$F3,$03,$06,$1E,$1F,$0F,$03
PAT_299:
        FCB $00,$00,$06,$0F,$19,$1C,$3C,$3E,$1E,$7E,$3E,$7F,$FF,$FF,$F6,$DA
PAT_300:
        FCB $00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$FF,$FF,$FB,$00,$00
PAT_301:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F0,$C0,$00,$00,$00
PAT_302:
        FCB $EF,$0C,$0D,$0D,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_303:
        FCB $C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_304:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$7F,$00,$00
PAT_305:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$63,$F3,$71,$37,$33,$67
PAT_306:
        FCB $00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$E0,$E0,$E0,$E0,$FF
PAT_307:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF
PAT_308:
        FCB $01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_309:
        FCB $EF,$FF,$FF,$3D,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_310:
        FCB $FF,$FF,$60,$A0,$FC,$CC,$D0,$D0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_311:
        FCB $FC,$B0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_312:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$07,$00,$00
PAT_313:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$3F,$07,$F3,$03,$06
PAT_314:
        FCB $00,$00,$00,$00,$00,$00,$06,$0F,$19,$1C,$3C,$3E,$1E,$7E,$3E,$7F
PAT_315:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$FF
PAT_316:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F0
PAT_317:
        FCB $1E,$1F,$0F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_318:
        FCB $FF,$FF,$F6,$DA,$EF,$0C,$0D,$0D,$00,$00,$00,$00,$00,$00,$00,$00
PAT_319:
        FCB $FF,$FB,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_320:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03
PAT_321:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$63,$F3
PAT_322:
        FCB $00,$7F,$00,$00,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_323:
        FCB $71,$37,$33,$67,$EF,$FF,$FF,$3D,$0E,$00,$00,$00,$00,$00,$00,$00
PAT_324:
        FCB $E0,$E0,$E0,$FF,$FF,$FF,$60,$A0,$FC,$CC,$D0,$D0,$00,$00,$00,$00
PAT_325:
        FCB $00,$00,$00,$FF,$FC,$B0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_326:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$3F
PAT_327:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$19,$1C,$3C,$3E
PAT_328:
        FCB $00,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_329:
        FCB $07,$F3,$03,$06,$1E,$1F,$0F,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_330:
        FCB $1E,$7E,$3E,$7F,$FF,$FF,$F6,$DA,$EF,$0C,$0D,$0D,$00,$00,$00,$00
PAT_331:
        FCB $00,$00,$00,$FF,$FF,$FB,$00,$00,$C0,$C0,$00,$00,$00,$00,$00,$00
PAT_332:
        FCB $00,$00,$00,$F0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_333:
        FCB $00,$00,$00,$03,$00,$7F,$00,$00,$01,$01,$00,$00,$00,$00,$00,$00
PAT_334:
        FCB $01,$01,$63,$F3,$71,$37,$33,$67,$EF,$FF,$FF,$3D,$0E,$00,$00,$00
PAT_335:
        FCB $98,$C0,$C0,$E0,$E0,$E0,$E0,$FF,$FF,$FF,$60,$A0,$FC,$CC,$D0,$D0
PAT_336:
        FCB $00,$00,$00,$00,$00,$00,$00,$FF,$FC,$B0,$00,$00,$00,$00,$00,$00
PAT_337:
        FCB $00,$00,$00,$00,$00,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_338:
        FCB $00,$00,$06,$3F,$07,$F3,$03,$06,$1E,$1F,$0F,$03,$00,$00,$00,$00
PAT_339:
        FCB $19,$1C,$3C,$3E,$1E,$7E,$3E,$7F,$FF,$FF,$F6,$DA,$EF,$0C,$0D,$0D
PAT_340:
        FCB $80,$00,$00,$00,$00,$00,$00,$FF,$FF,$FB,$00,$00,$C0,$C0,$00,$00
PAT_341:
        FCB $00,$00,$00,$00,$00,$00,$00,$F0,$C0,$00,$00,$00,$00,$00,$00,$00
PAT_342:
        FCB $00,$00,$00,$00,$00,$00,$00,$03,$00,$7F,$00,$00,$00,$00,$00,$00
PAT_343:
        FCB $00,$00,$00,$00,$03,$03,$63,$F3,$71,$37,$31,$73,$E5,$FF,$FF,$3F
PAT_344:
        FCB $00,$00,$60,$F8,$98,$C0,$C0,$E0,$E0,$E0,$20,$FF,$FF,$FF,$6F,$B0
PAT_345:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FC,$F8,$F0,$00,$00
PAT_346:
        FCB $0B,$06,$0E,$08,$10,$61,$E3,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_347:
        FCB $C0,$C0,$60,$70,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_348:
        FCB $00,$00,$00,$00,$00,$00,$06,$3F,$07,$F3,$03,$07,$0E,$0F,$0F,$03
PAT_349:
        FCB $00,$00,$06,$0F,$39,$3C,$3C,$3E,$1E,$7E,$12,$3F,$5F,$FF,$F6,$FB
PAT_350:
        FCB $00,$00,$00,$80,$80,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$F0,$00
PAT_351:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$80,$00,$00,$00
PAT_352:
        FCB $00,$00,$00,$00,$01,$06,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_353:
        FCB $BC,$6C,$E6,$87,$0C,$18,$30,$30,$00,$00,$00,$00,$00,$00,$00,$00
PAT_354:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$03,$03,$63,$F3,$71,$37,$31,$73
PAT_355:
        FCB $00,$00,$00,$00,$00,$00,$60,$F8,$98,$C0,$C0,$E0,$E0,$E0,$20,$FF
PAT_356:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FC
PAT_357:
        FCB $E5,$FF,$FF,$3F,$0B,$06,$0E,$08,$10,$61,$E3,$03,$00,$00,$00,$00
PAT_358:
        FCB $FF,$FF,$6F,$B0,$C0,$C0,$60,$70,$C0,$80,$00,$00,$00,$00,$00,$00
PAT_359:
        FCB $F8,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_360:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$3F,$07,$F3,$03,$07
PAT_361:
        FCB $00,$00,$00,$00,$00,$00,$06,$0F,$39,$3C,$3C,$3E,$1E,$7E,$12,$3F
PAT_362:
        FCB $0E,$0F,$0F,$03,$00,$00,$00,$00,$01,$06,$0E,$00,$00,$00,$00,$00
PAT_363:
        FCB $5F,$FF,$F6,$FB,$BC,$6C,$E6,$87,$0C,$18,$30,$30,$00,$00,$00,$00
PAT_364:
        FCB $FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_365:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$03,$63,$F3
PAT_366:
        FCB $00,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_367:
        FCB $71,$37,$31,$73,$E5,$FF,$FF,$3F,$0B,$06,$0E,$08,$10,$61,$E3,$03
PAT_368:
        FCB $E0,$E0,$20,$FF,$FF,$FF,$6F,$B0,$C0,$C0,$60,$70,$C0,$80,$00,$00
PAT_369:
        FCB $00,$00,$00,$FC,$F8,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_370:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$06,$0F,$39,$3C,$3C,$3E
PAT_371:
        FCB $07,$F3,$03,$07,$0E,$0F,$0F,$03,$00,$00,$00,$00,$01,$06,$0E,$00
PAT_372:
        FCB $1E,$7E,$12,$3F,$5F,$FF,$F6,$FB,$BC,$6C,$E6,$87,$0C,$18,$30,$30
PAT_373:
        FCB $00,$00,$00,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_374:
        FCB $00,$00,$00,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_375:
        FCB $00,$00,$00,$03,$00,$7F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_376:
        FCB $03,$03,$63,$F3,$71,$37,$31,$73,$E5,$FF,$FF,$3F,$0B,$06,$0E,$08
PAT_377:
        FCB $98,$C0,$C0,$E0,$E0,$E0,$20,$FF,$FF,$FF,$6F,$B0,$C0,$C0,$60,$70
PAT_378:
        FCB $00,$00,$00,$00,$00,$00,$00,$FC,$F8,$F0,$00,$00,$00,$00,$00,$00
PAT_379:
        FCB $10,$61,$E3,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_380:
        FCB $C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_381:
        FCB $00,$00,$06,$3F,$07,$F3,$03,$07,$0E,$0F,$0F,$03,$00,$00,$00,$00
PAT_382:
        FCB $39,$3C,$3C,$3E,$1E,$7E,$12,$3F,$5F,$FF,$F6,$FB,$BC,$6C,$E6,$87
PAT_383:
        FCB $80,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$F0,$00,$00,$00,$00,$00
PAT_384:
        FCB $00,$00,$00,$00,$00,$00,$00,$C0,$80,$00,$00,$00,$00,$00,$00,$00
PAT_385:
        FCB $01,$06,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_386:
        FCB $0C,$18,$30,$30,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_387:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
PAT_388:
        FCB $00,$00,$03,$0F,$09,$01,$01,$03,$03,$03,$03,$3F,$FF,$FF,$DE,$98
PAT_389:
        FCB $00,$00,$80,$80,$E0,$E1,$E3,$A7,$FF,$D7,$A3,$D3,$F7,$EF,$3E,$F8
PAT_390:
        FCB $00,$00,$00,$00,$00,$80,$E0,$F0,$3F,$00,$80,$00,$80,$00,$00,$00
PAT_391:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00
PAT_392:
        FCB $03,$07,$06,$02,$02,$02,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_393:
        FCB $F0,$60,$60,$60,$60,$60,$70,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_394:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$0F,$0F,$0D,$19
PAT_395:
        FCB $00,$00,$38,$F8,$9E,$1E,$1E,$3A,$3F,$3D,$3A,$FD,$FF,$FE,$E3,$8F
PAT_396:
        FCB $00,$00,$00,$00,$00,$18,$3E,$7F,$F3,$70,$38,$30,$78,$F0,$E0,$80
PAT_397:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$F8,$00,$00,$00,$00,$00,$00,$00
PAT_398:
        FCB $3F,$76,$66,$26,$26,$26,$37,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_399:
        FCB $00,$00,$00,$00,$00,$00,$03,$0F,$09,$01,$01,$03,$03,$03,$03,$3F
PAT_400:
        FCB $00,$00,$00,$00,$00,$00,$80,$80,$E0,$E1,$E3,$A7,$FF,$D7,$A3,$D3
PAT_401:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$E0,$F0,$3F,$00,$80,$00
PAT_402:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$00,$00
PAT_403:
        FCB $00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_404:
        FCB $FF,$FF,$DE,$98,$03,$07,$06,$02,$02,$02,$03,$00,$00,$00,$00,$00
PAT_405:
        FCB $F7,$EF,$3E,$F8,$F0,$60,$60,$60,$60,$60,$70,$00,$00,$00,$00,$00
PAT_406:
        FCB $00,$00,$00,$00,$00,$00,$38,$F8,$9E,$1E,$1E,$3A,$3F,$3D,$3A,$FD
PAT_407:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3E,$7F,$F3,$70,$38,$30
PAT_408:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F8,$00,$00,$00
PAT_409:
        FCB $0F,$0F,$0D,$19,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_410:
        FCB $FF,$FE,$E3,$8F,$3F,$76,$66,$26,$26,$26,$37,$00,$00,$00,$00,$00
PAT_411:
        FCB $78,$F0,$E0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_412:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$0F,$09,$01,$01,$03
PAT_413:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$E0,$E1,$E3,$A7
PAT_414:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$E0,$F0
PAT_415:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
PAT_416:
        FCB $03,$03,$03,$3F,$FF,$FF,$DE,$98,$03,$07,$06,$02,$02,$02,$03,$00
PAT_417:
        FCB $FF,$D7,$A3,$D3,$F7,$EF,$3E,$F8,$F0,$60,$60,$60,$60,$60,$70,$00
PAT_418:
        FCB $3F,$00,$80,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_419:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$38,$F8,$9E,$1E,$1E,$3A
PAT_420:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3E,$7F
PAT_421:
        FCB $00,$00,$00,$03,$0F,$0F,$0D,$19,$00,$00,$00,$00,$00,$00,$00,$00
PAT_422:
        FCB $3F,$3D,$3A,$FD,$FF,$FE,$E3,$8F,$3F,$76,$66,$26,$26,$26,$37,$00
PAT_423:
        FCB $F3,$70,$38,$30,$78,$F0,$E0,$80,$00,$00,$00,$00,$00,$00,$00,$00
PAT_424:
        FCB $F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_425:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$0F
PAT_426:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80
PAT_427:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00
PAT_428:
        FCB $09,$01,$01,$03,$03,$03,$03,$3F,$FF,$FF,$DE,$98,$03,$07,$06,$02
PAT_429:
        FCB $E0,$E1,$E3,$A7,$FF,$D7,$A3,$D3,$F7,$EF,$3E,$F8,$F0,$60,$60,$60
PAT_430:
        FCB $00,$80,$E0,$F0,$3F,$00,$80,$00,$80,$00,$00,$00,$00,$00,$00,$00
PAT_431:
        FCB $00,$00,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_432:
        FCB $02,$02,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_433:
        FCB $60,$60,$70,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_434:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$38,$F8
PAT_435:
        FCB $00,$00,$00,$00,$00,$00,$00,$03,$0F,$0F,$0D,$19,$00,$00,$00,$00
PAT_436:
        FCB $9E,$1E,$1E,$3A,$3F,$3D,$3A,$FD,$FF,$FE,$E3,$8F,$3F,$76,$66,$26
PAT_437:
        FCB $00,$18,$3E,$7F,$F3,$70,$38,$30,$78,$F0,$E0,$80,$00,$00,$00,$00
PAT_438:
        FCB $00,$00,$00,$00,$F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_439:
        FCB $26,$26,$37,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_440:
        FCB $00,$00,$01,$07,$06,$00,$00,$01,$03,$03,$01,$1F,$7F,$7F,$6F,$EC
PAT_441:
        FCB $00,$00,$80,$C0,$60,$C1,$F3,$E3,$FB,$C3,$F3,$D3,$FF,$FF,$18,$00
PAT_442:
        FCB $00,$00,$00,$00,$00,$80,$E0,$F0,$3F,$00,$80,$C0,$80,$00,$00,$00
PAT_443:
        FCB $11,$03,$06,$06,$04,$0C,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_444:
        FCB $FC,$06,$03,$06,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_445:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$07,$07,$06,$0E
PAT_446:
        FCB $00,$00,$18,$7C,$66,$0C,$0F,$1E,$3F,$3C,$1F,$FD,$FF,$FF,$F1,$C0
PAT_447:
        FCB $00,$00,$00,$00,$00,$18,$3E,$3F,$B3,$30,$38,$3C,$F8,$F0,$80,$00
PAT_448:
        FCB $1F,$30,$60,$60,$40,$C0,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_449:
        FCB $C0,$60,$30,$60,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_450:
        FCB $00,$00,$00,$00,$00,$00,$01,$07,$06,$00,$00,$01,$03,$03,$01,$1F
PAT_451:
        FCB $00,$00,$00,$00,$00,$00,$80,$C0,$60,$C1,$F3,$E3,$FB,$C3,$F3,$D3
PAT_452:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$E0,$F0,$3F,$00,$80,$C0
PAT_453:
        FCB $7F,$7F,$6F,$EC,$11,$03,$06,$06,$04,$0C,$0E,$00,$00,$00,$00,$00
PAT_454:
        FCB $FF,$FF,$18,$00,$FC,$06,$03,$06,$00,$00,$00,$00,$00,$00,$00,$00
PAT_455:
        FCB $00,$00,$00,$00,$00,$00,$18,$7C,$66,$0C,$0F,$1E,$3F,$3C,$1F,$FD
PAT_456:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3E,$3F,$B3,$30,$38,$3C
PAT_457:
        FCB $07,$07,$06,$0E,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_458:
        FCB $FF,$FF,$F1,$C0,$1F,$30,$60,$60,$40,$C0,$E0,$00,$00,$00,$00,$00
PAT_459:
        FCB $F8,$F0,$80,$00,$C0,$60,$30,$60,$00,$00,$00,$00,$00,$00,$00,$00
PAT_460:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$07,$06,$00,$00,$01
PAT_461:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$60,$C1,$F3,$E3
PAT_462:
        FCB $03,$03,$01,$1F,$7F,$7F,$6F,$EC,$11,$03,$06,$06,$04,$0C,$0E,$00
PAT_463:
        FCB $FB,$C3,$F3,$D3,$FF,$FF,$18,$00,$FC,$06,$03,$06,$00,$00,$00,$00
PAT_464:
        FCB $3F,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_465:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$7C,$66,$0C,$0F,$1E
PAT_466:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3E,$3F
PAT_467:
        FCB $00,$00,$00,$01,$07,$07,$06,$0E,$01,$00,$00,$00,$00,$00,$00,$00
PAT_468:
        FCB $3F,$3C,$1F,$FD,$FF,$FF,$F1,$C0,$1F,$30,$60,$60,$40,$C0,$E0,$00
PAT_469:
        FCB $B3,$30,$38,$3C,$F8,$F0,$80,$00,$C0,$60,$30,$60,$00,$00,$00,$00
PAT_470:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0
PAT_471:
        FCB $06,$00,$00,$01,$03,$03,$01,$1F,$7F,$7F,$6F,$EC,$11,$03,$06,$06
PAT_472:
        FCB $60,$C1,$F3,$E3,$FB,$C3,$F3,$D3,$FF,$FF,$18,$00,$FC,$06,$03,$06
PAT_473:
        FCB $00,$80,$E0,$F0,$3F,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$00
PAT_474:
        FCB $04,$0C,$0E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_475:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$7C
PAT_476:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$07,$07,$06,$0E,$01,$00,$00,$00
PAT_477:
        FCB $66,$0C,$0F,$1E,$3F,$3C,$1F,$FD,$FF,$FF,$F1,$C0,$1F,$30,$60,$60
PAT_478:
        FCB $00,$18,$3E,$3F,$B3,$30,$38,$3C,$F8,$F0,$80,$00,$C0,$60,$30,$60
PAT_479:
        FCB $40,$C0,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_480:
        FCB $00,$00,$01,$0F,$0E,$01,$01,$02,$03,$03,$01,$1F,$7F,$DF,$77,$FC
PAT_481:
        FCB $00,$00,$80,$C0,$60,$E1,$F3,$E3,$FB,$E3,$F3,$D3,$FF,$FF,$18,$00
PAT_482:
        FCB $00,$00,$00,$00,$00,$80,$E0,$F0,$BF,$00,$80,$C0,$80,$00,$00,$00
PAT_483:
        FCB $13,$07,$0E,$08,$18,$18,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_484:
        FCB $F8,$18,$0F,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_485:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$07,$0D,$07,$0F
PAT_486:
        FCB $00,$00,$18,$FC,$E6,$1E,$1F,$2E,$3F,$3E,$1F,$FD,$FF,$FF,$71,$C0
PAT_487:
        FCB $00,$00,$00,$00,$00,$18,$3E,$3F,$BB,$30,$38,$3C,$F8,$F0,$80,$00
PAT_488:
        FCB $01,$00,$00,$00,$01,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_489:
        FCB $3F,$71,$E0,$80,$80,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_490:
        FCB $80,$80,$F0,$1C,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_491:
        FCB $00,$00,$00,$00,$00,$00,$01,$0F,$0E,$01,$01,$02,$03,$03,$01,$1F
PAT_492:
        FCB $00,$00,$00,$00,$00,$00,$80,$C0,$60,$E1,$F3,$E3,$FB,$E3,$F3,$D3
PAT_493:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$E0,$F0,$BF,$00,$80,$C0
PAT_494:
        FCB $7F,$DF,$77,$FC,$13,$07,$0E,$08,$18,$18,$18,$00,$00,$00,$00,$00
PAT_495:
        FCB $FF,$FF,$18,$00,$F8,$18,$0F,$01,$01,$00,$00,$00,$00,$00,$00,$00
PAT_496:
        FCB $80,$00,$00,$00,$00,$00,$00,$C0,$80,$00,$00,$00,$00,$00,$00,$00
PAT_497:
        FCB $00,$00,$00,$00,$00,$00,$18,$FC,$E6,$1E,$1F,$2E,$3F,$3E,$1F,$FD
PAT_498:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3E,$3F,$BB,$30,$38,$3C
PAT_499:
        FCB $07,$0D,$07,$0F,$01,$00,$00,$00,$01,$01,$01,$00,$00,$00,$00,$00
PAT_500:
        FCB $FF,$FF,$71,$C0,$3F,$71,$E0,$80,$80,$80,$80,$00,$00,$00,$00,$00
PAT_501:
        FCB $F8,$F0,$80,$00,$80,$80,$F0,$1C,$18,$00,$00,$00,$00,$00,$00,$00
PAT_502:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$0F,$0E,$01,$01,$02
PAT_503:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$60,$E1,$F3,$E3
PAT_504:
        FCB $03,$03,$01,$1F,$7F,$DF,$77,$FC,$13,$07,$0E,$08,$18,$18,$18,$00
PAT_505:
        FCB $FB,$E3,$F3,$D3,$FF,$FF,$18,$00,$F8,$18,$0F,$01,$01,$00,$00,$00
PAT_506:
        FCB $BF,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$C0,$80,$00,$00,$00
PAT_507:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$FC,$E6,$1E,$1F,$2E
PAT_508:
        FCB $00,$00,$00,$01,$07,$0D,$07,$0F,$01,$00,$00,$00,$01,$01,$01,$00
PAT_509:
        FCB $3F,$3E,$1F,$FD,$FF,$FF,$71,$C0,$3F,$71,$E0,$80,$80,$80,$80,$00
PAT_510:
        FCB $BB,$30,$38,$3C,$F8,$F0,$80,$00,$80,$80,$F0,$1C,$18,$00,$00,$00
PAT_511:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$0F
PAT_512:
        FCB $0E,$01,$01,$02,$03,$03,$01,$1F,$7F,$DF,$77,$FC,$13,$07,$0E,$08
PAT_513:
        FCB $60,$E1,$F3,$E3,$FB,$E3,$F3,$D3,$FF,$FF,$18,$00,$F8,$18,$0F,$01
PAT_514:
        FCB $00,$80,$E0,$F0,$BF,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$C0
PAT_515:
        FCB $18,$18,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_516:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$FC
PAT_517:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$07,$0D,$07,$0F,$01,$00,$00,$00
PAT_518:
        FCB $E6,$1E,$1F,$2E,$3F,$3E,$1F,$FD,$FF,$FF,$71,$C0,$3F,$71,$E0,$80
PAT_519:
        FCB $00,$18,$3E,$3F,$BB,$30,$38,$3C,$F8,$F0,$80,$00,$80,$80,$F0,$1C
PAT_520:
        FCB $01,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_521:
        FCB $80,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_522:
        FCB $18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_523:
        FCB $00,$01,$02,$03,$01,$06,$03,$01,$01,$00,$00,$00,$00,$00,$00,$00
PAT_524:
        FCB $00,$87,$E0,$70,$F8,$FE,$FF,$FF,$FF,$FF,$3F,$1F,$03,$03,$03,$06
PAT_525:
        FCB $00,$C0,$70,$F8,$B8,$C3,$E3,$7B,$83,$A3,$F3,$FF,$FE,$EC,$30,$3C
PAT_526:
        FCB $00,$00,$00,$00,$C0,$F8,$F8,$3F,$00,$C0,$C0,$80,$00,$00,$00,$00
PAT_527:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00
PAT_528:
        FCB $04,$CC,$48,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_529:
        FCB $00,$18,$2E,$37,$1F,$6F,$3F,$1F,$1F,$0F,$03,$01,$00,$00,$00,$00
PAT_530:
        FCB $00,$7C,$07,$0F,$8B,$EC,$FE,$F7,$F8,$FA,$FF,$FF,$3F,$3E,$33,$63
PAT_531:
        FCB $00,$00,$00,$80,$8C,$3F,$3F,$B3,$30,$3C,$3C,$F8,$E0,$C0,$00,$C0
PAT_532:
        FCB $00,$00,$00,$00,$00,$80,$80,$F8,$00,$00,$00,$00,$00,$00,$00,$00
PAT_533:
        FCB $70,$0C,$04,$0C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_534:
        FCB $40,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_535:
        FCB $00,$00,$00,$00,$00,$01,$02,$03,$01,$06,$03,$01,$01,$00,$00,$00
PAT_536:
        FCB $00,$00,$00,$00,$00,$87,$E0,$70,$F8,$FE,$FF,$FF,$FF,$FF,$3F,$1F
PAT_537:
        FCB $00,$00,$00,$00,$00,$C0,$70,$F8,$B8,$C3,$E3,$7B,$83,$A3,$F3,$FF
PAT_538:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$C0,$F8,$F8,$3F,$00,$C0,$C0,$80
PAT_539:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$00,$00,$00
PAT_540:
        FCB $03,$03,$03,$06,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_541:
        FCB $FE,$EC,$30,$3C,$04,$CC,$48,$C0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_542:
        FCB $00,$00,$00,$00,$00,$18,$2E,$37,$1F,$6F,$3F,$1F,$1F,$0F,$03,$01
PAT_543:
        FCB $00,$00,$00,$00,$00,$7C,$07,$0F,$8B,$EC,$FE,$F7,$F8,$FA,$FF,$FF
PAT_544:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$8C,$3F,$3F,$B3,$30,$3C,$3C,$F8
PAT_545:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$F8,$00,$00,$00,$00
PAT_546:
        FCB $3F,$3E,$33,$63,$70,$0C,$04,$0C,$00,$00,$00,$00,$00,$00,$00,$00
PAT_547:
        FCB $E0,$C0,$00,$C0,$40,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_548:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$02,$03,$01,$06,$03,$01
PAT_549:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$87,$E0,$70,$F8,$FE,$FF,$FF
PAT_550:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$70,$F8,$B8,$C3,$E3,$7B
PAT_551:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$F8,$F8,$3F
PAT_552:
        FCB $FF,$FF,$3F,$1F,$03,$03,$03,$06,$07,$00,$00,$00,$00,$00,$00,$00
PAT_553:
        FCB $83,$A3,$F3,$FF,$FE,$EC,$30,$3C,$04,$CC,$48,$C0,$00,$00,$00,$00
PAT_554:
        FCB $00,$C0,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_555:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$2E,$37,$1F,$6F,$3F,$1F
PAT_556:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$7C,$07,$0F,$8B,$EC,$FE,$F7
PAT_557:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$8C,$3F,$3F,$B3
PAT_558:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$F8
PAT_559:
        FCB $1F,$0F,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_560:
        FCB $F8,$FA,$FF,$FF,$3F,$3E,$33,$63,$70,$0C,$04,$0C,$00,$00,$00,$00
PAT_561:
        FCB $30,$3C,$3C,$F8,$E0,$C0,$00,$C0,$40,$C0,$80,$00,$00,$00,$00,$00
PAT_562:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$02,$03
PAT_563:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$87,$E0,$70
PAT_564:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$70,$F8
PAT_565:
        FCB $01,$06,$03,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_566:
        FCB $F8,$FE,$FF,$FF,$FF,$FF,$3F,$1F,$03,$03,$03,$06,$07,$00,$00,$00
PAT_567:
        FCB $B8,$C3,$E3,$7B,$83,$A3,$F3,$FF,$FE,$EC,$30,$3C,$04,$CC,$48,$C0
PAT_568:
        FCB $C0,$F8,$F8,$3F,$00,$C0,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00
PAT_569:
        FCB $00,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_570:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$2E,$37
PAT_571:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$7C,$07,$0F
PAT_572:
        FCB $1F,$6F,$3F,$1F,$1F,$0F,$03,$01,$00,$00,$00,$00,$00,$00,$00,$00
PAT_573:
        FCB $8B,$EC,$FE,$F7,$F8,$FA,$FF,$FF,$3F,$3E,$33,$63,$70,$0C,$04,$0C
PAT_574:
        FCB $8C,$3F,$3F,$B3,$30,$3C,$3C,$F8,$E0,$C0,$00,$C0,$40,$C0,$80,$00
PAT_575:
        FCB $00,$80,$80,$F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_576:
        FCB $00,$00,$00,$00,$00,$08,$0F,$07,$07,$01,$01,$00,$00,$00,$00,$00
PAT_577:
        FCB $00,$01,$03,$0E,$00,$00,$80,$FF,$FF,$FF,$FF,$3D,$07,$01,$03,$0F
PAT_578:
        FCB $00,$80,$C0,$00,$F0,$F1,$73,$E3,$FB,$C3,$D3,$F3,$FF,$FF,$F0,$A0
PAT_579:
        FCB $00,$00,$00,$00,$00,$E0,$F0,$F0,$3F,$80,$C0,$C0,$80,$00,$00,$00
PAT_580:
        FCB $0E,$03,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_581:
        FCB $7C,$0C,$98,$98,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_582:
        FCB $00,$00,$00,$00,$00,$80,$F8,$7F,$7F,$1F,$1F,$03,$00,$00,$00,$00
PAT_583:
        FCB $00,$18,$3C,$E0,$0F,$0F,$07,$FE,$FF,$FC,$FD,$DF,$7F,$1F,$3F,$FA
PAT_584:
        FCB $00,$00,$00,$00,$00,$1E,$3F,$3F,$B3,$38,$3C,$3C,$F8,$F0,$00,$00
PAT_585:
        FCB $E7,$30,$09,$19,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_586:
        FCB $C0,$C0,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_587:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$08,$0F,$07,$07,$01,$01,$00
PAT_588:
        FCB $00,$00,$00,$00,$00,$01,$03,$0E,$00,$00,$80,$FF,$FF,$FF,$FF,$3D
PAT_589:
        FCB $00,$00,$00,$00,$00,$80,$C0,$00,$F0,$F1,$73,$E3,$FB,$C3,$D3,$F3
PAT_590:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$E0,$F0,$F0,$3F,$80,$C0,$C0
PAT_591:
        FCB $07,$01,$03,$0F,$0E,$03,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00
PAT_592:
        FCB $FF,$FF,$F0,$A0,$7C,$0C,$98,$98,$00,$00,$00,$00,$00,$00,$00,$00
PAT_593:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$F8,$7F,$7F,$1F,$1F,$03
PAT_594:
        FCB $00,$00,$00,$00,$00,$18,$3C,$E0,$0F,$0F,$07,$FE,$FF,$FC,$FD,$DF
PAT_595:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$3F,$3F,$B3,$38,$3C,$3C
PAT_596:
        FCB $7F,$1F,$3F,$FA,$E7,$30,$09,$19,$00,$00,$00,$00,$00,$00,$00,$00
PAT_597:
        FCB $F8,$F0,$00,$00,$C0,$C0,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00
PAT_598:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$08,$0F,$07
PAT_599:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$0E,$00,$00,$80,$FF
PAT_600:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$00,$F0,$F1,$73,$E3
PAT_601:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$E0,$F0,$F0
PAT_602:
        FCB $07,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_603:
        FCB $FF,$FF,$FF,$3D,$07,$01,$03,$0F,$0E,$03,$00,$01,$00,$00,$00,$00
PAT_604:
        FCB $FB,$C3,$D3,$F3,$FF,$FF,$F0,$A0,$7C,$0C,$98,$98,$00,$00,$00,$00
PAT_605:
        FCB $3F,$80,$C0,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_606:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$F8,$7F
PAT_607:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3C,$E0,$0F,$0F,$07,$FE
PAT_608:
        FCB $7F,$1F,$1F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_609:
        FCB $FF,$FC,$FD,$DF,$7F,$1F,$3F,$FA,$E7,$30,$09,$19,$00,$00,$00,$00
PAT_610:
        FCB $B3,$38,$3C,$3C,$F8,$F0,$00,$00,$C0,$C0,$80,$80,$00,$00,$00,$00
PAT_611:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03,$0E
PAT_612:
        FCB $00,$08,$0F,$07,$07,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_613:
        FCB $00,$00,$80,$FF,$FF,$FF,$FF,$3D,$07,$01,$03,$0F,$0E,$03,$00,$01
PAT_614:
        FCB $F0,$F1,$73,$E3,$FB,$C3,$D3,$F3,$FF,$FF,$F0,$A0,$7C,$0C,$98,$98
PAT_615:
        FCB $00,$E0,$F0,$F0,$3F,$80,$C0,$C0,$80,$00,$00,$00,$00,$00,$00,$00
PAT_616:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3C,$E0
PAT_617:
        FCB $00,$80,$F8,$7F,$7F,$1F,$1F,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_618:
        FCB $0F,$0F,$07,$FE,$FF,$FC,$FD,$DF,$7F,$1F,$3F,$FA,$E7,$30,$09,$19
PAT_619:
        FCB $00,$1E,$3F,$3F,$B3,$38,$3C,$3C,$F8,$F0,$00,$00,$C0,$C0,$80,$80
PAT_620:
        FCB $00,$00,$01,$07,$06,$00,$00,$01,$03,$03,$01,$03,$3F,$77,$EF,$1B
PAT_621:
        FCB $00,$00,$80,$C0,$60,$E0,$F1,$13,$FB,$EB,$A3,$D3,$EF,$FF,$D8,$D0
PAT_622:
        FCB $00,$00,$00,$00,$00,$00,$E0,$F8,$BF,$00,$80,$C0,$80,$00,$00,$00
PAT_623:
        FCB $1F,$1F,$07,$07,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_624:
        FCB $D8,$DC,$E6,$E3,$B0,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_625:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$0E,$01
PAT_626:
        FCB $00,$00,$18,$7C,$66,$0E,$0F,$11,$3F,$3E,$1A,$3D,$FE,$7F,$FD,$BD
PAT_627:
        FCB $00,$00,$00,$00,$00,$00,$1E,$3F,$BB,$B0,$38,$3C,$F8,$F0,$80,$00
PAT_628:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$F8,$00,$00,$00,$00,$00,$00,$00
PAT_629:
        FCB $FD,$FD,$7E,$7E,$0B,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_630:
        FCB $80,$C0,$60,$30,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_631:
        FCB $00,$00,$00,$00,$00,$00,$01,$07,$06,$00,$00,$01,$03,$03,$01,$03
PAT_632:
        FCB $00,$00,$00,$00,$00,$00,$80,$C0,$60,$E0,$F1,$13,$FB,$EB,$A3,$D3
PAT_633:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$E0,$F8,$BF,$00,$80,$C0
PAT_634:
        FCB $3F,$77,$EF,$1B,$1F,$1F,$07,$07,$00,$00,$00,$00,$00,$00,$00,$00
PAT_635:
        FCB $EF,$FF,$D8,$D0,$D8,$DC,$E6,$E3,$B0,$18,$00,$00,$00,$00,$00,$00
PAT_636:
        FCB $00,$00,$00,$00,$00,$00,$18,$7C,$66,$0E,$0F,$11,$3F,$3E,$1A,$3D
PAT_637:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$3F,$BB,$B0,$38,$3C
PAT_638:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$F8,$00,$00,$00
PAT_639:
        FCB $03,$07,$0E,$01,$01,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_640:
        FCB $FE,$7F,$FD,$BD,$FD,$FD,$7E,$7E,$0B,$01,$00,$00,$00,$00,$00,$00
PAT_641:
        FCB $F8,$F0,$80,$00,$80,$C0,$60,$30,$00,$80,$00,$00,$00,$00,$00,$00
PAT_642:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$60,$E0,$F1,$13
PAT_643:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$E0,$F8
PAT_644:
        FCB $03,$03,$01,$03,$3F,$77,$EF,$1B,$1F,$1F,$07,$07,$00,$00,$00,$00
PAT_645:
        FCB $FB,$EB,$A3,$D3,$EF,$FF,$D8,$D0,$D8,$DC,$E6,$E3,$B0,$18,$00,$00
PAT_646:
        FCB $BF,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_647:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$7C,$66,$0E,$0F,$11
PAT_648:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$1E,$3F
PAT_649:
        FCB $00,$00,$00,$00,$03,$07,$0E,$01,$01,$01,$00,$00,$00,$00,$00,$00
PAT_650:
        FCB $3F,$3E,$1A,$3D,$FE,$7F,$FD,$BD,$FD,$FD,$7E,$7E,$0B,$01,$00,$00
PAT_651:
        FCB $BB,$B0,$38,$3C,$F8,$F0,$80,$00,$80,$C0,$60,$30,$00,$80,$00,$00
PAT_652:
        FCB $06,$00,$00,$01,$03,$03,$01,$03,$3F,$77,$EF,$1B,$1F,$1F,$07,$07
PAT_653:
        FCB $60,$E0,$F1,$13,$FB,$EB,$A3,$D3,$EF,$FF,$D8,$D0,$D8,$DC,$E6,$E3
PAT_654:
        FCB $00,$00,$E0,$F8,$BF,$00,$80,$C0,$80,$00,$00,$00,$00,$00,$00,$00
PAT_655:
        FCB $B0,$18,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_656:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$0E,$01,$01,$01,$00,$00
PAT_657:
        FCB $66,$0E,$0F,$11,$3F,$3E,$1A,$3D,$FE,$7F,$FD,$BD,$FD,$FD,$7E,$7E
PAT_658:
        FCB $00,$00,$1E,$3F,$BB,$B0,$38,$3C,$F8,$F0,$80,$00,$80,$C0,$60,$30
PAT_659:
        FCB $00,$00,$00,$80,$F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_660:
        FCB $0B,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_661:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$3F,$0F,$03,$00,$00
PAT_662:
        FCB $00,$00,$01,$07,$06,$00,$00,$01,$01,$01,$01,$FF,$FF,$7F,$01,$01
PAT_663:
        FCB $00,$00,$80,$C0,$60,$E0,$F1,$F3,$E3,$FB,$F3,$F9,$FD,$FF,$BF,$6F
PAT_664:
        FCB $00,$00,$00,$00,$00,$00,$80,$F0,$80,$3F,$00,$80,$E0,$E0,$C0,$00
PAT_665:
        FCB $0F,$0C,$02,$02,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_666:
        FCB $DC,$C0,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_667:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$00,$00,$00,$00
PAT_668:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$37,$00,$00
PAT_669:
        FCB $00,$00,$18,$7C,$66,$0E,$0F,$1F,$1E,$1F,$1F,$FF,$FF,$FF,$1B,$16
PAT_670:
        FCB $00,$00,$00,$00,$00,$00,$18,$3F,$38,$B3,$30,$98,$DE,$FE,$FC,$F0
PAT_671:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$F8,$00,$00,$00,$00,$00,$00
PAT_672:
        FCB $FD,$CC,$2C,$2C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_673:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$3F
PAT_674:
        FCB $00,$00,$00,$00,$00,$00,$01,$07,$06,$00,$00,$01,$01,$01,$01,$FF
PAT_675:
        FCB $00,$00,$00,$00,$00,$00,$80,$C0,$60,$E0,$F1,$F3,$E3,$FB,$F3,$F9
PAT_676:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$F0,$80,$3F,$00,$80
PAT_677:
        FCB $0F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_678:
        FCB $FF,$7F,$01,$01,$0F,$0C,$02,$02,$00,$00,$00,$00,$00,$00,$00,$00
PAT_679:
        FCB $FD,$FF,$BF,$6F,$DC,$C0,$C0,$C0,$00,$00,$00,$00,$00,$00,$00,$00
PAT_680:
        FCB $E0,$E0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_681:
        FCB $00,$00,$00,$00,$00,$00,$18,$7C,$66,$0E,$0F,$1F,$1E,$1F,$1F,$FF
PAT_682:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3F,$38,$B3,$30,$98
PAT_683:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F8,$00,$00
PAT_684:
        FCB $FF,$37,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_685:
        FCB $FF,$FF,$1B,$16,$FD,$CC,$2C,$2C,$00,$00,$00,$00,$00,$00,$00,$00
PAT_686:
        FCB $DE,$FE,$FC,$F0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_687:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$60,$E0,$F1,$F3
PAT_688:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$F0
PAT_689:
        FCB $00,$00,$00,$3F,$0F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_690:
        FCB $01,$01,$01,$FF,$FF,$7F,$01,$01,$0F,$0C,$02,$02,$00,$00,$00,$00
PAT_691:
        FCB $E3,$FB,$F3,$F9,$FD,$FF,$BF,$6F,$DC,$C0,$C0,$C0,$00,$00,$00,$00
PAT_692:
        FCB $80,$3F,$00,$80,$E0,$E0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_693:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$7C,$66,$0E,$0F,$1F
PAT_694:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3F
PAT_695:
        FCB $00,$00,$00,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_696:
        FCB $00,$00,$00,$FF,$FF,$37,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_697:
        FCB $1E,$1F,$1F,$FF,$FF,$FF,$1B,$16,$FD,$CC,$2C,$2C,$00,$00,$00,$00
PAT_698:
        FCB $38,$B3,$30,$98,$DE,$FE,$FC,$F0,$C0,$00,$00,$00,$00,$00,$00,$00
PAT_699:
        FCB $00,$F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_700:
        FCB $00,$00,$00,$00,$00,$00,$00,$3F,$0F,$03,$00,$00,$00,$00,$00,$00
PAT_701:
        FCB $06,$00,$00,$01,$01,$01,$01,$FF,$FF,$7F,$01,$01,$0F,$0C,$02,$02
PAT_702:
        FCB $60,$E0,$F1,$F3,$E3,$FB,$F3,$F9,$FD,$FF,$BF,$6F,$DC,$C0,$C0,$C0
PAT_703:
        FCB $00,$00,$80,$F0,$80,$3F,$00,$80,$E0,$E0,$C0,$00,$00,$00,$00,$00
PAT_704:
        FCB $00,$00,$00,$00,$00,$00,$00,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_705:
        FCB $00,$00,$00,$00,$00,$00,$00,$FF,$FF,$37,$00,$00,$00,$00,$00,$00
PAT_706:
        FCB $66,$0E,$0F,$1F,$1E,$1F,$1F,$FF,$FF,$FF,$1B,$16,$FD,$CC,$2C,$2C
PAT_707:
        FCB $00,$00,$18,$3F,$38,$B3,$30,$98,$DE,$FE,$FC,$F0,$C0,$00,$00,$00
PAT_708:
        FCB $00,$00,$00,$00,$00,$F8,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_709:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$07,$03,$00,$00
PAT_710:
        FCB $00,$00,$01,$07,$06,$00,$00,$01,$01,$01,$01,$FF,$FF,$FF,$3D,$03
PAT_711:
        FCB $00,$00,$80,$C0,$70,$F0,$F1,$F3,$E3,$FB,$23,$F3,$E9,$FF,$BF,$7F
PAT_712:
        FCB $00,$00,$00,$00,$00,$00,$80,$F0,$80,$3F,$00,$80,$C0,$C0,$C0,$00
PAT_713:
        FCB $F4,$D8,$9C,$84,$C2,$61,$31,$30,$00,$00,$00,$00,$00,$00,$00,$00
PAT_714:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF,$7F,$3F,$03,$00
PAT_715:
        FCB $00,$00,$18,$7C,$67,$0F,$0F,$1F,$1E,$1F,$12,$FF,$FE,$FF,$DB,$37
PAT_716:
        FCB $00,$00,$00,$00,$00,$00,$18,$3F,$38,$B3,$30,$38,$9C,$FC,$FC,$F0
PAT_717:
        FCB $0F,$0D,$19,$38,$0C,$06,$03,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_718:
        FCB $40,$80,$C0,$40,$20,$18,$1C,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_719:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F
PAT_720:
        FCB $00,$00,$00,$00,$00,$00,$80,$C0,$70,$F0,$F1,$F3,$E3,$FB,$23,$F3
PAT_721:
        FCB $FF,$FF,$3D,$03,$00,$00,$01,$03,$00,$00,$00,$00,$00,$00,$00,$00
PAT_722:
        FCB $E9,$FF,$BF,$7F,$F4,$D8,$9C,$84,$C2,$61,$31,$30,$00,$00,$00,$00
PAT_723:
        FCB $C0,$C0,$C0,$00,$00,$00,$00,$00,$00,$80,$C0,$00,$00,$00,$00,$00
PAT_724:
        FCB $00,$00,$00,$00,$00,$00,$18,$7C,$67,$0F,$0F,$1F,$1E,$1F,$12,$FF
PAT_725:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$3F,$38,$B3,$30,$38
PAT_726:
        FCB $7F,$3F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_727:
        FCB $FE,$FF,$DB,$37,$0F,$0D,$19,$38,$0C,$06,$03,$03,$00,$00,$00,$00
PAT_728:
        FCB $9C,$FC,$FC,$F0,$40,$80,$C0,$40,$20,$18,$1C,$00,$00,$00,$00,$00
PAT_729:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$C0,$70,$F0,$F1,$F3
PAT_730:
        FCB $00,$00,$00,$0F,$07,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_731:
        FCB $01,$01,$01,$FF,$FF,$FF,$3D,$03,$00,$00,$01,$03,$00,$00,$00,$00
PAT_732:
        FCB $E3,$FB,$23,$F3,$E9,$FF,$BF,$7F,$F4,$D8,$9C,$84,$C2,$61,$31,$30
PAT_733:
        FCB $80,$3F,$00,$80,$C0,$C0,$C0,$00,$00,$00,$00,$00,$00,$80,$C0,$00
PAT_734:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18,$7C,$67,$0F,$0F,$1F
PAT_735:
        FCB $00,$00,$00,$FF,$7F,$3F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_736:
        FCB $1E,$1F,$12,$FF,$FE,$FF,$DB,$37,$0F,$0D,$19,$38,$0C,$06,$03,$03
PAT_737:
        FCB $38,$B3,$30,$38,$9C,$FC,$FC,$F0,$40,$80,$C0,$40,$20,$18,$1C,$00
PAT_738:
        FCB $00,$00,$00,$00,$00,$00,$00,$0F,$07,$03,$00,$00,$00,$00,$00,$00
PAT_739:
        FCB $06,$00,$00,$01,$01,$01,$01,$FF,$FF,$FF,$3D,$03,$00,$00,$01,$03
PAT_740:
        FCB $70,$F0,$F1,$F3,$E3,$FB,$23,$F3,$E9,$FF,$BF,$7F,$F4,$D8,$9C,$84
PAT_741:
        FCB $00,$00,$80,$F0,$80,$3F,$00,$80,$C0,$C0,$C0,$00,$00,$00,$00,$00
PAT_742:
        FCB $C2,$61,$31,$30,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_743:
        FCB $00,$00,$00,$00,$00,$00,$00,$FF,$7F,$3F,$03,$00,$00,$00,$00,$00
PAT_744:
        FCB $67,$0F,$0F,$1F,$1E,$1F,$12,$FF,$FE,$FF,$DB,$37,$0F,$0D,$19,$38
PAT_745:
        FCB $00,$00,$18,$3F,$38,$B3,$30,$38,$9C,$FC,$FC,$F0,$40,$80,$C0,$40
PAT_746:
        FCB $0C,$06,$03,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
PAT_747:
        FCB $20,$18,$1C,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        END START
