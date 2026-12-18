; AP Joust V0.33s: repair cache/code overlap; retain all V0.33r features
        ORG $5000
        SETDP $B9
SHADOW_TO_VIDEO EQU $2213
SHADOW_TO_BG EQU $FE00
ACTIVE_OFFSET EQU $17E1
ACTIVE_NEG EQU $E81F
CACHE_BIAS EQU $36B7
TITLE_RESTORE_STATIC EQU $9DFD
TITLE_TILE_END EQU $A37E
TITLE_ROWS_END EQU $A43D
TITLE_ROWS EQU $A36E
POP_TIME EQU $B917
POP_KIND EQU $B919
POP_CELL EQU $B968
START:
        ORCC #$50
        LDS #$BCE0
        LDA #$B9
        TFR A,DP
        ORCC #$50
        LDA >$BDDE
        STA <OLDKEYFLAG
        LDA >$BDD7
        STA <OLDCURSOR
        LDA >$BDD5
        STA <OLDCLOCK
        LDA >$BDE0
        STA <OLDECHO
        LDA >$BDF8
        STA <OLDLINES
        LDA #$FF
        STA >$BDDE
        LDA #$FF
        STA >$BDD7
        CLR >$BDD5
        CLR >$BDE0
        LDA #$10
        STA >$BDF8
        LDA #$07
        STA >$E602
        LDX #STATIC
        CLR <PATNO
UPLOAD:
        LDA <PATNO
        JSR UPLOAD_ONE
        INC <PATNO
        LDA <PATNO
        CMPA #$58
        BLO UPLOAD
        LDA #$D8
        STA <FREECODE
        LDX #SLOT_FLAGS
        STX <FREEPTR
        LDA #$01
        STA <GLYPH_GEN
        CLR <CACHECOUNT0
        CLR <CACHECOUNT1
        BRA BOOT_RESIDENT_DEFER
GRACE_TROLL:
        TST <INVUL
        LBEQ TROLL_STEP
        DEC <INVUL
        JMP GRACE_CHECK_X
BOOT_RESIDENT_DEFER:
        LDA #$FF
        STA >$E600
        ANDCC #$BF
        LDX #BACKGROUND
        LDY #SHADOW
        LDU #$BE00
INITBG:
        LDD ,X++
        STD ,Y++
        STD ,U++
        CMPY #SHADOW_END
        BLO INITBG
        CLR <BANK
        JSR TITLE_BOOT
TITLE_WAIT:
        JSR SCAN
        LDA <KEYS
        BITA #$08
        LBNE EXIT
        BITA #$04
        BEQ TITLE_WAIT
TITLE_RELEASE:
        JSR SCAN
        LDA <KEYS
        BITA #$04
        BNE TITLE_RELEASE
NEWGAME:
        JSR POP_RESET
        JSR COUNT_PREP
        CLR <KEY_READY
        CLR <BGVALID
        CLR <DELAY
        CLR <RATEHI
        CLR <TOTALLO
        CLR <TOTALHI
        LDA #$03
        STA <LIVES
        LDA #$01
        STA <WAVE
        CLR <SCORETOP
        CLR <SCOREHI
        CLR <SCORELO
        CLR <FLAPOLD
        CLR <TICK
        CLR <OVER
        CLR <EGGCHAIN
        JSR START_COUNTDOWN
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
LOOP:
        TST <KEY_READY
        BEQ LOOP_SCAN
        CLR <KEY_READY
        BRA LOOP_KEYS
LOOP_SCAN:
        JSR SCAN
LOOP_KEYS:
        JSR LATCH_KEYS
        LDA <KEYS
        BITA #$08
        LBNE EXIT
        TST <OVER
        LBNE OVER_WAIT
        LDA <KEYRAW
        BITA #$80
        BNE SKIP_RELEASE
        TST <LAST
        BNE PLAY
        INC <LAST
        LDA <PLAYER_STATE
        CMPA #$01
        BNE PLAY
        JMP SKIP_WAVE
SKIP_RELEASE:
        CLR <LAST
PLAY:
        JSR WATER_AGE
        JSR POP_AGE
FX_AGE_DONE:
        INC <TICK
        INC <WAVETIME
        BNE WAVE_AGE_OK
        INC <WAVEAGE
WAVE_AGE_OK:
        TST <DELAY
        BEQ NOINV
        DEC <DELAY
NOINV:
        LDA <PLAYER_STATE
        CMPA #$03
        BEQ PLAYER_RISING
        TSTA
        BNE PLAYER_ACTIVE
        CLR <FLAP_PENDING
        TST <DELAY
        BNE DEATH_WAIT
        TST <LIVES
        BNE DEATH_RESPAWN
        LDA #$01
        STA <OVER
        LDA #$01
        STA <FLAPOLD
        LBRA FRAME
DEATH_RESPAWN:
        JSR RESPAWN
        LDA #$03
        STA <PLAYER_STATE
        LDA #$07
        STA <SPAWNWAIT
        LBRA ENEMIES
PLAYER_RISING:
        CLR <FLAP_PENDING
        DEC <SPAWNWAIT
        BNE DEATH_WAIT
        LDA #$01
        STA <PLAYER_STATE
        LDA #$18
        STA <INVUL
DEATH_WAIT:
        LBRA ENEMIES
PLAYER_ACTIVE:
        LDX #PLAYER
        TST 13,X
        BEQ PLAYER_STEER
        DEC 13,X
        BRA H_DONE
PLAYER_STEER:
        TST 7,X
        BEQ AIR_STEER
        JSR GROUND_STEER
        BRA H_DONE
AIR_STEER:
        CLR <SKIDT
        LDA <KEYS
        ANDA #$03
        CMPA #$01
        BNE AIR_RIGHT
        CLR 4,X
        BRA H_DONE
AIR_RIGHT:
        CMPA #$02
        BNE H_DONE
        LDA #$01
        STA 4,X
H_DONE:
        TST <FLAP_PENDING
        BNE NEW_FLAP
        LDA <KEYS
        BITA #$04
        BEQ RELEASE
        BRA HOLD_FLAP
NEW_FLAP:
        DEC <FLAP_PENDING
        LDA #$01
        STA <FLAPOLD
        TST 7,X
        BNE DO_PLAYER_FLAP
        LDA <KEYS
        ANDA #$03
        CMPA #$01
        BNE THRUST_RIGHT
        LDA 2,X
        SUBA #$01
        CMPA #$FC
        BGE LEFT_FLAP_SAVE
        LDA #$FC
LEFT_FLAP_SAVE:
        STA 2,X
        BRA DO_PLAYER_FLAP
THRUST_RIGHT:
        CMPA #$02
        BNE DO_PLAYER_FLAP
        LDA 2,X
        ADDA #$01
        CMPA #$04
        BLE RIGHT_FLAP_SAVE
        LDA #$04
RIGHT_FLAP_SAVE:
        STA 2,X
DO_PLAYER_FLAP:
        TST 7,X
        BEQ FLAP_FACE_DONE
        LDA <KEYS
        ANDA #$03
        CMPA #$01
        BNE FLAP_FACE_RIGHT
        CLR 4,X
        BRA FLAP_FACE_DONE
FLAP_FACE_RIGHT:
        CMPA #$02
        BNE FLAP_FACE_DONE
        LDA #$01
        STA 4,X
FLAP_FACE_DONE:
        LDA 5,X
        PSHS A
        JSR FLAP
        PULS A
        TSTA
        BEQ FLAP_DRAIN
        STA 5,X
FLAP_DRAIN:
        TST <FLAP_PENDING
        BEQ PMOVE
        CLR 7,X
        BRA NEW_FLAP
HOLD_FLAP:
        BRA PMOVE
RELEASE:
        TST <FLAPOLD
        BEQ PMOVE
        CLR <FLAPOLD
        CLR 10,X
PMOVE:
        JSR PLAYER_PHYS
        TST 7,X
        BEQ RESET_RUN_AGE
        TST 2,X
        BNE RUN_AGE_DONE
RESET_RUN_AGE:
        CLR <SKIDT
RUN_AGE_DONE:
        JSR PLAYER_WALK_STEP
        LDA 1,X
        CMPA #$C8
        BLO CHECK_TROLL
        JSR DEATH
        BRA ENEMIES
CHECK_TROLL:
        JSR GRACE_TROLL
        TST <OVER
        LBNE FRAME
ENEMIES:
        JSR BAITER_CHECK
        LDX #ENEMY0
        LDA #$00
        STA <AIOFF
        JSR ENEMY_STEP
        TST <OVER
        LBNE FRAME
        LDX #ENEMY1
        LDA #$0D
        STA <AIOFF
        JSR ENEMY_STEP
        TST <OVER
        LBNE FRAME
        LDX #ENEMY2
        LDA #$1A
        STA <AIOFF
        JSR ENEMY_STEP
        TST <OVER
        LBNE FRAME
        LDX #ENEMY3
        LDA #$27
        STA <AIOFF
        JSR ENEMY_STEP
        TST <OVER
        LBNE FRAME
        LDU #ENEMY0
        LDX #ENEMY1
        JSR ENEMY_PAIR
        LDU #ENEMY0
        LDX #ENEMY2
        JSR ENEMY_PAIR
        LDU #ENEMY0
        LDX #ENEMY3
        JSR ENEMY_PAIR
        LDU #ENEMY1
        LDX #ENEMY2
        JSR ENEMY_PAIR
        LDU #ENEMY1
        LDX #ENEMY3
        JSR ENEMY_PAIR
        LDU #ENEMY2
        LDX #ENEMY3
        JSR ENEMY_PAIR
        LDA <PLAYER_STATE
        CMPA #$01
        BNE FRAME
        TST <ENEMY0_STATE
        BNE FRAME
        TST <ENEMY1_STATE
        BNE FRAME
        TST <ENEMY2_STATE
        BNE FRAME
        TST >ENEMY3_STATE
        BNE FRAME
        LDA <WAVEMOD
        CMPA #$02
        BNE NO_SURVIVE_BONUS
        TST <SURVIVE
        BEQ NO_SURVIVE_BONUS
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
NO_SURVIVE_BONUS:
        INC <WAVE
        LDA <WAVE
        CMPA #$64
        BLO WAVECAP
        LDA #$01
        STA <WAVE
WAVECAP:
        JSR NEW_WAVE
FRAME:
        JSR RENDER
        LBRA LOOP
EXIT:
        JSR FRAMEWAIT
        ORCC #$50
        LDA <OLDKEYFLAG
        STA >$BDDE
        LDA <OLDCURSOR
        STA >$BDD7
        LDA <OLDCLOCK
        STA >$BDD5
        LDA <OLDECHO
        STA >$BDE0
        LDA <OLDLINES
        STA >$BDF8
        LDA #$05
        STA >$E602
        LDA #$BD
        TFR A,DP
        ANDCC #$BF
        JMP [$F822]
RESPAWN:
        CLR <SKIDT
        LDX #PLAYER
        LDA #$70
        STA 0,X
        LDA #$B8
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$01
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDA #$01
        STA <INVUL
        RTS
NEW_WAVE:
        CLR <WAVETIME
        CLR <WAVEAGE
        CLR <EGGCHAIN
        CLR <TROLLTIME
        CLR <TROLLED
        LDA #$01
        STA <SURVIVE
        LDA #$0F
        STA <WAVEFLAGS
        LDA <WAVE
MOD5:
        CMPA #$06
        BLO MOD_DONE
        SUBA #$05
        BRA MOD5
MOD_DONE:
        STA <WAVEMOD
        LDA <WAVE
        CMPA #$06
        BLO KEEP_CLIFFS
        LDA <WAVEMOD
        CMPA #$04
        BNE CHECK_CLIFF_2
        LDA #$0A
        STA <WAVEFLAGS
        BRA KEEP_CLIFFS
CHECK_CLIFF_2:
        CMPA #$01
        BNE KEEP_CLIFFS
        LDA #$0D
        STA <WAVEFLAGS
KEEP_CLIFFS:
        LDX #ENEMY0
        LDA #$08
        STA 0,X
        LDA #$18
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$01
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDX #ENEMY1
        LDA #$D0
        STA 0,X
        LDA #$48
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$00
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDX #ENEMY2
        LDA #$70
        STA 0,X
        LDA #$78
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$00
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDX #ENEMY3
        LDA #$E8
        STA 0,X
        LDA #$18
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$00
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDA <WAVE
        CMPA #$01
        BNE NW_MORE
        CLR >ENEMY3_STATE
        BRA NW_DONE
NW_MORE:
        CMPA #$04
        BLO NW_DONE
        LDA #$01
        STA >ENEMY1_TYPE
        LDA #$01
        STA >ENEMY2_TYPE
        LDA <WAVEMOD
        CMPA #$05
        BNE NW_PTERO
        LDA #$02
        STA <ENEMY0_STATE
        LDA #$00
        STA <ENEMY0_TIMER
        LDA #$02
        STA <ENEMY1_STATE
        LDA #$00
        STA <ENEMY1_TIMER
        LDA #$02
        STA <ENEMY2_STATE
        LDA #$00
        STA <ENEMY2_TIMER
        LDA #$02
        STA >ENEMY3_STATE
        LDA #$00
        STA >ENEMY3_TIMER
        BRA NW_DONE
NW_PTERO:
        LDA <WAVE
        CMPA #$06
        BLO NW_DONE
        LDA #$02
        STA >ENEMY2_TYPE
        LDA <WAVEMOD
        CMPA #$03
        BNE NW_DONE
        LDA #$03
        STA >ENEMY3_TYPE
NW_DONE:
        RTS
DEATH:
        LDA <PLAYER_STATE
        CMPA #$01
        BNE DEATH_DONE
        CLR <FLAP_PENDING
        PSHS X
        LDX #PLAYER
        JSR PLAYER_FX_SPAWN
        PULS X
        CLR <PLAYER_STATE
        CLR <SURVIVE
        CLR <TROLLTIME
        CLR <TROLLED
        DEC <LIVES
DEATH_DONE:
        RTS
FLAP:
        TST 7,X
        BEQ AIR_IMPULSE
        LDA #$D0
        BRA SAVE_IMPULSE
AIR_IMPULSE:
        LDA 10,X
        CMPA #$10
        BLS LIFT_AGE
        LDA #$10
LIFT_AGE:
        SUBA #$28
        ADDA 3,X
        CMPA #$B8
        BGE SAVE_IMPULSE
        LDA #$B8
SAVE_IMPULSE:
        STA 3,X
        CLR 12,X
        CLR 10,X
        LDA #$05
        STA 5,X
        RTS
PLAYER_PHYS:
        LDA 7,X
        STA <WAS_GROUND
        LDA #$04
        STA <GRAV_OVERRIDE
        LDA <KEYS
        BITA #$04
        BNE PLAYER_INTEGRATE
        LDA #$08
        STA <GRAV_OVERRIDE
PLAYER_INTEGRATE:
        JSR AGE_FLAP
        JSR PHYS_CORE
        TST <WAS_GROUND
        BNE PLAYER_PHYS_DONE
        TST 7,X
        BEQ PLAYER_PHYS_DONE
        CLR 5,X
        LDA 2,X
        BEQ PLAYER_PHYS_DONE
        BMI LAND_FACE_LEFT
        LDA #$01
        STA 4,X
        BRA PLAYER_PHYS_DONE
LAND_FACE_LEFT:
        CLR 4,X
PLAYER_PHYS_DONE:
        RTS
GROUND_STEER:
        TST 12,X
        BNE GROUND_SKID_INPUT
GROUND_READ_KEYS:
        LDA <KEYS
        ANDA #$03
        CMPA #$01
        BEQ GROUND_LEFT
        CMPA #$02
        BEQ GROUND_RIGHT
        BRA GROUND_BRAKE
GROUND_LEFT:
        LDA 2,X
        BGT GROUND_BRAKE
        CLR 4,X
        BRA GROUND_ACCEL
GROUND_RIGHT:
        LDA 2,X
        BMI GROUND_BRAKE
        LDA #$01
        STA 4,X
GROUND_ACCEL:
        LDA <SKIDT
        CMPA #$09
        BHS GROUND_SPEED
        INCA
        STA <SKIDT
GROUND_SPEED:
        CMPA #$04
        BLO GROUND_SPEED1
        CMPA #$07
        BLO GROUND_SPEED2
        LDA #$03
        BRA GROUND_SIGN
GROUND_SPEED2:
        LDA #$02
        BRA GROUND_SIGN
GROUND_SPEED1:
        LDA #$01
GROUND_SIGN:
        TST 4,X
        BNE GROUND_SAVE
        NEGA
        BRA GROUND_SAVE
GROUND_BRAKE:
        LDA 2,X
        BEQ GROUND_STOP
        LDA <SKIDT
        CMPA #$09
        BLO GROUND_LOW_BRAKE
        LDA 2,X
        CMPA #$03
        BGE GROUND_START_SKID
        CMPA #$FD
        BGT GROUND_LOW_BRAKE
GROUND_START_SKID:
        LDA #$01
        STA 12,X
        CLR <SKIDT
        BRA GROUND_DECEL
GROUND_LOW_BRAKE:
        CLR <SKIDT
        BRA GROUND_DECEL
GROUND_SKID_INPUT:
        LDA <KEYS
        ANDA #$03
        CMPA #$01
        BEQ SKID_RESUME_LEFT
        CMPA #$02
        BNE GROUND_SKID_BRAKE
        LDA 2,X
        BLE GROUND_SKID_BRAKE
        BRA SKID_RESUME
SKID_RESUME_LEFT:
        LDA 2,X
        BGE GROUND_SKID_BRAKE
        NEGA
SKID_RESUME:
        CLR 12,X
        LDB #$00
        CMPA #$02
        BLO SKID_RESUME_AGE
        LDB #$03
        CMPA #$03
        BLO SKID_RESUME_AGE
        LDB #$06
SKID_RESUME_AGE:
        STB <SKIDT
        LBRA GROUND_READ_KEYS
GROUND_SKID_BRAKE:
        CLR <SKIDT
        LDA <TICK
        ANDA #$01
        BNE GROUND_DONE
GROUND_DECEL:
        LDA 2,X
        BEQ GROUND_STOP
        BMI GROUND_DECEL_NEG
        DECA
        BRA GROUND_SAVE
GROUND_DECEL_NEG:
        INCA
GROUND_SAVE:
        STA 2,X
        TSTA
        BNE GROUND_DONE
GROUND_STOP:
        CLR 12,X
        CLR <SKIDT
GROUND_DONE:
        RTS
PLAYER_WALK_STEP:
        TST 7,X
        BEQ WALK_RESET
        TST 12,X
        BNE WALK_RESET
        LDA 2,X
        BEQ PLAYER_WALK_DONE
        BPL PLAYER_WALK_POS
        NEGA
PLAYER_WALK_POS:
        ASLA
        BRA WALK_POS
PLAYER_WALK_DONE:
        RTS
WALK_STEP:
        TST 7,X
        BEQ WALK_RESET
        TST 12,X
        BNE WALK_RESET
        LDA 2,X
        BEQ WALK_RESET
        BPL WALK_POS
        NEGA
WALK_POS:
        ADDA 14,X
        ANDA #$0F
        STA 14,X
        RTS
WALK_RESET:
        CLR 14,X
        RTS
AGE_FLAP:
        LDA 10,X
        CMPA #$10
        BHS AGE_DONE
        INC 10,X
AGE_DONE:
        RTS
PHYS:
        JSR AGE_FLAP
        CLR <GRAV_OVERRIDE
PHYS_CORE:
        LDA 0,X
        STA <OLDX
        ADDA 2,X
        STA 0,X
        JSR HIT_SIDE
        TST 5,X
        BEQ NOSTROKE
        DEC 5,X
NOSTROKE:
        LDA <GRAV_OVERRIDE
        BEQ TIMER_GRAVITY
        ADDA 3,X
        BRA GRAV_CAP
TIMER_GRAVITY:
        LDA 5,X
        CMPA #$03
        BLO GRAV_UP
        LDA 3,X
        ADDA #$02
        BRA GRAV_CAP
GRAV_UP:
        LDA 3,X
        ADDA #$04
GRAV_CAP:
        CMPA #$48
        BLE GRAV_SAVE
        LDA #$48
GRAV_SAVE:
        STA 3,X
        LDA 1,X
        STA <OLDY
        CLR 7,X
        LDA 3,X
        ADDA 9,X
        TFR A,B
        ANDA #$0F
        STA 9,X
        TFR B,A
        ASRA
        ASRA
        ASRA
        ASRA
        BMI UP
        ADDA 1,X
        CMPA #$C8
        BLO STOREY
        LDA #$C8
        CLR 9,X
        BRA STOREY
UP:
        ADDA 1,X
        BHS HIT_CEILING
        BRA STOREY
HIT_CEILING:
        LDA 3,X
        NEGA
        STA 3,X
        CLRA
        CLR 9,X
STOREY:
        STA 1,X
        TST <NEWMASK
        LBEQ PHYS_DONE
        LDA 3,X
        LBMI HIT_UNDER
        LDA 1,X
        SUBA #$18
        CMPA #$06
        BLO LAND_LEVEL0
        SUBA #$30
        CMPA #$06
        BLO LAND_LEVEL1
        SUBA #$30
        CMPA #$06
        BLO LAND_LEVEL2
        SUBA #$40
        CMPA #$06
        BHS HIT_UNDER
        LDA #$B8
        LDB #$08
        BRA LAND_CHECK
LAND_LEVEL0:
        LDA #$18
        LDB #$01
        BRA LAND_CHECK
LAND_LEVEL1:
        LDA #$48
        LDB #$02
        BRA LAND_CHECK
LAND_LEVEL2:
        LDA #$78
        LDB #$04
LAND_CHECK:
        CMPA <OLDY
        BLO HIT_UNDER
        STB <PHASE
        ANDB <NEWMASK
        BEQ HIT_UNDER
        STA <DX
        JSR LAND_FOOTMASK
        ANDA <PHASE
        BEQ HIT_UNDER
        LDA <DX
        STA 1,X
        LDA 6,X
        CMPA #$02
        LBEQ EGG_LAND
        CLR 3,X
        CLR 9,X
        LDA #$01
        STA 7,X
        LBRA PHYS_DONE
HIT_UNDER:
; A failed foot landing is not permission for the rest of the sprite to
; pass through a platform. Check the swept air silhouette in both directions.
; Maximum vertical step is five pixels; only one platform can be in range.
        LDA 1,X
        CMPA #$13
        LBLO PHYS_DONE
        CMPA #$30
        BLO BODY_LEVEL0
        CMPA #$43
        LBLO PHYS_DONE
        CMPA #$60
        BLO BODY_LEVEL1
        CMPA #$73
        LBLO PHYS_DONE
        CMPA #$90
        BLO BODY_LEVEL2
        CMPA #$B3
        LBLO PHYS_DONE
        CMPA #$D0
        LBHS PHYS_DONE
        LDA #$D3
        LDB #$08
        BRA BODY_START
BODY_LEVEL0:
        LDA #$33
        LDB #$01
        BRA BODY_START
BODY_LEVEL1:
        LDA #$63
        LDB #$02
        BRA BODY_START
BODY_LEVEL2:
        LDA #$93
        LDB #$04
BODY_START:
        STA <DX
        STB <PHASE
        ANDB <NEWMASK
        LBEQ PHYS_DONE
        JSR COLLISION_AIRPOSE
        LDA <OLDY
        STA <DY
        JSR BODY_CONTACT
        BNE BODY_OVERLAP
        LDA <DY
        CMPA 1,X
        LBEQ PHYS_DONE
        BLO BODY_DOWN_SWEEP
BODY_UP_SWEEP:
        DEC <DY
        JSR BODY_CONTACT
        BNE BODY_PUSH_DOWN
        LDA <DY
        CMPA 1,X
        BHI BODY_UP_SWEEP
        LBRA PHYS_DONE
BODY_DOWN_SWEEP:
        INC <DY
        JSR BODY_CONTACT
        BNE BODY_PUSH_UP
        LDA <DY
        CMPA 1,X
        BLO BODY_DOWN_SWEEP
        LBRA PHYS_DONE
BODY_OVERLAP:
; Pose/facing changes can create an overlap at the old coordinate. Allow
; motion that clears it, otherwise exit to the nearer vertical side.
        LDA 1,X
        STA <DY
        JSR BODY_CONTACT
        LBEQ PHYS_DONE
        LDA <DX
        SUBA #$11
        CMPA <DY
        BHI BODY_PUSH_UP
BODY_PUSH_DOWN:
        INC <DY
        JSR BODY_CONTACT
        BNE BODY_PUSH_DOWN
        LDA <DY
        STA 1,X
        CLR 9,X
        LDA 3,X
        BPL BODY_DOWN_SAVE
        NEGA
        LSRA
BODY_DOWN_SAVE:
        STA 3,X
        LBRA PHYS_DONE
BODY_PUSH_UP:
        DEC <DY
        JSR BODY_CONTACT
        BNE BODY_PUSH_UP
        LDA <DY
        STA 1,X
        CLR 9,X
        LDA 3,X
        BMI BODY_UP_SAVE
        LSRA
        NEGA
BODY_UP_SAVE:
        STA 3,X
        LBRA PHYS_DONE
BODY_CONTACT:
        LDA <DX
        SUBA <DY
        JSR CONTACT_SPAN
        BEQ BODY_CONTACT_DONE
        LDA 0,X
        JSR SPAN_MASK
        ANDA <PHASE
BODY_CONTACT_DONE:
        RTS
EGG_LAND:
        LDA 2,X
        BEQ EGG_VY
        BMI EGG_DRAG_NEG
        DECA
        BRA EGG_DRAG_SAVE
EGG_DRAG_NEG:
        INCA
EGG_DRAG_SAVE:
        STA 2,X
EGG_VY:
        LDA 3,X
        CMPA #$14
        BLO EGG_REST
        LSRA
        LSRA
        NEGA
        STA 3,X
        CLR 9,X
        RTS
EGG_REST:
        CLR 3,X
        CLR 9,X
        TST 2,X
        BNE PHYS_DONE
        LDA #$01
        STA 7,X
PHYS_DONE:
        RTS
HIT_SIDE:
        LDU #COLMASK_MID
        LDA 0,X
        JSR COLLISION_X
        EORA #$80
        LDA A,U
        ANDA <WAVEFLAGS
        STA <NEWMASK
        LBEQ SIDE_DONE
        LDA <OLDX
        CMPA 0,X
        LBEQ SIDE_DONE
        LDA 1,X
        SUBA #$19
        CMPA #$12
        BLO SIDE_LEVEL0
        SUBA #$30
        CMPA #$12
        BLO SIDE_LEVEL1
        SUBA #$30
        CMPA #$12
        BLO SIDE_LEVEL2
        SUBA #$40
        CMPA #$12
        LBHS SIDE_DONE
        LDA #$D3
        LDB #$08
        BRA SIDE_CHECK
SIDE_LEVEL0:
        LDA #$33
        LDB #$01
        BRA SIDE_CHECK
SIDE_LEVEL1:
        LDA #$63
        LDB #$02
        BRA SIDE_CHECK
SIDE_LEVEL2:
        LDA #$93
        LDB #$04
SIDE_CHECK:
        STB <PHASE
        ANDB <NEWMASK
        LBEQ SIDE_DONE
        SUBA 1,X
        STA <DX
        JSR COLLISION_SIDEPOSE
        LDA <DX
        JSR SIDE_CONTACT_SPAN
        LBEQ SIDE_DONE
        LDA 0,X
        JSR SPAN_MASK
        ANDA <PHASE
        LBEQ SIDE_DONE
        LDA <OLDX
        JSR SPAN_MASK
        ANDA <PHASE
        LBNE SIDE_DONE
SIDE_HIT:
SIDE_BACKSTEP:
        LDA 2,X
        BMI SIDE_BACK_RIGHT
        DEC 0,X
        BRA SIDE_BACK_TEST
SIDE_BACK_RIGHT:
        INC 0,X
SIDE_BACK_TEST:
        LDA 0,X
        JSR SPAN_MASK
        ANDA <PHASE
        BNE SIDE_BACKSTEP
        LDA 0,X
        JSR COLLISION_X
        EORA #$80
        LDU #COLMASK_MID
        LDA A,U
        ANDA <WAVEFLAGS
        STA <NEWMASK
        LDA 2,X
        BMI SIDE_NEG
        LSRA
        BNE SIDE_POS_NONZERO
        INCA
SIDE_POS_NONZERO:
        NEGA
        BRA SIDE_SAVE
SIDE_NEG:
        NEGA
        LSRA
        BNE SIDE_SAVE
        INCA
SIDE_SAVE:
        STA 2,X
        CMPX #PLAYER
        BEQ SIDE_VY
        LDA 6,X
        CMPA #$01
        BNE SIDE_VY
        LDA #$03
        STA 8,X
        LDA 2,X
        BMI SIDE_RIDER_LEFT
        LDA #$01
        STA 4,X
        BRA SIDE_VY
SIDE_RIDER_LEFT:
        CLR 4,X
SIDE_VY:
        LDA 3,X
        BPL SIDE_DONE
        ASRA
        STA 3,X
SIDE_DONE:
        RTS
COLLISION_X:
        CMPX #PLAYER
        BEQ COLLISION_X_DONE
        ANDA #$FE
COLLISION_X_DONE:
        RTS
COLLISION_SIDEPOSE:
        LDA 6,X
        CMPA #$02
        BEQ COLLISION_EGGPOSE
        TST 8,X
        BPL COLLISION_SIDE_NORMAL
        LDA #$05
        BRA COLLISION_FACE
COLLISION_SIDE_NORMAL:
        TST 7,X
        BEQ COLLISION_AIR_SIDE
        LDA 3,X
        BMI COLLISION_AIR_SIDE
        LDA 2,X
        BEQ COLLISION_STAND
        TST 12,X
        BNE COLLISION_SKID
        LDA 2,X
        BMI COLLISION_SIDE_NEG
        TST 4,X
        BEQ COLLISION_SKID
        BRA COLLISION_SIDE_PHASE
COLLISION_SIDE_NEG:
        TST 4,X
        BNE COLLISION_SKID
COLLISION_SIDE_PHASE:
        LDA 14,X
        BRA COLLISION_RUN
COLLISION_AIR_SIDE:
        LDA 5,X
        CMPA #$03
        BHS COLLISION_DOWN
        LDA #$05
        BRA COLLISION_FACE
COLLISION_AIRPOSE:
        LDA 6,X
        CMPA #$02
        BEQ COLLISION_EGGPOSE
        TST 8,X
        BMI COLLISION_PREP
        LDA 5,X
        CMPA #$02
        BHS COLLISION_DOWN
COLLISION_PREP:
        LDA #$05
        BRA COLLISION_FACE
COLLISION_DOWN:
        LDA #$06
        BRA COLLISION_FACE
COLLISION_EGGPOSE:
        LDA #$10
        BRA COLLISION_POSE_READY
COLLISION_STAND:
        CLRA
        BRA COLLISION_FACE
COLLISION_SKID:
        LDA #$07
        BRA COLLISION_FACE
COLLISION_RUN:
        LSRA
        LSRA
        ANDA #$03
        INCA
COLLISION_FACE:
        TST 4,X
        BEQ COLLISION_POSE_READY
        ADDA #$08
COLLISION_POSE_READY:
        STA <POSEID
        RTS
LAND_FOOTMASK:
        LDA 6,X
        CMPA #$02
        BEQ LAND_EGG
        LDA 2,X
        BEQ LAND_STAND
        TST 12,X
        BNE LAND_SKID
        LDA 2,X
        BMI LAND_NEG
        LDB #$01
        BRA LAND_VX_READY
LAND_NEG:
        NEGA
        CLRB
LAND_VX_READY:
        CMPX #PLAYER
        BNE LAND_ENEMY_ROWS
        ASLA
        STA <ROWS
        TST <WAS_GROUND
        BEQ LAND_FACE_READY
        BRA LAND_EXISTING_FACE
LAND_ENEMY_ROWS:
        STA <ROWS
LAND_EXISTING_FACE:
        LDA 4,X
        STB <CENTER
        CMPA <CENTER
        BNE LAND_SKID
LAND_FACE_READY:
        LDA <ROWS
        ADDA 14,X
        LSRA
        LSRA
        ANDA #$03
        INCA
        BRA LAND_ADD_FACE
LAND_STAND:
        CLRA
        BRA LAND_USE_FACE
LAND_SKID:
        LDA #$07
LAND_USE_FACE:
        LDB 4,X
        CMPX #PLAYER
        BNE LAND_ADD_FACE
        TST <WAS_GROUND
        BNE LAND_ADD_FACE
        LDB 2,X
        BEQ LAND_STATIONARY_FACE
        BMI LAND_LEFT_FACE
        LDB #$01
        BRA LAND_ADD_FACE
LAND_LEFT_FACE:
        CLRB
        BRA LAND_ADD_FACE
LAND_STATIONARY_FACE:
        LDB 4,X
LAND_ADD_FACE:
        TSTB
        BEQ LAND_LOOKUP
        ADDA #$08
        BRA LAND_LOOKUP
LAND_EGG:
        LDA #$10
LAND_LOOKUP:
        LDU #FOOT_SPANS
        LDA A,U
        STA <COL
        LDA 0,X
        JMP SPAN_MASK
SIDE_CONTACT_SPAN:
CONTACT_SPAN:
        CMPX #PLAYER
        BEQ CONTACT_EXACT
        LDB 6,X
        CMPB #$01
        BNE CONTACT_EXACT
        ORA #$01
CONTACT_EXACT:
        CMPA #$1B
        BHS CONTACT_EMPTY
        STA <ROWS
        LDA <POSEID
        ASLA
        LDU #SIDE_SPAN_PTRS
        LDU A,U
CONTACT_LOOKUP:
        LDA <ROWS
        LDA A,U
        CMPA #$FF
        BEQ CONTACT_EMPTY
        STA <COL
        LDA #$01
        RTS
CONTACT_EMPTY:
        CLRA
        RTS
SPAN_MASK:
        JSR COLLISION_X
        ADDA #$08
        STA <COL0
        LDA <COL
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA <COL0
        EORA #$80
        LDU #POINTMASK_MID
        LDA A,U
        STA <CENTER
        LDA <COL
        ANDA #$0F
        ADDA <COL0
        EORA #$80
        LDA A,U
        ORA <CENTER
        ANDA <WAVEFLAGS
        RTS
COLMASK:
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $03,$0B,$0B,$0B,$0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$08,$08,$08,$08,$08,$08,$08,$08
        FCB $08,$08,$08,$08,$08,$08,$08,$08,$08,$09,$09,$09,$09,$09,$09,$09
        FCB $09,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
COLMASK_MID:
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$09,$09,$09,$09,$09,$09,$09,$09
        FCB $08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08
        FCB $08,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0B,$0B,$0B,$0B,$0B,$0B,$0B,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
POINTMASK:
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08
        FCB $08,$08,$08,$08,$08,$08,$08,$08,$09,$09,$09,$09,$09,$09,$09,$09
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
POINTMASK_MID:
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D
        FCB $09,$09,$09,$09,$09,$09,$09,$09,$08,$08,$08,$08,$08,$08,$08,$08
        FCB $08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08,$08
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
        FCB $03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03,$03
FOOT_SPANS:
        FCB $25,$25,$33,$45,$56,$66,$44,$14,$25,$25,$44,$23,$12,$11,$33,$36
        FCB $24
SIDE_SPANS:
SIDE_SPAN_0:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$25,$25,$25,$25,$25
SIDE_SPAN_1:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$25,$25,$25,$25,$25
SIDE_SPAN_2:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$47,$37,$37,$37,$33
SIDE_SPAN_3:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$46,$46,$45,$45,$45
SIDE_SPAN_4:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$36,$36,$36,$56,$56
SIDE_SPAN_5:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$05,$05,$05,$05,$05,$06,$07,$17,$17,$17,$27,$36,$46,$56,$66,$FF,$FF
SIDE_SPAN_6:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$12,$07,$07,$07,$07,$07,$07,$07,$17,$17,$17,$27,$36,$44,$FF,$FF,$FF,$FF
SIDE_SPAN_7:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$23,$16,$16,$16,$06,$06,$06,$07,$17,$17,$27,$16,$15,$15,$14
SIDE_SPAN_8:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$25,$25,$25,$25,$25
SIDE_SPAN_9:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$25,$25,$25,$25,$25
SIDE_SPAN_10:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$03,$04,$04,$04,$44
SIDE_SPAN_11:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$13,$13,$23,$23,$23
SIDE_SPAN_12:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$14,$14,$14,$12,$12
SIDE_SPAN_13:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$27,$27,$27,$27,$27,$17,$07,$06,$06,$06,$05,$14,$13,$12,$11,$FF,$FF
SIDE_SPAN_14:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$56,$07,$07,$07,$07,$07,$07,$07,$06,$06,$06,$05,$14,$33,$FF,$FF,$FF,$FF
SIDE_SPAN_15:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$45,$16,$16,$16,$17,$17,$17,$07,$06,$06,$05,$16,$26,$26,$36
SIDE_SPAN_16:
        FCB $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$23,$14,$15,$15,$15,$15,$15,$24
ENEMY_STEP:
        LDA 6,X
        LBEQ ESTEP_DONE
        CMPA #$02
        LBEQ EGG_STEP
        LDA 11,X
        CMPA #$03
        LBEQ PTERO_STEP
        TST 13,X
        BEQ AI_NORMAL
        DEC 13,X
        BRA AI_MOVE
AI_NORMAL:
        LDA 8,X
        BEQ AI_CHOOSE
        BMI AI_TAKEOFF
        DEC 8,X
        BRA AI_MOVE
AI_TAKEOFF:
        CLR 8,X
        JSR FLAP
        BRA AI_MOVE
AI_CHOOSE:
        LDA 11,X
        BNE AI_CHASE
        LDA <TICK
        ADDA <AIOFF
        ANDA #$1F
        BNE AI_CRUISE
AI_CHASE:
        LDA <PLAYER
        SUBA 0,X
        BMI AI_LEFT
        LDA #$01
        STA 4,X
        BRA AI_CRUISE
AI_LEFT:
        CLR 4,X
AI_CRUISE:
        LDA 11,X
        ADDA #$02
        TST 4,X
        BNE AI_SPEED
        NEGA
AI_SPEED:
        STA 2,X
        LDA 1,X
        CMPA #$AE
        BHS AI_EMERGENCY
        LDA <TICK
        ADDA <AIOFF
        ANDA #$07
        BNE AI_MOVE
        LDA 11,X
        CMPA #$02
        BNE AI_NEAR
        LDA 1,X
        ADDA #$0C
        CMPA <PLAYER_Y
        BHI AI_FLAP
        BRA AI_MOVE
AI_NEAR:
        LDA 1,X
        CMPA <PLAYER_Y
        BHI AI_FLAP
        BRA AI_MOVE
AI_EMERGENCY:
        LDA 3,X
        BMI AI_MOVE
AI_FLAP:
        TST 7,X
        BEQ AI_FLAP_NOW
        LDA #$80
        STA 8,X
        BRA AI_MOVE
AI_FLAP_NOW:
        JSR FLAP
AI_MOVE:
        JSR PHYS
        JSR WALK_STEP
        LDA 1,X
        CMPA #$C8
        BLO COMBAT
        CLR 6,X
        RTS
COMBAT:
        TST <INVUL
        LBNE ESTEP_DONE
        LDU #PLAYER
        JMP PLAYER_PAIR
PTERO_STEP:
        LDA <PLAYER
        SUBA 0,X
        CMPA #$0C
        BLO PT_KEEP
        CMPA #$F4
        BHS PT_KEEP
        CMPA #$80
        BHS PTLEFT
        LDA #$01
        STA 4,X
        BRA PT_KEEP
PTLEFT:
        CLR 4,X
PT_KEEP:
        TST 4,X
        BEQ PT_GO_LEFT
        LDA #$04
        BRA PTMOVE
PT_GO_LEFT:
        LDA #$FC
PTMOVE:
        ADDA 0,X
        STA 0,X
        LDA 1,X
        CMPA <PLAYER_Y
        BEQ PTCOMBAT
        BLO PTDOWN
        DEC 1,X
        BRA PTCOMBAT
PTDOWN:
        INC 1,X
PTCOMBAT:
        TST <INVUL
        LBNE ESTEP_DONE
        LDU #PLAYER
        JSR PAIR_CONTACT
        LBHS ESTEP_DONE
        LDA 4,X
        CMPA 4,U
        BEQ PTKILL
        LDA <PLAYER_Y
        SUBA 1,X
        BHS PTYABS
        NEGA
PTYABS:
        CMPA #$04
        BHS PTKILL
        JSR FX_SPAWN
        CLR 6,X
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        JSR ADD_SCORE
        RTS
PTKILL:
        JMP DEATH
BAITER_CHECK:
        LDA <WAVEAGE
        CMPA #$03
        BLO BAITER_DONE
        TST >ENEMY3_STATE
        BNE BAITER_DONE
        TST <ENEMY0_STATE
        BNE BAITER_SPAWN
        TST <ENEMY1_STATE
        BNE BAITER_SPAWN
        TST <ENEMY2_STATE
        BEQ BAITER_DONE
BAITER_SPAWN:
        LDX #ENEMY3
        LDA #$08
        STA 0,X
        LDA #$0C
        STA 1,X
        CLR 2,X
        CLR 3,X
        CLR 5,X
        CLR 7,X
        CLR 8,X
        CLR 9,X
        CLR 10,X
        CLR 11,X
        CLR 12,X
        CLR 13,X
        CLR 14,X
        LDA #$01
        STA 4,X
        LDA #$01
        STA 6,X
        STA 7,X
        LDA #$03
        STA >ENEMY3_TYPE
        CLR <WAVEAGE
BAITER_DONE:
        RTS
TROLL_STEP:
        JMP TROLL_UPDATE
WATER_RESET:
        CLR <KEY_DOWN
        CLR <FLAP_PENDING
        CLR <FXTIME
        CLR >GRIP_TOP
        CLR >SPLASH_TIME
        RTS
WATER_AGE:
        CLRB
        TST <FXTIME
        BEQ WATER_AGE_SPLASH
        DEC <FXTIME
        INCB
WATER_AGE_SPLASH:
        TST >SPLASH_TIME
        BEQ WATER_AGE_HAND
        DEC >SPLASH_TIME
        INCB
WATER_AGE_HAND:
        TST <TROLLTIME
        BNE WATER_AGE_DONE
        LDA >GRIP_TOP
        BEQ WATER_AGE_DONE
        ADDA #$04
        CMPA #$E0
        BLO WATER_AGE_SAVE
        CLRA
WATER_AGE_SAVE:
        STA >GRIP_TOP
        INCB
WATER_AGE_DONE:
        TFR B,A
        TSTA
        RTS
        ZMB 3
PAIR_CONTACT:
        LDA 6,U
        CMPA #$01
        BNE PAIR_MISS
        LDA 6,X
        CMPA #$01
        BNE PAIR_MISS
PAIR_GEOMETRY:
        LDA 0,U
        SUBA 0,X
        STA <PAIR_DX
        BPL PAIR_XABS
        NEGA
PAIR_XABS:
        TFR A,B
        LDA 11,X
        CMPA #$03
        BEQ PAIR_PT_X
        CMPB #$08
        BRA PAIR_X_TEST
PAIR_PT_X:
        CMPB #$0C
PAIR_X_TEST:
        BHS PAIR_MISS
        LDA 1,U
        SUBA 1,X
        BHS PAIR_YABS
        NEGA
PAIR_YABS:
        CMPA #$0B
        BHS PAIR_MISS
        ORCC #$01
        RTS
PAIR_MISS:
        ANDCC #$FE
        RTS
PLAYER_PAIR:
        TST 13,U
        LBNE PAIR_RETURN
        TST 13,X
        LBNE PAIR_RETURN
        JSR PAIR_CONTACT
        LBHS PAIR_RETURN
        LDA 1,U
        STA <LANCE_FIRST
        TST 7,U
        BEQ LANCE_U_DONE
        LDA 2,U
        BEQ LANCE_U_DONE
        BMI LANCE_U_LEFT
        TST 4,U
        BNE LANCE_U_DONE
        BRA LANCE_U_SKID
LANCE_U_LEFT:
        TST 4,U
        BEQ LANCE_U_DONE
LANCE_U_SKID:
        LDA <LANCE_FIRST
        ADDA #$02
        STA <LANCE_FIRST
LANCE_U_DONE:
        LDA 1,X
        STA <LANCE_SECOND
        TST 7,X
        BEQ LANCE_X_DONE
        LDA 2,X
        BEQ LANCE_X_DONE
        BMI LANCE_X_LEFT
        TST 4,X
        BNE LANCE_X_DONE
        BRA LANCE_X_SKID
LANCE_X_LEFT:
        TST 4,X
        BEQ LANCE_X_DONE
LANCE_X_SKID:
        LDA <LANCE_SECOND
        ADDA #$02
        STA <LANCE_SECOND
LANCE_X_DONE:
        LDA <LANCE_FIRST
        CMPA <LANCE_SECOND
        BEQ PAIR_TIE
        BLO PLAYER_WINS
        JSR BOUNCE_X_UP
        JSR PAIR_SIDE
        JMP DEATH
PLAYER_WINS:
        JSR FX_SPAWN
        JSR BOUNCE_U_UP
        JSR WINNER_SIDE
        LDA #$02
        STA 6,X
        CLR 8,X
        CLR 5,X
        CLR 7,X
        LDA 11,X
        BEQ POINT_BOUND
        CMPA #$01
        BEQ POINT_HUNT
        BRA POINT_SHADOW
POINT_BOUND:
        LDA #$50
        BRA POINT_AWARD
POINT_HUNT:
        LDA #$75
        BRA POINT_AWARD
POINT_SHADOW:
        LDA #$90
        JSR ADD_SCORE
        LDA #$60
POINT_AWARD:
        JSR ADD_SCORE
        CLR <EGGCHAIN
        RTS
PAIR_TIE:
        JSR BOUNCE_U_DOWN
        JSR BOUNCE_X_UP
        JMP PAIR_SIDE
ENEMY_PAIR:
        LDA 6,U
        CMPA #$01
        BNE PAIR_RETURN
        LDA 6,X
        CMPA #$01
        BNE PAIR_RETURN
        LDA 11,U
        CMPA #$03
        BEQ PAIR_RETURN
        LDA 11,X
        CMPA #$03
        BEQ PAIR_RETURN
        TST 13,U
        BNE PAIR_RETURN
        TST 13,X
        BNE PAIR_RETURN
        JSR PAIR_GEOMETRY
        BHS PAIR_RETURN
        LDA 1,U
        CMPA 1,X
        BLO PAIR_U_HIGH
        JSR BOUNCE_U_DOWN
        JSR BOUNCE_X_UP
        JMP PAIR_SIDE
PAIR_U_HIGH:
        JSR BOUNCE_U_UP
        JSR BOUNCE_X_DOWN
        JMP PAIR_SIDE
WINNER_SIDE:
        LDA <PAIR_DX
        BEQ WIN_SIDE_DONE
        BMI WIN_SIDE_LEFT
        LDA #$02
        STA 2,U
        LDA #$01
        STA 4,U
        RTS
WIN_SIDE_LEFT:
        LDA #$FE
        STA 2,U
        CLR 4,U
WIN_SIDE_DONE:
        RTS
PAIR_SIDE:
        LDA #$03
        STA 13,U
        STA 13,X
        LDA <PAIR_DX
        BMI PAIR_U_LEFT
        LDA #$03
        STA 2,U
        LDA #$01
        STA 4,U
        LDA #$FD
        STA 2,X
        CLR 4,X
        RTS
PAIR_U_LEFT:
        LDA #$FD
        STA 2,U
        CLR 4,U
        LDA #$03
        STA 2,X
        LDA #$01
        STA 4,X
PAIR_RETURN:
        RTS
BOUNCE_U_UP:
        LDA 3,U
        BMI BOUNCE_U_UP_AWAY
        NEGA
        ASRA
BOUNCE_U_UP_AWAY:
        CMPA #$E0
        BLE BOUNCE_U_UP_SAVE
        LDA #$E0
BOUNCE_U_UP_SAVE:
        STA 3,U
        CLR 7,U
        RTS
BOUNCE_U_DOWN:
        LDA 3,U
        BPL BOUNCE_U_DOWN_AWAY
        NEGA
        ASRA
BOUNCE_U_DOWN_AWAY:
        CMPA #$20
        BGE BOUNCE_U_DOWN_SAVE
        LDA #$20
BOUNCE_U_DOWN_SAVE:
        STA 3,U
        CLR 7,U
        RTS
BOUNCE_X_UP:
        LDA 3,X
        BMI BOUNCE_X_UP_AWAY
        NEGA
        ASRA
BOUNCE_X_UP_AWAY:
        CMPA #$E0
        BLE BOUNCE_X_UP_SAVE
        LDA #$E0
BOUNCE_X_UP_SAVE:
        STA 3,X
        CLR 7,X
        RTS
BOUNCE_X_DOWN:
        LDA 3,X
        BPL BOUNCE_X_DOWN_AWAY
        NEGA
        ASRA
BOUNCE_X_DOWN_AWAY:
        CMPA #$20
        BGE BOUNCE_X_DOWN_SAVE
        LDA #$20
BOUNCE_X_DOWN_SAVE:
        STA 3,X
        CLR 7,X
        RTS
EGG_STEP:
        JSR PHYS
        LDA 1,X
        CMPA #$C8
        BLO EGG_NEAR
        JMP EGG_SPLASH
EGG_NEAR:
        LDA <PLAYER_STATE
        CMPA #$01
        BNE EGG_TIMER
        LDA <PLAYER
        SUBA 0,X
        ADDA #$07
        CMPA #$0F
        BHS EGG_TIMER
        LDA <PLAYER_Y
        SUBA 1,X
        ADDA #$05
        CMPA #$15
        BHS EGG_TIMER
        CLR 6,X
        LDA <EGGCHAIN
        CMPA #$04
        BHS CHAINMAX
        INC <EGGCHAIN
CHAINMAX:
        LDA <EGGCHAIN
        NOP
        NOP
        CMPA #$01
        BEQ EGG250
        CMPA #$02
        BEQ EGG500
        CMPA #$04
        BNE EGG750
        LDA #$50
        JSR ADD_SCORE
        LDA #$50
        BRA EGGPOINT
EGG750:
        LDA #$75
        BRA EGGPOINT
EGG250:
        LDA #$25
        BRA EGGPOINT
EGG500:
        LDA #$50
EGGPOINT:
        JSR POP_SPAWN
        RTS
EGG_TIMER:
        TST 7,X
        BEQ ESTEP_DONE
        INC 8,X
        LDA 8,X
        CMPA #$B4
        BLO ESTEP_DONE
        LDA #$01
        STA 6,X
        LDA 11,X
        CMPA #$02
        BHS HATCH_MAX
        INC 11,X
HATCH_MAX:
        CLR 8,X
        JSR FLAP
ESTEP_DONE:
        RTS
LATCH_KEYS:
        LDA <KEYS
        BITA #$04
        BEQ LATCH_RELEASE
        TST <KEY_DOWN
        BNE LATCH_DONE
        LDA #$01
        STA <KEY_DOWN
        LDA <FLAP_PENDING
        CMPA #$10
        BHS LATCH_DONE
        INC <FLAP_PENDING
        RTS
LATCH_RELEASE:
        CLR <KEY_DOWN
LATCH_DONE:
        RTS
ADD_SCORE:
        PSHS A
        ANDA #$0F
        ASLA
        ASLA
        ASLA
        ASLA
        ADDA <SCORELO
        DAA
        STA <SCORELO
        BHS SCORE_NOCARRY
        LDA #$01
        BRA SCORE_CARRY
SCORE_NOCARRY:
        CLRA
SCORE_CARRY:
        STA <SCORECARRY
        PULS A
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA <SCORECARRY
        ADDA <SCOREHI
        DAA
        STA <SCOREHI
        BHS SCORE_DONE
        LDA <SCORETOP
        ADDA #$01
        DAA
        STA <SCORETOP
        LDA <LIVES
        CMPA #$09
        BHS SCORE_DONE
        INC <LIVES
SCORE_DONE:
        RTS
FX_SPAWN:
        PSHS A,B
        LDA 1,X
        ADDA #$10
        LSRA
        LSRA
        LSRA
        LSRA
        CMPA #$0F
        BLO FX_ROW_OK
        LDA #$0E
FX_ROW_OK:
        LDB #$20
        MUL
        ADDD #SHADOW
        STD <FXCELL
        LDA 0,X
        ADDA #$0C
        LSRA
        LSRA
        LSRA
        TFR A,B
        CLRA
        ADDD <FXCELL
        STD <FXCELL
        LDA #$06
        STA <FXTIME
        PULS A,B
        RTS
SCAN:
        JSR FRAMEWAIT
SCAN_NOW:
        PSHS CC
        ORCC #$50
        LDA >$E600
        STA <OLDPORTA
        LDA >$E602
        ANDA #$0F
        STA <OLDPORTB
        ANDA #$07
        STA <CTRL
        LDA #$BF
        STA >$E600
        LDA <CTRL
        ORA #$08
        STA >$E602
        LDA >$E602
        STA <BANKA
        LDA <CTRL
        STA >$E602
        LDA >$E602
        STA <BANKB
        LDA #$7F
        STA >$E600
        LDA <CTRL
        ORA #$08
        STA >$E602
        LDA >$E602
        STA <BANKC
        JSR SKIP_SCAN
        NOP
        NOP
        LDA <OLDPORTB
        STA >$E602
        PULS CC
        CLR <KEYS
        LDA <BANKA
        BITA #$20
        BNE NOLEFT
        LDA #$01
        STA <KEYS
NOLEFT:
        LDA <BANKA
        BITA #$80
        BNE NOESC
        LDA <KEYS
        ORA #$08
        STA <KEYS
NOESC:
        LDA <BANKB
        BITA #$10
        BNE NOFLAP
        LDA <KEYS
        ORA #$04
        STA <KEYS
NOFLAP:
        LDA <BANKC
        BITA #$20
        BNE NORIGHT
        LDA <KEYS
        ORA #$02
        STA <KEYS
NORIGHT:
        RTS
TITLE_SCREEN:
TITLE_UPLOAD:
        JSR FRAMEWAIT
        LDA <PATNO
        JSR UPLOAD_ONE
        INC <PATNO
        RTS
TITLE_BLANK:
        LDX #SHADOW
        LDD #$8080
TITLE_CLEAR:
        STD ,X++
        CMPX #SHADOW_END
        BLO TITLE_CLEAR
        RTS
COUNT_PREP:
        JSR TITLE_BLANK
        JSR COPY_SCREEN
        TST <OVER
        BNE RESET_CACHE
        JSR TITLE_BOOT_RESTORE
RESET_CACHE:
        LDA #$D8
        STA <FREECODE
        LDX #SLOT_FLAGS
        STX <FREEPTR
        LDA #$01
        STA <GLYPH_GEN
        LDX #SLOT_KEYS
        LDD #$0000
CLEAR_RESIDENT:
        STD ,X++
        CMPX #HASH_TABLE
        BLO CLEAR_RESIDENT
        RTS
COUNT_FINISH:
        LDA >SH_CELL_335
        STA >$BF4F
        LDA >SH_CELL_367
        STA >$BF6F
        LDA #$03
        STA <PLAYER_STATE
        LDA #$07
        STA <SPAWNWAIT
        JMP RENDER
PROMPT_FONT:
        FCB $00,$00,$00,$00,$78,$44,$44,$78,$40,$40,$40,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$78,$44,$44,$78,$50,$48,$44,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$7C,$40,$40,$78,$40,$40,$7C,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$3C,$40,$40,$38,$04,$04,$78,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$38,$44,$44,$7C,$44,$44,$44,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$38,$44,$40,$40,$40,$44,$38,$00,$00,$00,$00,$00
PROMPT_FONT_END:
SPLASH_BOTTOM:
        FCB $81,$24,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        ZMB 1
FRAMEWAIT:
        PSHS A
        LDA >$BDC2
FW_LOOP:
        CMPA >$BDC2
        BEQ FW_LOOP
        PULS A
        RTS
RENDER:
        INC <GLYPH_GEN
        BNE GEN_NORMAL
        LDY #SLOT_FLAGS
GEN_REBASE:
        LDA ,Y
        CMPA #$FF
        BEQ GEN_KEEP
        CLRA
        BRA GEN_STORE
GEN_KEEP:
        LDA #$01
GEN_STORE:
        STA ,Y+
        CMPY #HASH_TABLE
        BLO GEN_REBASE
        LDA #$02
        STA <GLYPH_GEN
GEN_NORMAL:
        LDA <GLYPH_GEN
        DECA
        STA <GLYPH_PREV
        CLR <KEY_READY
        CLR <OVERFLOW
        CLR <FULLCOPY
        CLR <HUD_CHANGED
        TST <BGVALID
        BEQ REBUILD_BG
        LDA <WAVEFLAGS
        CMPA <BGFLAGS
        BNE REBUILD_BG
        LDA <OVER
        CMPA <BGOVER
        BNE REBUILD_BG
        JSR RESTORE_LIST
        LBRA BG_READY
REBUILD_BG:
        LDA #$01
        STA <FULLCOPY
        LDA #$01
        STA <BGVALID
        LDA <WAVEFLAGS
        STA <BGFLAGS
        LDA <OVER
        STA <BGOVER
        LDX #DIRTY_LIST
        STX <OLDLISTEND
        STX <LISTPTR
        LDX #BACKGROUND
        LDY #SHADOW
RENDER_BG:
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        CMPY #SHADOW_END
        BLO RENDER_BG
        LDA <WAVEFLAGS
        BITA #$01
        BNE CLIFF_OK_0
        LDD #$8080
        STD >SH_CELL_96
        STD >SH_CELL_98
        STD >SH_CELL_107
        STD >SH_CELL_109
        STD >SH_CELL_111
        STD >SH_CELL_113
        STD >SH_CELL_115
        STD >SH_CELL_124
        STD >SH_CELL_126
CLIFF_OK_0:
        LDA <WAVEFLAGS
        BITA #$02
        BNE CLIFF_OK_1
        LDD #$8080
        STD >SH_CELL_192
        STD >SH_CELL_194
        STD >SH_CELL_196
        STD >SH_CELL_198
        STD >SH_CELL_216
        STD >SH_CELL_218
        STD >SH_CELL_220
        STD >SH_CELL_222
CLIFF_OK_1:
        LDA <WAVEFLAGS
        BITA #$04
        BNE CLIFF_OK_2
        LDD #$8080
        STD >SH_CELL_300
        STD >SH_CELL_302
        STD >SH_CELL_304
        STD >SH_CELL_306
CLIFF_OK_2:
        LDX #SHADOW
        LDY #ACTIVE_BG
SAVE_ACTIVE_BG:
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        CMPX #SHADOW_END
        BLO SAVE_ACTIVE_BG
BG_READY:
        NOP
        NOP
        NOP
        BRA NO_TROLL_DRAW
PLAYER_FX_SPAWN:
        PSHS A
        LDA <LIVES
        CMPA #$01
        BEQ FINAL_DEATH_DELAY
        LDA #$09
        BRA SET_DEATH_DELAY
FINAL_DEATH_DELAY:
        LDA #$06
SET_DEATH_DELAY:
        STA <DELAY
        PULS A
        JMP FX_SPAWN
        ZMB 0
NO_TROLL_DRAW:
        TST <FULLCOPY
        BNE HUD_UPDATE
        LDA <SCORETOP
        CMPA <HUD_SCORETOP
        BNE HUD_UPDATE
        LDD <SCOREHI
        CMPD <HUD_SCOREHI
        BNE HUD_UPDATE
        LDA <LIVES
        CMPA <HUD_LIVES
        BNE HUD_UPDATE
        LDA <WAVE
        CMPA <HUD_WAVE
        LBEQ HUD_UNCHANGED
HUD_UPDATE:
        LDA <SCORETOP
        STA <HUD_SCORETOP
        LDD <SCOREHI
        STD <HUD_SCOREHI
        LDA <LIVES
        STA <HUD_LIVES
        LDA <WAVE
        STA <HUD_WAVE
        LDA #$01
        STA <HUD_CHANGED
        LDA <SCORETOP
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_480
        LDA <SCORETOP
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_481
        LDA <SCOREHI
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_482
        LDA <SCOREHI
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_483
        LDA <SCORELO
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_484
        LDA <SCORELO
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_485
        LDA <SCORETOP
        CMPA <HIGHTOP
        BHI NEW_BEST
        BLO BEST_DONE
        LDA <SCOREHI
        CMPA <HIGHSCORE
        BHI NEW_BEST
        BLO BEST_DONE
        LDA <SCORELO
        CMPA <HIGHLO
        BLS BEST_DONE
NEW_BEST:
        LDA <SCORETOP
        STA <HIGHTOP
        LDA <SCOREHI
        STA <HIGHSCORE
        LDA <SCORELO
        STA <HIGHLO
BEST_DONE:
        LDA <HIGHTOP
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_489
        LDA <HIGHTOP
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_490
        LDA <HIGHSCORE
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_491
        LDA <HIGHSCORE
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_492
        LDA <HIGHLO
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #$83
        STA >SH_CELL_493
        LDA <HIGHLO
        ANDA #$0F
        ADDA #$83
        STA >SH_CELL_494
        LDA <LIVES
        ADDA #$83
        STA >SH_CELL_500
        LDA <WAVE
        LDB #$83
WAVE_TENS:
        CMPA #$0A
        BLO WAVE_ONES
        SUBA #$0A
        INCB
        BRA WAVE_TENS
WAVE_ONES:
        STB >SH_CELL_507
        ADDA #$83
        STA >SH_CELL_508
HUD_UNCHANGED:
        CLR <NEXTCODE
        LDX #TILEBUFFER
        STX <NEWPTR
        LDU #UPLOAD_QUEUE
        STU <CACHEPTR
        TST <OVER
        BNE GAME_OVER_TEXT
        JSR TROLL_GRIP_DRAW
        JSR DRAW_ACTOR
        LDX #ENEMY1
        JSR DRAW_ACTOR
        LDX #ENEMY2
        JSR DRAW_ACTOR
        LDX #ENEMY3
        JSR DRAW_ACTOR
        LDX #PLAYER
        JSR DRAW_ACTOR
        LDA <FXTIME
        BEQ FX_DRAW_DONE
        DECA
        LSRA
        NEGA
        ADDA #$9F
        LDY <FXCELL
        JSR PLACE_FAST
FX_DRAW_DONE:
        BRA POP_STUB
GAME_OVER_TEXT:
        TST <FULLCOPY
        BEQ OVER_PROMPT_READY
        JSR COPY_SCREEN
        JSR OVER_BOOT
OVER_PROMPT_READY:
        BRA RENDER_UPLOAD
POP_MAP:
        STY <MAPCELL
        JMP POP_LOG
TEXT_ROWS:
        LDY ,X++
        BEQ TEXT_ROWS_DONE
TEXT_CHARS:
        LDA ,X+
        BEQ TEXT_ROWS
        STA ,Y+
        BRA TEXT_CHARS
TEXT_ROWS_DONE:
        RTS
PROMPT_UPLOAD:
        LDX #PROMPT_FONT
        LDA #$FA
        STA <PATNO
PROMPT_LOOP:
        JSR TITLE_UPLOAD
        CMPX #PROMPT_FONT_END
        BLO PROMPT_LOOP
        RTS
SPLASH_DRAW_PAIR:
        LDA >SPLASH_TIME
        CMPA #$04
        BLO SPLASH_PAIR_LOWER
        JSR GRIP_DYNAMIC_TILE
        LEAX 16,X
SPLASH_PAIR_LOWER:
        LEAY 32,Y
        JMP GRIP_DYNAMIC_TILE
        ZMB 1
SKIP_SCAN:
        LDA #$DF
        STA >$E600
        LDA >$E602
        STA <KEYRAW
        LDA <OLDPORTA
        STA >$E600
        RTS
SKIP_WAVE:
        JSR POP_RESET
        JMP NO_SURVIVE_BONUS
POP_STUB:
        JMP POP_DRAW
POP_ALLOC:
        INC <NEXTCODE
        JMP POP_MAP
RENDER_UPLOAD:
        LDY #UPLOAD_QUEUE
QUEUE_BATCH:
        CMPY <CACHEPTR
        BEQ QUEUE_DONE
        JSR FRAMEWAIT
        TST <FULLCOPY
        BNE QUEUE_POLL_DONE
        TST <OVER
        BNE QUEUE_POLL_DONE
        JSR SCAN_NOW
        JSR LATCH_KEYS
        LDA #$01
        STA <KEY_READY
QUEUE_POLL_DONE:
        LDA #$05
        STA <BATCH
QUEUE_TILE:
        LEAX 3,Y
        CMPX <CACHEPTR
        BEQ QUEUE_SINGLE
        JSR UPLOAD_PAIR
        CMPY <CACHEPTR
        BEQ QUEUE_LAST
        DEC <BATCH
        BNE QUEUE_TILE
        BRA QUEUE_BATCH
QUEUE_SINGLE:
        LDA ,Y+
        LDX ,Y++
        JSR UPLOAD_ONE
QUEUE_LAST:
QUEUE_DONE:
        TST <FULLCOPY
        LBEQ DIRTY_COMMIT
        JSR COPY_SCREEN
        JMP COMPACT_LIST
UPLOAD_ONE:
        PSHS CC,Y,U
        ORCC #$50
        LDY #$E3FF
        LDU #$E600
        LDB >$BFFF
        STB <STAGEOLD
        STA >$BFFF
        LDA #$03
        STA >$E602
        LDB #$0F
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$0E
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$0D
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$0C
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$0B
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$0A
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$09
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$08
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$07
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$06
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$05
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$04
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$03
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$02
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$01
        STB ,U
        LDA ,X+
        STA ,Y
        LDB #$00
        STB ,U
        LDA ,X+
        STA ,Y
        LDA #$07
        STA >$E602
        LDA <STAGEOLD
        STA >$BFFF
        PULS CC,Y,U
        RTS
UPLOAD_PAIR:
        PSHS CC
        ORCC #$50
        LDD >$BFFE
        STD <TEMPWORD
        LDA ,Y+
        STA >$BFFE
        LDX ,Y++
        LDA ,Y+
        STA >$BFFF
        LDU ,Y++
        PSHS Y
        TFR U,Y
        LDU #$E600
        LDA #$03
        STA >$E602
        LDA #$0F
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$0E
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$0D
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$0C
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$0B
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$0A
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$09
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$08
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$07
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$06
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$05
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$04
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$03
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$02
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$01
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$00
        STA ,U
        LDA ,X+
        LDB ,Y+
        STD >$E3FE
        LDA #$07
        STA >$E602
        LDD <TEMPWORD
        STD >$BFFE
        PULS Y
        PULS CC
        RTS
COPY_SCREEN:
        LDX #SHADOW
        LDY #$BE00
        JSR FRAMEWAIT
COPY_FIRST:
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        CMPX #SH_CELL_256
        BLO COPY_FIRST
        JSR FRAMEWAIT
COPY_NEXT:
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        CMPX #SHADOW_END
        BLO COPY_NEXT
        RTS
LOG_CELL:
        LDU <LISTPTR
        STY ,U++
        STU <LISTPTR
        RTS
RESTORE_LIST:
        LDX #DIRTY_LIST
        CMPX <OLDLISTEND
        BEQ RESTORE_LIST_DONE
RESTORE_LIST_LOOP:
        LDY ,X++
        LDA >ACTIVE_OFFSET,Y
        STA ,Y
        CMPX <OLDLISTEND
        BNE RESTORE_LIST_LOOP
RESTORE_LIST_DONE:
        STX <LISTPTR
        RTS
DIRTY_COMMIT:
        LDX #DIRTY_LIST
        CMPX <LISTPTR
        BEQ DIRTY_HUD
DIRTY_COMMIT_LOOP:
        LDY ,X++
        LDA ,Y
        STA >SHADOW_TO_VIDEO,Y
        CMPX <LISTPTR
        BNE DIRTY_COMMIT_LOOP
DIRTY_HUD:
        TST <HUD_CHANGED
        BEQ COMPACT_LIST
        LDD >SH_CELL_480
        STD >$BFE0
        LDD >SH_CELL_482
        STD >$BFE2
        LDD >SH_CELL_484
        STD >$BFE4
        LDD >SH_CELL_489
        STD >$BFE9
        LDD >SH_CELL_491
        STD >$BFEB
        LDD >SH_CELL_493
        STD >$BFED
        LDD >SH_CELL_507
        STD >$BFFB
        LDA >SH_CELL_500
        STA >$BFF4
COMPACT_LIST:
        LDX <OLDLISTEND
        LDY #DIRTY_LIST
        CMPX <LISTPTR
        BEQ COMPACT_DONE
COMPACT_LOOP:
        LDD ,X++
        STD ,Y++
        CMPX <LISTPTR
        BNE COMPACT_LOOP
COMPACT_DONE:
        STY <OLDLISTEND
        RTS
DRAW_ACTOR:
        LDB 6,X
        LBEQ DRAW_RETURN
        CMPB #$03
        LBEQ CREST_RISE
        LDD ,X
        STD <DX
        LDB 6,X
        CMPB #$02
        BEQ EGG_POSE
        LDA 11,X
        CMPA #$03
        BEQ PTERO_POSE
        LDA 8,X
        BMI PREP_POSE
        TST 7,X
        BEQ AIRPOSE
        LDA 2,X
        BEQ STANDPOSE
        TST 12,X
        BNE SKIDPOSE
        TSTA
        BMI RUN_NEG
        TST 4,X
        BEQ SKIDPOSE
        BRA RUN_PHASE
RUN_NEG:
        TST 4,X
        BNE SKIDPOSE
RUN_PHASE:
        LDA 14,X
        LSRA
        LSRA
        ANDA #$03
        INCA
        BRA FACE_POSE
STANDPOSE:
        CLRA
        BRA FACE_POSE
SKIDPOSE:
        LDA #$07
        BRA FACE_POSE
AIRPOSE:
        LDA 5,X
        CMPA #$02
        BHS AIR_DOWN
PREP_POSE:
        LDA #$05
        BRA FACE_POSE
AIR_DOWN:
        LDA #$06
        BRA FACE_POSE
FACE_POSE:
        TST 4,X
        BEQ POSE_READY
        ADDA #$08
        BRA POSE_READY
EGG_POSE:
        LDA 8,X
        CMPA #$91
        LDA #$18
        BLO POSE_READY
        LDA #$19
        BRA POSE_READY
PTERO_POSE:
        LDA <TICK
        LSRA
        LSRA
        ANDA #$01
        ADDA #$12
        TST 4,X
        BEQ POSE_READY
        ADDA #$03
POSE_READY:
        STA <POSEID
        CMPA #$18
        BHS FINE_EGG
        CMPA #$12
        BHS COARSE_DRAW
        CMPX #PLAYER
        BEQ RIDER_Y
        LDA <DX
        ANDA #$FE
        STA <DX
        LDA <DY
        ANDA #$FE
        STA <DY
RIDER_Y:
        TST 7,X
        BEQ FINE_GO
        LDA <DY
        ANDA #$F0
        ORA #$08
        STA <DY
FINE_GO:
        JMP DRAW_FINE
FINE_EGG:
        LDA <DX
        ANDA #$FE
        STA <DX
        JMP DRAW_FINE
COARSE_DRAW:
        ; Only pterodactyl poses 18..23 enter this path.
FAST_AIR:
        LDA <DY
        ADDA #$04
        ANDA #$F8
FAST_Y:
        STA <DY
        LSRA
        LSRA
        LSRA
        LSRA
        STA <TILEROW
        CMPA #$0F
        BHS DRAW_RETURN
        LDB #$20
        MUL
        STD <ROWBASE
        LDA <DX
        LSRA
        LSRA
        LSRA
        STA <COL0
        TFR A,B
        CLRA
        ADDD <ROWBASE
        ADDD #SHADOW
        TFR D,X
        LDA <POSEID
        SUBA #$12
        LDB #$10
        MUL
        STD <PHASEWORD
        LDA <COL0
        SUBA #$1D
        BHI FAST_WRAP
        CLRA
FAST_WRAP:
        ASLA
        STA <XPHASE
        LDA <DY
        ANDA #$08
        ADDA <XPHASE
        TFR A,B
        CLRA
        ADDD <PHASEWORD
        LDY #FAST_DRAW_TABLE
        LDY D,Y
        JSR ,Y
DRAW_RETURN:
        RTS
PLACE_FAST:
        LDB ,Y
        CMPB #$80
        BEQ PLACE_DIRECT
        CMPA ,Y
        BEQ PLACE_DONE
        STA <FASTCODE
        JSR LOG_CELL
        PSHS X
        LDA <FASTCODE
        ANDA #$7F
        LDB #$10
        MUL
        ADDD #STATIC
        TFR D,X
        JSR COMPOSE_TILE
        PULS X
PLACE_DONE:
        RTS
PLACE_DIRECT:
        STA ,Y
        LDU <LISTPTR
        STY ,U++
        STU <LISTPTR
        RTS
COMPOSE_TILE:
        LDA <NEXTCODE
        CMPA #$14
        LBHS TILE_FULL
        INC <NEXTCODE
        STY <MAPCELL
        LDA ,Y
        CMPA #$80
        BEQ ALLOC_TILE
        CMPA #$D8
        BHS TILE_EXISTING
        ANDA #$7F
        LDB #$10
        MUL
        ADDD #STATIC
        TFR D,Y
        BRA TILE_OR
TILE_EXISTING:
        SUBA #$D8
        ASLA
        LDY #SLOT_KEYS
        LDY A,Y
TILE_OR:
        LDU <NEWPTR
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDD ,X++
        ORA ,Y+
        ORB ,Y+
        STD ,U++
        LDX <NEWPTR
        STU <NEWPTR
ALLOC_TILE:
        CMPX #TILEBUFFER
        BHS MUTABLE_MISS
        LEAY >CACHE_BIAS,X
CREST_CACHE_LOOKUP:
        STY <HASH_PTR
        LDA ,Y
        BEQ CACHE_MISS
        STA <PHYSCODE
        SUBA #$D8
        TFR A,B
        ASLA
        LDY #SLOT_KEYS
        CMPX A,Y
        BNE CACHE_MISS
        LDY #SLOT_FLAGS
        LDA <GLYPH_GEN
        STA B,Y
        BRA MAP_SLOT
MUTABLE_MISS:
        JMP CREST_MUTABLE
CREST_MUTABLE_CLEAR:
        STD <HASH_PTR
CACHE_MISS:
        LDY <FREEPTR
        LDA <FREECODE
        LDB <GLYPH_PREV
FREE_FIND:
        CMPB ,Y+
        BHI FREE_FOUND
        INCA
        BNE FREE_FIND
        LDA #$D8
        LDY #SLOT_FLAGS
        BRA FREE_FIND
FREE_FOUND:
        STA <PHYSCODE
        LDA <GLYPH_GEN
        STA -1,Y
        LDA <PHYSCODE
        INCA
        BNE FREE_ADVANCE
        LDA #$D8
        LDY #SLOT_FLAGS
FREE_ADVANCE:
        STA <FREECODE
        STY <FREEPTR
        LDY <HASH_PTR
        BEQ NO_HASH_UPDATE
        LDA <PHYSCODE
        STA ,Y
NO_HASH_UPDATE:
        LDU <CACHEPTR
        LDA <PHYSCODE
        STA ,U+
        STX ,U++
        STU <CACHEPTR
        SUBA #$D8
        ASLA
        LDY #SLOT_KEYS
        STX A,Y
MAP_SLOT:
        LDY <MAPCELL
        LDA <PHYSCODE
        STA ,Y
        RTS
TILE_FULL:
        INC <OVERFLOW
        RTS
FAST_DRAW_0:
FAST_DRAW_0_END:
        RTS
FAST_DRAW_1:
        LEAY 0,X
        LDA #$A0
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$A1
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$A2
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_1_END
        LEAY 33,X
        LDA #$A3
        JSR PLACE_FAST
        LEAY 34,X
        LDA #$A4
        JSR PLACE_FAST
FAST_DRAW_1_END:
        RTS
FAST_DRAW_2:
        LEAY 0,X
        LDA #$A0
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$A1
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$A2
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_2_END
        LEAY 33,X
        LDA #$A3
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$A4
        JSR PLACE_FAST
FAST_DRAW_2_END:
        RTS
FAST_DRAW_3:
        LEAY 0,X
        LDA #$A0
        JSR PLACE_FAST
        LEAY -31,X
        LDA #$A1
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$A2
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_3_END
        LEAY 1,X
        LDA #$A3
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$A4
        JSR PLACE_FAST
FAST_DRAW_3_END:
        RTS
FAST_DRAW_4:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_4_END
        LEAY 32,X
        LDA #$A5
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$A6
        JSR PLACE_FAST
        LEAY 34,X
        LDA #$A7
        JSR PLACE_FAST
FAST_DRAW_4_END:
        RTS
FAST_DRAW_5:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_5_END
        LEAY 32,X
        LDA #$A5
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$A6
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$A7
        JSR PLACE_FAST
FAST_DRAW_5_END:
        RTS
FAST_DRAW_6:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_6_END
        LEAY 32,X
        LDA #$A5
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$A6
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$A7
        JSR PLACE_FAST
FAST_DRAW_6_END:
        RTS
FAST_DRAW_7:
        LEAY 0,X
        LDA #$A8
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$A9
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$AA
        JSR PLACE_FAST
FAST_DRAW_7_END:
        RTS
FAST_DRAW_8:
        LEAY 0,X
        LDA #$A8
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$A9
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$AA
        JSR PLACE_FAST
FAST_DRAW_8_END:
        RTS
FAST_DRAW_9:
        LEAY 0,X
        LDA #$A8
        JSR PLACE_FAST
        LEAY -31,X
        LDA #$A9
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$AA
        JSR PLACE_FAST
FAST_DRAW_9_END:
        RTS
FAST_DRAW_10:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_10_END
        LEAY 32,X
        LDA #$AB
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$AC
        JSR PLACE_FAST
        LEAY 34,X
        LDA #$AD
        JSR PLACE_FAST
FAST_DRAW_10_END:
        RTS
FAST_DRAW_11:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_11_END
        LEAY 32,X
        LDA #$AB
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$AC
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$AD
        JSR PLACE_FAST
FAST_DRAW_11_END:
        RTS
FAST_DRAW_12:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_12_END
        LEAY 32,X
        LDA #$AB
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$AC
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$AD
        JSR PLACE_FAST
FAST_DRAW_12_END:
        RTS
FAST_DRAW_13:
        LEAY 0,X
        LDA #$AE
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$AF
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$B0
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_13_END
        LEAY 32,X
        LDA #$B1
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$B2
        JSR PLACE_FAST
FAST_DRAW_13_END:
        RTS
FAST_DRAW_14:
        LEAY 0,X
        LDA #$AE
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$AF
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$B0
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_14_END
        LEAY 32,X
        LDA #$B1
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$B2
        JSR PLACE_FAST
FAST_DRAW_14_END:
        RTS
FAST_DRAW_15:
        LEAY 0,X
        LDA #$AE
        JSR PLACE_FAST
        LEAY -31,X
        LDA #$AF
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$B0
        JSR PLACE_FAST
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_15_END
        LEAY 32,X
        LDA #$B1
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$B2
        JSR PLACE_FAST
FAST_DRAW_15_END:
        RTS
FAST_DRAW_16:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_16_END
        LEAY 32,X
        LDA #$B3
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$B4
        JSR PLACE_FAST
        LEAY 34,X
        LDA #$B5
        JSR PLACE_FAST
FAST_DRAW_16_END:
        RTS
FAST_DRAW_17:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_17_END
        LEAY 32,X
        LDA #$B3
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$B4
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$B5
        JSR PLACE_FAST
FAST_DRAW_17_END:
        RTS
FAST_DRAW_18:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_18_END
        LEAY 32,X
        LDA #$B3
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$B4
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$B5
        JSR PLACE_FAST
FAST_DRAW_18_END:
        RTS
FAST_DRAW_19:
        LEAY 0,X
        LDA #$B6
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$B7
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$B8
        JSR PLACE_FAST
FAST_DRAW_19_END:
        RTS
FAST_DRAW_20:
        LEAY 0,X
        LDA #$B6
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$B7
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$B8
        JSR PLACE_FAST
FAST_DRAW_20_END:
        RTS
FAST_DRAW_21:
        LEAY 0,X
        LDA #$B6
        JSR PLACE_FAST
        LEAY -31,X
        LDA #$B7
        JSR PLACE_FAST
        LEAY -30,X
        LDA #$B8
        JSR PLACE_FAST
FAST_DRAW_21_END:
        RTS
FAST_DRAW_22:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_22_END
        LEAY 32,X
        LDA #$B9
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$BA
        JSR PLACE_FAST
        LEAY 34,X
        LDA #$BB
        JSR PLACE_FAST
FAST_DRAW_22_END:
        RTS
FAST_DRAW_23:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_23_END
        LEAY 32,X
        LDA #$B9
        JSR PLACE_FAST
        LEAY 33,X
        LDA #$BA
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$BB
        JSR PLACE_FAST
FAST_DRAW_23_END:
        RTS
FAST_DRAW_24:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_24_END
        LEAY 32,X
        LDA #$B9
        JSR PLACE_FAST
        LEAY 1,X
        LDA #$BA
        JSR PLACE_FAST
        LEAY 2,X
        LDA #$BB
        JSR PLACE_FAST
FAST_DRAW_24_END:
        RTS
FAST_DRAW_25:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_25_END
        LEAY 33,X
        LDA #$BC
        JSR PLACE_FAST
FAST_DRAW_25_END:
        RTS
FAST_DRAW_26:
        LDA <TILEROW
        CMPA #$0E
        BHS FAST_DRAW_26_END
        LEAY 1,X
        LDA #$BC
        JSR PLACE_FAST
FAST_DRAW_26_END:
        RTS
FAST_DRAW_TABLE:
        FDB FAST_DRAW_1
        FDB FAST_DRAW_2
        FDB FAST_DRAW_3
        FDB FAST_DRAW_3
        FDB FAST_DRAW_4
        FDB FAST_DRAW_5
        FDB FAST_DRAW_6
        FDB FAST_DRAW_6
        FDB FAST_DRAW_7
        FDB FAST_DRAW_8
        FDB FAST_DRAW_9
        FDB FAST_DRAW_9
        FDB FAST_DRAW_10
        FDB FAST_DRAW_11
        FDB FAST_DRAW_12
        FDB FAST_DRAW_12
        FDB FAST_DRAW_1
        FDB FAST_DRAW_2
        FDB FAST_DRAW_3
        FDB FAST_DRAW_3
        FDB FAST_DRAW_4
        FDB FAST_DRAW_5
        FDB FAST_DRAW_6
        FDB FAST_DRAW_6
        FDB FAST_DRAW_13
        FDB FAST_DRAW_14
        FDB FAST_DRAW_15
        FDB FAST_DRAW_15
        FDB FAST_DRAW_16
        FDB FAST_DRAW_17
        FDB FAST_DRAW_18
        FDB FAST_DRAW_18
        FDB FAST_DRAW_19
        FDB FAST_DRAW_20
        FDB FAST_DRAW_21
        FDB FAST_DRAW_21
        FDB FAST_DRAW_22
        FDB FAST_DRAW_23
        FDB FAST_DRAW_24
        FDB FAST_DRAW_24
        FDB FAST_DRAW_13
        FDB FAST_DRAW_14
        FDB FAST_DRAW_15
        FDB FAST_DRAW_15
        FDB FAST_DRAW_16
        FDB FAST_DRAW_17
        FDB FAST_DRAW_18
        FDB FAST_DRAW_18
DRAW_RISE:
        LDA <SPAWNWAIT
        DECA
        ASLA
        LDY #RISE_TABLE
        LDX A,Y
        LDY #SH_CELL_398
        JSR LOG_CELL
        JMP COMPOSE_TILE
DRAW_FINE:
        LDA <DX
        LSRA
        LSRA
        LSRA
        STA <COL0
        LDB <DY
        ANDB #$F0
        CLRA
        ASLB
        ROLA
        ADDB <COL0
        ADDD #SHADOW
        STD <ROWBASE
        LDA <POSEID
        ASLA
        LDY #FINE_GROUPS
        LDY A,Y
        LDA <DX
        ANDA #$07
        LDB ,Y+
        CMPB #$02
        BEQ FINE_LIST_PHASE
        MUL
        LEAY D,Y
        LDA <DY
        ANDA #$0F
FINE_LIST_PHASE:
        ASLA
        LDY A,Y
        JSR CREST_SELECT
        LDA <COL0
        CMPA #$1D
        BLO FINE_NOWRAP
FINE_CELL:
        LDY <FASTPTR
        LDA ,Y+
        CMPA #$FF
        BEQ FINE_DONE
        LDX ,Y++
        STY <FASTPTR
        LDB <COL0
        CMPB #$1D
        BLO FINE_OFFSET
        STA <FASTCOL
        ANDA #$1F
        ADDA <COL0
        CMPA #$20
        LDA <FASTCOL
        BLO FINE_OFFSET
        SUBA #$20
FINE_OFFSET:
        LDY <ROWBASE
        LEAY A,Y
        CMPY #SH_CELL_480
        BHS FINE_CELL
        CMPX #$0100
        BHS FINE_DYNAMIC
        TFR X,D
        TFR B,A
        JSR PLACE_FAST
        BRA FINE_CELL
FINE_DYNAMIC:
        LDU <LISTPTR
        STY ,U++
        STU <LISTPTR
        JSR COMPOSE_TILE
        BRA FINE_CELL
FINE_DONE:
        RTS
FINE_NOWRAP:
        LDY <FASTPTR
        LDA ,Y+
        CMPA #$FF
        BEQ FINE_DONE
        LDX ,Y++
        STY <FASTPTR
        LDY <ROWBASE
        LEAY A,Y
        CMPY #SH_CELL_480
        BHS FINE_NOWRAP
        CMPX #$0100
        BHS FINE_NOWRAP_DYNAMIC
        TFR X,D
        TFR B,A
        JSR PLACE_FAST
        BRA FINE_NOWRAP
FINE_NOWRAP_DYNAMIC:
        LDU <LISTPTR
        STY ,U++
        STU <LISTPTR
        JSR COMPOSE_TILE
        BRA FINE_NOWRAP
PACKED_PATTERNS:
FINE_PATTERN_1304:
        FCB $00
FINE_PATTERN_218:
        FCB $00
FINE_PATTERN_214:
        FCB $00
FINE_PATTERN_210:
        FCB $00
FINE_PATTERN_207:
        FCB $00
FINE_PATTERN_203:
        FCB $00
FINE_PATTERN_200:
        FCB $00
FINE_PATTERN_242:
        FCB $00
FINE_PATTERN_239:
        FCB $00
FINE_PATTERN_236:
        FCB $00
FINE_PATTERN_233:
        FCB $00
FINE_PATTERN_230:
        FCB $00
FINE_PATTERN_228:
        FCB $00
FINE_PATTERN_226:
        FCB $00
FINE_PATTERN_21:
        FCB $00,$06,$0E,$06,$04,$0F,$04,$05,$07,$03,$01
FINE_PATTERN_324:
        FCB $00
FINE_PATTERN_322:
        FCB $00
FINE_PATTERN_320:
        FCB $00,$00
FINE_PATTERN_317:
        FCB $01
FINE_PATTERN_315:
        FCB $03
FINE_PATTERN_313:
        FCB $01
FINE_PATTERN_309:
        FCB $01
FINE_PATTERN_305:
        FCB $03
FINE_PATTERN_301:
        FCB $01
FINE_PATTERN_297:
        FCB $01,$01
FINE_PATTERN_58:
        FCB $00
FINE_PATTERN_56:
        FCB $00
FINE_PATTERN_54:
        FCB $00
FINE_PATTERN_52:
        FCB $00
FINE_PATTERN_50:
        FCB $00
FINE_PATTERN_48:
        FCB $00
FINE_PATTERN_73:
        FCB $00
FINE_PATTERN_71:
        FCB $00
FINE_PATTERN_69:
        FCB $00
FINE_PATTERN_67:
        FCB $00
FINE_PATTERN_65:
        FCB $00
FINE_PATTERN_64:
        FCB $00
FINE_PATTERN_63:
        FCB $00
FINE_PATTERN_62:
        FCB $00
FINE_PATTERN_61:
        FCB $60
FINE_PATTERN_60:
        FCB $EC
FINE_PATTERN_59:
        FCB $64
FINE_PATTERN_57:
        FCB $4C
FINE_PATTERN_55:
        FCB $FC
FINE_PATTERN_53:
        FCB $4C
FINE_PATTERN_51:
        FCB $5E
FINE_PATTERN_49:
        FCB $7F
FINE_PATTERN_74:
        FCB $3F
FINE_PATTERN_72:
        FCB $1E
FINE_PATTERN_70:
        FCB $0E
FINE_PATTERN_68:
        FCB $06
FINE_PATTERN_66:
        FCB $02
FINE_PATTERN_93:
        FCB $00
FINE_PATTERN_90:
        FCB $00
FINE_PATTERN_87:
        FCB $00
FINE_PATTERN_84:
        FCB $00
FINE_PATTERN_81:
        FCB $00
FINE_PATTERN_78:
        FCB $00
FINE_PATTERN_75:
        FCB $00
FINE_PATTERN_113:
        FCB $00
FINE_PATTERN_110:
        FCB $00
FINE_PATTERN_108:
        FCB $00
FINE_PATTERN_105:
        FCB $00
FINE_PATTERN_103:
        FCB $00
FINE_PATTERN_101:
        FCB $00
FINE_PATTERN_99:
        FCB $00
FINE_PATTERN_98:
        FCB $00
FINE_PATTERN_96:
        FCB $30
FINE_PATTERN_94:
        FCB $76
FINE_PATTERN_91:
        FCB $32
FINE_PATTERN_88:
        FCB $26
FINE_PATTERN_85:
        FCB $7E
FINE_PATTERN_82:
        FCB $26
FINE_PATTERN_79:
        FCB $2F
FINE_PATTERN_76:
        FCB $3F
FINE_PATTERN_114:
        FCB $1F
FINE_PATTERN_112:
        FCB $0F,$07
FINE_PATTERN_107:
        FCB $03,$01
FINE_PATTERN_111:
        FCB $00
FINE_PATTERN_109:
        FCB $00
FINE_PATTERN_106:
        FCB $00
FINE_PATTERN_104:
        FCB $00
FINE_PATTERN_102:
        FCB $00
FINE_PATTERN_100:
        FCB $00
FINE_PATTERN_2:
        FCB $00
FINE_PATTERN_97:
        FCB $00
FINE_PATTERN_95:
        FCB $00
FINE_PATTERN_92:
        FCB $00
FINE_PATTERN_89:
        FCB $00
FINE_PATTERN_86:
        FCB $00
FINE_PATTERN_83:
        FCB $00
FINE_PATTERN_80:
        FCB $00
FINE_PATTERN_77:
        FCB $80,$80
FINE_PATTERN_128:
        FCB $00,$00
FINE_PATTERN_123:
        FCB $00
FINE_PATTERN_120:
        FCB $00
FINE_PATTERN_117:
        FCB $00
FINE_PATTERN_115:
        FCB $00
FINE_PATTERN_150:
        FCB $00
FINE_PATTERN_147:
        FCB $00
FINE_PATTERN_145:
        FCB $00
FINE_PATTERN_143:
        FCB $00
FINE_PATTERN_141:
        FCB $00
FINE_PATTERN_139:
        FCB $00
FINE_PATTERN_137:
        FCB $00
FINE_PATTERN_135:
        FCB $00
FINE_PATTERN_133:
        FCB $18
FINE_PATTERN_131:
        FCB $3B
FINE_PATTERN_129:
        FCB $19
FINE_PATTERN_126:
        FCB $13
FINE_PATTERN_124:
        FCB $3F
FINE_PATTERN_121:
        FCB $13
FINE_PATTERN_118:
        FCB $17,$1F,$0F,$07,$03,$01
FINE_PATTERN_142:
        FCB $00
FINE_PATTERN_140:
        FCB $00
FINE_PATTERN_138:
        FCB $00
FINE_PATTERN_136:
        FCB $00
FINE_PATTERN_134:
        FCB $00
FINE_PATTERN_132:
        FCB $00
FINE_PATTERN_130:
        FCB $00
FINE_PATTERN_127:
        FCB $00
FINE_PATTERN_125:
        FCB $00
FINE_PATTERN_122:
        FCB $00
FINE_PATTERN_119:
        FCB $80
FINE_PATTERN_116:
        FCB $C0
FINE_PATTERN_152:
        FCB $C0
FINE_PATTERN_149:
        FCB $80,$80,$80,$80
FINE_PATTERN_146:
        FCB $00
FINE_PATTERN_144:
        FCB $00,$00,$00,$00
FINE_PATTERN_18:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$C0,$C0,$80,$80,$80,$80
FINE_PATTERN_187:
        FCB $40
FINE_PATTERN_174:
        FCB $00
FINE_PATTERN_171:
        FCB $00
FINE_PATTERN_168:
        FCB $00
FINE_PATTERN_164:
        FCB $00
FINE_PATTERN_160:
        FCB $00
FINE_PATTERN_156:
        FCB $00
FINE_PATTERN_153:
        FCB $00
FINE_PATTERN_197:
        FCB $00
FINE_PATTERN_194:
        FCB $00
FINE_PATTERN_191:
        FCB $00
FINE_PATTERN_188:
        FCB $00
FINE_PATTERN_185:
        FCB $00
FINE_PATTERN_183:
        FCB $00
FINE_PATTERN_181:
        FCB $00
FINE_PATTERN_179:
        FCB $00
FINE_PATTERN_177:
        FCB $0C
FINE_PATTERN_175:
        FCB $1D
FINE_PATTERN_172:
        FCB $0C
FINE_PATTERN_169:
        FCB $09
FINE_PATTERN_166:
        FCB $1F
FINE_PATTERN_162:
        FCB $09
FINE_PATTERN_158:
        FCB $0B,$0F,$07,$03,$01
FINE_PATTERN_148:
        FCB $00,$00
FINE_PATTERN_1261:
        FCB $00
FINE_PATTERN_1259:
        FCB $00
FINE_PATTERN_1257:
        FCB $00
FINE_PATTERN_1255:
        FCB $00
FINE_PATTERN_4:
        FCB $00
FINE_PATTERN_1252:
        FCB $00
FINE_PATTERN_1250:
        FCB $00
FINE_PATTERN_1248:
        FCB $00
FINE_PATTERN_1271:
        FCB $00
FINE_PATTERN_1269:
        FCB $00
FINE_PATTERN_1267:
        FCB $00
FINE_PATTERN_448:
        FCB $80
FINE_PATTERN_445:
        FCB $C0
FINE_PATTERN_480:
        FCB $C0,$80
FINE_PATTERN_151:
        FCB $00
FINE_PATTERN_743:
        FCB $00
FINE_PATTERN_739:
        FCB $00
FINE_PATTERN_736:
        FCB $00
FINE_PATTERN_733:
        FCB $00
FINE_PATTERN_730:
        FCB $00
FINE_PATTERN_770:
        FCB $00
FINE_PATTERN_767:
        FCB $00
FINE_PATTERN_764:
        FCB $00
FINE_PATTERN_761:
        FCB $00
FINE_PATTERN_759:
        FCB $00
FINE_PATTERN_757:
        FCB $00
FINE_PATTERN_755:
        FCB $00,$00
FINE_PATTERN_752:
        FCB $80
FINE_PATTERN_750:
        FCB $C0
FINE_PATTERN_748:
        FCB $80
FINE_PATTERN_745:
        FCB $80
FINE_PATTERN_741:
        FCB $C0,$80,$80,$80
FINE_PATTERN_161:
        FCB $00
FINE_PATTERN_157:
        FCB $00
FINE_PATTERN_154:
        FCB $00
FINE_PATTERN_198:
        FCB $00
FINE_PATTERN_195:
        FCB $00
FINE_PATTERN_192:
        FCB $00
FINE_PATTERN_189:
        FCB $00
FINE_PATTERN_186:
        FCB $00
FINE_PATTERN_184:
        FCB $00
FINE_PATTERN_182:
        FCB $00
FINE_PATTERN_180:
        FCB $00
FINE_PATTERN_178:
        FCB $00
FINE_PATTERN_176:
        FCB $80
FINE_PATTERN_173:
        FCB $80
FINE_PATTERN_170:
        FCB $80
FINE_PATTERN_167:
        FCB $80
FINE_PATTERN_163:
        FCB $80
FINE_PATTERN_159:
        FCB $C0
FINE_PATTERN_155:
        FCB $E0
FINE_PATTERN_199:
        FCB $E0
FINE_PATTERN_196:
        FCB $C0
FINE_PATTERN_193:
        FCB $C0
FINE_PATTERN_190:
        FCB $C0,$40
FINE_PATTERN_215:
        FCB $00
FINE_PATTERN_211:
        FCB $00
FINE_PATTERN_208:
        FCB $00
FINE_PATTERN_204:
        FCB $00
FINE_PATTERN_201:
        FCB $00
FINE_PATTERN_243:
        FCB $00
FINE_PATTERN_240:
        FCB $00
FINE_PATTERN_237:
        FCB $00
FINE_PATTERN_234:
        FCB $00
FINE_PATTERN_231:
        FCB $00
FINE_PATTERN_229:
        FCB $00
FINE_PATTERN_227:
        FCB $00,$00
FINE_PATTERN_225:
        FCB $00
FINE_PATTERN_223:
        FCB $C0
FINE_PATTERN_221:
        FCB $40
FINE_PATTERN_217:
        FCB $C0
FINE_PATTERN_213:
        FCB $C0
FINE_PATTERN_209:
        FCB $C0
FINE_PATTERN_206:
        FCB $E0
FINE_PATTERN_202:
        FCB $F0
FINE_PATTERN_244:
        FCB $F0
FINE_PATTERN_241:
        FCB $E0
FINE_PATTERN_238:
        FCB $E0
FINE_PATTERN_235:
        FCB $60
FINE_PATTERN_232:
        FCB $20
FINE_PATTERN_219:
        FCB $00
FINE_PATTERN_355:
        FCB $00
FINE_PATTERN_352:
        FCB $00
FINE_PATTERN_349:
        FCB $00
FINE_PATTERN_346:
        FCB $00
FINE_PATTERN_343:
        FCB $00
FINE_PATTERN_340:
        FCB $00
FINE_PATTERN_380:
        FCB $00
FINE_PATTERN_377:
        FCB $00
FINE_PATTERN_374:
        FCB $00
FINE_PATTERN_371:
        FCB $00
FINE_PATTERN_368:
        FCB $00
FINE_PATTERN_366:
        FCB $00
FINE_PATTERN_364:
        FCB $00
FINE_PATTERN_362:
        FCB $00
FINE_PATTERN_361:
        FCB $C0
FINE_PATTERN_359:
        FCB $D8
FINE_PATTERN_357:
        FCB $C8
FINE_PATTERN_354:
        FCB $98
FINE_PATTERN_350:
        FCB $F8
FINE_PATTERN_347:
        FCB $98
FINE_PATTERN_344:
        FCB $BC
FINE_PATTERN_341:
        FCB $FE
FINE_PATTERN_381:
        FCB $7E
FINE_PATTERN_378:
        FCB $3C
FINE_PATTERN_375:
        FCB $1C
FINE_PATTERN_372:
        FCB $0C
FINE_PATTERN_369:
        FCB $04
FINE_PATTERN_267:
        FCB $00
FINE_PATTERN_264:
        FCB $00
FINE_PATTERN_260:
        FCB $00
FINE_PATTERN_256:
        FCB $00
FINE_PATTERN_252:
        FCB $00
FINE_PATTERN_248:
        FCB $00
FINE_PATTERN_245:
        FCB $00
FINE_PATTERN_289:
        FCB $00
FINE_PATTERN_286:
        FCB $00
FINE_PATTERN_283:
        FCB $00
FINE_PATTERN_280:
        FCB $00
FINE_PATTERN_277:
        FCB $00
FINE_PATTERN_275:
        FCB $00
FINE_PATTERN_273:
        FCB $00
FINE_PATTERN_23:
        FCB $00
FINE_PATTERN_270:
        FCB $03
FINE_PATTERN_268:
        FCB $07
FINE_PATTERN_265:
        FCB $03
FINE_PATTERN_262:
        FCB $02
FINE_PATTERN_258:
        FCB $07
FINE_PATTERN_254:
        FCB $02
FINE_PATTERN_250:
        FCB $02,$03,$01
FINE_PATTERN_165:
        FCB $00,$00,$00
FINE_PATTERN_406:
        FCB $00
FINE_PATTERN_441:
        FCB $00
FINE_PATTERN_438:
        FCB $00
FINE_PATTERN_436:
        FCB $00
FINE_PATTERN_434:
        FCB $00
FINE_PATTERN_432:
        FCB $00
FINE_PATTERN_430:
        FCB $00
FINE_PATTERN_428:
        FCB $00
FINE_PATTERN_426:
        FCB $00
FINE_PATTERN_424:
        FCB $00
FINE_PATTERN_422:
        FCB $80
FINE_PATTERN_420:
        FCB $80
FINE_PATTERN_418:
        FCB $80
FINE_PATTERN_415:
        FCB $80
FINE_PATTERN_412:
        FCB $80,$00,$80,$80
FINE_PATTERN_253:
        FCB $00
FINE_PATTERN_249:
        FCB $00
FINE_PATTERN_246:
        FCB $00
FINE_PATTERN_290:
        FCB $00
FINE_PATTERN_287:
        FCB $00
FINE_PATTERN_284:
        FCB $00
FINE_PATTERN_281:
        FCB $00
FINE_PATTERN_278:
        FCB $00
FINE_PATTERN_276:
        FCB $00
FINE_PATTERN_274:
        FCB $00
FINE_PATTERN_272:
        FCB $00
FINE_PATTERN_271:
        FCB $00
FINE_PATTERN_269:
        FCB $60
FINE_PATTERN_266:
        FCB $20
FINE_PATTERN_263:
        FCB $60
FINE_PATTERN_259:
        FCB $E0
FINE_PATTERN_255:
        FCB $60
FINE_PATTERN_251:
        FCB $F0
FINE_PATTERN_247:
        FCB $F8
FINE_PATTERN_291:
        FCB $F8
FINE_PATTERN_288:
        FCB $F0
FINE_PATTERN_285:
        FCB $70
FINE_PATTERN_282:
        FCB $30
FINE_PATTERN_279:
        FCB $10
FINE_PATTERN_458:
        FCB $00
FINE_PATTERN_455:
        FCB $00
FINE_PATTERN_452:
        FCB $00
FINE_PATTERN_449:
        FCB $00
FINE_PATTERN_446:
        FCB $00
FINE_PATTERN_443:
        FCB $00
FINE_PATTERN_478:
        FCB $00
FINE_PATTERN_476:
        FCB $00
FINE_PATTERN_475:
        FCB $00
FINE_PATTERN_474:
        FCB $00
FINE_PATTERN_472:
        FCB $00
FINE_PATTERN_470:
        FCB $00
FINE_PATTERN_468:
        FCB $00
FINE_PATTERN_466:
        FCB $00
FINE_PATTERN_464:
        FCB $00
FINE_PATTERN_462:
        FCB $40
FINE_PATTERN_460:
        FCB $C0
FINE_PATTERN_457:
        FCB $C0
FINE_PATTERN_454:
        FCB $C0
FINE_PATTERN_451:
        FCB $C0,$80,$C0,$C0,$80
FINE_PATTERN_257:
        FCB $00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_609:
        FCB $00,$00,$00,$00,$00,$60,$20,$60,$E0,$C0,$E0,$F0,$E0,$40,$40
FINE_PATTERN_318:
        FCB $80
FINE_PATTERN_316:
        FCB $B0
FINE_PATTERN_314:
        FCB $90
FINE_PATTERN_310:
        FCB $30
FINE_PATTERN_306:
        FCB $F0
FINE_PATTERN_302:
        FCB $30
FINE_PATTERN_298:
        FCB $78
FINE_PATTERN_294:
        FCB $FC
FINE_PATTERN_338:
        FCB $FC
FINE_PATTERN_335:
        FCB $78
FINE_PATTERN_332:
        FCB $38
FINE_PATTERN_329:
        FCB $18
FINE_PATTERN_326:
        FCB $08
FINE_PATTERN_491:
        FCB $00
FINE_PATTERN_489:
        FCB $00
FINE_PATTERN_487:
        FCB $00
FINE_PATTERN_485:
        FCB $00
FINE_PATTERN_483:
        FCB $00
FINE_PATTERN_481:
        FCB $00
FINE_PATTERN_503:
        FCB $00
FINE_PATTERN_501:
        FCB $00
FINE_PATTERN_500:
        FCB $00
FINE_PATTERN_499:
        FCB $00
FINE_PATTERN_498:
        FCB $00
FINE_PATTERN_497:
        FCB $00
FINE_PATTERN_496:
        FCB $00
FINE_PATTERN_495:
        FCB $00
FINE_PATTERN_494:
        FCB $00
FINE_PATTERN_493:
        FCB $A0
FINE_PATTERN_492:
        FCB $E0
FINE_PATTERN_490:
        FCB $E0
FINE_PATTERN_488:
        FCB $E0
FINE_PATTERN_486:
        FCB $E0
FINE_PATTERN_484:
        FCB $C0
FINE_PATTERN_482:
        FCB $E0
FINE_PATTERN_504:
        FCB $E0
FINE_PATTERN_502:
        FCB $C0
FINE_PATTERN_515:
        FCB $00
FINE_PATTERN_513:
        FCB $00
FINE_PATTERN_511:
        FCB $00
FINE_PATTERN_509:
        FCB $00
FINE_PATTERN_507:
        FCB $00
FINE_PATTERN_505:
        FCB $00
FINE_PATTERN_527:
        FCB $00
FINE_PATTERN_525:
        FCB $00
FINE_PATTERN_524:
        FCB $00
FINE_PATTERN_523:
        FCB $00
FINE_PATTERN_522:
        FCB $00
FINE_PATTERN_521:
        FCB $00
FINE_PATTERN_520:
        FCB $00
FINE_PATTERN_519:
        FCB $00
FINE_PATTERN_518:
        FCB $00
FINE_PATTERN_517:
        FCB $D0
FINE_PATTERN_516:
        FCB $70
FINE_PATTERN_514:
        FCB $F0
FINE_PATTERN_512:
        FCB $F0
FINE_PATTERN_510:
        FCB $F0
FINE_PATTERN_508:
        FCB $E0
FINE_PATTERN_506:
        FCB $F0
FINE_PATTERN_528:
        FCB $F0
FINE_PATTERN_526:
        FCB $E0,$80
FINE_PATTERN_261:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_10:
        FCB $00,$00,$60,$20,$60,$E0,$60,$F0,$F8,$F8,$F0,$60,$A0,$A0,$20
FINE_PATTERN_825:
        FCB $20
FINE_PATTERN_822:
        FCB $A0,$E0,$C0,$80
FINE_PATTERN_303:
        FCB $00
FINE_PATTERN_299:
        FCB $00
FINE_PATTERN_295:
        FCB $00
FINE_PATTERN_292:
        FCB $00
FINE_PATTERN_336:
        FCB $00
FINE_PATTERN_333:
        FCB $00
FINE_PATTERN_330:
        FCB $00
FINE_PATTERN_327:
        FCB $00,$00,$00,$00,$00,$01,$03,$01,$01,$03,$01,$01,$01
FINE_PATTERN_16:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80,$80
FINE_PATTERN_714:
        FCB $00
FINE_PATTERN_712:
        FCB $00
FINE_PATTERN_618:
        FCB $00
FINE_PATTERN_709:
        FCB $00
FINE_PATTERN_707:
        FCB $80
FINE_PATTERN_705:
        FCB $00
FINE_PATTERN_702:
        FCB $00,$80
FINE_PATTERN_311:
        FCB $00
FINE_PATTERN_307:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_610:
        FCB $00,$00,$00,$00,$01,$03,$01,$00,$07,$01,$02,$01,$01,$00,$01
FINE_PATTERN_835:
        FCB $02
FINE_PATTERN_832:
        FCB $03
FINE_PATTERN_828:
        FCB $03
FINE_PATTERN_824:
        FCB $03
FINE_PATTERN_821:
        FCB $07
FINE_PATTERN_818:
        FCB $0F
FINE_PATTERN_858:
        FCB $0F
FINE_PATTERN_855:
        FCB $07
FINE_PATTERN_852:
        FCB $07
FINE_PATTERN_849:
        FCB $06,$04
FINE_PATTERN_312:
        FCB $00
FINE_PATTERN_308:
        FCB $00
FINE_PATTERN_304:
        FCB $00
FINE_PATTERN_300:
        FCB $00
FINE_PATTERN_296:
        FCB $00
FINE_PATTERN_293:
        FCB $00
FINE_PATTERN_337:
        FCB $00
FINE_PATTERN_334:
        FCB $00
FINE_PATTERN_331:
        FCB $00
FINE_PATTERN_328:
        FCB $00
FINE_PATTERN_325:
        FCB $00
FINE_PATTERN_323:
        FCB $00
FINE_PATTERN_321:
        FCB $00
FINE_PATTERN_319:
        FCB $00,$80,$B0,$90,$30,$F0,$30,$78,$FC,$FC,$78,$38,$18,$08
FINE_PATTERN_6:
        FCB $00,$00,$80,$80,$80,$80,$80,$C0,$E0,$E0,$C0,$80,$80,$80,$80
FINE_PATTERN_566:
        FCB $80
FINE_PATTERN_565:
        FCB $B4
FINE_PATTERN_564:
        FCB $9C
FINE_PATTERN_562:
        FCB $3C
FINE_PATTERN_560:
        FCB $FC
FINE_PATTERN_558:
        FCB $3C
FINE_PATTERN_556:
        FCB $78
FINE_PATTERN_554:
        FCB $FC
FINE_PATTERN_576:
        FCB $FC
FINE_PATTERN_574:
        FCB $78,$20
FINE_PATTERN_351:
        FCB $00
FINE_PATTERN_348:
        FCB $00
FINE_PATTERN_345:
        FCB $00
FINE_PATTERN_342:
        FCB $00
FINE_PATTERN_339:
        FCB $00
FINE_PATTERN_379:
        FCB $00
FINE_PATTERN_376:
        FCB $00
FINE_PATTERN_373:
        FCB $00
FINE_PATTERN_370:
        FCB $00
FINE_PATTERN_367:
        FCB $00
FINE_PATTERN_365:
        FCB $00
FINE_PATTERN_363:
        FCB $00
FINE_PATTERN_12:
        FCB $00
FINE_PATTERN_360:
        FCB $00
FINE_PATTERN_358:
        FCB $01
FINE_PATTERN_356:
        FCB $00
FINE_PATTERN_353:
        FCB $00,$01
FINE_PATTERN_391:
        FCB $00
FINE_PATTERN_390:
        FCB $00
FINE_PATTERN_388:
        FCB $00
FINE_PATTERN_386:
        FCB $00
FINE_PATTERN_384:
        FCB $00
FINE_PATTERN_382:
        FCB $00
FINE_PATTERN_403:
        FCB $00
FINE_PATTERN_401:
        FCB $00
FINE_PATTERN_400:
        FCB $00
FINE_PATTERN_399:
        FCB $00
FINE_PATTERN_398:
        FCB $00
FINE_PATTERN_397:
        FCB $00
FINE_PATTERN_396:
        FCB $00
FINE_PATTERN_395:
        FCB $00
FINE_PATTERN_394:
        FCB $60
FINE_PATTERN_393:
        FCB $ED
FINE_PATTERN_392:
        FCB $67,$4F
FINE_PATTERN_389:
        FCB $FF
FINE_PATTERN_387:
        FCB $4F
FINE_PATTERN_385:
        FCB $5E
FINE_PATTERN_383:
        FCB $7F
FINE_PATTERN_404:
        FCB $3F
FINE_PATTERN_402:
        FCB $1E,$08
FINE_PATTERN_537:
        FCB $00
FINE_PATTERN_535:
        FCB $00
FINE_PATTERN_533:
        FCB $00
FINE_PATTERN_531:
        FCB $00
FINE_PATTERN_529:
        FCB $00
FINE_PATTERN_551:
        FCB $00
FINE_PATTERN_549:
        FCB $00
FINE_PATTERN_548:
        FCB $00
FINE_PATTERN_547:
        FCB $00
FINE_PATTERN_546:
        FCB $00
FINE_PATTERN_545:
        FCB $00
FINE_PATTERN_544:
        FCB $00
FINE_PATTERN_543:
        FCB $00
FINE_PATTERN_542:
        FCB $00
FINE_PATTERN_541:
        FCB $68
FINE_PATTERN_540:
        FCB $38
FINE_PATTERN_538:
        FCB $78
FINE_PATTERN_536:
        FCB $F8
FINE_PATTERN_534:
        FCB $78
FINE_PATTERN_532:
        FCB $F0
FINE_PATTERN_530:
        FCB $F8
FINE_PATTERN_552:
        FCB $F8
FINE_PATTERN_550:
        FCB $F0,$40
FINE_PATTERN_539:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$68
FINE_PATTERN_0:
        FCB $00,$60,$EC,$64,$4C,$FC,$4C,$5E,$7F,$3F,$1E,$0C,$14,$14,$24,$24
FINE_PATTERN_1:
        FCB $00,$30,$76,$32,$26,$7E,$26,$2F,$3F,$1F,$0F,$06,$0A,$0A,$12,$12
FINE_PATTERN_3:
        FCB $00,$18,$3B,$19,$13,$3F,$13,$17,$1F,$0F,$07,$03,$05,$05,$09
FINE_PATTERN_747:
        FCB $09
FINE_PATTERN_744:
        FCB $0C
FINE_PATTERN_740:
        FCB $0F
FINE_PATTERN_737:
        FCB $0C
FINE_PATTERN_734:
        FCB $1E
FINE_PATTERN_731:
        FCB $3F
FINE_PATTERN_771:
        FCB $3F
FINE_PATTERN_768:
        FCB $1E
FINE_PATTERN_765:
        FCB $1C
FINE_PATTERN_762:
        FCB $18,$10
FINE_PATTERN_563:
        FCB $00
FINE_PATTERN_561:
        FCB $00
FINE_PATTERN_559:
        FCB $00
FINE_PATTERN_557:
        FCB $00
FINE_PATTERN_555:
        FCB $00
FINE_PATTERN_553:
        FCB $00
FINE_PATTERN_575:
        FCB $00
FINE_PATTERN_573:
        FCB $00
FINE_PATTERN_572:
        FCB $00
FINE_PATTERN_571:
        FCB $00
FINE_PATTERN_570:
        FCB $00
FINE_PATTERN_569:
        FCB $00
FINE_PATTERN_568:
        FCB $00
FINE_PATTERN_567:
        FCB $00,$80,$B4,$9C,$3C,$FC,$3C,$78,$FC,$FC,$78,$20
FINE_PATTERN_30:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$C0,$C0,$80,$00,$80
FINE_PATTERN_40:
        FCB $00,$00,$00,$00,$00,$00,$00,$80,$C0,$C0,$80,$80,$80,$00,$80,$80
FINE_PATTERN_5:
        FCB $00,$0C,$1D,$0C,$09,$1F,$09,$0B,$0F,$07,$03,$01,$02,$02,$04
FINE_PATTERN_216:
        FCB $04
FINE_PATTERN_212:
        FCB $0F,$04
FINE_PATTERN_205:
        FCB $05,$07,$03,$01
FINE_PATTERN_413:
        FCB $00
FINE_PATTERN_410:
        FCB $00
FINE_PATTERN_408:
        FCB $00
FINE_PATTERN_405:
        FCB $00
FINE_PATTERN_440:
        FCB $00
FINE_PATTERN_437:
        FCB $00
FINE_PATTERN_435:
        FCB $00
FINE_PATTERN_433:
        FCB $00
FINE_PATTERN_431:
        FCB $00
FINE_PATTERN_429:
        FCB $00
FINE_PATTERN_427:
        FCB $00
FINE_PATTERN_425:
        FCB $00
FINE_PATTERN_423:
        FCB $30
FINE_PATTERN_421:
        FCB $76
FINE_PATTERN_419:
        FCB $33
FINE_PATTERN_417:
        FCB $27
FINE_PATTERN_414:
        FCB $7F
FINE_PATTERN_411:
        FCB $27
FINE_PATTERN_409:
        FCB $2F
FINE_PATTERN_407:
        FCB $3F
FINE_PATTERN_442:
        FCB $1F
FINE_PATTERN_439:
        FCB $0F,$04
FINE_PATTERN_587:
        FCB $00
FINE_PATTERN_585:
        FCB $00
FINE_PATTERN_583:
        FCB $00
FINE_PATTERN_581:
        FCB $00
FINE_PATTERN_579:
        FCB $00
FINE_PATTERN_577:
        FCB $00
FINE_PATTERN_599:
        FCB $00
FINE_PATTERN_597:
        FCB $00
FINE_PATTERN_596:
        FCB $00
FINE_PATTERN_595:
        FCB $00
FINE_PATTERN_594:
        FCB $00
FINE_PATTERN_593:
        FCB $00
FINE_PATTERN_592:
        FCB $00
FINE_PATTERN_591:
        FCB $00
FINE_PATTERN_590:
        FCB $C0
FINE_PATTERN_589:
        FCB $DA
FINE_PATTERN_588:
        FCB $CE
FINE_PATTERN_586:
        FCB $9E
FINE_PATTERN_584:
        FCB $FE
FINE_PATTERN_582:
        FCB $9E
FINE_PATTERN_580:
        FCB $BC
FINE_PATTERN_578:
        FCB $FE
FINE_PATTERN_600:
        FCB $7E
FINE_PATTERN_598:
        FCB $3C,$10
FINE_PATTERN_672:
        FCB $00
FINE_PATTERN_670:
        FCB $00
FINE_PATTERN_668:
        FCB $00
FINE_PATTERN_666:
        FCB $00
FINE_PATTERN_664:
        FCB $00
FINE_PATTERN_662:
        FCB $00
FINE_PATTERN_685:
        FCB $00
FINE_PATTERN_683:
        FCB $00
FINE_PATTERN_681:
        FCB $00
FINE_PATTERN_679:
        FCB $00
FINE_PATTERN_678:
        FCB $00,$00
FINE_PATTERN_677:
        FCB $00
FINE_PATTERN_676:
        FCB $00
FINE_PATTERN_675:
        FCB $06
FINE_PATTERN_674:
        FCB $37
FINE_PATTERN_673:
        FCB $26
FINE_PATTERN_671:
        FCB $32
FINE_PATTERN_669:
        FCB $3F
FINE_PATTERN_667:
        FCB $32
FINE_PATTERN_665:
        FCB $7A
FINE_PATTERN_663:
        FCB $FE
FINE_PATTERN_686:
        FCB $FC
FINE_PATTERN_684:
        FCB $78
FINE_PATTERN_682:
        FCB $70
FINE_PATTERN_680:
        FCB $60,$40
FINE_PATTERN_700:
        FCB $00
FINE_PATTERN_697:
        FCB $00
FINE_PATTERN_694:
        FCB $00
FINE_PATTERN_691:
        FCB $00
FINE_PATTERN_688:
        FCB $00
FINE_PATTERN_727:
        FCB $00
FINE_PATTERN_724:
        FCB $00
FINE_PATTERN_721:
        FCB $00
FINE_PATTERN_718:
        FCB $00
FINE_PATTERN_716:
        FCB $00,$00,$00,$00,$00,$80,$00,$00,$80
FINE_PATTERN_416:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$30,$76,$33
FINE_PATTERN_7:
        FCB $00,$06,$0E,$06,$04,$0F,$04,$05,$07,$03,$01,$00,$01,$01,$02
FINE_PATTERN_1138:
        FCB $02
FINE_PATTERN_1136:
        FCB $03
FINE_PATTERN_1133:
        FCB $03
FINE_PATTERN_1130:
        FCB $03
FINE_PATTERN_1127:
        FCB $03
FINE_PATTERN_1124:
        FCB $01
FINE_PATTERN_1121:
        FCB $03,$03,$01
FINE_PATTERN_699:
        FCB $00
FINE_PATTERN_696:
        FCB $00
FINE_PATTERN_693:
        FCB $00
FINE_PATTERN_690:
        FCB $00
FINE_PATTERN_687:
        FCB $00
FINE_PATTERN_726:
        FCB $00
FINE_PATTERN_723:
        FCB $00
FINE_PATTERN_720:
        FCB $00
FINE_PATTERN_717:
        FCB $00
FINE_PATTERN_715:
        FCB $00
FINE_PATTERN_713:
        FCB $00
FINE_PATTERN_711:
        FCB $00
FINE_PATTERN_710:
        FCB $00
FINE_PATTERN_708:
        FCB $03
FINE_PATTERN_706:
        FCB $1B
FINE_PATTERN_704:
        FCB $13
FINE_PATTERN_701:
        FCB $19
FINE_PATTERN_698:
        FCB $1F
FINE_PATTERN_695:
        FCB $19
FINE_PATTERN_692:
        FCB $3D
FINE_PATTERN_689:
        FCB $7F
FINE_PATTERN_728:
        FCB $7E
FINE_PATTERN_725:
        FCB $3C
FINE_PATTERN_722:
        FCB $38
FINE_PATTERN_719:
        FCB $30,$20
FINE_PATTERN_703:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_1198:
        FCB $00,$00,$00,$00,$03,$1B,$13,$1A,$1F,$0D,$1E,$3F,$1F,$0A,$09
FINE_PATTERN_792:
        FCB $04
FINE_PATTERN_789:
        FCB $06
FINE_PATTERN_785:
        FCB $07
FINE_PATTERN_781:
        FCB $06
FINE_PATTERN_777:
        FCB $0F
FINE_PATTERN_774:
        FCB $1F
FINE_PATTERN_816:
        FCB $1F
FINE_PATTERN_813:
        FCB $0F
FINE_PATTERN_810:
        FCB $0E
FINE_PATTERN_807:
        FCB $0C,$08
FINE_PATTERN_746:
        FCB $00
FINE_PATTERN_742:
        FCB $00
FINE_PATTERN_738:
        FCB $00
FINE_PATTERN_735:
        FCB $00
FINE_PATTERN_732:
        FCB $00
FINE_PATTERN_729:
        FCB $00
FINE_PATTERN_769:
        FCB $00
FINE_PATTERN_766:
        FCB $00
FINE_PATTERN_763:
        FCB $00
FINE_PATTERN_760:
        FCB $00
FINE_PATTERN_758:
        FCB $00
FINE_PATTERN_756:
        FCB $00
FINE_PATTERN_754:
        FCB $00
FINE_PATTERN_753:
        FCB $00
FINE_PATTERN_751:
        FCB $01
FINE_PATTERN_749:
        FCB $0D,$09,$0C,$0F,$0C,$1E,$3F,$3F,$1E,$1C,$18,$10
FINE_PATTERN_471:
        FCB $00
FINE_PATTERN_469:
        FCB $00
FINE_PATTERN_467:
        FCB $00
FINE_PATTERN_465:
        FCB $00
FINE_PATTERN_463:
        FCB $18
FINE_PATTERN_461:
        FCB $3B
FINE_PATTERN_459:
        FCB $19
FINE_PATTERN_456:
        FCB $13
FINE_PATTERN_453:
        FCB $3F
FINE_PATTERN_450:
        FCB $13
FINE_PATTERN_447:
        FCB $17
FINE_PATTERN_444:
        FCB $1F
FINE_PATTERN_479:
        FCB $0F
FINE_PATTERN_477:
        FCB $07,$02
FINE_PATTERN_787:
        FCB $00
FINE_PATTERN_783:
        FCB $00
FINE_PATTERN_779:
        FCB $00
FINE_PATTERN_775:
        FCB $00
FINE_PATTERN_772:
        FCB $00
FINE_PATTERN_814:
        FCB $00
FINE_PATTERN_811:
        FCB $00
FINE_PATTERN_808:
        FCB $00
FINE_PATTERN_805:
        FCB $00
FINE_PATTERN_803:
        FCB $00
FINE_PATTERN_801:
        FCB $00
FINE_PATTERN_799:
        FCB $00
FINE_PATTERN_798:
        FCB $00
FINE_PATTERN_796:
        FCB $00
FINE_PATTERN_794:
        FCB $06,$04,$06,$07,$06,$0F,$1F,$1F,$0F,$0E,$0C,$08
FINE_PATTERN_473:
        FCB $00,$00,$00,$00,$00,$18,$3B,$19,$13,$3F,$13,$17,$1F,$0F,$07,$02
FINE_PATTERN_8:
        FCB $00,$00,$C0,$40,$C0,$C0,$C0,$E0,$F0,$F0,$E0,$C0,$40,$40
FINE_PATTERN_782:
        FCB $40
FINE_PATTERN_778:
        FCB $40,$C0,$80
FINE_PATTERN_788:
        FCB $00
FINE_PATTERN_784:
        FCB $00
FINE_PATTERN_780:
        FCB $00
FINE_PATTERN_776:
        FCB $00
FINE_PATTERN_773:
        FCB $00
FINE_PATTERN_815:
        FCB $00
FINE_PATTERN_812:
        FCB $00
FINE_PATTERN_809:
        FCB $00
FINE_PATTERN_806:
        FCB $00
FINE_PATTERN_804:
        FCB $00
FINE_PATTERN_802:
        FCB $00
FINE_PATTERN_800:
        FCB $00
FINE_PATTERN_634:
        FCB $00
FINE_PATTERN_797:
        FCB $C0
FINE_PATTERN_795:
        FCB $E0
FINE_PATTERN_793:
        FCB $C0
FINE_PATTERN_790:
        FCB $40
FINE_PATTERN_786:
        FCB $E0,$40,$40,$C0,$80
FINE_PATTERN_603:
        FCB $00,$00,$00
FINE_PATTERN_1197:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80
FINE_PATTERN_614:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01
FINE_PATTERN_626:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$03,$03,$01
FINE_PATTERN_605:
        FCB $00,$00,$00,$00,$00,$80,$80,$80,$80,$00,$80,$C0,$80
FINE_PATTERN_601:
        FCB $00,$00,$00,$00,$30,$76,$32,$16,$FE,$2C,$5E,$3F,$3E,$14,$24,$48
FINE_PATTERN_9:
        FCB $00,$03,$07,$03,$02,$07,$02,$02,$03,$01
FINE_PATTERN_890:
        FCB $00
FINE_PATTERN_888:
        FCB $00
FINE_PATTERN_886:
        FCB $00
FINE_PATTERN_884:
        FCB $00
FINE_PATTERN_882:
        FCB $01
FINE_PATTERN_880:
        FCB $01
FINE_PATTERN_877:
        FCB $01
FINE_PATTERN_873:
        FCB $01
FINE_PATTERN_869:
        FCB $01
FINE_PATTERN_865:
        FCB $03
FINE_PATTERN_861:
        FCB $07
FINE_PATTERN_905:
        FCB $07
FINE_PATTERN_902:
        FCB $03
FINE_PATTERN_899:
        FCB $03
FINE_PATTERN_896:
        FCB $03,$02
FINE_PATTERN_791:
        FCB $00
FINE_PATTERN_1292:
        FCB $00
FINE_PATTERN_1290:
        FCB $00
FINE_PATTERN_1289:
        FCB $00
FINE_PATTERN_1287:
        FCB $00
FINE_PATTERN_1285:
        FCB $00
FINE_PATTERN_1283:
        FCB $00
FINE_PATTERN_1281:
        FCB $00
FINE_PATTERN_1279:
        FCB $00
FINE_PATTERN_1277:
        FCB $00
FINE_PATTERN_1275:
        FCB $00
FINE_PATTERN_1273:
        FCB $00
FINE_PATTERN_1301:
        FCB $00
FINE_PATTERN_1299:
        FCB $00
FINE_PATTERN_1297:
        FCB $C0
FINE_PATTERN_1295:
        FCB $E0
FINE_PATTERN_1294:
        FCB $F0
FINE_PATTERN_1293:
        FCB $F0
FINE_PATTERN_1291:
        FCB $E0
FINE_PATTERN_1058:
        FCB $00
FINE_PATTERN_1056:
        FCB $00
FINE_PATTERN_1054:
        FCB $00
FINE_PATTERN_1052:
        FCB $00
FINE_PATTERN_1050:
        FCB $00
FINE_PATTERN_1048:
        FCB $00
FINE_PATTERN_1070:
        FCB $00
FINE_PATTERN_1068:
        FCB $00
FINE_PATTERN_1067:
        FCB $00
FINE_PATTERN_1066:
        FCB $00
FINE_PATTERN_1065:
        FCB $00
FINE_PATTERN_1064:
        FCB $00
FINE_PATTERN_1063:
        FCB $00
FINE_PATTERN_1062:
        FCB $00
FINE_PATTERN_1061:
        FCB $00
FINE_PATTERN_1060:
        FCB $16
FINE_PATTERN_1059:
        FCB $1C
FINE_PATTERN_1057:
        FCB $1E
FINE_PATTERN_1055:
        FCB $1F
FINE_PATTERN_1053:
        FCB $1E
FINE_PATTERN_1051:
        FCB $0F
FINE_PATTERN_1049:
        FCB $1F
FINE_PATTERN_1071:
        FCB $1F
FINE_PATTERN_1069:
        FCB $0F,$02
FINE_PATTERN_830:
        FCB $00
FINE_PATTERN_826:
        FCB $00
FINE_PATTERN_823:
        FCB $00
FINE_PATTERN_819:
        FCB $00
FINE_PATTERN_817:
        FCB $00
FINE_PATTERN_856:
        FCB $00
FINE_PATTERN_853:
        FCB $00
FINE_PATTERN_850:
        FCB $00
FINE_PATTERN_847:
        FCB $00
FINE_PATTERN_845:
        FCB $00
FINE_PATTERN_844:
        FCB $00
FINE_PATTERN_842:
        FCB $00
FINE_PATTERN_841:
        FCB $00
FINE_PATTERN_839:
        FCB $00
FINE_PATTERN_837:
        FCB $03,$02,$03,$03,$03,$07,$0F,$0F,$07,$07,$06,$04
FINE_PATTERN_602:
        FCB $00,$00,$00,$00,$18,$3B,$19,$0B,$7F,$16,$2F,$1F,$1F,$0A,$12,$24
FINE_PATTERN_11:
        FCB $00,$80,$B0,$90,$30,$F0,$30,$78,$FC,$FC,$78,$30,$50,$50,$90
FINE_PATTERN_870:
        FCB $90
FINE_PATTERN_866:
        FCB $D0
FINE_PATTERN_862:
        FCB $F0,$E0,$C0,$80
FINE_PATTERN_827:
        FCB $00,$00
FINE_PATTERN_820:
        FCB $00,$00
FINE_PATTERN_857:
        FCB $00
FINE_PATTERN_854:
        FCB $00
FINE_PATTERN_851:
        FCB $00
FINE_PATTERN_848:
        FCB $00
FINE_PATTERN_846:
        FCB $00,$00
FINE_PATTERN_843:
        FCB $00
FINE_PATTERN_636:
        FCB $00,$60,$70,$60,$20,$F0,$20,$A0,$E0,$C0,$80
FINE_PATTERN_611:
        FCB $00,$00,$00,$00,$80,$B0,$90,$B0,$F0,$60,$F0,$F8,$F0,$A0,$20,$40
FINE_PATTERN_13:
        FCB $00,$C0,$D8,$C8,$98,$F8,$98,$BC,$FE,$7E,$3C,$18,$28,$28,$48,$48
FINE_PATTERN_14:
        FCB $00,$60,$EC,$64,$4C,$FC,$4C,$5E,$7F,$3F,$1E,$0E,$0A,$0A,$09,$10
FINE_PATTERN_15:
        FCB $00,$30,$76,$32,$26,$7E,$26,$2F,$3F,$1F,$0F,$07,$05,$05,$04,$08
FINE_PATTERN_17:
        FCB $00,$18,$3B,$19,$13,$3F,$13,$17,$1F,$0F,$07,$03,$02,$02,$02,$04
FINE_PATTERN_19:
        FCB $00,$0C,$1D,$0C,$09,$1F,$09,$0B,$0F,$07,$03,$01,$01,$01,$01,$02
FINE_PATTERN_20:
        FCB $00,$00,$80,$80,$80,$80,$80,$C0,$E0,$E0,$C0,$C0,$40,$40,$20
FINE_PATTERN_22:
        FCB $00,$00,$C0,$40,$C0,$C0,$C0,$E0,$F0,$F0,$E0,$E0,$A0,$A0,$90
FINE_PATTERN_24:
        FCB $00,$00,$60,$20,$60,$E0,$60,$F0,$F8,$F8,$F0,$70,$50,$50,$48,$80
FINE_PATTERN_25:
        FCB $00,$80,$B0,$90,$30,$F0,$30,$78,$FC,$FC,$78,$38,$28,$28,$24,$40
FINE_PATTERN_26:
        FCB $00,$C0,$D8,$C8,$98,$F8,$98,$BC,$FE,$7E,$3C,$1C,$14,$14,$12
FINE_PATTERN_833:
        FCB $20
FINE_PATTERN_829:
        FCB $F0,$20,$A0,$E0,$C0,$80
FINE_PATTERN_831:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_1205:
        FCB $00,$00,$00,$00,$60,$70,$60,$40,$F8,$A0,$D0,$E0,$E0,$40,$20
FINE_PATTERN_878:
        FCB $90
FINE_PATTERN_874:
        FCB $F8,$90,$D0,$F0,$E0,$C0,$80
FINE_PATTERN_834:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_623:
        FCB $00,$60,$70,$60,$20,$F0,$20,$A0,$E0,$C0,$80,$00,$80,$80,$40,$40
FINE_PATTERN_27:
        FCB $00,$60,$EC,$64,$4C,$FC,$4C,$5E,$7F,$3F,$1E,$0C,$06,$0C,$04
FINE_PATTERN_962:
        FCB $0C
FINE_PATTERN_960:
        FCB $6E
FINE_PATTERN_958:
        FCB $4C
FINE_PATTERN_955:
        FCB $64
FINE_PATTERN_952:
        FCB $7E
FINE_PATTERN_949:
        FCB $64
FINE_PATTERN_946:
        FCB $F4
FINE_PATTERN_943:
        FCB $FC
FINE_PATTERN_907:
        FCB $F8,$F0,$E0,$C0,$80
FINE_PATTERN_863:
        FCB $00
FINE_PATTERN_859:
        FCB $00
FINE_PATTERN_903:
        FCB $00
FINE_PATTERN_900:
        FCB $00
FINE_PATTERN_897:
        FCB $00
FINE_PATTERN_894:
        FCB $00
FINE_PATTERN_892:
        FCB $00,$00,$00
FINE_PATTERN_657:
        FCB $00,$00,$01,$01,$01,$01,$01,$03,$07,$07,$03,$03,$03
FINE_PATTERN_1140:
        FCB $00,$02,$03,$03,$03,$03,$01,$03,$03,$01
FINE_PATTERN_628:
        FCB $00
FINE_PATTERN_961:
        FCB $00
FINE_PATTERN_959:
        FCB $00
FINE_PATTERN_957:
        FCB $00
FINE_PATTERN_954:
        FCB $00
FINE_PATTERN_951:
        FCB $00
FINE_PATTERN_948:
        FCB $00
FINE_PATTERN_945:
        FCB $00,$01,$01
FINE_PATTERN_871:
        FCB $00
FINE_PATTERN_867:
        FCB $00,$00
FINE_PATTERN_1157:
        FCB $00
FINE_PATTERN_1192:
        FCB $00
FINE_PATTERN_1189:
        FCB $00
FINE_PATTERN_1187:
        FCB $00
FINE_PATTERN_1185:
        FCB $00
FINE_PATTERN_1183:
        FCB $00
FINE_PATTERN_1181:
        FCB $00
FINE_PATTERN_1179:
        FCB $00
FINE_PATTERN_1177:
        FCB $00
FINE_PATTERN_1175:
        FCB $00
FINE_PATTERN_1173:
        FCB $01
FINE_PATTERN_1171:
        FCB $01
FINE_PATTERN_1169:
        FCB $01
FINE_PATTERN_1166:
        FCB $01
FINE_PATTERN_1163:
        FCB $01,$00,$01,$01
FINE_PATTERN_872:
        FCB $00
FINE_PATTERN_868:
        FCB $00
FINE_PATTERN_864:
        FCB $00
FINE_PATTERN_860:
        FCB $00
FINE_PATTERN_904:
        FCB $00
FINE_PATTERN_901:
        FCB $00
FINE_PATTERN_898:
        FCB $00
FINE_PATTERN_895:
        FCB $00
FINE_PATTERN_893:
        FCB $00
FINE_PATTERN_891:
        FCB $00
FINE_PATTERN_889:
        FCB $00
FINE_PATTERN_887:
        FCB $00
FINE_PATTERN_885:
        FCB $30
FINE_PATTERN_883:
        FCB $B8
FINE_PATTERN_881:
        FCB $30,$90,$F8,$90,$D0,$F0,$E0,$C0,$80
FINE_PATTERN_639:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$00,$00,$00,$00,$01
FINE_PATTERN_28:
        FCB $00,$30,$76,$32,$26,$7E,$26,$2F,$3F,$1F,$0F,$06,$03,$06,$02
FINE_PATTERN_220:
        FCB $06,$04,$0F,$04,$05,$07,$03,$01
FINE_PATTERN_875:
        FCB $00
FINE_PATTERN_972:
        FCB $00
FINE_PATTERN_970:
        FCB $00
FINE_PATTERN_968:
        FCB $00
FINE_PATTERN_966:
        FCB $00
FINE_PATTERN_964:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01
FINE_PATTERN_607:
        FCB $00,$00,$00,$00,$00,$C0,$40,$C0,$C0,$80,$C0,$E0,$C0,$80,$80
FINE_PATTERN_29:
        FCB $00,$18,$3B,$19,$13,$3F,$13,$17,$1F,$0F,$07,$03,$01,$03
FINE_PATTERN_909:
        FCB $01
FINE_PATTERN_906:
        FCB $03
FINE_PATTERN_941:
        FCB $03
FINE_PATTERN_939:
        FCB $01,$01,$01,$01
FINE_PATTERN_876:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_1207:
        FCB $00,$00,$00,$00,$30,$B8,$30,$A0,$FC,$D0,$E8,$F0,$F0,$A0,$90,$48
FINE_PATTERN_31:
        FCB $00,$0C,$1D,$0C,$09,$1F,$09,$0B,$0F,$07,$03,$01,$00,$01
FINE_PATTERN_619:
        FCB $00,$01,$0D,$09,$0C,$0F,$0C,$1E,$3F,$3F,$1E,$0C,$0A,$0A,$09,$09
FINE_PATTERN_32:
        FCB $00,$00,$80,$80,$80,$80,$80,$C0,$E0,$E0,$C0,$80,$C0,$80,$80,$80
FINE_PATTERN_33:
        FCB $00,$00,$C0,$40,$C0,$C0,$C0,$E0,$F0,$F0,$E0,$C0,$60,$C0,$40,$C0
FINE_PATTERN_34:
        FCB $00,$00,$60,$20,$60,$E0,$60,$F0,$F8,$F8,$F0,$60,$30,$60,$20
FINE_PATTERN_836:
        FCB $60,$20,$F0,$20,$A0,$E0,$C0,$80
FINE_PATTERN_879:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
FINE_PATTERN_625:
        FCB $00,$30,$B8,$30,$90,$F8,$90,$D0,$F0,$E0,$C0,$80,$40,$40,$20,$20
FINE_PATTERN_35:
        FCB $00,$80,$B0,$90,$30,$F0,$30,$78,$FC,$FC,$78,$30,$18,$30,$10
FINE_PATTERN_1225:
        FCB $30
FINE_PATTERN_1224:
        FCB $78
FINE_PATTERN_1223:
        FCB $7C
FINE_PATTERN_1221:
        FCB $7C
FINE_PATTERN_1219:
        FCB $38
FINE_PATTERN_1082:
        FCB $00
FINE_PATTERN_1080:
        FCB $00
FINE_PATTERN_1078:
        FCB $00
FINE_PATTERN_1076:
        FCB $00
FINE_PATTERN_1074:
        FCB $00
FINE_PATTERN_1072:
        FCB $00
FINE_PATTERN_1094:
        FCB $00
FINE_PATTERN_1092:
        FCB $00
FINE_PATTERN_1091:
        FCB $00
FINE_PATTERN_1090:
        FCB $00
FINE_PATTERN_1089:
        FCB $00
FINE_PATTERN_1088:
        FCB $00
FINE_PATTERN_1087:
        FCB $00
FINE_PATTERN_1086:
        FCB $00
FINE_PATTERN_1085:
        FCB $00
FINE_PATTERN_1084:
        FCB $0B
FINE_PATTERN_1083:
        FCB $0E
FINE_PATTERN_1081:
        FCB $0F
FINE_PATTERN_1079:
        FCB $0F
FINE_PATTERN_1077:
        FCB $0F
FINE_PATTERN_1075:
        FCB $07
FINE_PATTERN_1073:
        FCB $0F
FINE_PATTERN_1095:
        FCB $0F
FINE_PATTERN_1093:
        FCB $07,$01
FINE_PATTERN_920:
        FCB $00
FINE_PATTERN_917:
        FCB $00
FINE_PATTERN_914:
        FCB $00
FINE_PATTERN_911:
        FCB $00
FINE_PATTERN_908:
        FCB $00,$00
FINE_PATTERN_940:
        FCB $00
FINE_PATTERN_938:
        FCB $00
FINE_PATTERN_936:
        FCB $00
FINE_PATTERN_934:
        FCB $00
FINE_PATTERN_932:
        FCB $00,$00
FINE_PATTERN_930:
        FCB $00
FINE_PATTERN_928:
        FCB $00
FINE_PATTERN_926:
        FCB $18
FINE_PATTERN_924:
        FCB $DC
FINE_PATTERN_922:
        FCB $98
FINE_PATTERN_919:
        FCB $C8
FINE_PATTERN_916:
        FCB $FC
FINE_PATTERN_913:
        FCB $C8
FINE_PATTERN_910:
        FCB $E8,$F8,$F0,$E0,$C0,$80
FINE_PATTERN_931:
        FCB $00,$00
FINE_PATTERN_929:
        FCB $00
FINE_PATTERN_927:
        FCB $00
FINE_PATTERN_925:
        FCB $00
FINE_PATTERN_923:
        FCB $00
FINE_PATTERN_921:
        FCB $00
FINE_PATTERN_918:
        FCB $00
FINE_PATTERN_915:
        FCB $00
FINE_PATTERN_912:
        FCB $00,$01,$03,$03,$01,$01,$01,$01
FINE_PATTERN_933:
        FCB $00,$00,$00,$00
FINE_PATTERN_659:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$03,$03,$01,$01,$01
FINE_PATTERN_1296:
        FCB $00,$01,$01,$01
FINE_PATTERN_935:
        FCB $00,$00,$00,$00,$00
FINE_PATTERN_648:
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$03,$03,$01,$00,$01
FINE_PATTERN_604:
        FCB $00,$00,$00,$00,$0C,$1D,$0C,$05,$3F,$0B,$17,$0F,$0F,$05,$09,$12
FINE_PATTERN_36:
        FCB $00,$C0,$D8,$C8,$98,$F8,$98,$BC,$FE,$7E,$3C,$18,$0C,$18,$08
FINE_PATTERN_1141:
        FCB $18
FINE_PATTERN_1139:
        FCB $DC
FINE_PATTERN_1137:
        FCB $98
FINE_PATTERN_1134:
        FCB $C8
FINE_PATTERN_1131:
        FCB $FC
FINE_PATTERN_1128:
        FCB $C8
FINE_PATTERN_1125:
        FCB $E8
FINE_PATTERN_1122:
        FCB $F8
FINE_PATTERN_1156:
        FCB $F0
FINE_PATTERN_1154:
        FCB $E0,$40
FINE_PATTERN_956:
        FCB $00
FINE_PATTERN_953:
        FCB $00
FINE_PATTERN_950:
        FCB $00
FINE_PATTERN_947:
        FCB $00
FINE_PATTERN_944:
        FCB $00
FINE_PATTERN_942:
        FCB $00
FINE_PATTERN_975:
        FCB $00
FINE_PATTERN_974:
        FCB $00
FINE_PATTERN_973:
        FCB $00
FINE_PATTERN_971:
        FCB $00
FINE_PATTERN_969:
        FCB $00
FINE_PATTERN_967:
        FCB $00
FINE_PATTERN_965:
        FCB $00
FINE_PATTERN_963:
        FCB $00,$0C,$6E,$4C,$64,$7E,$64,$F4,$FC,$F8,$F0,$E0,$C0,$80
FINE_PATTERN_42:
        FCB $00,$00,$80,$80,$80,$80,$80,$C0,$E0,$E0,$C0,$C0,$C0,$00,$40,$C0
FINE_PATTERN_37:
        FCB $00,$60,$EC,$64,$4C,$FC,$4C,$5E,$7F,$3F,$1E,$06,$0E,$18,$02
FINE_PATTERN_224:
        FCB $06
FINE_PATTERN_222:
        FCB $0E,$06,$04,$0F,$04,$05,$07,$03,$01
FINE_PATTERN_937:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$03
FINE_PATTERN_1013:
        FCB $03
FINE_PATTERN_1012:
        FCB $5B
FINE_PATTERN_1011:
        FCB $73
FINE_PATTERN_1009:
        FCB $79
FINE_PATTERN_1007:
        FCB $7F
FINE_PATTERN_1005:
        FCB $79
FINE_PATTERN_1003:
        FCB $3D
FINE_PATTERN_1001:
        FCB $7F
FINE_PATTERN_1023:
        FCB $7E
FINE_PATTERN_1021:
        FCB $3C,$08
FINE_PATTERN_986:
        FCB $00
FINE_PATTERN_984:
        FCB $00
FINE_PATTERN_982:
        FCB $00
FINE_PATTERN_980:
        FCB $00
FINE_PATTERN_978:
        FCB $00
FINE_PATTERN_976:
        FCB $00
FINE_PATTERN_998:
        FCB $00
FINE_PATTERN_996:
        FCB $00
FINE_PATTERN_995:
        FCB $00
FINE_PATTERN_994:
        FCB $00
FINE_PATTERN_993:
        FCB $00
FINE_PATTERN_992:
        FCB $00
FINE_PATTERN_991:
        FCB $00
FINE_PATTERN_990:
        FCB $00
FINE_PATTERN_989:
        FCB $06
FINE_PATTERN_988:
        FCB $B7
FINE_PATTERN_987:
        FCB $E6
FINE_PATTERN_985:
        FCB $F2
FINE_PATTERN_983:
        FCB $FF
FINE_PATTERN_981:
        FCB $F2
FINE_PATTERN_979:
        FCB $7A
FINE_PATTERN_977:
        FCB $FE
FINE_PATTERN_999:
        FCB $FC
FINE_PATTERN_997:
        FCB $78,$10
FINE_PATTERN_1010:
        FCB $00
FINE_PATTERN_1008:
        FCB $00
FINE_PATTERN_1006:
        FCB $00
FINE_PATTERN_1004:
        FCB $00
FINE_PATTERN_1002:
        FCB $00
FINE_PATTERN_1000:
        FCB $00
FINE_PATTERN_1022:
        FCB $00
FINE_PATTERN_1020:
        FCB $00
FINE_PATTERN_1019:
        FCB $00
FINE_PATTERN_1018:
        FCB $00
FINE_PATTERN_1017:
        FCB $00
FINE_PATTERN_1016:
        FCB $00
FINE_PATTERN_1015:
        FCB $00
FINE_PATTERN_1014:
        FCB $00,$03,$5B,$73,$79,$7F,$79,$3D,$7F,$7E,$3C,$08
FINE_PATTERN_606:
        FCB $00,$00,$00,$00,$06,$0E,$06,$02,$1F,$05,$0B,$07,$07,$02,$04,$09
FINE_PATTERN_38:
        FCB $00,$30,$76,$32,$26,$7E,$26,$2F,$3F,$1F,$0F,$03,$07,$0C,$01
FINE_PATTERN_1099:
        FCB $03
FINE_PATTERN_1097:
        FCB $07
FINE_PATTERN_1119:
        FCB $07
FINE_PATTERN_1117:
        FCB $03
FINE_PATTERN_1106:
        FCB $00
FINE_PATTERN_1104:
        FCB $00
FINE_PATTERN_1102:
        FCB $00
FINE_PATTERN_1100:
        FCB $00
FINE_PATTERN_1098:
        FCB $00
FINE_PATTERN_1096:
        FCB $00
FINE_PATTERN_1118:
        FCB $00
FINE_PATTERN_1116:
        FCB $00
FINE_PATTERN_1115:
        FCB $00
FINE_PATTERN_1114:
        FCB $00
FINE_PATTERN_1113:
        FCB $00
FINE_PATTERN_1112:
        FCB $00
FINE_PATTERN_1111:
        FCB $00
FINE_PATTERN_1110:
        FCB $00
FINE_PATTERN_1109:
        FCB $00
FINE_PATTERN_1108:
        FCB $05
FINE_PATTERN_1107:
        FCB $07
FINE_PATTERN_1105:
        FCB $07
FINE_PATTERN_1103:
        FCB $07
FINE_PATTERN_1101:
        FCB $07,$03,$07,$07,$03
FINE_PATTERN_1028:
        FCB $00
FINE_PATTERN_1026:
        FCB $00
FINE_PATTERN_1024:
        FCB $00
FINE_PATTERN_1046:
        FCB $00
FINE_PATTERN_1044:
        FCB $00
FINE_PATTERN_1043:
        FCB $00
FINE_PATTERN_1042:
        FCB $00
FINE_PATTERN_1041:
        FCB $00
FINE_PATTERN_1040:
        FCB $00
FINE_PATTERN_1039:
        FCB $00
FINE_PATTERN_1038:
        FCB $00
FINE_PATTERN_1037:
        FCB $01
FINE_PATTERN_1036:
        FCB $2D
FINE_PATTERN_1035:
        FCB $39
FINE_PATTERN_1033:
        FCB $3C
FINE_PATTERN_1031:
        FCB $3F
FINE_PATTERN_1029:
        FCB $3C
FINE_PATTERN_1027:
        FCB $1E
FINE_PATTERN_1025:
        FCB $3F
FINE_PATTERN_1047:
        FCB $3F
FINE_PATTERN_1045:
        FCB $1E,$04
FINE_PATTERN_1034:
        FCB $00
FINE_PATTERN_1032:
        FCB $00
FINE_PATTERN_1030:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$2D,$39,$3C
FINE_PATTERN_39:
        FCB $00,$18,$3B,$19,$13,$3F,$13,$17,$1F,$0F,$07,$01,$03,$06
FINE_PATTERN_632:
        FCB $00,$01,$0D,$09,$0C,$0F,$0C,$1E,$3F,$3F,$1E,$1C,$14,$14,$24,$02
FINE_PATTERN_41:
        FCB $00,$0C,$1D,$0C,$09,$1F,$09,$0B,$0F,$07,$03,$00,$01,$03
FINE_PATTERN_44:
        FCB $00,$00,$C0,$40,$C0,$C0,$C0,$E0,$F0,$F0,$E0,$60,$E0,$80,$20
FINE_PATTERN_840:
        FCB $60
FINE_PATTERN_838:
        FCB $70,$60,$20,$F0,$20,$A0,$E0,$C0,$80
FINE_PATTERN_1120:
        FCB $00
FINE_PATTERN_1155:
        FCB $00
FINE_PATTERN_1153:
        FCB $00
FINE_PATTERN_1152:
        FCB $00
FINE_PATTERN_1150:
        FCB $00
FINE_PATTERN_1148:
        FCB $00
FINE_PATTERN_1146:
        FCB $00
FINE_PATTERN_1144:
        FCB $00
FINE_PATTERN_1142:
        FCB $00,$00,$02,$03,$03,$03,$03,$01,$03,$03,$01
FINE_PATTERN_612:
        FCB $00,$00,$00,$00,$00,$01,$00,$00,$03,$00,$01
FINE_PATTERN_1200:
        FCB $00,$00,$00,$00,$01,$0D,$09,$0D,$0F,$06,$0F,$1F,$0F,$05,$04,$02
FINE_PATTERN_43:
        FCB $00,$06,$0E,$06,$04,$0F,$04,$05,$07,$03,$01,$00,$00,$01
FINE_PATTERN_45:
        FCB $00,$00,$60,$20,$60,$E0,$60,$F0,$F8,$F8,$F0,$30,$70,$C0,$10,$30
FINE_PATTERN_46:
        FCB $00,$80,$B0,$90,$30,$F0,$30,$78,$FC,$FC,$78,$18,$38,$60,$08,$18
FINE_PATTERN_47:
        FCB $00,$C0,$D8,$C8,$98,$F8,$98,$BC,$FE,$7E,$3C,$0C,$1C,$30,$04
FINE_PATTERN_1176:
        FCB $0C
FINE_PATTERN_1174:
        FCB $6E
FINE_PATTERN_1172:
        FCB $CC
FINE_PATTERN_1170:
        FCB $E4
FINE_PATTERN_1167:
        FCB $FE
FINE_PATTERN_1164:
        FCB $E4
FINE_PATTERN_1161:
        FCB $F4
FINE_PATTERN_1159:
        FCB $FC
FINE_PATTERN_1194:
        FCB $F8
FINE_PATTERN_1191:
        FCB $F0,$20
FINE_PATTERN_1132:
        FCB $00
FINE_PATTERN_1129:
        FCB $00
FINE_PATTERN_1126:
        FCB $00
FINE_PATTERN_1123:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$03,$03,$03
FINE_PATTERN_1266:
        FCB $03
FINE_PATTERN_1265:
        FCB $07,$07,$07,$03
FINE_PATTERN_1135:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02
FINE_PATTERN_608:
        FCB $00,$00,$00,$00,$03,$07,$03,$01,$0F,$02,$05,$03,$03,$01,$02,$04
FINE_PATTERN_613:
        FCB $00,$00,$00,$00,$C0,$D8,$C8,$58,$F8,$B0,$78,$FC,$F8,$50,$90,$20
FINE_PATTERN_615:
        FCB $00,$00,$00,$00,$60,$EC,$64,$2C,$FC,$58,$BC,$7E,$7C,$28,$48,$90
FINE_PATTERN_616:
        FCB $00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30,$28,$28,$24,$24
FINE_PATTERN_617:
        FCB $00,$03,$1B,$13,$19,$1F,$19,$3D,$7F,$7E,$3C,$18,$14,$14,$12,$12
FINE_PATTERN_620:
        FCB $00,$00,$06,$04,$06,$07,$06,$0F,$1F,$1F,$0F,$06,$05,$05,$04,$04
FINE_PATTERN_621:
        FCB $00,$C0,$E0,$C0,$40,$E0,$40,$40,$C0,$80,$00,$00,$00,$00,$80,$80
FINE_PATTERN_622:
        FCB $00,$00,$03,$02,$03,$03,$03,$07,$0F,$0F,$07,$03,$02,$02,$02,$02
FINE_PATTERN_624:
        FCB $00,$00,$01,$01,$01,$01,$01,$03,$07,$07,$03,$01,$01,$01,$01,$01
FINE_PATTERN_627:
        FCB $00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$C0,$A0,$A0,$90,$90
FINE_PATTERN_629:
        FCB $00,$0C,$6E,$4C,$64,$7E,$64,$F4,$FC,$F8,$F0,$60,$50,$50,$48,$48
FINE_PATTERN_630:
        FCB $00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$70,$50,$50,$90,$08
FINE_PATTERN_631:
        FCB $00,$03,$1B,$13,$19,$1F,$19,$3D,$7F,$7E,$3C,$38,$28,$28,$48,$04
FINE_PATTERN_633:
        FCB $00,$00,$06,$04,$06,$07,$06,$0F,$1F,$1F,$0F,$0E,$0A,$0A,$12,$01
FINE_PATTERN_635:
        FCB $00,$00,$03,$02,$03,$03,$03,$07,$0F,$0F,$07,$07,$05,$05,$09
FINE_PATTERN_637:
        FCB $00,$00,$01,$01,$01,$01,$01,$03,$07,$07,$03,$03,$02,$02,$04
FINE_PATTERN_638:
        FCB $00,$30,$B8,$30,$90,$F8,$90,$D0,$F0,$E0,$C0,$80,$80,$80,$80,$40
FINE_PATTERN_640:
        FCB $00,$0C,$6E,$4C,$64,$7E,$64,$F4,$FC,$F8,$F0,$E0,$A0,$A0,$20,$10
FINE_PATTERN_641:
        FCB $00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30,$60,$30,$20,$30
FINE_PATTERN_642:
        FCB $00,$03,$1B,$13,$19,$1F,$19,$3D,$7F,$7E,$3C,$18,$30,$18,$10,$18
FINE_PATTERN_643:
        FCB $00,$01,$0D,$09,$0C,$0F,$0C,$1E,$3F,$3F,$1E,$0C,$18,$0C,$08
FINE_PATTERN_1244:
        FCB $0C
FINE_PATTERN_1243:
        FCB $1E
FINE_PATTERN_1242:
        FCB $1F
FINE_PATTERN_1240:
        FCB $1F
FINE_PATTERN_1238:
        FCB $0E,$00
FINE_PATTERN_1222:
        FCB $00
FINE_PATTERN_1220:
        FCB $00
FINE_PATTERN_1218:
        FCB $00,$00
FINE_PATTERN_1217:
        FCB $00
FINE_PATTERN_1216:
        FCB $00
FINE_PATTERN_1215:
        FCB $00
FINE_PATTERN_1214:
        FCB $00
FINE_PATTERN_1213:
        FCB $00
FINE_PATTERN_1212:
        FCB $00
FINE_PATTERN_1211:
        FCB $00
FINE_PATTERN_1210:
        FCB $00
FINE_PATTERN_1227:
        FCB $00
FINE_PATTERN_1226:
        FCB $00,$30,$78,$7C,$7C,$38
FINE_PATTERN_1160:
        FCB $00
FINE_PATTERN_1158:
        FCB $00
FINE_PATTERN_1193:
        FCB $00
FINE_PATTERN_1190:
        FCB $00
FINE_PATTERN_1188:
        FCB $00
FINE_PATTERN_1186:
        FCB $00
FINE_PATTERN_1184:
        FCB $00
FINE_PATTERN_1182:
        FCB $00
FINE_PATTERN_1180:
        FCB $00
FINE_PATTERN_1178:
        FCB $00,$0C,$6E,$CC,$E4,$FE,$E4,$F4,$FC,$F8,$F0,$20
FINE_PATTERN_1149:
        FCB $00
FINE_PATTERN_1147:
        FCB $00
FINE_PATTERN_1145:
        FCB $00
FINE_PATTERN_1143:
        FCB $00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$40
FINE_PATTERN_1151:
        FCB $00,$00,$00,$00,$00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$40
FINE_PATTERN_644:
        FCB $00,$00,$06,$04,$06,$07,$06,$0F,$1F,$1F,$0F,$06,$0C,$06,$04,$06
FINE_PATTERN_645:
        FCB $00,$00,$03,$02,$03,$03,$03,$07,$0F,$0F,$07,$03,$06,$03,$02,$03
FINE_PATTERN_646:
        FCB $00,$00,$01,$01,$01,$01,$01,$03,$07,$07,$03,$01,$03,$01,$01,$01
FINE_PATTERN_647:
        FCB $00,$30,$B8,$30,$90,$F8,$90,$D0,$F0,$E0,$C0,$80,$00,$80,$00,$80
FINE_PATTERN_649:
        FCB $00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$C0,$80,$C0,$80,$C0
FINE_PATTERN_650:
        FCB $00,$0C,$6E,$4C,$64,$7E,$64,$F4,$FC,$F8,$F0,$60,$C0,$60,$40,$60
FINE_PATTERN_651:
        FCB $00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$60,$70,$18,$40,$60
FINE_PATTERN_652:
        FCB $00,$03,$1B,$13,$19,$1F,$19,$3D,$7F,$7E,$3C,$30,$38,$0C,$20,$30
FINE_PATTERN_653:
        FCB $00,$01,$0D,$09,$0C,$0F,$0C,$1E,$3F,$3F,$1E,$18,$1C,$06,$10,$18
FINE_PATTERN_654:
        FCB $00,$00,$06,$04,$06,$07,$06,$0F,$1F,$1F,$0F,$0C,$0E,$03,$08,$0C
FINE_PATTERN_655:
        FCB $00,$00,$03,$02,$03,$03,$03,$07,$0F,$0F,$07,$06,$07,$01,$04,$06
FINE_PATTERN_656:
        FCB $00,$60,$70,$60,$20,$F0,$20,$A0,$E0,$C0,$80,$00,$00,$80
FINE_PATTERN_1162:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$6E,$CC,$E4,$FE
FINE_PATTERN_658:
        FCB $00,$30,$B8,$30,$90,$F8,$90,$D0,$F0,$E0,$C0,$00,$80,$C0
FINE_PATTERN_1165:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$6E,$CC,$E4
FINE_PATTERN_660:
        FCB $00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$80,$C0,$60,$00,$80
FINE_PATTERN_661:
        FCB $00,$0C,$6E,$4C,$64,$7E,$64,$F4,$FC,$F8,$F0,$C0,$E0,$30,$80,$C0
FINE_PATTERN_1168:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$6E,$CC
FINE_PATTERN_1195:
        FCB $00,$00,$00,$00,$0C,$6E,$4C,$68,$7F,$34,$7A,$FC,$7C,$28,$24,$12
FINE_PATTERN_1196:
        FCB $00,$00,$00,$00,$06,$37,$26,$34,$3F,$1A,$3D,$7E,$3E,$14,$12,$09
FINE_PATTERN_1199:
        FCB $00,$00,$00,$00,$00,$80,$00,$00,$C0,$00,$80
FINE_PATTERN_1201:
        FCB $00,$00,$00,$00,$80,$C0,$80,$00,$E0,$80,$40,$80,$80,$00,$80,$40
FINE_PATTERN_1202:
        FCB $00,$00,$00,$00,$00,$06,$04,$06,$07,$03,$07,$0F,$07,$02,$02,$01
FINE_PATTERN_1203:
        FCB $00,$00,$00,$00,$C0,$E0,$C0,$80,$F0,$40,$A0,$C0,$C0,$80,$40,$20
FINE_PATTERN_1204:
        FCB $00,$00,$00,$00,$00,$03,$02,$03,$03,$01,$03,$07,$03,$01,$01
FINE_PATTERN_1206:
        FCB $00,$00,$00,$00,$00,$01,$01,$01,$01,$00,$01,$03,$01
FINE_PATTERN_1208:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
FINE_PATTERN_1209:
        FCB $00,$00,$00,$00,$18,$DC,$98,$D0,$FE,$68,$F4,$F8,$F8,$50,$48,$24
FINE_PATTERN_1228:
        FCB $00
FINE_PATTERN_1246:
        FCB $00
FINE_PATTERN_1245:
        FCB $00,$0C,$1E,$1F,$1F,$0E
FINE_PATTERN_1235:
        FCB $00
FINE_PATTERN_1234:
        FCB $00
FINE_PATTERN_1233:
        FCB $00
FINE_PATTERN_1232:
        FCB $00
FINE_PATTERN_1231:
        FCB $00
FINE_PATTERN_1230:
        FCB $00
FINE_PATTERN_1229:
        FCB $00,$00,$00,$00,$0C,$1E,$1F,$1F,$0E
FINE_PATTERN_1236:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$1E,$1F,$1F,$0E
FINE_PATTERN_1237:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$1E,$1F,$1F
FINE_PATTERN_1239:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$1E,$1F
FINE_PATTERN_1241:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$1E
FINE_PATTERN_1247:
        FCB $00
FINE_PATTERN_1270:
        FCB $00
FINE_PATTERN_1268:
        FCB $00,$03,$07,$07,$07,$03
FINE_PATTERN_1260:
        FCB $00
FINE_PATTERN_1258:
        FCB $00
FINE_PATTERN_1256:
        FCB $00
FINE_PATTERN_1254:
        FCB $00
FINE_PATTERN_1253:
        FCB $00
FINE_PATTERN_1251:
        FCB $00
FINE_PATTERN_1249:
        FCB $00,$00,$00,$00,$03,$07,$07,$07,$03
FINE_PATTERN_1262:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$07,$07,$03
FINE_PATTERN_1263:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$07,$07
FINE_PATTERN_1264:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$07,$07
FINE_PATTERN_1272:
        FCB $00
FINE_PATTERN_1300:
        FCB $00
FINE_PATTERN_1298:
        FCB $00,$00,$01,$01,$01
FINE_PATTERN_1286:
        FCB $00
FINE_PATTERN_1284:
        FCB $00
FINE_PATTERN_1282:
        FCB $00
FINE_PATTERN_1280:
        FCB $00
FINE_PATTERN_1278:
        FCB $00
FINE_PATTERN_1276:
        FCB $00
FINE_PATTERN_1274:
        FCB $00,$00,$00,$00,$00,$01,$01,$01
FINE_PATTERN_1288:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$01,$01
FINE_PATTERN_1302:
        FCB $00,$00,$00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30,$28,$28
FINE_PATTERN_1303:
        FCB $00,$00,$00,$00,$00,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30
FINE_LIST_0:
        FCB $21
        FDB FINE_PATTERN_0
        FCB $FF
FINE_LIST_1:
        FCB $21
        FDB FINE_PATTERN_1
        FCB $22
        FDB FINE_PATTERN_2
        FCB $FF
FINE_LIST_2:
        FCB $21
        FDB FINE_PATTERN_3
        FCB $22
        FDB FINE_PATTERN_4
        FCB $FF
FINE_LIST_3:
        FCB $21
        FDB FINE_PATTERN_5
        FCB $22
        FDB FINE_PATTERN_6
        FCB $FF
FINE_LIST_4:
        FCB $21
        FDB FINE_PATTERN_7
        FCB $22
        FDB FINE_PATTERN_8
        FCB $FF
FINE_LIST_5:
        FCB $21
        FDB FINE_PATTERN_9
        FCB $22
        FDB FINE_PATTERN_10
        FCB $FF
FINE_LIST_6:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_11
        FCB $FF
FINE_LIST_7:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_13
        FCB $FF
FINE_LIST_8:
        FCB $21
        FDB FINE_PATTERN_14
        FCB $FF
FINE_LIST_9:
        FCB $21
        FDB FINE_PATTERN_15
        FCB $22
        FDB FINE_PATTERN_16
        FCB $FF
FINE_LIST_10:
        FCB $21
        FDB FINE_PATTERN_17
        FCB $22
        FDB FINE_PATTERN_18
        FCB $FF
FINE_LIST_11:
        FCB $21
        FDB FINE_PATTERN_19
        FCB $22
        FDB FINE_PATTERN_20
        FCB $FF
FINE_LIST_12:
        FCB $21
        FDB FINE_PATTERN_21
        FCB $22
        FDB FINE_PATTERN_22
        FCB $FF
FINE_LIST_13:
        FCB $21
        FDB FINE_PATTERN_23
        FCB $22
        FDB FINE_PATTERN_24
        FCB $FF
FINE_LIST_14:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_25
        FCB $FF
FINE_LIST_15:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_26
        FCB $FF
FINE_LIST_16:
        FCB $21
        FDB FINE_PATTERN_27
        FCB $FF
FINE_LIST_17:
        FCB $21
        FDB FINE_PATTERN_28
        FCB $22
        FDB FINE_PATTERN_2
        FCB $FF
FINE_LIST_18:
        FCB $21
        FDB FINE_PATTERN_29
        FCB $22
        FDB FINE_PATTERN_30
        FCB $FF
FINE_LIST_19:
        FCB $21
        FDB FINE_PATTERN_31
        FCB $22
        FDB FINE_PATTERN_32
        FCB $FF
FINE_LIST_20:
        FCB $21
        FCB $00
        FCB $C7
        FCB $22
        FDB FINE_PATTERN_33
        FCB $FF
FINE_LIST_21:
        FCB $21
        FDB FINE_PATTERN_23
        FCB $22
        FDB FINE_PATTERN_34
        FCB $FF
FINE_LIST_22:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_35
        FCB $FF
FINE_LIST_23:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_36
        FCB $FF
FINE_LIST_24:
        FCB $21
        FDB FINE_PATTERN_37
        FCB $FF
FINE_LIST_25:
        FCB $21
        FDB FINE_PATTERN_38
        FCB $22
        FDB FINE_PATTERN_2
        FCB $FF
FINE_LIST_26:
        FCB $21
        FDB FINE_PATTERN_39
        FCB $22
        FDB FINE_PATTERN_40
        FCB $FF
FINE_LIST_27:
        FCB $21
        FDB FINE_PATTERN_41
        FCB $22
        FDB FINE_PATTERN_42
        FCB $FF
FINE_LIST_28:
        FCB $21
        FDB FINE_PATTERN_43
        FCB $22
        FDB FINE_PATTERN_44
        FCB $FF
FINE_LIST_29:
        FCB $21
        FDB FINE_PATTERN_23
        FCB $22
        FDB FINE_PATTERN_45
        FCB $FF
FINE_LIST_30:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_46
        FCB $FF
FINE_LIST_31:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_47
        FCB $FF
FINE_LIST_32:
        FCB $01
        FDB FINE_PATTERN_48
        FCB $21
        FDB FINE_PATTERN_49
        FCB $FF
FINE_LIST_33:
        FCB $01
        FDB FINE_PATTERN_50
        FCB $21
        FDB FINE_PATTERN_51
        FCB $FF
FINE_LIST_34:
        FCB $01
        FDB FINE_PATTERN_52
        FCB $21
        FDB FINE_PATTERN_53
        FCB $FF
FINE_LIST_35:
        FCB $01
        FDB FINE_PATTERN_54
        FCB $21
        FDB FINE_PATTERN_55
        FCB $FF
FINE_LIST_36:
        FCB $01
        FDB FINE_PATTERN_56
        FCB $21
        FDB FINE_PATTERN_57
        FCB $FF
FINE_LIST_37:
        FCB $01
        FDB FINE_PATTERN_58
        FCB $21
        FDB FINE_PATTERN_59
        FCB $FF
FINE_LIST_38:
        FCB $01
        FCB $00
        FCB $C0
        FCB $21
        FDB FINE_PATTERN_60
        FCB $FF
FINE_LIST_39:
        FCB $21
        FDB FINE_PATTERN_61
        FCB $FF
FINE_LIST_40:
        FCB $21
        FDB FINE_PATTERN_62
        FCB $FF
FINE_LIST_41:
        FCB $21
        FDB FINE_PATTERN_63
        FCB $FF
FINE_LIST_42:
        FCB $21
        FDB FINE_PATTERN_64
        FCB $FF
FINE_LIST_43:
        FCB $21
        FDB FINE_PATTERN_65
        FCB $41
        FDB FINE_PATTERN_66
        FCB $FF
FINE_LIST_44:
        FCB $21
        FDB FINE_PATTERN_67
        FCB $41
        FDB FINE_PATTERN_68
        FCB $FF
FINE_LIST_45:
        FCB $21
        FDB FINE_PATTERN_69
        FCB $41
        FDB FINE_PATTERN_70
        FCB $FF
FINE_LIST_46:
        FCB $21
        FDB FINE_PATTERN_71
        FCB $41
        FDB FINE_PATTERN_72
        FCB $FF
FINE_LIST_47:
        FCB $21
        FDB FINE_PATTERN_73
        FCB $41
        FDB FINE_PATTERN_74
        FCB $FF
FINE_LIST_48:
        FCB $01
        FDB FINE_PATTERN_75
        FCB $21
        FDB FINE_PATTERN_76
        FCB $22
        FDB FINE_PATTERN_77
        FCB $FF
FINE_LIST_49:
        FCB $01
        FDB FINE_PATTERN_78
        FCB $21
        FDB FINE_PATTERN_79
        FCB $22
        FDB FINE_PATTERN_80
        FCB $FF
FINE_LIST_50:
        FCB $01
        FDB FINE_PATTERN_81
        FCB $21
        FDB FINE_PATTERN_82
        FCB $22
        FDB FINE_PATTERN_83
        FCB $FF
FINE_LIST_51:
        FCB $01
        FDB FINE_PATTERN_84
        FCB $21
        FDB FINE_PATTERN_85
        FCB $22
        FDB FINE_PATTERN_86
        FCB $FF
FINE_LIST_52:
        FCB $01
        FDB FINE_PATTERN_87
        FCB $21
        FDB FINE_PATTERN_88
        FCB $22
        FDB FINE_PATTERN_89
        FCB $FF
FINE_LIST_53:
        FCB $01
        FDB FINE_PATTERN_90
        FCB $21
        FDB FINE_PATTERN_91
        FCB $22
        FDB FINE_PATTERN_92
        FCB $FF
FINE_LIST_54:
        FCB $01
        FDB FINE_PATTERN_93
        FCB $21
        FDB FINE_PATTERN_94
        FCB $22
        FDB FINE_PATTERN_95
        FCB $FF
FINE_LIST_55:
        FCB $21
        FDB FINE_PATTERN_96
        FCB $22
        FDB FINE_PATTERN_97
        FCB $FF
FINE_LIST_56:
        FCB $21
        FDB FINE_PATTERN_98
        FCB $22
        FDB FINE_PATTERN_2
        FCB $FF
FINE_LIST_57:
        FCB $21
        FDB FINE_PATTERN_99
        FCB $22
        FDB FINE_PATTERN_100
        FCB $FF
FINE_LIST_58:
        FCB $21
        FDB FINE_PATTERN_101
        FCB $22
        FDB FINE_PATTERN_102
        FCB $FF
FINE_LIST_59:
        FCB $21
        FDB FINE_PATTERN_103
        FCB $22
        FDB FINE_PATTERN_104
        FCB $41
        FCB $00
        FCB $BD
        FCB $FF
FINE_LIST_60:
        FCB $21
        FDB FINE_PATTERN_105
        FCB $22
        FDB FINE_PATTERN_106
        FCB $41
        FDB FINE_PATTERN_107
        FCB $FF
FINE_LIST_61:
        FCB $21
        FDB FINE_PATTERN_108
        FCB $22
        FDB FINE_PATTERN_109
        FCB $41
        FDB $6EC8
        FCB $FF
FINE_LIST_62:
        FCB $21
        FDB FINE_PATTERN_110
        FCB $22
        FDB FINE_PATTERN_111
        FCB $41
        FDB FINE_PATTERN_112
        FCB $FF
FINE_LIST_63:
        FCB $21
        FDB FINE_PATTERN_113
        FCB $22
        FCB $00
        FCB $BF
        FCB $41
        FDB FINE_PATTERN_114
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_64:
        FCB $01
        FDB FINE_PATTERN_115
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_114
        FCB $22
        FDB FINE_PATTERN_116
        FCB $FF
FINE_LIST_65:
        FCB $01
        FDB FINE_PATTERN_117
        FCB $21
        FDB FINE_PATTERN_118
        FCB $22
        FDB FINE_PATTERN_119
        FCB $FF
FINE_LIST_66:
        FCB $01
        FDB FINE_PATTERN_120
        FCB $21
        FDB FINE_PATTERN_121
        FCB $22
        FDB FINE_PATTERN_122
        FCB $FF
FINE_LIST_67:
        FCB $01
        FDB FINE_PATTERN_123
        FCB $21
        FDB FINE_PATTERN_124
        FCB $22
        FDB FINE_PATTERN_125
        FCB $FF
FINE_LIST_68:
        FCB $01
        FDB $6EDC
        FCB $21
        FDB FINE_PATTERN_126
        FCB $22
        FDB FINE_PATTERN_127
        FCB $FF
FINE_LIST_69:
        FCB $01
        FDB FINE_PATTERN_128
        FCB $21
        FDB FINE_PATTERN_129
        FCB $22
        FDB FINE_PATTERN_130
        FCB $FF
FINE_LIST_70:
        FCB $01
        FCB $00
        FCB $C5
        FCB $21
        FDB FINE_PATTERN_131
        FCB $22
        FDB FINE_PATTERN_132
        FCB $FF
FINE_LIST_71:
        FCB $21
        FDB FINE_PATTERN_133
        FCB $22
        FDB FINE_PATTERN_134
        FCB $FF
FINE_LIST_72:
        FCB $21
        FDB FINE_PATTERN_135
        FCB $22
        FDB FINE_PATTERN_136
        FCB $FF
FINE_LIST_73:
        FCB $21
        FDB FINE_PATTERN_137
        FCB $22
        FDB FINE_PATTERN_138
        FCB $FF
FINE_LIST_74:
        FCB $21
        FDB FINE_PATTERN_139
        FCB $22
        FDB FINE_PATTERN_140
        FCB $FF
FINE_LIST_75:
        FCB $21
        FDB FINE_PATTERN_141
        FCB $22
        FDB FINE_PATTERN_142
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_76:
        FCB $21
        FDB FINE_PATTERN_143
        FCB $22
        FDB FINE_PATTERN_144
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_77
        FCB $FF
FINE_LIST_77:
        FCB $21
        FDB FINE_PATTERN_145
        FCB $22
        FDB FINE_PATTERN_146
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FCB $00
        FCB $C8
        FCB $FF
FINE_LIST_78:
        FCB $21
        FDB FINE_PATTERN_147
        FCB $22
        FDB FINE_PATTERN_148
        FCB $41
        FDB $6EC8
        FCB $42
        FDB FINE_PATTERN_149
        FCB $FF
FINE_LIST_79:
        FCB $21
        FDB FINE_PATTERN_150
        FCB $22
        FDB FINE_PATTERN_151
        FCB $41
        FDB FINE_PATTERN_112
        FCB $42
        FDB FINE_PATTERN_152
        FCB $FF
FINE_LIST_80:
        FCB $01
        FDB FINE_PATTERN_153
        FCB $02
        FDB FINE_PATTERN_154
        FCB $21
        FDB FINE_PATTERN_112
        FCB $22
        FDB FINE_PATTERN_155
        FCB $FF
FINE_LIST_81:
        FCB $01
        FDB FINE_PATTERN_156
        FCB $02
        FDB FINE_PATTERN_157
        FCB $21
        FDB FINE_PATTERN_158
        FCB $22
        FDB FINE_PATTERN_159
        FCB $FF
FINE_LIST_82:
        FCB $01
        FDB FINE_PATTERN_160
        FCB $02
        FDB FINE_PATTERN_161
        FCB $21
        FDB FINE_PATTERN_162
        FCB $22
        FDB FINE_PATTERN_163
        FCB $FF
FINE_LIST_83:
        FCB $01
        FDB FINE_PATTERN_164
        FCB $02
        FDB FINE_PATTERN_165
        FCB $21
        FDB FINE_PATTERN_166
        FCB $22
        FDB FINE_PATTERN_167
        FCB $FF
FINE_LIST_84:
        FCB $01
        FDB FINE_PATTERN_168
        FCB $02
        FDB FINE_PATTERN_111
        FCB $21
        FDB FINE_PATTERN_169
        FCB $22
        FDB FINE_PATTERN_170
        FCB $FF
FINE_LIST_85:
        FCB $01
        FDB FINE_PATTERN_171
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_172
        FCB $22
        FDB FINE_PATTERN_173
        FCB $FF
FINE_LIST_86:
        FCB $01
        FDB FINE_PATTERN_174
        FCB $21
        FDB FINE_PATTERN_175
        FCB $22
        FDB FINE_PATTERN_176
        FCB $FF
FINE_LIST_87:
        FCB $21
        FDB FINE_PATTERN_177
        FCB $22
        FDB FINE_PATTERN_178
        FCB $FF
FINE_LIST_88:
        FCB $21
        FDB FINE_PATTERN_179
        FCB $22
        FDB FINE_PATTERN_180
        FCB $FF
FINE_LIST_89:
        FCB $21
        FDB FINE_PATTERN_181
        FCB $22
        FDB FINE_PATTERN_182
        FCB $FF
FINE_LIST_90:
        FCB $21
        FDB FINE_PATTERN_183
        FCB $22
        FDB FINE_PATTERN_184
        FCB $FF
FINE_LIST_91:
        FCB $21
        FDB FINE_PATTERN_185
        FCB $22
        FDB FINE_PATTERN_186
        FCB $42
        FDB FINE_PATTERN_187
        FCB $FF
FINE_LIST_92:
        FCB $21
        FDB FINE_PATTERN_188
        FCB $22
        FDB FINE_PATTERN_189
        FCB $42
        FDB FINE_PATTERN_190
        FCB $FF
FINE_LIST_93:
        FCB $21
        FDB FINE_PATTERN_191
        FCB $22
        FDB FINE_PATTERN_192
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_193
        FCB $FF
FINE_LIST_94:
        FCB $21
        FDB FINE_PATTERN_194
        FCB $22
        FDB FINE_PATTERN_195
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FDB FINE_PATTERN_196
        FCB $FF
FINE_LIST_95:
        FCB $21
        FDB FINE_PATTERN_197
        FCB $22
        FDB FINE_PATTERN_198
        FCB $41
        FDB $6EC8
        FCB $42
        FDB FINE_PATTERN_199
        FCB $FF
FINE_LIST_96:
        FCB $01
        FDB FINE_PATTERN_200
        FCB $02
        FDB FINE_PATTERN_201
        FCB $21
        FDB $6EC8
        FCB $22
        FDB FINE_PATTERN_202
        FCB $FF
FINE_LIST_97:
        FCB $01
        FDB FINE_PATTERN_203
        FCB $02
        FDB FINE_PATTERN_204
        FCB $21
        FDB FINE_PATTERN_205
        FCB $22
        FDB FINE_PATTERN_206
        FCB $FF
FINE_LIST_98:
        FCB $01
        FDB FINE_PATTERN_207
        FCB $02
        FDB FINE_PATTERN_208
        FCB $21
        FDB $71CE
        FCB $22
        FDB FINE_PATTERN_209
        FCB $FF
FINE_LIST_99:
        FCB $01
        FDB FINE_PATTERN_210
        FCB $02
        FDB FINE_PATTERN_211
        FCB $21
        FDB FINE_PATTERN_212
        FCB $22
        FDB FINE_PATTERN_213
        FCB $FF
FINE_LIST_100:
        FCB $01
        FDB FINE_PATTERN_214
        FCB $02
        FDB FINE_PATTERN_215
        FCB $21
        FDB FINE_PATTERN_216
        FCB $22
        FDB FINE_PATTERN_217
        FCB $FF
FINE_LIST_101:
        FCB $01
        FDB FINE_PATTERN_218
        FCB $02
        FDB FINE_PATTERN_219
        FCB $21
        FDB FINE_PATTERN_220
        FCB $22
        FDB FINE_PATTERN_221
        FCB $FF
FINE_LIST_102:
        FCB $01
        FDB $6E6F
        FCB $21
        FDB FINE_PATTERN_222
        FCB $22
        FDB FINE_PATTERN_223
        FCB $FF
FINE_LIST_103:
        FCB $21
        FDB FINE_PATTERN_224
        FCB $22
        FDB FINE_PATTERN_225
        FCB $FF
FINE_LIST_104:
        FCB $21
        FCB $00
        FCB $C7
        FCB $22
        FDB $6F7F
        FCB $FF
FINE_LIST_105:
        FCB $21
        FDB FINE_PATTERN_226
        FCB $22
        FDB FINE_PATTERN_227
        FCB $FF
FINE_LIST_106:
        FCB $21
        FDB FINE_PATTERN_228
        FCB $22
        FDB FINE_PATTERN_229
        FCB $FF
FINE_LIST_107:
        FCB $21
        FDB FINE_PATTERN_230
        FCB $22
        FDB FINE_PATTERN_231
        FCB $42
        FDB FINE_PATTERN_232
        FCB $FF
FINE_LIST_108:
        FCB $21
        FDB FINE_PATTERN_233
        FCB $22
        FDB FINE_PATTERN_234
        FCB $42
        FDB FINE_PATTERN_235
        FCB $FF
FINE_LIST_109:
        FCB $21
        FDB FINE_PATTERN_236
        FCB $22
        FDB FINE_PATTERN_237
        FCB $42
        FDB FINE_PATTERN_238
        FCB $FF
FINE_LIST_110:
        FCB $21
        FDB FINE_PATTERN_239
        FCB $22
        FDB FINE_PATTERN_240
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_241
        FCB $FF
FINE_LIST_111:
        FCB $21
        FDB FINE_PATTERN_242
        FCB $22
        FDB FINE_PATTERN_243
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FDB FINE_PATTERN_244
        FCB $FF
FINE_LIST_112:
        FCB $01
        FDB FINE_PATTERN_245
        FCB $02
        FDB FINE_PATTERN_246
        FCB $21
        FDB FINE_PATTERN_107
        FCB $22
        FDB FINE_PATTERN_247
        FCB $FF
FINE_LIST_113:
        FCB $01
        FDB FINE_PATTERN_248
        FCB $02
        FDB FINE_PATTERN_249
        FCB $21
        FDB FINE_PATTERN_250
        FCB $22
        FDB FINE_PATTERN_251
        FCB $FF
FINE_LIST_114:
        FCB $01
        FDB FINE_PATTERN_252
        FCB $02
        FDB FINE_PATTERN_253
        FCB $21
        FDB FINE_PATTERN_254
        FCB $22
        FDB FINE_PATTERN_255
        FCB $FF
FINE_LIST_115:
        FCB $01
        FDB FINE_PATTERN_256
        FCB $02
        FDB FINE_PATTERN_257
        FCB $21
        FDB FINE_PATTERN_258
        FCB $22
        FDB FINE_PATTERN_259
        FCB $FF
FINE_LIST_116:
        FCB $01
        FDB FINE_PATTERN_260
        FCB $02
        FDB FINE_PATTERN_261
        FCB $21
        FDB FINE_PATTERN_262
        FCB $22
        FDB FINE_PATTERN_263
        FCB $FF
FINE_LIST_117:
        FCB $01
        FDB FINE_PATTERN_264
        FCB $02
        FCB $00
        FCB $C0
        FCB $21
        FDB FINE_PATTERN_265
        FCB $22
        FDB FINE_PATTERN_266
        FCB $FF
FINE_LIST_118:
        FCB $01
        FDB FINE_PATTERN_267
        FCB $21
        FDB FINE_PATTERN_268
        FCB $22
        FDB FINE_PATTERN_269
        FCB $FF
FINE_LIST_119:
        FCB $21
        FDB FINE_PATTERN_270
        FCB $22
        FDB FINE_PATTERN_271
        FCB $FF
FINE_LIST_120:
        FCB $21
        FDB FINE_PATTERN_23
        FCB $22
        FDB FINE_PATTERN_272
        FCB $FF
FINE_LIST_121:
        FCB $21
        FDB FINE_PATTERN_273
        FCB $22
        FDB FINE_PATTERN_274
        FCB $FF
FINE_LIST_122:
        FCB $21
        FDB FINE_PATTERN_275
        FCB $22
        FDB FINE_PATTERN_276
        FCB $FF
FINE_LIST_123:
        FCB $21
        FDB FINE_PATTERN_277
        FCB $22
        FDB FINE_PATTERN_278
        FCB $42
        FDB FINE_PATTERN_279
        FCB $FF
FINE_LIST_124:
        FCB $21
        FDB FINE_PATTERN_280
        FCB $22
        FDB FINE_PATTERN_281
        FCB $42
        FDB FINE_PATTERN_282
        FCB $FF
FINE_LIST_125:
        FCB $21
        FDB FINE_PATTERN_283
        FCB $22
        FDB FINE_PATTERN_284
        FCB $42
        FDB FINE_PATTERN_285
        FCB $FF
FINE_LIST_126:
        FCB $21
        FDB FINE_PATTERN_286
        FCB $22
        FDB FINE_PATTERN_287
        FCB $42
        FDB FINE_PATTERN_288
        FCB $FF
FINE_LIST_127:
        FCB $21
        FDB FINE_PATTERN_289
        FCB $22
        FDB FINE_PATTERN_290
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_291
        FCB $FF
FINE_LIST_128:
        FCB $01
        FDB FINE_PATTERN_292
        FCB $02
        FDB FINE_PATTERN_293
        FCB $21
        FCB $00
        FCB $BD
        FCB $22
        FDB FINE_PATTERN_294
        FCB $FF
FINE_LIST_129:
        FCB $01
        FDB FINE_PATTERN_295
        FCB $02
        FDB FINE_PATTERN_296
        FCB $21
        FDB FINE_PATTERN_297
        FCB $22
        FDB FINE_PATTERN_298
        FCB $FF
FINE_LIST_130:
        FCB $01
        FDB FINE_PATTERN_299
        FCB $02
        FDB FINE_PATTERN_300
        FCB $21
        FDB FINE_PATTERN_301
        FCB $22
        FDB FINE_PATTERN_302
        FCB $FF
FINE_LIST_131:
        FCB $01
        FDB FINE_PATTERN_303
        FCB $02
        FDB FINE_PATTERN_304
        FCB $21
        FDB FINE_PATTERN_305
        FCB $22
        FDB FINE_PATTERN_306
        FCB $FF
FINE_LIST_132:
        FCB $01
        FDB FINE_PATTERN_307
        FCB $02
        FDB FINE_PATTERN_308
        FCB $21
        FDB FINE_PATTERN_309
        FCB $22
        FDB FINE_PATTERN_310
        FCB $FF
FINE_LIST_133:
        FCB $01
        FDB FINE_PATTERN_311
        FCB $02
        FDB FINE_PATTERN_312
        FCB $21
        FDB FINE_PATTERN_313
        FCB $22
        FDB FINE_PATTERN_314
        FCB $FF
FINE_LIST_134:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_315
        FCB $22
        FDB FINE_PATTERN_316
        FCB $FF
FINE_LIST_135:
        FCB $21
        FDB FINE_PATTERN_317
        FCB $22
        FDB FINE_PATTERN_318
        FCB $FF
FINE_LIST_136:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_319
        FCB $FF
FINE_LIST_137:
        FCB $21
        FDB FINE_PATTERN_320
        FCB $22
        FDB FINE_PATTERN_321
        FCB $FF
FINE_LIST_138:
        FCB $21
        FDB FINE_PATTERN_322
        FCB $22
        FDB FINE_PATTERN_323
        FCB $FF
FINE_LIST_139:
        FCB $21
        FDB FINE_PATTERN_324
        FCB $22
        FDB FINE_PATTERN_325
        FCB $42
        FDB FINE_PATTERN_326
        FCB $FF
FINE_LIST_140:
        FCB $21
        FDB FINE_PATTERN_327
        FCB $22
        FDB FINE_PATTERN_328
        FCB $42
        FDB FINE_PATTERN_329
        FCB $FF
FINE_LIST_141:
        FCB $21
        FDB FINE_PATTERN_330
        FCB $22
        FDB FINE_PATTERN_331
        FCB $42
        FDB FINE_PATTERN_332
        FCB $FF
FINE_LIST_142:
        FCB $21
        FDB FINE_PATTERN_333
        FCB $22
        FDB FINE_PATTERN_334
        FCB $42
        FDB FINE_PATTERN_335
        FCB $FF
FINE_LIST_143:
        FCB $21
        FDB FINE_PATTERN_336
        FCB $22
        FDB FINE_PATTERN_337
        FCB $42
        FDB FINE_PATTERN_338
        FCB $FF
FINE_LIST_144:
        FCB $01
        FDB FINE_PATTERN_339
        FCB $02
        FDB FINE_PATTERN_340
        FCB $22
        FDB FINE_PATTERN_341
        FCB $FF
FINE_LIST_145:
        FCB $01
        FDB FINE_PATTERN_342
        FCB $02
        FDB FINE_PATTERN_343
        FCB $22
        FDB FINE_PATTERN_344
        FCB $FF
FINE_LIST_146:
        FCB $01
        FDB FINE_PATTERN_345
        FCB $02
        FDB FINE_PATTERN_346
        FCB $22
        FDB FINE_PATTERN_347
        FCB $FF
FINE_LIST_147:
        FCB $01
        FDB FINE_PATTERN_348
        FCB $02
        FDB FINE_PATTERN_349
        FCB $21
        FCB $00
        FCB $BD
        FCB $22
        FDB FINE_PATTERN_350
        FCB $FF
FINE_LIST_148:
        FCB $01
        FDB FINE_PATTERN_351
        FCB $02
        FDB FINE_PATTERN_352
        FCB $21
        FDB FINE_PATTERN_353
        FCB $22
        FDB FINE_PATTERN_354
        FCB $FF
FINE_LIST_149:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FDB FINE_PATTERN_355
        FCB $21
        FDB FINE_PATTERN_356
        FCB $22
        FDB FINE_PATTERN_357
        FCB $FF
FINE_LIST_150:
        FCB $02
        FDB FINE_PATTERN_219
        FCB $21
        FDB FINE_PATTERN_358
        FCB $22
        FDB FINE_PATTERN_359
        FCB $FF
FINE_LIST_151:
        FCB $21
        FDB FINE_PATTERN_360
        FCB $22
        FDB FINE_PATTERN_361
        FCB $FF
FINE_LIST_152:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_362
        FCB $FF
FINE_LIST_153:
        FCB $21
        FDB FINE_PATTERN_363
        FCB $22
        FDB FINE_PATTERN_364
        FCB $FF
FINE_LIST_154:
        FCB $21
        FDB FINE_PATTERN_365
        FCB $22
        FDB FINE_PATTERN_366
        FCB $FF
FINE_LIST_155:
        FCB $21
        FDB FINE_PATTERN_367
        FCB $22
        FDB FINE_PATTERN_368
        FCB $42
        FDB FINE_PATTERN_369
        FCB $FF
FINE_LIST_156:
        FCB $21
        FDB FINE_PATTERN_370
        FCB $22
        FDB FINE_PATTERN_371
        FCB $42
        FDB FINE_PATTERN_372
        FCB $FF
FINE_LIST_157:
        FCB $21
        FDB FINE_PATTERN_373
        FCB $22
        FDB FINE_PATTERN_374
        FCB $42
        FDB FINE_PATTERN_375
        FCB $FF
FINE_LIST_158:
        FCB $21
        FDB FINE_PATTERN_376
        FCB $22
        FDB FINE_PATTERN_377
        FCB $42
        FDB FINE_PATTERN_378
        FCB $FF
FINE_LIST_159:
        FCB $21
        FDB FINE_PATTERN_379
        FCB $22
        FDB FINE_PATTERN_380
        FCB $42
        FDB FINE_PATTERN_381
        FCB $FF
FINE_LIST_160:
        FCB $01
        FDB FINE_PATTERN_382
        FCB $21
        FDB FINE_PATTERN_383
        FCB $FF
FINE_LIST_161:
        FCB $01
        FDB FINE_PATTERN_384
        FCB $21
        FDB FINE_PATTERN_385
        FCB $FF
FINE_LIST_162:
        FCB $01
        FDB FINE_PATTERN_386
        FCB $21
        FDB FINE_PATTERN_387
        FCB $FF
FINE_LIST_163:
        FCB $01
        FDB FINE_PATTERN_388
        FCB $21
        FDB FINE_PATTERN_389
        FCB $FF
FINE_LIST_164:
        FCB $01
        FDB FINE_PATTERN_390
        FCB $21
        FDB $711D
        FCB $FF
FINE_LIST_165:
        FCB $01
        FDB FINE_PATTERN_391
        FCB $21
        FDB FINE_PATTERN_392
        FCB $FF
FINE_LIST_166:
        FCB $01
        FCB $00
        FCB $C0
        FCB $21
        FDB FINE_PATTERN_393
        FCB $FF
FINE_LIST_167:
        FCB $21
        FDB FINE_PATTERN_394
        FCB $FF
FINE_LIST_168:
        FCB $21
        FDB FINE_PATTERN_395
        FCB $FF
FINE_LIST_169:
        FCB $21
        FDB FINE_PATTERN_396
        FCB $FF
FINE_LIST_170:
        FCB $21
        FDB FINE_PATTERN_397
        FCB $FF
FINE_LIST_171:
        FCB $21
        FDB FINE_PATTERN_398
        FCB $FF
FINE_LIST_172:
        FCB $21
        FDB FINE_PATTERN_399
        FCB $FF
FINE_LIST_173:
        FCB $21
        FDB FINE_PATTERN_400
        FCB $41
        FDB FINE_PATTERN_326
        FCB $FF
FINE_LIST_174:
        FCB $21
        FDB FINE_PATTERN_401
        FCB $41
        FDB FINE_PATTERN_402
        FCB $FF
FINE_LIST_175:
        FCB $21
        FDB FINE_PATTERN_403
        FCB $41
        FDB FINE_PATTERN_404
        FCB $FF
FINE_LIST_176:
        FCB $01
        FDB FINE_PATTERN_405
        FCB $02
        FDB FINE_PATTERN_406
        FCB $21
        FDB FINE_PATTERN_407
        FCB $22
        FDB FINE_PATTERN_77
        FCB $FF
FINE_LIST_177:
        FCB $01
        FDB FINE_PATTERN_408
        FCB $02
        FDB FINE_PATTERN_157
        FCB $21
        FDB FINE_PATTERN_409
        FCB $22
        FDB FINE_PATTERN_80
        FCB $FF
FINE_LIST_178:
        FCB $01
        FDB FINE_PATTERN_410
        FCB $02
        FDB FINE_PATTERN_161
        FCB $21
        FDB FINE_PATTERN_411
        FCB $22
        FDB FINE_PATTERN_412
        FCB $FF
FINE_LIST_179:
        FCB $01
        FDB FINE_PATTERN_413
        FCB $02
        FDB FINE_PATTERN_165
        FCB $21
        FDB FINE_PATTERN_414
        FCB $22
        FDB FINE_PATTERN_415
        FCB $FF
FINE_LIST_180:
        FCB $01
        FDB FINE_PATTERN_416
        FCB $02
        FDB FINE_PATTERN_111
        FCB $21
        FDB FINE_PATTERN_417
        FCB $22
        FDB FINE_PATTERN_418
        FCB $FF
FINE_LIST_181:
        FCB $01
        FDB FINE_PATTERN_90
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_419
        FCB $22
        FDB FINE_PATTERN_420
        FCB $FF
FINE_LIST_182:
        FCB $01
        FDB FINE_PATTERN_93
        FCB $21
        FDB FINE_PATTERN_421
        FCB $22
        FDB FINE_PATTERN_422
        FCB $FF
FINE_LIST_183:
        FCB $21
        FDB FINE_PATTERN_423
        FCB $22
        FDB FINE_PATTERN_424
        FCB $FF
FINE_LIST_184:
        FCB $21
        FDB FINE_PATTERN_425
        FCB $22
        FDB FINE_PATTERN_426
        FCB $FF
FINE_LIST_185:
        FCB $21
        FDB FINE_PATTERN_427
        FCB $22
        FDB FINE_PATTERN_428
        FCB $FF
FINE_LIST_186:
        FCB $21
        FDB FINE_PATTERN_429
        FCB $22
        FDB FINE_PATTERN_430
        FCB $FF
FINE_LIST_187:
        FCB $21
        FDB FINE_PATTERN_431
        FCB $22
        FDB FINE_PATTERN_432
        FCB $FF
FINE_LIST_188:
        FCB $21
        FDB FINE_PATTERN_433
        FCB $22
        FDB FINE_PATTERN_434
        FCB $FF
FINE_LIST_189:
        FCB $21
        FDB FINE_PATTERN_435
        FCB $22
        FDB FINE_PATTERN_436
        FCB $41
        FDB FINE_PATTERN_369
        FCB $FF
FINE_LIST_190:
        FCB $21
        FDB FINE_PATTERN_437
        FCB $22
        FDB FINE_PATTERN_438
        FCB $41
        FDB FINE_PATTERN_439
        FCB $FF
FINE_LIST_191:
        FCB $21
        FDB FINE_PATTERN_440
        FCB $22
        FDB FINE_PATTERN_441
        FCB $41
        FDB FINE_PATTERN_442
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_192:
        FCB $01
        FDB FINE_PATTERN_115
        FCB $02
        FDB FINE_PATTERN_443
        FCB $21
        FDB FINE_PATTERN_444
        FCB $22
        FDB FINE_PATTERN_445
        FCB $FF
FINE_LIST_193:
        FCB $01
        FDB FINE_PATTERN_117
        FCB $02
        FDB FINE_PATTERN_446
        FCB $21
        FDB FINE_PATTERN_447
        FCB $22
        FDB FINE_PATTERN_448
        FCB $FF
FINE_LIST_194:
        FCB $01
        FDB FINE_PATTERN_120
        FCB $02
        FDB FINE_PATTERN_449
        FCB $21
        FDB FINE_PATTERN_450
        FCB $22
        FDB FINE_PATTERN_451
        FCB $FF
FINE_LIST_195:
        FCB $01
        FDB FINE_PATTERN_123
        FCB $02
        FDB FINE_PATTERN_452
        FCB $21
        FDB FINE_PATTERN_453
        FCB $22
        FDB FINE_PATTERN_454
        FCB $FF
FINE_LIST_196:
        FCB $01
        FDB $6EDC
        FCB $02
        FDB FINE_PATTERN_455
        FCB $21
        FDB FINE_PATTERN_456
        FCB $22
        FDB FINE_PATTERN_457
        FCB $FF
FINE_LIST_197:
        FCB $01
        FDB FINE_PATTERN_128
        FCB $02
        FDB FINE_PATTERN_458
        FCB $21
        FDB FINE_PATTERN_459
        FCB $22
        FDB FINE_PATTERN_460
        FCB $FF
FINE_LIST_198:
        FCB $01
        FCB $00
        FCB $C5
        FCB $21
        FDB FINE_PATTERN_461
        FCB $22
        FDB FINE_PATTERN_462
        FCB $FF
FINE_LIST_199:
        FCB $21
        FDB FINE_PATTERN_463
        FCB $22
        FDB FINE_PATTERN_464
        FCB $FF
FINE_LIST_200:
        FCB $21
        FDB FINE_PATTERN_465
        FCB $22
        FDB FINE_PATTERN_466
        FCB $FF
FINE_LIST_201:
        FCB $21
        FDB FINE_PATTERN_467
        FCB $22
        FDB FINE_PATTERN_468
        FCB $FF
FINE_LIST_202:
        FCB $21
        FDB FINE_PATTERN_469
        FCB $22
        FDB FINE_PATTERN_470
        FCB $FF
FINE_LIST_203:
        FCB $21
        FDB FINE_PATTERN_471
        FCB $22
        FDB FINE_PATTERN_472
        FCB $FF
FINE_LIST_204:
        FCB $21
        FDB FINE_PATTERN_473
        FCB $22
        FDB FINE_PATTERN_474
        FCB $FF
FINE_LIST_205:
        FCB $21
        FDB FINE_PATTERN_145
        FCB $22
        FDB FINE_PATTERN_475
        FCB $41
        FDB FINE_PATTERN_66
        FCB $FF
FINE_LIST_206:
        FCB $21
        FDB FINE_PATTERN_147
        FCB $22
        FDB FINE_PATTERN_476
        FCB $41
        FDB FINE_PATTERN_477
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_207:
        FCB $21
        FDB FINE_PATTERN_150
        FCB $22
        FDB FINE_PATTERN_478
        FCB $41
        FDB FINE_PATTERN_479
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_208:
        FCB $01
        FDB FINE_PATTERN_153
        FCB $02
        FDB FINE_PATTERN_481
        FCB $21
        FDB FINE_PATTERN_112
        FCB $22
        FDB FINE_PATTERN_482
        FCB $FF
FINE_LIST_209:
        FCB $01
        FDB FINE_PATTERN_156
        FCB $02
        FDB FINE_PATTERN_483
        FCB $21
        FDB FINE_PATTERN_158
        FCB $22
        FDB FINE_PATTERN_484
        FCB $FF
FINE_LIST_210:
        FCB $01
        FDB FINE_PATTERN_160
        FCB $02
        FDB FINE_PATTERN_485
        FCB $21
        FDB FINE_PATTERN_162
        FCB $22
        FDB FINE_PATTERN_486
        FCB $FF
FINE_LIST_211:
        FCB $01
        FDB FINE_PATTERN_164
        FCB $02
        FDB FINE_PATTERN_487
        FCB $21
        FDB FINE_PATTERN_166
        FCB $22
        FDB FINE_PATTERN_488
        FCB $FF
FINE_LIST_212:
        FCB $01
        FDB FINE_PATTERN_168
        FCB $02
        FDB FINE_PATTERN_489
        FCB $21
        FDB FINE_PATTERN_169
        FCB $22
        FDB FINE_PATTERN_490
        FCB $FF
FINE_LIST_213:
        FCB $01
        FDB FINE_PATTERN_171
        FCB $02
        FDB FINE_PATTERN_491
        FCB $21
        FDB FINE_PATTERN_172
        FCB $22
        FDB FINE_PATTERN_492
        FCB $FF
FINE_LIST_214:
        FCB $01
        FDB FINE_PATTERN_174
        FCB $21
        FDB FINE_PATTERN_175
        FCB $22
        FDB FINE_PATTERN_493
        FCB $FF
FINE_LIST_215:
        FCB $21
        FDB FINE_PATTERN_177
        FCB $22
        FDB FINE_PATTERN_494
        FCB $FF
FINE_LIST_216:
        FCB $21
        FDB FINE_PATTERN_179
        FCB $22
        FDB FINE_PATTERN_495
        FCB $FF
FINE_LIST_217:
        FCB $21
        FDB FINE_PATTERN_181
        FCB $22
        FDB FINE_PATTERN_496
        FCB $FF
FINE_LIST_218:
        FCB $21
        FDB FINE_PATTERN_183
        FCB $22
        FDB FINE_PATTERN_497
        FCB $FF
FINE_LIST_219:
        FCB $21
        FDB FINE_PATTERN_185
        FCB $22
        FDB FINE_PATTERN_498
        FCB $FF
FINE_LIST_220:
        FCB $21
        FDB FINE_PATTERN_188
        FCB $22
        FDB FINE_PATTERN_499
        FCB $FF
FINE_LIST_221:
        FCB $21
        FDB FINE_PATTERN_191
        FCB $22
        FDB FINE_PATTERN_500
        FCB $41
        FCB $00
        FCB $BD
        FCB $FF
FINE_LIST_222:
        FCB $21
        FDB FINE_PATTERN_194
        FCB $22
        FDB FINE_PATTERN_501
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FDB FINE_PATTERN_502
        FCB $FF
FINE_LIST_223:
        FCB $21
        FDB FINE_PATTERN_197
        FCB $22
        FDB FINE_PATTERN_503
        FCB $41
        FDB $6EC8
        FCB $42
        FDB FINE_PATTERN_504
        FCB $FF
FINE_LIST_224:
        FCB $01
        FDB FINE_PATTERN_200
        FCB $02
        FDB FINE_PATTERN_505
        FCB $21
        FDB $6EC8
        FCB $22
        FDB FINE_PATTERN_506
        FCB $FF
FINE_LIST_225:
        FCB $01
        FDB FINE_PATTERN_203
        FCB $02
        FDB FINE_PATTERN_507
        FCB $21
        FDB FINE_PATTERN_205
        FCB $22
        FDB FINE_PATTERN_508
        FCB $FF
FINE_LIST_226:
        FCB $01
        FDB FINE_PATTERN_207
        FCB $02
        FDB FINE_PATTERN_509
        FCB $21
        FDB $71CE
        FCB $22
        FDB FINE_PATTERN_510
        FCB $FF
FINE_LIST_227:
        FCB $01
        FDB FINE_PATTERN_210
        FCB $02
        FDB FINE_PATTERN_511
        FCB $21
        FDB FINE_PATTERN_212
        FCB $22
        FDB FINE_PATTERN_512
        FCB $FF
FINE_LIST_228:
        FCB $01
        FDB FINE_PATTERN_214
        FCB $02
        FDB FINE_PATTERN_513
        FCB $21
        FDB FINE_PATTERN_216
        FCB $22
        FDB FINE_PATTERN_514
        FCB $FF
FINE_LIST_229:
        FCB $01
        FDB FINE_PATTERN_218
        FCB $02
        FDB FINE_PATTERN_515
        FCB $21
        FDB FINE_PATTERN_220
        FCB $22
        FDB FINE_PATTERN_516
        FCB $FF
FINE_LIST_230:
        FCB $01
        FDB $6E6F
        FCB $21
        FDB FINE_PATTERN_222
        FCB $22
        FDB FINE_PATTERN_517
        FCB $FF
FINE_LIST_231:
        FCB $21
        FDB FINE_PATTERN_224
        FCB $22
        FDB FINE_PATTERN_518
        FCB $FF
FINE_LIST_232:
        FCB $21
        FCB $00
        FCB $C7
        FCB $22
        FDB FINE_PATTERN_519
        FCB $FF
FINE_LIST_233:
        FCB $21
        FDB FINE_PATTERN_226
        FCB $22
        FDB FINE_PATTERN_520
        FCB $FF
FINE_LIST_234:
        FCB $21
        FDB FINE_PATTERN_228
        FCB $22
        FDB FINE_PATTERN_521
        FCB $FF
FINE_LIST_235:
        FCB $21
        FDB FINE_PATTERN_230
        FCB $22
        FDB FINE_PATTERN_522
        FCB $FF
FINE_LIST_236:
        FCB $21
        FDB FINE_PATTERN_233
        FCB $22
        FDB FINE_PATTERN_523
        FCB $FF
FINE_LIST_237:
        FCB $21
        FDB FINE_PATTERN_236
        FCB $22
        FDB FINE_PATTERN_524
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_238:
        FCB $21
        FDB FINE_PATTERN_239
        FCB $22
        FDB FINE_PATTERN_525
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_526
        FCB $FF
FINE_LIST_239:
        FCB $21
        FDB FINE_PATTERN_242
        FCB $22
        FDB FINE_PATTERN_527
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FDB FINE_PATTERN_528
        FCB $FF
FINE_LIST_240:
        FCB $01
        FDB FINE_PATTERN_245
        FCB $02
        FDB FINE_PATTERN_529
        FCB $21
        FDB FINE_PATTERN_107
        FCB $22
        FDB FINE_PATTERN_530
        FCB $FF
FINE_LIST_241:
        FCB $01
        FDB FINE_PATTERN_248
        FCB $02
        FDB FINE_PATTERN_531
        FCB $21
        FDB FINE_PATTERN_250
        FCB $22
        FDB FINE_PATTERN_532
        FCB $FF
FINE_LIST_242:
        FCB $01
        FDB FINE_PATTERN_252
        FCB $02
        FDB FINE_PATTERN_533
        FCB $21
        FDB FINE_PATTERN_254
        FCB $22
        FDB FINE_PATTERN_534
        FCB $FF
FINE_LIST_243:
        FCB $01
        FDB FINE_PATTERN_256
        FCB $02
        FDB FINE_PATTERN_535
        FCB $21
        FDB FINE_PATTERN_258
        FCB $22
        FDB FINE_PATTERN_536
        FCB $FF
FINE_LIST_244:
        FCB $01
        FDB FINE_PATTERN_260
        FCB $02
        FDB FINE_PATTERN_537
        FCB $21
        FDB FINE_PATTERN_262
        FCB $22
        FDB FINE_PATTERN_538
        FCB $FF
FINE_LIST_245:
        FCB $01
        FDB FINE_PATTERN_264
        FCB $02
        FDB FINE_PATTERN_539
        FCB $21
        FDB FINE_PATTERN_265
        FCB $22
        FDB FINE_PATTERN_540
        FCB $FF
FINE_LIST_246:
        FCB $01
        FDB FINE_PATTERN_267
        FCB $21
        FDB FINE_PATTERN_268
        FCB $22
        FDB FINE_PATTERN_541
        FCB $FF
FINE_LIST_247:
        FCB $21
        FDB FINE_PATTERN_270
        FCB $22
        FDB FINE_PATTERN_542
        FCB $FF
FINE_LIST_248:
        FCB $21
        FDB FINE_PATTERN_23
        FCB $22
        FDB FINE_PATTERN_543
        FCB $FF
FINE_LIST_249:
        FCB $21
        FDB FINE_PATTERN_273
        FCB $22
        FDB FINE_PATTERN_544
        FCB $FF
FINE_LIST_250:
        FCB $21
        FDB FINE_PATTERN_275
        FCB $22
        FDB FINE_PATTERN_545
        FCB $FF
FINE_LIST_251:
        FCB $21
        FDB FINE_PATTERN_277
        FCB $22
        FDB FINE_PATTERN_546
        FCB $FF
FINE_LIST_252:
        FCB $21
        FDB FINE_PATTERN_280
        FCB $22
        FDB FINE_PATTERN_547
        FCB $FF
FINE_LIST_253:
        FCB $21
        FDB FINE_PATTERN_283
        FCB $22
        FDB FINE_PATTERN_548
        FCB $42
        FDB FINE_PATTERN_187
        FCB $FF
FINE_LIST_254:
        FCB $21
        FDB FINE_PATTERN_286
        FCB $22
        FDB FINE_PATTERN_549
        FCB $42
        FDB FINE_PATTERN_550
        FCB $FF
FINE_LIST_255:
        FCB $21
        FDB FINE_PATTERN_289
        FCB $22
        FDB FINE_PATTERN_551
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_552
        FCB $FF
FINE_LIST_256:
        FCB $01
        FDB FINE_PATTERN_292
        FCB $02
        FDB FINE_PATTERN_553
        FCB $21
        FCB $00
        FCB $BD
        FCB $22
        FDB FINE_PATTERN_554
        FCB $FF
FINE_LIST_257:
        FCB $01
        FDB FINE_PATTERN_295
        FCB $02
        FDB FINE_PATTERN_555
        FCB $21
        FDB FINE_PATTERN_297
        FCB $22
        FDB FINE_PATTERN_556
        FCB $FF
FINE_LIST_258:
        FCB $01
        FDB FINE_PATTERN_299
        FCB $02
        FDB FINE_PATTERN_557
        FCB $21
        FDB FINE_PATTERN_301
        FCB $22
        FDB FINE_PATTERN_558
        FCB $FF
FINE_LIST_259:
        FCB $01
        FDB FINE_PATTERN_303
        FCB $02
        FDB FINE_PATTERN_559
        FCB $21
        FDB FINE_PATTERN_305
        FCB $22
        FDB FINE_PATTERN_560
        FCB $FF
FINE_LIST_260:
        FCB $01
        FDB FINE_PATTERN_307
        FCB $02
        FDB FINE_PATTERN_561
        FCB $21
        FDB FINE_PATTERN_309
        FCB $22
        FDB FINE_PATTERN_562
        FCB $FF
FINE_LIST_261:
        FCB $01
        FDB FINE_PATTERN_311
        FCB $02
        FDB FINE_PATTERN_563
        FCB $21
        FDB FINE_PATTERN_313
        FCB $22
        FDB FINE_PATTERN_564
        FCB $FF
FINE_LIST_262:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_315
        FCB $22
        FDB FINE_PATTERN_565
        FCB $FF
FINE_LIST_263:
        FCB $21
        FDB FINE_PATTERN_317
        FCB $22
        FDB FINE_PATTERN_566
        FCB $FF
FINE_LIST_264:
        FCB $21
        FDB $6E8B
        FCB $22
        FDB FINE_PATTERN_567
        FCB $FF
FINE_LIST_265:
        FCB $21
        FDB FINE_PATTERN_320
        FCB $22
        FDB FINE_PATTERN_568
        FCB $FF
FINE_LIST_266:
        FCB $21
        FDB FINE_PATTERN_322
        FCB $22
        FDB FINE_PATTERN_569
        FCB $FF
FINE_LIST_267:
        FCB $21
        FDB FINE_PATTERN_324
        FCB $22
        FDB FINE_PATTERN_570
        FCB $FF
FINE_LIST_268:
        FCB $21
        FDB FINE_PATTERN_327
        FCB $22
        FDB FINE_PATTERN_571
        FCB $FF
FINE_LIST_269:
        FCB $21
        FDB FINE_PATTERN_330
        FCB $22
        FDB FINE_PATTERN_572
        FCB $42
        FDB FINE_PATTERN_232
        FCB $FF
FINE_LIST_270:
        FCB $21
        FDB FINE_PATTERN_333
        FCB $22
        FDB FINE_PATTERN_573
        FCB $42
        FDB FINE_PATTERN_574
        FCB $FF
FINE_LIST_271:
        FCB $21
        FDB FINE_PATTERN_336
        FCB $22
        FDB FINE_PATTERN_575
        FCB $42
        FDB FINE_PATTERN_576
        FCB $FF
FINE_LIST_272:
        FCB $01
        FDB FINE_PATTERN_339
        FCB $02
        FDB FINE_PATTERN_577
        FCB $22
        FDB FINE_PATTERN_578
        FCB $FF
FINE_LIST_273:
        FCB $01
        FDB FINE_PATTERN_342
        FCB $02
        FDB FINE_PATTERN_579
        FCB $22
        FDB FINE_PATTERN_580
        FCB $FF
FINE_LIST_274:
        FCB $01
        FDB FINE_PATTERN_345
        FCB $02
        FDB FINE_PATTERN_581
        FCB $22
        FDB FINE_PATTERN_582
        FCB $FF
FINE_LIST_275:
        FCB $01
        FDB FINE_PATTERN_348
        FCB $02
        FDB FINE_PATTERN_583
        FCB $21
        FCB $00
        FCB $BD
        FCB $22
        FDB FINE_PATTERN_584
        FCB $FF
FINE_LIST_276:
        FCB $01
        FDB FINE_PATTERN_351
        FCB $02
        FDB FINE_PATTERN_585
        FCB $21
        FDB FINE_PATTERN_353
        FCB $22
        FDB FINE_PATTERN_586
        FCB $FF
FINE_LIST_277:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FDB FINE_PATTERN_587
        FCB $21
        FDB FINE_PATTERN_356
        FCB $22
        FDB FINE_PATTERN_588
        FCB $FF
FINE_LIST_278:
        FCB $02
        FDB FINE_PATTERN_219
        FCB $21
        FDB FINE_PATTERN_358
        FCB $22
        FDB FINE_PATTERN_589
        FCB $FF
FINE_LIST_279:
        FCB $21
        FDB FINE_PATTERN_360
        FCB $22
        FDB FINE_PATTERN_590
        FCB $FF
FINE_LIST_280:
        FCB $21
        FDB FINE_PATTERN_12
        FCB $22
        FDB FINE_PATTERN_591
        FCB $FF
FINE_LIST_281:
        FCB $21
        FDB FINE_PATTERN_363
        FCB $22
        FDB FINE_PATTERN_592
        FCB $FF
FINE_LIST_282:
        FCB $21
        FDB FINE_PATTERN_365
        FCB $22
        FDB FINE_PATTERN_593
        FCB $FF
FINE_LIST_283:
        FCB $21
        FDB FINE_PATTERN_367
        FCB $22
        FDB FINE_PATTERN_594
        FCB $FF
FINE_LIST_284:
        FCB $21
        FDB FINE_PATTERN_370
        FCB $22
        FDB FINE_PATTERN_595
        FCB $FF
FINE_LIST_285:
        FCB $21
        FDB FINE_PATTERN_373
        FCB $22
        FDB FINE_PATTERN_596
        FCB $42
        FDB FINE_PATTERN_279
        FCB $FF
FINE_LIST_286:
        FCB $21
        FDB FINE_PATTERN_376
        FCB $22
        FDB FINE_PATTERN_597
        FCB $42
        FDB FINE_PATTERN_598
        FCB $FF
FINE_LIST_287:
        FCB $21
        FDB FINE_PATTERN_379
        FCB $22
        FDB FINE_PATTERN_599
        FCB $42
        FDB FINE_PATTERN_600
        FCB $FF
FINE_LIST_288:
        FCB $21
        FDB FINE_PATTERN_601
        FCB $FF
FINE_LIST_289:
        FCB $21
        FDB FINE_PATTERN_602
        FCB $22
        FDB FINE_PATTERN_603
        FCB $FF
FINE_LIST_290:
        FCB $21
        FDB FINE_PATTERN_604
        FCB $22
        FDB FINE_PATTERN_605
        FCB $FF
FINE_LIST_291:
        FCB $21
        FDB FINE_PATTERN_606
        FCB $22
        FDB FINE_PATTERN_607
        FCB $FF
FINE_LIST_292:
        FCB $21
        FDB FINE_PATTERN_608
        FCB $22
        FDB FINE_PATTERN_609
        FCB $FF
FINE_LIST_293:
        FCB $21
        FDB FINE_PATTERN_610
        FCB $22
        FDB FINE_PATTERN_611
        FCB $FF
FINE_LIST_294:
        FCB $21
        FDB FINE_PATTERN_612
        FCB $22
        FDB FINE_PATTERN_613
        FCB $FF
FINE_LIST_295:
        FCB $21
        FDB FINE_PATTERN_614
        FCB $22
        FDB FINE_PATTERN_615
        FCB $FF
FINE_LIST_296:
        FCB $21
        FDB FINE_PATTERN_616
        FCB $FF
FINE_LIST_297:
        FCB $21
        FDB FINE_PATTERN_617
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_298:
        FCB $21
        FDB FINE_PATTERN_619
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_299:
        FCB $21
        FDB FINE_PATTERN_620
        FCB $22
        FDB FINE_PATTERN_621
        FCB $FF
FINE_LIST_300:
        FCB $21
        FDB FINE_PATTERN_622
        FCB $22
        FDB FINE_PATTERN_623
        FCB $FF
FINE_LIST_301:
        FCB $21
        FDB FINE_PATTERN_624
        FCB $22
        FDB FINE_PATTERN_625
        FCB $FF
FINE_LIST_302:
        FCB $21
        FDB FINE_PATTERN_626
        FCB $22
        FDB FINE_PATTERN_627
        FCB $FF
FINE_LIST_303:
        FCB $21
        FDB FINE_PATTERN_628
        FCB $22
        FDB FINE_PATTERN_629
        FCB $FF
FINE_LIST_304:
        FCB $21
        FDB FINE_PATTERN_630
        FCB $FF
FINE_LIST_305:
        FCB $21
        FDB FINE_PATTERN_631
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_306:
        FCB $21
        FDB FINE_PATTERN_632
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_307:
        FCB $21
        FDB FINE_PATTERN_633
        FCB $22
        FDB FINE_PATTERN_634
        FCB $FF
FINE_LIST_308:
        FCB $21
        FDB FINE_PATTERN_635
        FCB $22
        FDB FINE_PATTERN_636
        FCB $FF
FINE_LIST_309:
        FCB $21
        FDB FINE_PATTERN_637
        FCB $22
        FDB FINE_PATTERN_638
        FCB $FF
FINE_LIST_310:
        FCB $21
        FCB $00
        FCB $D3
        FCB $22
        FCB $00
        FCB $D4
        FCB $FF
FINE_LIST_311:
        FCB $21
        FDB FINE_PATTERN_639
        FCB $22
        FDB FINE_PATTERN_640
        FCB $FF
FINE_LIST_312:
        FCB $21
        FDB FINE_PATTERN_641
        FCB $FF
FINE_LIST_313:
        FCB $21
        FDB FINE_PATTERN_642
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_314:
        FCB $21
        FDB FINE_PATTERN_643
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_315:
        FCB $21
        FDB FINE_PATTERN_644
        FCB $22
        FDB FINE_PATTERN_634
        FCB $FF
FINE_LIST_316:
        FCB $21
        FDB FINE_PATTERN_645
        FCB $22
        FCB $00
        FCB $C4
        FCB $FF
FINE_LIST_317:
        FCB $21
        FDB FINE_PATTERN_646
        FCB $22
        FDB FINE_PATTERN_647
        FCB $FF
FINE_LIST_318:
        FCB $21
        FDB FINE_PATTERN_648
        FCB $22
        FDB FINE_PATTERN_649
        FCB $FF
FINE_LIST_319:
        FCB $21
        FDB FINE_PATTERN_628
        FCB $22
        FDB FINE_PATTERN_650
        FCB $FF
FINE_LIST_320:
        FCB $21
        FDB FINE_PATTERN_651
        FCB $FF
FINE_LIST_321:
        FCB $21
        FDB FINE_PATTERN_652
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_322:
        FCB $21
        FDB FINE_PATTERN_653
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_323:
        FCB $21
        FDB FINE_PATTERN_654
        FCB $22
        FDB FINE_PATTERN_634
        FCB $FF
FINE_LIST_324:
        FCB $21
        FDB FINE_PATTERN_655
        FCB $22
        FDB FINE_PATTERN_656
        FCB $FF
FINE_LIST_325:
        FCB $21
        FDB FINE_PATTERN_657
        FCB $22
        FDB FINE_PATTERN_658
        FCB $FF
FINE_LIST_326:
        FCB $21
        FDB FINE_PATTERN_659
        FCB $22
        FDB FINE_PATTERN_660
        FCB $FF
FINE_LIST_327:
        FCB $21
        FDB FINE_PATTERN_628
        FCB $22
        FDB FINE_PATTERN_661
        FCB $FF
FINE_LIST_328:
        FCB $01
        FDB FINE_PATTERN_662
        FCB $21
        FDB FINE_PATTERN_663
        FCB $FF
FINE_LIST_329:
        FCB $01
        FDB FINE_PATTERN_664
        FCB $21
        FDB FINE_PATTERN_665
        FCB $FF
FINE_LIST_330:
        FCB $01
        FDB FINE_PATTERN_666
        FCB $21
        FDB FINE_PATTERN_667
        FCB $FF
FINE_LIST_331:
        FCB $01
        FDB FINE_PATTERN_668
        FCB $21
        FDB FINE_PATTERN_669
        FCB $FF
FINE_LIST_332:
        FCB $01
        FDB FINE_PATTERN_670
        FCB $21
        FDB FINE_PATTERN_671
        FCB $FF
FINE_LIST_333:
        FCB $01
        FDB FINE_PATTERN_672
        FCB $21
        FDB FINE_PATTERN_673
        FCB $FF
FINE_LIST_334:
        FCB $01
        FDB $6E6F
        FCB $21
        FDB FINE_PATTERN_674
        FCB $FF
FINE_LIST_335:
        FCB $21
        FDB FINE_PATTERN_675
        FCB $FF
FINE_LIST_336:
        FCB $21
        FDB FINE_PATTERN_676
        FCB $FF
FINE_LIST_337:
        FCB $21
        FDB FINE_PATTERN_677
        FCB $FF
FINE_LIST_338:
        FCB $21
        FDB $720E
        FCB $FF
FINE_LIST_339:
        FCB $21
        FDB FINE_PATTERN_678
        FCB $41
        FDB FINE_PATTERN_187
        FCB $FF
FINE_LIST_340:
        FCB $21
        FDB FINE_PATTERN_679
        FCB $41
        FDB FINE_PATTERN_680
        FCB $FF
FINE_LIST_341:
        FCB $21
        FDB FINE_PATTERN_681
        FCB $41
        FDB FINE_PATTERN_682
        FCB $FF
FINE_LIST_342:
        FCB $21
        FDB FINE_PATTERN_683
        FCB $41
        FDB FINE_PATTERN_684
        FCB $FF
FINE_LIST_343:
        FCB $21
        FDB FINE_PATTERN_685
        FCB $41
        FDB FINE_PATTERN_686
        FCB $FF
FINE_LIST_344:
        FCB $01
        FDB FINE_PATTERN_687
        FCB $02
        FDB FINE_PATTERN_688
        FCB $21
        FDB FINE_PATTERN_689
        FCB $FF
FINE_LIST_345:
        FCB $01
        FDB FINE_PATTERN_690
        FCB $02
        FDB FINE_PATTERN_691
        FCB $21
        FDB FINE_PATTERN_692
        FCB $FF
FINE_LIST_346:
        FCB $01
        FDB FINE_PATTERN_693
        FCB $02
        FDB FINE_PATTERN_694
        FCB $21
        FDB FINE_PATTERN_695
        FCB $FF
FINE_LIST_347:
        FCB $01
        FDB FINE_PATTERN_696
        FCB $02
        FDB FINE_PATTERN_697
        FCB $21
        FDB FINE_PATTERN_698
        FCB $22
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_348:
        FCB $01
        FDB FINE_PATTERN_699
        FCB $02
        FDB FINE_PATTERN_700
        FCB $21
        FDB FINE_PATTERN_701
        FCB $22
        FDB FINE_PATTERN_702
        FCB $FF
FINE_LIST_349:
        FCB $01
        FDB FINE_PATTERN_703
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_704
        FCB $22
        FDB FINE_PATTERN_705
        FCB $FF
FINE_LIST_350:
        FCB $01
        FDB FINE_PATTERN_267
        FCB $21
        FDB FINE_PATTERN_706
        FCB $22
        FDB FINE_PATTERN_707
        FCB $FF
FINE_LIST_351:
        FCB $21
        FDB FINE_PATTERN_708
        FCB $22
        FDB FINE_PATTERN_709
        FCB $FF
FINE_LIST_352:
        FCB $21
        FDB FINE_PATTERN_710
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_353:
        FCB $21
        FDB FINE_PATTERN_711
        FCB $22
        FDB FINE_PATTERN_712
        FCB $FF
FINE_LIST_354:
        FCB $21
        FDB FINE_PATTERN_713
        FCB $22
        FDB FINE_PATTERN_714
        FCB $FF
FINE_LIST_355:
        FCB $21
        FDB FINE_PATTERN_715
        FCB $22
        FDB FINE_PATTERN_716
        FCB $41
        FDB FINE_PATTERN_232
        FCB $FF
FINE_LIST_356:
        FCB $21
        FDB FINE_PATTERN_717
        FCB $22
        FDB FINE_PATTERN_718
        FCB $41
        FDB FINE_PATTERN_719
        FCB $FF
FINE_LIST_357:
        FCB $21
        FDB FINE_PATTERN_720
        FCB $22
        FDB FINE_PATTERN_721
        FCB $41
        FDB FINE_PATTERN_722
        FCB $FF
FINE_LIST_358:
        FCB $21
        FDB FINE_PATTERN_723
        FCB $22
        FDB FINE_PATTERN_724
        FCB $41
        FDB FINE_PATTERN_725
        FCB $FF
FINE_LIST_359:
        FCB $21
        FDB FINE_PATTERN_726
        FCB $22
        FDB FINE_PATTERN_727
        FCB $41
        FDB FINE_PATTERN_728
        FCB $FF
FINE_LIST_360:
        FCB $01
        FDB FINE_PATTERN_729
        FCB $02
        FDB FINE_PATTERN_730
        FCB $21
        FDB FINE_PATTERN_731
        FCB $22
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_361:
        FCB $01
        FDB FINE_PATTERN_732
        FCB $02
        FDB FINE_PATTERN_733
        FCB $21
        FDB FINE_PATTERN_734
        FCB $22
        FDB FINE_PATTERN_77
        FCB $FF
FINE_LIST_362:
        FCB $01
        FDB FINE_PATTERN_735
        FCB $02
        FDB FINE_PATTERN_736
        FCB $21
        FDB FINE_PATTERN_737
        FCB $22
        FCB $00
        FCB $C8
        FCB $FF
FINE_LIST_363:
        FCB $01
        FDB FINE_PATTERN_738
        FCB $02
        FDB FINE_PATTERN_739
        FCB $21
        FDB FINE_PATTERN_740
        FCB $22
        FDB FINE_PATTERN_741
        FCB $FF
FINE_LIST_364:
        FCB $01
        FDB FINE_PATTERN_742
        FCB $02
        FDB FINE_PATTERN_743
        FCB $21
        FDB FINE_PATTERN_744
        FCB $22
        FDB FINE_PATTERN_745
        FCB $FF
FINE_LIST_365:
        FCB $01
        FDB FINE_PATTERN_746
        FCB $02
        FDB FINE_PATTERN_151
        FCB $21
        FDB FINE_PATTERN_747
        FCB $22
        FDB FINE_PATTERN_748
        FCB $FF
FINE_LIST_366:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_749
        FCB $22
        FDB FINE_PATTERN_750
        FCB $FF
FINE_LIST_367:
        FCB $21
        FDB FINE_PATTERN_751
        FCB $22
        FDB FINE_PATTERN_752
        FCB $FF
FINE_LIST_368:
        FCB $21
        FDB FINE_PATTERN_753
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_369:
        FCB $21
        FDB FINE_PATTERN_754
        FCB $22
        FDB FINE_PATTERN_755
        FCB $FF
FINE_LIST_370:
        FCB $21
        FDB FINE_PATTERN_756
        FCB $22
        FDB FINE_PATTERN_757
        FCB $FF
FINE_LIST_371:
        FCB $21
        FDB FINE_PATTERN_758
        FCB $22
        FDB FINE_PATTERN_759
        FCB $41
        FDB FINE_PATTERN_279
        FCB $FF
FINE_LIST_372:
        FCB $21
        FDB FINE_PATTERN_760
        FCB $22
        FDB FINE_PATTERN_761
        FCB $41
        FDB FINE_PATTERN_762
        FCB $FF
FINE_LIST_373:
        FCB $21
        FDB FINE_PATTERN_763
        FCB $22
        FDB FINE_PATTERN_764
        FCB $41
        FDB FINE_PATTERN_765
        FCB $FF
FINE_LIST_374:
        FCB $21
        FDB FINE_PATTERN_766
        FCB $22
        FDB FINE_PATTERN_767
        FCB $41
        FDB FINE_PATTERN_768
        FCB $FF
FINE_LIST_375:
        FCB $21
        FDB FINE_PATTERN_769
        FCB $22
        FDB FINE_PATTERN_770
        FCB $41
        FDB FINE_PATTERN_771
        FCB $FF
FINE_LIST_376:
        FCB $01
        FDB FINE_PATTERN_772
        FCB $02
        FDB FINE_PATTERN_773
        FCB $21
        FDB FINE_PATTERN_774
        FCB $22
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_377:
        FCB $01
        FDB FINE_PATTERN_775
        FCB $02
        FDB FINE_PATTERN_776
        FCB $21
        FDB FINE_PATTERN_777
        FCB $22
        FDB FINE_PATTERN_778
        FCB $FF
FINE_LIST_378:
        FCB $01
        FDB FINE_PATTERN_779
        FCB $02
        FDB FINE_PATTERN_780
        FCB $21
        FDB FINE_PATTERN_781
        FCB $22
        FDB FINE_PATTERN_782
        FCB $FF
FINE_LIST_379:
        FCB $01
        FDB FINE_PATTERN_783
        FCB $02
        FDB FINE_PATTERN_784
        FCB $21
        FDB FINE_PATTERN_785
        FCB $22
        FDB FINE_PATTERN_786
        FCB $FF
FINE_LIST_380:
        FCB $01
        FDB FINE_PATTERN_787
        FCB $02
        FDB FINE_PATTERN_788
        FCB $21
        FDB FINE_PATTERN_789
        FCB $22
        FDB FINE_PATTERN_790
        FCB $FF
FINE_LIST_381:
        FCB $01
        FDB $6E6F
        FCB $02
        FDB FINE_PATTERN_791
        FCB $21
        FDB FINE_PATTERN_792
        FCB $22
        FDB FINE_PATTERN_793
        FCB $FF
FINE_LIST_382:
        FCB $02
        FDB FINE_PATTERN_219
        FCB $21
        FDB FINE_PATTERN_794
        FCB $22
        FDB FINE_PATTERN_795
        FCB $FF
FINE_LIST_383:
        FCB $21
        FDB FINE_PATTERN_796
        FCB $22
        FDB FINE_PATTERN_797
        FCB $FF
FINE_LIST_384:
        FCB $21
        FDB FINE_PATTERN_798
        FCB $22
        FDB FINE_PATTERN_634
        FCB $FF
FINE_LIST_385:
        FCB $21
        FDB FINE_PATTERN_799
        FCB $22
        FDB FINE_PATTERN_800
        FCB $FF
FINE_LIST_386:
        FCB $21
        FDB FINE_PATTERN_801
        FCB $22
        FDB FINE_PATTERN_802
        FCB $FF
FINE_LIST_387:
        FCB $21
        FDB FINE_PATTERN_803
        FCB $22
        FDB FINE_PATTERN_804
        FCB $41
        FDB FINE_PATTERN_326
        FCB $FF
FINE_LIST_388:
        FCB $21
        FDB FINE_PATTERN_805
        FCB $22
        FDB FINE_PATTERN_806
        FCB $41
        FDB FINE_PATTERN_807
        FCB $FF
FINE_LIST_389:
        FCB $21
        FDB FINE_PATTERN_808
        FCB $22
        FDB FINE_PATTERN_809
        FCB $41
        FDB FINE_PATTERN_810
        FCB $FF
FINE_LIST_390:
        FCB $21
        FDB FINE_PATTERN_811
        FCB $22
        FDB FINE_PATTERN_812
        FCB $41
        FDB FINE_PATTERN_813
        FCB $FF
FINE_LIST_391:
        FCB $21
        FDB FINE_PATTERN_814
        FCB $22
        FDB FINE_PATTERN_815
        FCB $41
        FDB FINE_PATTERN_816
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_392:
        FCB $01
        FDB FINE_PATTERN_817
        FCB $02
        FDB $73D7
        FCB $21
        FDB FINE_PATTERN_818
        FCB $22
        FDB $749B
        FCB $FF
FINE_LIST_393:
        FCB $01
        FDB FINE_PATTERN_819
        FCB $02
        FDB FINE_PATTERN_820
        FCB $21
        FDB FINE_PATTERN_821
        FCB $22
        FDB FINE_PATTERN_822
        FCB $FF
FINE_LIST_394:
        FCB $01
        FDB FINE_PATTERN_823
        FCB $02
        FDB $73D5
        FCB $21
        FDB FINE_PATTERN_824
        FCB $22
        FDB FINE_PATTERN_825
        FCB $FF
FINE_LIST_395:
        FCB $01
        FDB FINE_PATTERN_826
        FCB $02
        FDB FINE_PATTERN_827
        FCB $21
        FDB FINE_PATTERN_828
        FCB $22
        FDB FINE_PATTERN_829
        FCB $FF
FINE_LIST_396:
        FCB $01
        FDB FINE_PATTERN_830
        FCB $02
        FDB FINE_PATTERN_831
        FCB $21
        FDB FINE_PATTERN_832
        FCB $22
        FDB FINE_PATTERN_833
        FCB $FF
FINE_LIST_397:
        FCB $01
        FDB FINE_PATTERN_267
        FCB $02
        FDB FINE_PATTERN_834
        FCB $21
        FDB FINE_PATTERN_835
        FCB $22
        FDB FINE_PATTERN_836
        FCB $FF
FINE_LIST_398:
        FCB $02
        FCB $00
        FCB $C0
        FCB $21
        FDB FINE_PATTERN_837
        FCB $22
        FDB FINE_PATTERN_838
        FCB $FF
FINE_LIST_399:
        FCB $21
        FDB FINE_PATTERN_839
        FCB $22
        FDB FINE_PATTERN_840
        FCB $FF
FINE_LIST_400:
        FCB $21
        FDB FINE_PATTERN_841
        FCB $22
        FCB $00
        FCB $C4
        FCB $FF
FINE_LIST_401:
        FCB $21
        FDB FINE_PATTERN_842
        FCB $22
        FDB FINE_PATTERN_843
        FCB $FF
FINE_LIST_402:
        FCB $21
        FDB FINE_PATTERN_844
        FCB $22
        FDB $73DD
        FCB $FF
FINE_LIST_403:
        FCB $21
        FDB FINE_PATTERN_845
        FCB $22
        FDB FINE_PATTERN_846
        FCB $41
        FDB FINE_PATTERN_369
        FCB $FF
FINE_LIST_404:
        FCB $21
        FDB FINE_PATTERN_847
        FCB $22
        FDB FINE_PATTERN_848
        FCB $41
        FDB FINE_PATTERN_849
        FCB $FF
FINE_LIST_405:
        FCB $21
        FDB FINE_PATTERN_850
        FCB $22
        FDB FINE_PATTERN_851
        FCB $41
        FDB FINE_PATTERN_852
        FCB $FF
FINE_LIST_406:
        FCB $21
        FDB FINE_PATTERN_853
        FCB $22
        FDB FINE_PATTERN_854
        FCB $41
        FDB FINE_PATTERN_855
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_407:
        FCB $21
        FDB FINE_PATTERN_856
        FCB $22
        FDB FINE_PATTERN_857
        FCB $41
        FDB FINE_PATTERN_858
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_408:
        FCB $01
        FDB FINE_PATTERN_859
        FCB $02
        FDB FINE_PATTERN_860
        FCB $21
        FDB FINE_PATTERN_861
        FCB $22
        FDB FINE_PATTERN_862
        FCB $FF
FINE_LIST_409:
        FCB $01
        FDB FINE_PATTERN_863
        FCB $02
        FDB FINE_PATTERN_864
        FCB $21
        FDB FINE_PATTERN_865
        FCB $22
        FDB FINE_PATTERN_866
        FCB $FF
FINE_LIST_410:
        FCB $01
        FDB FINE_PATTERN_867
        FCB $02
        FDB FINE_PATTERN_868
        FCB $21
        FDB FINE_PATTERN_869
        FCB $22
        FDB FINE_PATTERN_870
        FCB $FF
FINE_LIST_411:
        FCB $01
        FDB FINE_PATTERN_871
        FCB $02
        FDB FINE_PATTERN_872
        FCB $21
        FDB FINE_PATTERN_873
        FCB $22
        FDB FINE_PATTERN_874
        FCB $FF
FINE_LIST_412:
        FCB $01
        FDB FINE_PATTERN_875
        FCB $02
        FDB FINE_PATTERN_876
        FCB $21
        FDB FINE_PATTERN_877
        FCB $22
        FDB FINE_PATTERN_878
        FCB $FF
FINE_LIST_413:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FDB FINE_PATTERN_879
        FCB $21
        FDB FINE_PATTERN_880
        FCB $22
        FDB FINE_PATTERN_881
        FCB $FF
FINE_LIST_414:
        FCB $02
        FDB FINE_PATTERN_93
        FCB $21
        FDB FINE_PATTERN_882
        FCB $22
        FDB FINE_PATTERN_883
        FCB $FF
FINE_LIST_415:
        FCB $21
        FDB FINE_PATTERN_884
        FCB $22
        FDB FINE_PATTERN_885
        FCB $FF
FINE_LIST_416:
        FCB $21
        FDB FINE_PATTERN_886
        FCB $22
        FDB FINE_PATTERN_887
        FCB $FF
FINE_LIST_417:
        FCB $21
        FDB FINE_PATTERN_888
        FCB $22
        FDB FINE_PATTERN_889
        FCB $FF
FINE_LIST_418:
        FCB $21
        FDB FINE_PATTERN_890
        FCB $22
        FDB FINE_PATTERN_891
        FCB $FF
FINE_LIST_419:
        FCB $21
        FDB FINE_PATTERN_892
        FCB $22
        FDB FINE_PATTERN_893
        FCB $41
        FDB FINE_PATTERN_66
        FCB $FF
FINE_LIST_420:
        FCB $21
        FDB FINE_PATTERN_894
        FCB $22
        FDB FINE_PATTERN_895
        FCB $41
        FDB FINE_PATTERN_896
        FCB $FF
FINE_LIST_421:
        FCB $21
        FDB FINE_PATTERN_897
        FCB $22
        FDB FINE_PATTERN_898
        FCB $41
        FDB FINE_PATTERN_899
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_422:
        FCB $21
        FDB FINE_PATTERN_900
        FCB $22
        FDB FINE_PATTERN_901
        FCB $41
        FDB FINE_PATTERN_902
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_423:
        FCB $21
        FDB FINE_PATTERN_903
        FCB $22
        FDB FINE_PATTERN_904
        FCB $41
        FDB FINE_PATTERN_905
        FCB $42
        FDB $749B
        FCB $FF
FINE_LIST_424:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FDB $7664
        FCB $21
        FDB FINE_PATTERN_906
        FCB $22
        FDB FINE_PATTERN_907
        FCB $FF
FINE_LIST_425:
        FCB $02
        FDB FINE_PATTERN_908
        FCB $21
        FDB FINE_PATTERN_909
        FCB $22
        FDB FINE_PATTERN_910
        FCB $FF
FINE_LIST_426:
        FCB $02
        FDB FINE_PATTERN_911
        FCB $21
        FDB FINE_PATTERN_912
        FCB $22
        FDB FINE_PATTERN_913
        FCB $FF
FINE_LIST_427:
        FCB $02
        FDB FINE_PATTERN_914
        FCB $21
        FDB FINE_PATTERN_915
        FCB $22
        FDB FINE_PATTERN_916
        FCB $FF
FINE_LIST_428:
        FCB $02
        FDB FINE_PATTERN_917
        FCB $21
        FDB FINE_PATTERN_918
        FCB $22
        FDB FINE_PATTERN_919
        FCB $FF
FINE_LIST_429:
        FCB $02
        FDB FINE_PATTERN_920
        FCB $21
        FDB FINE_PATTERN_921
        FCB $22
        FDB FINE_PATTERN_922
        FCB $FF
FINE_LIST_430:
        FCB $02
        FCB $00
        FCB $C5
        FCB $21
        FDB FINE_PATTERN_923
        FCB $22
        FDB FINE_PATTERN_924
        FCB $FF
FINE_LIST_431:
        FCB $21
        FDB FINE_PATTERN_925
        FCB $22
        FDB FINE_PATTERN_926
        FCB $FF
FINE_LIST_432:
        FCB $21
        FDB FINE_PATTERN_927
        FCB $22
        FDB FINE_PATTERN_928
        FCB $FF
FINE_LIST_433:
        FCB $21
        FDB FINE_PATTERN_929
        FCB $22
        FDB FINE_PATTERN_930
        FCB $FF
FINE_LIST_434:
        FCB $21
        FDB $767A
        FCB $22
        FDB $766A
        FCB $FF
FINE_LIST_435:
        FCB $21
        FDB FINE_PATTERN_931
        FCB $22
        FDB FINE_PATTERN_932
        FCB $41
        FCB $00
        FCB $BD
        FCB $FF
FINE_LIST_436:
        FCB $21
        FDB FINE_PATTERN_933
        FCB $22
        FDB FINE_PATTERN_934
        FCB $41
        FDB FINE_PATTERN_297
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_437:
        FCB $21
        FDB FINE_PATTERN_935
        FCB $22
        FDB FINE_PATTERN_936
        FCB $41
        FDB FINE_PATTERN_301
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_438:
        FCB $21
        FDB FINE_PATTERN_937
        FCB $22
        FDB FINE_PATTERN_938
        FCB $41
        FDB FINE_PATTERN_939
        FCB $42
        FDB $749B
        FCB $FF
FINE_LIST_439:
        FCB $21
        FDB FINE_PATTERN_311
        FCB $22
        FDB FINE_PATTERN_940
        FCB $41
        FDB FINE_PATTERN_941
        FCB $42
        FDB FINE_PATTERN_862
        FCB $FF
FINE_LIST_440:
        FCB $02
        FDB FINE_PATTERN_942
        FCB $21
        FDB FINE_PATTERN_297
        FCB $22
        FDB FINE_PATTERN_943
        FCB $FF
FINE_LIST_441:
        FCB $02
        FDB FINE_PATTERN_944
        FCB $21
        FDB FINE_PATTERN_945
        FCB $22
        FDB FINE_PATTERN_946
        FCB $FF
FINE_LIST_442:
        FCB $02
        FDB FINE_PATTERN_947
        FCB $21
        FDB FINE_PATTERN_948
        FCB $22
        FDB FINE_PATTERN_949
        FCB $FF
FINE_LIST_443:
        FCB $02
        FDB FINE_PATTERN_950
        FCB $21
        FDB FINE_PATTERN_951
        FCB $22
        FDB FINE_PATTERN_952
        FCB $FF
FINE_LIST_444:
        FCB $02
        FDB FINE_PATTERN_953
        FCB $21
        FDB FINE_PATTERN_954
        FCB $22
        FDB FINE_PATTERN_955
        FCB $FF
FINE_LIST_445:
        FCB $02
        FDB FINE_PATTERN_956
        FCB $21
        FDB FINE_PATTERN_957
        FCB $22
        FDB FINE_PATTERN_958
        FCB $FF
FINE_LIST_446:
        FCB $02
        FDB FINE_PATTERN_174
        FCB $21
        FDB FINE_PATTERN_959
        FCB $22
        FDB FINE_PATTERN_960
        FCB $FF
FINE_LIST_447:
        FCB $21
        FDB FINE_PATTERN_961
        FCB $22
        FDB FINE_PATTERN_962
        FCB $FF
FINE_LIST_448:
        FCB $21
        FDB FINE_PATTERN_628
        FCB $22
        FDB FINE_PATTERN_963
        FCB $FF
FINE_LIST_449:
        FCB $21
        FDB FINE_PATTERN_964
        FCB $22
        FDB FINE_PATTERN_965
        FCB $FF
FINE_LIST_450:
        FCB $21
        FDB FINE_PATTERN_966
        FCB $22
        FDB FINE_PATTERN_967
        FCB $FF
FINE_LIST_451:
        FCB $21
        FDB FINE_PATTERN_968
        FCB $22
        FDB FINE_PATTERN_969
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_452:
        FCB $21
        FDB FINE_PATTERN_970
        FCB $22
        FDB FINE_PATTERN_971
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_453:
        FCB $21
        FDB FINE_PATTERN_972
        FCB $22
        FDB FINE_PATTERN_973
        FCB $42
        FDB $749B
        FCB $FF
FINE_LIST_454:
        FCB $21
        FDB FINE_PATTERN_875
        FCB $22
        FDB FINE_PATTERN_974
        FCB $42
        FDB FINE_PATTERN_862
        FCB $FF
FINE_LIST_455:
        FCB $21
        FCB $00
        FCB $C1
        FCB $22
        FDB FINE_PATTERN_975
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_907
        FCB $FF
FINE_LIST_456:
        FCB $01
        FDB FINE_PATTERN_976
        FCB $21
        FDB FINE_PATTERN_977
        FCB $FF
FINE_LIST_457:
        FCB $01
        FDB FINE_PATTERN_978
        FCB $21
        FDB FINE_PATTERN_979
        FCB $FF
FINE_LIST_458:
        FCB $01
        FDB FINE_PATTERN_980
        FCB $21
        FDB FINE_PATTERN_981
        FCB $FF
FINE_LIST_459:
        FCB $01
        FDB FINE_PATTERN_982
        FCB $21
        FDB FINE_PATTERN_983
        FCB $FF
FINE_LIST_460:
        FCB $01
        FDB FINE_PATTERN_984
        FCB $21
        FDB FINE_PATTERN_985
        FCB $FF
FINE_LIST_461:
        FCB $01
        FDB FINE_PATTERN_986
        FCB $21
        FDB FINE_PATTERN_987
        FCB $FF
FINE_LIST_462:
        FCB $01
        FDB $6E6F
        FCB $21
        FDB FINE_PATTERN_988
        FCB $FF
FINE_LIST_463:
        FCB $21
        FDB FINE_PATTERN_989
        FCB $FF
FINE_LIST_464:
        FCB $21
        FDB FINE_PATTERN_990
        FCB $FF
FINE_LIST_465:
        FCB $21
        FDB FINE_PATTERN_991
        FCB $FF
FINE_LIST_466:
        FCB $21
        FDB FINE_PATTERN_992
        FCB $FF
FINE_LIST_467:
        FCB $21
        FDB FINE_PATTERN_993
        FCB $FF
FINE_LIST_468:
        FCB $21
        FDB FINE_PATTERN_994
        FCB $FF
FINE_LIST_469:
        FCB $21
        FDB FINE_PATTERN_995
        FCB $41
        FDB FINE_PATTERN_279
        FCB $FF
FINE_LIST_470:
        FCB $21
        FDB FINE_PATTERN_996
        FCB $41
        FDB FINE_PATTERN_997
        FCB $FF
FINE_LIST_471:
        FCB $21
        FDB FINE_PATTERN_998
        FCB $41
        FDB FINE_PATTERN_999
        FCB $FF
FINE_LIST_472:
        FCB $01
        FDB FINE_PATTERN_1000
        FCB $02
        FDB FINE_PATTERN_688
        FCB $21
        FDB FINE_PATTERN_1001
        FCB $FF
FINE_LIST_473:
        FCB $01
        FDB FINE_PATTERN_1002
        FCB $02
        FDB FINE_PATTERN_691
        FCB $21
        FDB FINE_PATTERN_1003
        FCB $FF
FINE_LIST_474:
        FCB $01
        FDB FINE_PATTERN_1004
        FCB $02
        FDB FINE_PATTERN_694
        FCB $21
        FDB FINE_PATTERN_1005
        FCB $FF
FINE_LIST_475:
        FCB $01
        FDB FINE_PATTERN_1006
        FCB $02
        FDB FINE_PATTERN_697
        FCB $21
        FDB FINE_PATTERN_1007
        FCB $22
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_476:
        FCB $01
        FDB FINE_PATTERN_1008
        FCB $02
        FDB FINE_PATTERN_700
        FCB $21
        FDB FINE_PATTERN_1009
        FCB $22
        FDB FINE_PATTERN_702
        FCB $FF
FINE_LIST_477:
        FCB $01
        FDB FINE_PATTERN_1010
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_1011
        FCB $22
        FDB FINE_PATTERN_705
        FCB $FF
FINE_LIST_478:
        FCB $01
        FDB FINE_PATTERN_267
        FCB $21
        FDB FINE_PATTERN_1012
        FCB $22
        FDB FINE_PATTERN_707
        FCB $FF
FINE_LIST_479:
        FCB $21
        FDB FINE_PATTERN_1013
        FCB $22
        FDB FINE_PATTERN_709
        FCB $FF
FINE_LIST_480:
        FCB $21
        FDB FINE_PATTERN_1014
        FCB $22
        FDB FINE_PATTERN_618
        FCB $FF
FINE_LIST_481:
        FCB $21
        FDB FINE_PATTERN_1015
        FCB $22
        FDB FINE_PATTERN_712
        FCB $FF
FINE_LIST_482:
        FCB $21
        FDB FINE_PATTERN_1016
        FCB $22
        FDB FINE_PATTERN_714
        FCB $FF
FINE_LIST_483:
        FCB $21
        FDB FINE_PATTERN_1017
        FCB $22
        FDB FINE_PATTERN_716
        FCB $FF
FINE_LIST_484:
        FCB $21
        FDB FINE_PATTERN_1018
        FCB $22
        FDB FINE_PATTERN_718
        FCB $FF
FINE_LIST_485:
        FCB $21
        FDB FINE_PATTERN_1019
        FCB $22
        FDB FINE_PATTERN_721
        FCB $41
        FDB FINE_PATTERN_326
        FCB $FF
FINE_LIST_486:
        FCB $21
        FDB FINE_PATTERN_1020
        FCB $22
        FDB FINE_PATTERN_724
        FCB $41
        FDB FINE_PATTERN_1021
        FCB $FF
FINE_LIST_487:
        FCB $21
        FDB FINE_PATTERN_1022
        FCB $22
        FDB FINE_PATTERN_727
        FCB $41
        FDB FINE_PATTERN_1023
        FCB $FF
FINE_LIST_488:
        FCB $01
        FDB FINE_PATTERN_1024
        FCB $02
        FDB FINE_PATTERN_730
        FCB $21
        FDB FINE_PATTERN_1025
        FCB $22
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_489:
        FCB $01
        FDB FINE_PATTERN_1026
        FCB $02
        FDB FINE_PATTERN_733
        FCB $21
        FDB FINE_PATTERN_1027
        FCB $22
        FDB FINE_PATTERN_77
        FCB $FF
FINE_LIST_490:
        FCB $01
        FDB FINE_PATTERN_1028
        FCB $02
        FDB FINE_PATTERN_736
        FCB $21
        FDB FINE_PATTERN_1029
        FCB $22
        FCB $00
        FCB $C8
        FCB $FF
FINE_LIST_491:
        FCB $01
        FDB FINE_PATTERN_1030
        FCB $02
        FDB FINE_PATTERN_739
        FCB $21
        FDB FINE_PATTERN_1031
        FCB $22
        FDB FINE_PATTERN_741
        FCB $FF
FINE_LIST_492:
        FCB $01
        FDB FINE_PATTERN_1032
        FCB $02
        FDB FINE_PATTERN_743
        FCB $21
        FDB FINE_PATTERN_1033
        FCB $22
        FDB FINE_PATTERN_745
        FCB $FF
FINE_LIST_493:
        FCB $01
        FDB FINE_PATTERN_1034
        FCB $02
        FDB FINE_PATTERN_151
        FCB $21
        FDB FINE_PATTERN_1035
        FCB $22
        FDB FINE_PATTERN_748
        FCB $FF
FINE_LIST_494:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FCB $00
        FCB $BF
        FCB $21
        FDB FINE_PATTERN_1036
        FCB $22
        FDB FINE_PATTERN_750
        FCB $FF
FINE_LIST_495:
        FCB $21
        FDB FINE_PATTERN_1037
        FCB $22
        FDB FINE_PATTERN_752
        FCB $FF
FINE_LIST_496:
        FCB $21
        FDB FINE_PATTERN_1038
        FCB $22
        FDB $6F52
        FCB $FF
FINE_LIST_497:
        FCB $21
        FDB FINE_PATTERN_1039
        FCB $22
        FDB FINE_PATTERN_755
        FCB $FF
FINE_LIST_498:
        FCB $21
        FDB FINE_PATTERN_1040
        FCB $22
        FDB FINE_PATTERN_757
        FCB $FF
FINE_LIST_499:
        FCB $21
        FDB FINE_PATTERN_1041
        FCB $22
        FDB FINE_PATTERN_759
        FCB $FF
FINE_LIST_500:
        FCB $21
        FDB FINE_PATTERN_1042
        FCB $22
        FDB FINE_PATTERN_761
        FCB $FF
FINE_LIST_501:
        FCB $21
        FDB FINE_PATTERN_1043
        FCB $22
        FDB FINE_PATTERN_764
        FCB $41
        FDB FINE_PATTERN_369
        FCB $FF
FINE_LIST_502:
        FCB $21
        FDB FINE_PATTERN_1044
        FCB $22
        FDB FINE_PATTERN_767
        FCB $41
        FDB FINE_PATTERN_1045
        FCB $FF
FINE_LIST_503:
        FCB $21
        FDB FINE_PATTERN_1046
        FCB $22
        FDB FINE_PATTERN_770
        FCB $41
        FDB FINE_PATTERN_1047
        FCB $FF
FINE_LIST_504:
        FCB $01
        FDB FINE_PATTERN_1048
        FCB $02
        FDB FINE_PATTERN_773
        FCB $21
        FDB FINE_PATTERN_1049
        FCB $22
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_505:
        FCB $01
        FDB FINE_PATTERN_1050
        FCB $02
        FDB FINE_PATTERN_776
        FCB $21
        FDB FINE_PATTERN_1051
        FCB $22
        FDB FINE_PATTERN_778
        FCB $FF
FINE_LIST_506:
        FCB $01
        FDB FINE_PATTERN_1052
        FCB $02
        FDB FINE_PATTERN_780
        FCB $21
        FDB FINE_PATTERN_1053
        FCB $22
        FDB FINE_PATTERN_782
        FCB $FF
FINE_LIST_507:
        FCB $01
        FDB FINE_PATTERN_1054
        FCB $02
        FDB FINE_PATTERN_784
        FCB $21
        FDB FINE_PATTERN_1055
        FCB $22
        FDB FINE_PATTERN_786
        FCB $FF
FINE_LIST_508:
        FCB $01
        FDB FINE_PATTERN_1056
        FCB $02
        FDB FINE_PATTERN_788
        FCB $21
        FDB FINE_PATTERN_1057
        FCB $22
        FDB FINE_PATTERN_790
        FCB $FF
FINE_LIST_509:
        FCB $01
        FDB FINE_PATTERN_1058
        FCB $02
        FDB FINE_PATTERN_791
        FCB $21
        FDB FINE_PATTERN_1059
        FCB $22
        FDB FINE_PATTERN_793
        FCB $FF
FINE_LIST_510:
        FCB $02
        FDB FINE_PATTERN_219
        FCB $21
        FDB FINE_PATTERN_1060
        FCB $22
        FDB FINE_PATTERN_795
        FCB $FF
FINE_LIST_511:
        FCB $21
        FDB FINE_PATTERN_1061
        FCB $22
        FDB FINE_PATTERN_797
        FCB $FF
FINE_LIST_512:
        FCB $21
        FDB FINE_PATTERN_1062
        FCB $22
        FDB FINE_PATTERN_634
        FCB $FF
FINE_LIST_513:
        FCB $21
        FDB FINE_PATTERN_1063
        FCB $22
        FDB FINE_PATTERN_800
        FCB $FF
FINE_LIST_514:
        FCB $21
        FDB FINE_PATTERN_1064
        FCB $22
        FDB FINE_PATTERN_802
        FCB $FF
FINE_LIST_515:
        FCB $21
        FDB FINE_PATTERN_1065
        FCB $22
        FDB FINE_PATTERN_804
        FCB $FF
FINE_LIST_516:
        FCB $21
        FDB FINE_PATTERN_1066
        FCB $22
        FDB FINE_PATTERN_806
        FCB $FF
FINE_LIST_517:
        FCB $21
        FDB FINE_PATTERN_1067
        FCB $22
        FDB FINE_PATTERN_809
        FCB $41
        FDB FINE_PATTERN_66
        FCB $FF
FINE_LIST_518:
        FCB $21
        FDB FINE_PATTERN_1068
        FCB $22
        FDB FINE_PATTERN_812
        FCB $41
        FDB FINE_PATTERN_1069
        FCB $FF
FINE_LIST_519:
        FCB $21
        FDB FINE_PATTERN_1070
        FCB $22
        FDB FINE_PATTERN_815
        FCB $41
        FDB FINE_PATTERN_1071
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_520:
        FCB $01
        FDB FINE_PATTERN_1072
        FCB $02
        FDB $73D7
        FCB $21
        FDB FINE_PATTERN_1073
        FCB $22
        FDB $749B
        FCB $FF
FINE_LIST_521:
        FCB $01
        FDB FINE_PATTERN_1074
        FCB $02
        FDB FINE_PATTERN_820
        FCB $21
        FDB FINE_PATTERN_1075
        FCB $22
        FDB FINE_PATTERN_822
        FCB $FF
FINE_LIST_522:
        FCB $01
        FDB FINE_PATTERN_1076
        FCB $02
        FDB $73D5
        FCB $21
        FDB FINE_PATTERN_1077
        FCB $22
        FDB FINE_PATTERN_825
        FCB $FF
FINE_LIST_523:
        FCB $01
        FDB FINE_PATTERN_1078
        FCB $02
        FDB FINE_PATTERN_827
        FCB $21
        FDB FINE_PATTERN_1079
        FCB $22
        FDB FINE_PATTERN_829
        FCB $FF
FINE_LIST_524:
        FCB $01
        FDB FINE_PATTERN_1080
        FCB $02
        FDB FINE_PATTERN_831
        FCB $21
        FDB FINE_PATTERN_1081
        FCB $22
        FDB FINE_PATTERN_833
        FCB $FF
FINE_LIST_525:
        FCB $01
        FDB FINE_PATTERN_1082
        FCB $02
        FDB FINE_PATTERN_834
        FCB $21
        FDB FINE_PATTERN_1083
        FCB $22
        FDB FINE_PATTERN_836
        FCB $FF
FINE_LIST_526:
        FCB $02
        FCB $00
        FCB $C0
        FCB $21
        FDB FINE_PATTERN_1084
        FCB $22
        FDB FINE_PATTERN_838
        FCB $FF
FINE_LIST_527:
        FCB $21
        FDB FINE_PATTERN_1085
        FCB $22
        FDB FINE_PATTERN_840
        FCB $FF
FINE_LIST_528:
        FCB $21
        FDB FINE_PATTERN_1086
        FCB $22
        FCB $00
        FCB $C4
        FCB $FF
FINE_LIST_529:
        FCB $21
        FDB FINE_PATTERN_1087
        FCB $22
        FDB FINE_PATTERN_843
        FCB $FF
FINE_LIST_530:
        FCB $21
        FDB FINE_PATTERN_1088
        FCB $22
        FDB $73DD
        FCB $FF
FINE_LIST_531:
        FCB $21
        FDB FINE_PATTERN_1089
        FCB $22
        FDB FINE_PATTERN_846
        FCB $FF
FINE_LIST_532:
        FCB $21
        FDB FINE_PATTERN_1090
        FCB $22
        FDB FINE_PATTERN_848
        FCB $FF
FINE_LIST_533:
        FCB $21
        FDB FINE_PATTERN_1091
        FCB $22
        FDB FINE_PATTERN_851
        FCB $41
        FCB $00
        FCB $BD
        FCB $FF
FINE_LIST_534:
        FCB $21
        FDB FINE_PATTERN_1092
        FCB $22
        FDB FINE_PATTERN_854
        FCB $41
        FDB FINE_PATTERN_1093
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_535:
        FCB $21
        FDB FINE_PATTERN_1094
        FCB $22
        FDB FINE_PATTERN_857
        FCB $41
        FDB FINE_PATTERN_1095
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_536:
        FCB $01
        FDB FINE_PATTERN_1096
        FCB $02
        FDB FINE_PATTERN_860
        FCB $21
        FDB FINE_PATTERN_1097
        FCB $22
        FDB FINE_PATTERN_862
        FCB $FF
FINE_LIST_537:
        FCB $01
        FDB FINE_PATTERN_1098
        FCB $02
        FDB FINE_PATTERN_864
        FCB $21
        FDB FINE_PATTERN_1099
        FCB $22
        FDB FINE_PATTERN_866
        FCB $FF
FINE_LIST_538:
        FCB $01
        FDB FINE_PATTERN_1100
        FCB $02
        FDB FINE_PATTERN_868
        FCB $21
        FDB FINE_PATTERN_1101
        FCB $22
        FDB FINE_PATTERN_870
        FCB $FF
FINE_LIST_539:
        FCB $01
        FDB FINE_PATTERN_1102
        FCB $02
        FDB FINE_PATTERN_872
        FCB $21
        FDB FINE_PATTERN_1103
        FCB $22
        FDB FINE_PATTERN_874
        FCB $FF
FINE_LIST_540:
        FCB $01
        FDB FINE_PATTERN_1104
        FCB $02
        FDB FINE_PATTERN_876
        FCB $21
        FDB FINE_PATTERN_1105
        FCB $22
        FDB FINE_PATTERN_878
        FCB $FF
FINE_LIST_541:
        FCB $01
        FDB FINE_PATTERN_1106
        FCB $02
        FDB FINE_PATTERN_879
        FCB $21
        FDB FINE_PATTERN_1107
        FCB $22
        FDB FINE_PATTERN_881
        FCB $FF
FINE_LIST_542:
        FCB $02
        FDB FINE_PATTERN_93
        FCB $21
        FDB FINE_PATTERN_1108
        FCB $22
        FDB FINE_PATTERN_883
        FCB $FF
FINE_LIST_543:
        FCB $21
        FDB FINE_PATTERN_1109
        FCB $22
        FDB FINE_PATTERN_885
        FCB $FF
FINE_LIST_544:
        FCB $21
        FDB FINE_PATTERN_1110
        FCB $22
        FDB FINE_PATTERN_887
        FCB $FF
FINE_LIST_545:
        FCB $21
        FDB FINE_PATTERN_1111
        FCB $22
        FDB FINE_PATTERN_889
        FCB $FF
FINE_LIST_546:
        FCB $21
        FDB FINE_PATTERN_1112
        FCB $22
        FDB FINE_PATTERN_891
        FCB $FF
FINE_LIST_547:
        FCB $21
        FDB FINE_PATTERN_1113
        FCB $22
        FDB FINE_PATTERN_893
        FCB $FF
FINE_LIST_548:
        FCB $21
        FDB FINE_PATTERN_1114
        FCB $22
        FDB FINE_PATTERN_895
        FCB $FF
FINE_LIST_549:
        FCB $21
        FDB FINE_PATTERN_1115
        FCB $22
        FDB FINE_PATTERN_898
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_550:
        FCB $21
        FDB FINE_PATTERN_1116
        FCB $22
        FDB FINE_PATTERN_901
        FCB $41
        FDB FINE_PATTERN_1117
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_551:
        FCB $21
        FDB FINE_PATTERN_1118
        FCB $22
        FDB FINE_PATTERN_904
        FCB $41
        FDB FINE_PATTERN_1119
        FCB $42
        FDB $749B
        FCB $FF
FINE_LIST_552:
        FCB $01
        FDB FINE_PATTERN_1120
        FCB $02
        FDB $7664
        FCB $21
        FDB FINE_PATTERN_1121
        FCB $22
        FDB FINE_PATTERN_1122
        FCB $FF
FINE_LIST_553:
        FCB $01
        FDB FINE_PATTERN_1123
        FCB $02
        FDB FINE_PATTERN_908
        FCB $21
        FDB FINE_PATTERN_1124
        FCB $22
        FDB FINE_PATTERN_1125
        FCB $FF
FINE_LIST_554:
        FCB $01
        FDB FINE_PATTERN_1126
        FCB $02
        FDB FINE_PATTERN_911
        FCB $21
        FDB FINE_PATTERN_1127
        FCB $22
        FDB FINE_PATTERN_1128
        FCB $FF
FINE_LIST_555:
        FCB $01
        FDB FINE_PATTERN_1129
        FCB $02
        FDB FINE_PATTERN_914
        FCB $21
        FDB FINE_PATTERN_1130
        FCB $22
        FDB FINE_PATTERN_1131
        FCB $FF
FINE_LIST_556:
        FCB $01
        FDB FINE_PATTERN_1132
        FCB $02
        FDB FINE_PATTERN_917
        FCB $21
        FDB FINE_PATTERN_1133
        FCB $22
        FDB FINE_PATTERN_1134
        FCB $FF
FINE_LIST_557:
        FCB $01
        FDB FINE_PATTERN_1135
        FCB $02
        FDB FINE_PATTERN_920
        FCB $21
        FDB FINE_PATTERN_1136
        FCB $22
        FDB FINE_PATTERN_1137
        FCB $FF
FINE_LIST_558:
        FCB $02
        FCB $00
        FCB $C5
        FCB $21
        FDB FINE_PATTERN_1138
        FCB $22
        FDB FINE_PATTERN_1139
        FCB $FF
FINE_LIST_559:
        FCB $21
        FDB FINE_PATTERN_1140
        FCB $22
        FDB FINE_PATTERN_1141
        FCB $FF
FINE_LIST_560:
        FCB $21
        FDB FINE_PATTERN_1142
        FCB $22
        FDB FINE_PATTERN_1143
        FCB $FF
FINE_LIST_561:
        FCB $21
        FDB FINE_PATTERN_1144
        FCB $22
        FDB FINE_PATTERN_1145
        FCB $FF
FINE_LIST_562:
        FCB $21
        FDB FINE_PATTERN_1146
        FCB $22
        FDB FINE_PATTERN_1147
        FCB $FF
FINE_LIST_563:
        FCB $21
        FDB FINE_PATTERN_1148
        FCB $22
        FDB FINE_PATTERN_1149
        FCB $FF
FINE_LIST_564:
        FCB $21
        FDB FINE_PATTERN_1150
        FCB $22
        FDB FINE_PATTERN_1151
        FCB $FF
FINE_LIST_565:
        FCB $21
        FDB FINE_PATTERN_1152
        FCB $22
        FDB FINE_PATTERN_936
        FCB $42
        FDB FINE_PATTERN_187
        FCB $FF
FINE_LIST_566:
        FCB $21
        FDB FINE_PATTERN_1153
        FCB $22
        FDB FINE_PATTERN_938
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_1154
        FCB $FF
FINE_LIST_567:
        FCB $21
        FDB FINE_PATTERN_1155
        FCB $22
        FDB FINE_PATTERN_940
        FCB $41
        FDB FINE_PATTERN_107
        FCB $42
        FDB FINE_PATTERN_1156
        FCB $FF
FINE_LIST_568:
        FCB $01
        FDB FINE_PATTERN_1157
        FCB $02
        FDB FINE_PATTERN_1158
        FCB $21
        FDB FINE_PATTERN_297
        FCB $22
        FDB FINE_PATTERN_1159
        FCB $FF
FINE_LIST_569:
        FCB $01
        FDB FINE_PATTERN_863
        FCB $02
        FDB FINE_PATTERN_1160
        FCB $21
        FDB FINE_PATTERN_945
        FCB $22
        FDB FINE_PATTERN_1161
        FCB $FF
FINE_LIST_570:
        FCB $01
        FDB FINE_PATTERN_867
        FCB $02
        FDB FINE_PATTERN_1162
        FCB $21
        FDB FINE_PATTERN_1163
        FCB $22
        FDB FINE_PATTERN_1164
        FCB $FF
FINE_LIST_571:
        FCB $01
        FDB FINE_PATTERN_871
        FCB $02
        FDB FINE_PATTERN_1165
        FCB $21
        FDB FINE_PATTERN_1166
        FCB $22
        FDB FINE_PATTERN_1167
        FCB $FF
FINE_LIST_572:
        FCB $01
        FDB FINE_PATTERN_875
        FCB $02
        FDB FINE_PATTERN_1168
        FCB $21
        FDB FINE_PATTERN_1169
        FCB $22
        FDB FINE_PATTERN_1170
        FCB $FF
FINE_LIST_573:
        FCB $01
        FCB $00
        FCB $C1
        FCB $02
        FDB FINE_PATTERN_956
        FCB $21
        FDB FINE_PATTERN_1171
        FCB $22
        FDB FINE_PATTERN_1172
        FCB $FF
FINE_LIST_574:
        FCB $02
        FDB FINE_PATTERN_174
        FCB $21
        FDB FINE_PATTERN_1173
        FCB $22
        FDB FINE_PATTERN_1174
        FCB $FF
FINE_LIST_575:
        FCB $21
        FDB FINE_PATTERN_1175
        FCB $22
        FDB FINE_PATTERN_1176
        FCB $FF
FINE_LIST_576:
        FCB $21
        FDB FINE_PATTERN_1177
        FCB $22
        FDB FINE_PATTERN_1178
        FCB $FF
FINE_LIST_577:
        FCB $21
        FDB FINE_PATTERN_1179
        FCB $22
        FDB FINE_PATTERN_1180
        FCB $FF
FINE_LIST_578:
        FCB $21
        FDB FINE_PATTERN_1181
        FCB $22
        FDB FINE_PATTERN_1182
        FCB $FF
FINE_LIST_579:
        FCB $21
        FDB FINE_PATTERN_1183
        FCB $22
        FDB FINE_PATTERN_1184
        FCB $FF
FINE_LIST_580:
        FCB $21
        FDB FINE_PATTERN_1185
        FCB $22
        FDB FINE_PATTERN_1186
        FCB $FF
FINE_LIST_581:
        FCB $21
        FDB FINE_PATTERN_1187
        FCB $22
        FDB FINE_PATTERN_1188
        FCB $42
        FDB FINE_PATTERN_232
        FCB $FF
FINE_LIST_582:
        FCB $21
        FDB FINE_PATTERN_1189
        FCB $22
        FDB FINE_PATTERN_1190
        FCB $42
        FDB FINE_PATTERN_1191
        FCB $FF
FINE_LIST_583:
        FCB $21
        FDB FINE_PATTERN_1192
        FCB $22
        FDB FINE_PATTERN_1193
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_1194
        FCB $FF
FINE_LIST_584:
        FCB $21
        FDB FINE_PATTERN_1195
        FCB $FF
FINE_LIST_585:
        FCB $21
        FDB FINE_PATTERN_1196
        FCB $22
        FDB FINE_PATTERN_1197
        FCB $FF
FINE_LIST_586:
        FCB $21
        FDB FINE_PATTERN_1198
        FCB $22
        FDB FINE_PATTERN_1199
        FCB $FF
FINE_LIST_587:
        FCB $21
        FDB FINE_PATTERN_1200
        FCB $22
        FDB FINE_PATTERN_1201
        FCB $FF
FINE_LIST_588:
        FCB $21
        FDB FINE_PATTERN_1202
        FCB $22
        FDB FINE_PATTERN_1203
        FCB $FF
FINE_LIST_589:
        FCB $21
        FDB FINE_PATTERN_1204
        FCB $22
        FDB FINE_PATTERN_1205
        FCB $FF
FINE_LIST_590:
        FCB $21
        FDB FINE_PATTERN_1206
        FCB $22
        FDB FINE_PATTERN_1207
        FCB $FF
FINE_LIST_591:
        FCB $21
        FDB FINE_PATTERN_1208
        FCB $22
        FDB FINE_PATTERN_1209
        FCB $FF
FINE_LIST_592:
        FCB $21
        FDB FINE_PATTERN_1210
        FCB $FF
FINE_LIST_593:
        FCB $21
        FDB FINE_PATTERN_1211
        FCB $FF
FINE_LIST_594:
        FCB $21
        FDB FINE_PATTERN_1212
        FCB $FF
FINE_LIST_595:
        FCB $21
        FDB FINE_PATTERN_1213
        FCB $FF
FINE_LIST_596:
        FCB $21
        FDB FINE_PATTERN_1214
        FCB $FF
FINE_LIST_597:
        FCB $21
        FDB FINE_PATTERN_1215
        FCB $FF
FINE_LIST_598:
        FCB $21
        FDB FINE_PATTERN_1216
        FCB $FF
FINE_LIST_599:
        FCB $21
        FDB FINE_PATTERN_1217
        FCB $FF
FINE_LIST_600:
        FCB $21
        FCB $00
        FCB $BC
        FCB $FF
FINE_LIST_601:
        FCB $21
        FDB FINE_PATTERN_1218
        FCB $41
        FDB FINE_PATTERN_1219
        FCB $FF
FINE_LIST_602:
        FCB $21
        FDB FINE_PATTERN_1220
        FCB $41
        FDB FINE_PATTERN_1221
        FCB $FF
FINE_LIST_603:
        FCB $21
        FDB FINE_PATTERN_1222
        FCB $41
        FDB FINE_PATTERN_1223
        FCB $FF
FINE_LIST_604:
        FCB $21
        FDB FINE_PATTERN_93
        FCB $41
        FDB FINE_PATTERN_1224
        FCB $FF
FINE_LIST_605:
        FCB $41
        FDB FINE_PATTERN_1225
        FCB $FF
FINE_LIST_606:
        FCB $41
        FDB FINE_PATTERN_1226
        FCB $FF
FINE_LIST_607:
        FCB $41
        FDB FINE_PATTERN_1227
        FCB $FF
FINE_LIST_608:
        FCB $21
        FDB FINE_PATTERN_1228
        FCB $FF
FINE_LIST_609:
        FCB $21
        FDB FINE_PATTERN_1229
        FCB $FF
FINE_LIST_610:
        FCB $21
        FDB FINE_PATTERN_1230
        FCB $FF
FINE_LIST_611:
        FCB $21
        FDB FINE_PATTERN_1231
        FCB $FF
FINE_LIST_612:
        FCB $21
        FDB FINE_PATTERN_1232
        FCB $FF
FINE_LIST_613:
        FCB $21
        FDB FINE_PATTERN_1233
        FCB $FF
FINE_LIST_614:
        FCB $21
        FDB FINE_PATTERN_1234
        FCB $FF
FINE_LIST_615:
        FCB $21
        FDB FINE_PATTERN_1235
        FCB $FF
FINE_LIST_616:
        FCB $21
        FDB FINE_PATTERN_1236
        FCB $FF
FINE_LIST_617:
        FCB $21
        FDB FINE_PATTERN_1237
        FCB $41
        FDB FINE_PATTERN_1238
        FCB $FF
FINE_LIST_618:
        FCB $21
        FDB FINE_PATTERN_1239
        FCB $41
        FDB FINE_PATTERN_1240
        FCB $FF
FINE_LIST_619:
        FCB $21
        FDB FINE_PATTERN_1241
        FCB $41
        FDB FINE_PATTERN_1242
        FCB $FF
FINE_LIST_620:
        FCB $21
        FDB FINE_PATTERN_174
        FCB $41
        FDB FINE_PATTERN_1243
        FCB $FF
FINE_LIST_621:
        FCB $41
        FDB FINE_PATTERN_1244
        FCB $FF
FINE_LIST_622:
        FCB $41
        FDB FINE_PATTERN_1245
        FCB $FF
FINE_LIST_623:
        FCB $41
        FDB FINE_PATTERN_1246
        FCB $FF
FINE_LIST_624:
        FCB $21
        FDB FINE_PATTERN_1247
        FCB $22
        FDB FINE_PATTERN_1248
        FCB $FF
FINE_LIST_625:
        FCB $21
        FDB FINE_PATTERN_1249
        FCB $22
        FDB FINE_PATTERN_1250
        FCB $FF
FINE_LIST_626:
        FCB $21
        FDB FINE_PATTERN_1251
        FCB $22
        FDB FINE_PATTERN_1252
        FCB $FF
FINE_LIST_627:
        FCB $21
        FDB FINE_PATTERN_1253
        FCB $22
        FDB FINE_PATTERN_4
        FCB $FF
FINE_LIST_628:
        FCB $21
        FDB FINE_PATTERN_1254
        FCB $22
        FDB FINE_PATTERN_1255
        FCB $FF
FINE_LIST_629:
        FCB $21
        FDB FINE_PATTERN_1256
        FCB $22
        FDB FINE_PATTERN_1257
        FCB $FF
FINE_LIST_630:
        FCB $21
        FDB FINE_PATTERN_1258
        FCB $22
        FDB FINE_PATTERN_1259
        FCB $FF
FINE_LIST_631:
        FCB $21
        FDB FINE_PATTERN_1260
        FCB $22
        FDB FINE_PATTERN_1261
        FCB $FF
FINE_LIST_632:
        FCB $21
        FDB FINE_PATTERN_1262
        FCB $22
        FDB FINE_PATTERN_146
        FCB $FF
FINE_LIST_633:
        FCB $21
        FDB FINE_PATTERN_1263
        FCB $22
        FDB FINE_PATTERN_148
        FCB $41
        FDB FINE_PATTERN_1117
        FCB $42
        FCB $00
        FCB $BE
        FCB $FF
FINE_LIST_634:
        FCB $21
        FDB FINE_PATTERN_1264
        FCB $22
        FDB FINE_PATTERN_151
        FCB $41
        FDB FINE_PATTERN_1119
        FCB $42
        FDB FINE_PATTERN_480
        FCB $FF
FINE_LIST_635:
        FCB $21
        FDB FINE_PATTERN_264
        FCB $22
        FCB $00
        FCB $BF
        FCB $41
        FDB FINE_PATTERN_1097
        FCB $42
        FDB FINE_PATTERN_445
        FCB $FF
FINE_LIST_636:
        FCB $21
        FDB FINE_PATTERN_267
        FCB $41
        FDB FINE_PATTERN_1265
        FCB $42
        FDB FINE_PATTERN_448
        FCB $FF
FINE_LIST_637:
        FCB $41
        FDB FINE_PATTERN_1266
        FCB $42
        FDB FINE_PATTERN_1267
        FCB $FF
FINE_LIST_638:
        FCB $41
        FDB FINE_PATTERN_1268
        FCB $42
        FDB FINE_PATTERN_1269
        FCB $FF
FINE_LIST_639:
        FCB $41
        FDB FINE_PATTERN_1270
        FCB $42
        FDB FINE_PATTERN_1271
        FCB $FF
FINE_LIST_640:
        FCB $21
        FDB FINE_PATTERN_1272
        FCB $22
        FDB FINE_PATTERN_1273
        FCB $FF
FINE_LIST_641:
        FCB $21
        FDB FINE_PATTERN_1274
        FCB $22
        FDB FINE_PATTERN_1275
        FCB $FF
FINE_LIST_642:
        FCB $21
        FDB FINE_PATTERN_1276
        FCB $22
        FDB FINE_PATTERN_1277
        FCB $FF
FINE_LIST_643:
        FCB $21
        FDB FINE_PATTERN_1278
        FCB $22
        FDB FINE_PATTERN_1279
        FCB $FF
FINE_LIST_644:
        FCB $21
        FDB FINE_PATTERN_1280
        FCB $22
        FDB FINE_PATTERN_1281
        FCB $FF
FINE_LIST_645:
        FCB $21
        FDB FINE_PATTERN_1282
        FCB $22
        FDB FINE_PATTERN_1283
        FCB $FF
FINE_LIST_646:
        FCB $21
        FDB FINE_PATTERN_1284
        FCB $22
        FDB FINE_PATTERN_1285
        FCB $FF
FINE_LIST_647:
        FCB $21
        FDB FINE_PATTERN_1286
        FCB $22
        FDB FINE_PATTERN_1287
        FCB $FF
FINE_LIST_648:
        FCB $21
        FDB FINE_PATTERN_1288
        FCB $22
        FDB FINE_PATTERN_1289
        FCB $FF
FINE_LIST_649:
        FCB $21
        FDB FINE_PATTERN_871
        FCB $22
        FDB FINE_PATTERN_1290
        FCB $42
        FDB FINE_PATTERN_1291
        FCB $FF
FINE_LIST_650:
        FCB $21
        FDB FINE_PATTERN_875
        FCB $22
        FDB FINE_PATTERN_1292
        FCB $41
        FCB $00
        FCB $BD
        FCB $42
        FDB FINE_PATTERN_1293
        FCB $FF
FINE_LIST_651:
        FCB $21
        FCB $00
        FCB $C1
        FCB $22
        FDB FINE_PATTERN_791
        FCB $41
        FDB FINE_PATTERN_297
        FCB $42
        FDB FINE_PATTERN_1294
        FCB $FF
FINE_LIST_652:
        FCB $22
        FDB FINE_PATTERN_219
        FCB $41
        FDB FINE_PATTERN_301
        FCB $42
        FDB FINE_PATTERN_1295
        FCB $FF
FINE_LIST_653:
        FCB $41
        FDB FINE_PATTERN_1296
        FCB $42
        FDB FINE_PATTERN_1297
        FCB $FF
FINE_LIST_654:
        FCB $41
        FDB FINE_PATTERN_1298
        FCB $42
        FDB FINE_PATTERN_1299
        FCB $FF
FINE_LIST_655:
        FCB $41
        FDB FINE_PATTERN_1300
        FCB $42
        FDB FINE_PATTERN_1301
        FCB $FF
FINE_GROUP_0:
        FCB $02
        FDB FINE_LIST_0
        FDB FINE_LIST_1
        FDB FINE_LIST_2
        FDB FINE_LIST_3
        FDB FINE_LIST_4
        FDB FINE_LIST_5
        FDB FINE_LIST_6
        FDB FINE_LIST_7
FINE_GROUP_2:
        FCB $02
        FDB FINE_LIST_8
        FDB FINE_LIST_9
        FDB FINE_LIST_10
        FDB FINE_LIST_11
        FDB FINE_LIST_12
        FDB FINE_LIST_13
        FDB FINE_LIST_14
        FDB FINE_LIST_15
FINE_GROUP_3:
        FCB $02
        FDB FINE_LIST_16
        FDB FINE_LIST_17
        FDB FINE_LIST_18
        FDB FINE_LIST_19
        FDB FINE_LIST_20
        FDB FINE_LIST_21
        FDB FINE_LIST_22
        FDB FINE_LIST_23
FINE_GROUP_4:
        FCB $02
        FDB FINE_LIST_24
        FDB FINE_LIST_25
        FDB FINE_LIST_26
        FDB FINE_LIST_27
        FDB FINE_LIST_28
        FDB FINE_LIST_29
        FDB FINE_LIST_30
        FDB FINE_LIST_31
FINE_GROUP_5:
        FCB $20
        FDB FINE_LIST_32
        FDB FINE_LIST_33
        FDB FINE_LIST_34
        FDB FINE_LIST_35
        FDB FINE_LIST_36
        FDB FINE_LIST_37
        FDB FINE_LIST_38
        FDB FINE_LIST_39
        FDB FINE_LIST_40
        FDB FINE_LIST_41
        FDB FINE_LIST_42
        FDB FINE_LIST_43
        FDB FINE_LIST_44
        FDB FINE_LIST_45
        FDB FINE_LIST_46
        FDB FINE_LIST_47
        FDB FINE_LIST_48
        FDB FINE_LIST_49
        FDB FINE_LIST_50
        FDB FINE_LIST_51
        FDB FINE_LIST_52
        FDB FINE_LIST_53
        FDB FINE_LIST_54
        FDB FINE_LIST_55
        FDB FINE_LIST_56
        FDB FINE_LIST_57
        FDB FINE_LIST_58
        FDB FINE_LIST_59
        FDB FINE_LIST_60
        FDB FINE_LIST_61
        FDB FINE_LIST_62
        FDB FINE_LIST_63
        FDB FINE_LIST_64
        FDB FINE_LIST_65
        FDB FINE_LIST_66
        FDB FINE_LIST_67
        FDB FINE_LIST_68
        FDB FINE_LIST_69
        FDB FINE_LIST_70
        FDB FINE_LIST_71
        FDB FINE_LIST_72
        FDB FINE_LIST_73
        FDB FINE_LIST_74
        FDB FINE_LIST_75
        FDB FINE_LIST_76
        FDB FINE_LIST_77
        FDB FINE_LIST_78
        FDB FINE_LIST_79
        FDB FINE_LIST_80
        FDB FINE_LIST_81
        FDB FINE_LIST_82
        FDB FINE_LIST_83
        FDB FINE_LIST_84
        FDB FINE_LIST_85
        FDB FINE_LIST_86
        FDB FINE_LIST_87
        FDB FINE_LIST_88
        FDB FINE_LIST_89
        FDB FINE_LIST_90
        FDB FINE_LIST_91
        FDB FINE_LIST_92
        FDB FINE_LIST_93
        FDB FINE_LIST_94
        FDB FINE_LIST_95
        FDB FINE_LIST_96
        FDB FINE_LIST_97
        FDB FINE_LIST_98
        FDB FINE_LIST_99
        FDB FINE_LIST_100
        FDB FINE_LIST_101
        FDB FINE_LIST_102
        FDB FINE_LIST_103
        FDB FINE_LIST_104
        FDB FINE_LIST_105
        FDB FINE_LIST_106
        FDB FINE_LIST_107
        FDB FINE_LIST_108
        FDB FINE_LIST_109
        FDB FINE_LIST_110
        FDB FINE_LIST_111
        FDB FINE_LIST_112
        FDB FINE_LIST_113
        FDB FINE_LIST_114
        FDB FINE_LIST_115
        FDB FINE_LIST_116
        FDB FINE_LIST_117
        FDB FINE_LIST_118
        FDB FINE_LIST_119
        FDB FINE_LIST_120
        FDB FINE_LIST_121
        FDB FINE_LIST_122
        FDB FINE_LIST_123
        FDB FINE_LIST_124
        FDB FINE_LIST_125
        FDB FINE_LIST_126
        FDB FINE_LIST_127
        FDB FINE_LIST_128
        FDB FINE_LIST_129
        FDB FINE_LIST_130
        FDB FINE_LIST_131
        FDB FINE_LIST_132
        FDB FINE_LIST_133
        FDB FINE_LIST_134
        FDB FINE_LIST_135
        FDB FINE_LIST_136
        FDB FINE_LIST_137
        FDB FINE_LIST_138
        FDB FINE_LIST_139
        FDB FINE_LIST_140
        FDB FINE_LIST_141
        FDB FINE_LIST_142
        FDB FINE_LIST_143
        FDB FINE_LIST_144
        FDB FINE_LIST_145
        FDB FINE_LIST_146
        FDB FINE_LIST_147
        FDB FINE_LIST_148
        FDB FINE_LIST_149
        FDB FINE_LIST_150
        FDB FINE_LIST_151
        FDB FINE_LIST_152
        FDB FINE_LIST_153
        FDB FINE_LIST_154
        FDB FINE_LIST_155
        FDB FINE_LIST_156
        FDB FINE_LIST_157
        FDB FINE_LIST_158
        FDB FINE_LIST_159
FINE_GROUP_6:
        FCB $20
        FDB FINE_LIST_160
        FDB FINE_LIST_161
        FDB FINE_LIST_162
        FDB FINE_LIST_163
        FDB FINE_LIST_164
        FDB FINE_LIST_165
        FDB FINE_LIST_166
        FDB FINE_LIST_167
        FDB FINE_LIST_168
        FDB FINE_LIST_169
        FDB FINE_LIST_170
        FDB FINE_LIST_171
        FDB FINE_LIST_172
        FDB FINE_LIST_173
        FDB FINE_LIST_174
        FDB FINE_LIST_175
        FDB FINE_LIST_176
        FDB FINE_LIST_177
        FDB FINE_LIST_178
        FDB FINE_LIST_179
        FDB FINE_LIST_180
        FDB FINE_LIST_181
        FDB FINE_LIST_182
        FDB FINE_LIST_183
        FDB FINE_LIST_184
        FDB FINE_LIST_185
        FDB FINE_LIST_186
        FDB FINE_LIST_187
        FDB FINE_LIST_188
        FDB FINE_LIST_189
        FDB FINE_LIST_190
        FDB FINE_LIST_191
        FDB FINE_LIST_192
        FDB FINE_LIST_193
        FDB FINE_LIST_194
        FDB FINE_LIST_195
        FDB FINE_LIST_196
        FDB FINE_LIST_197
        FDB FINE_LIST_198
        FDB FINE_LIST_199
        FDB FINE_LIST_200
        FDB FINE_LIST_201
        FDB FINE_LIST_202
        FDB FINE_LIST_203
        FDB FINE_LIST_204
        FDB FINE_LIST_205
        FDB FINE_LIST_206
        FDB FINE_LIST_207
        FDB FINE_LIST_208
        FDB FINE_LIST_209
        FDB FINE_LIST_210
        FDB FINE_LIST_211
        FDB FINE_LIST_212
        FDB FINE_LIST_213
        FDB FINE_LIST_214
        FDB FINE_LIST_215
        FDB FINE_LIST_216
        FDB FINE_LIST_217
        FDB FINE_LIST_218
        FDB FINE_LIST_219
        FDB FINE_LIST_220
        FDB FINE_LIST_221
        FDB FINE_LIST_222
        FDB FINE_LIST_223
        FDB FINE_LIST_224
        FDB FINE_LIST_225
        FDB FINE_LIST_226
        FDB FINE_LIST_227
        FDB FINE_LIST_228
        FDB FINE_LIST_229
        FDB FINE_LIST_230
        FDB FINE_LIST_231
        FDB FINE_LIST_232
        FDB FINE_LIST_233
        FDB FINE_LIST_234
        FDB FINE_LIST_235
        FDB FINE_LIST_236
        FDB FINE_LIST_237
        FDB FINE_LIST_238
        FDB FINE_LIST_239
        FDB FINE_LIST_240
        FDB FINE_LIST_241
        FDB FINE_LIST_242
        FDB FINE_LIST_243
        FDB FINE_LIST_244
        FDB FINE_LIST_245
        FDB FINE_LIST_246
        FDB FINE_LIST_247
        FDB FINE_LIST_248
        FDB FINE_LIST_249
        FDB FINE_LIST_250
        FDB FINE_LIST_251
        FDB FINE_LIST_252
        FDB FINE_LIST_253
        FDB FINE_LIST_254
        FDB FINE_LIST_255
        FDB FINE_LIST_256
        FDB FINE_LIST_257
        FDB FINE_LIST_258
        FDB FINE_LIST_259
        FDB FINE_LIST_260
        FDB FINE_LIST_261
        FDB FINE_LIST_262
        FDB FINE_LIST_263
        FDB FINE_LIST_264
        FDB FINE_LIST_265
        FDB FINE_LIST_266
        FDB FINE_LIST_267
        FDB FINE_LIST_268
        FDB FINE_LIST_269
        FDB FINE_LIST_270
        FDB FINE_LIST_271
        FDB FINE_LIST_272
        FDB FINE_LIST_273
        FDB FINE_LIST_274
        FDB FINE_LIST_275
        FDB FINE_LIST_276
        FDB FINE_LIST_277
        FDB FINE_LIST_278
        FDB FINE_LIST_279
        FDB FINE_LIST_280
        FDB FINE_LIST_281
        FDB FINE_LIST_282
        FDB FINE_LIST_283
        FDB FINE_LIST_284
        FDB FINE_LIST_285
        FDB FINE_LIST_286
        FDB FINE_LIST_287
FINE_GROUP_7:
        FCB $02
        FDB FINE_LIST_288
        FDB FINE_LIST_289
        FDB FINE_LIST_290
        FDB FINE_LIST_291
        FDB FINE_LIST_292
        FDB FINE_LIST_293
        FDB FINE_LIST_294
        FDB FINE_LIST_295
FINE_GROUP_8:
        FCB $02
        FDB FINE_LIST_296
        FDB FINE_LIST_297
        FDB FINE_LIST_298
        FDB FINE_LIST_299
        FDB FINE_LIST_300
        FDB FINE_LIST_301
        FDB FINE_LIST_302
        FDB FINE_LIST_303
FINE_GROUP_10:
        FCB $02
        FDB FINE_LIST_304
        FDB FINE_LIST_305
        FDB FINE_LIST_306
        FDB FINE_LIST_307
        FDB FINE_LIST_308
        FDB FINE_LIST_309
        FDB FINE_LIST_310
        FDB FINE_LIST_311
FINE_GROUP_11:
        FCB $02
        FDB FINE_LIST_312
        FDB FINE_LIST_313
        FDB FINE_LIST_314
        FDB FINE_LIST_315
        FDB FINE_LIST_316
        FDB FINE_LIST_317
        FDB FINE_LIST_318
        FDB FINE_LIST_319
FINE_GROUP_12:
        FCB $02
        FDB FINE_LIST_320
        FDB FINE_LIST_321
        FDB FINE_LIST_322
        FDB FINE_LIST_323
        FDB FINE_LIST_324
        FDB FINE_LIST_325
        FDB FINE_LIST_326
        FDB FINE_LIST_327
FINE_GROUP_13:
        FCB $20
        FDB FINE_LIST_328
        FDB FINE_LIST_329
        FDB FINE_LIST_330
        FDB FINE_LIST_331
        FDB FINE_LIST_332
        FDB FINE_LIST_333
        FDB FINE_LIST_334
        FDB FINE_LIST_335
        FDB FINE_LIST_336
        FDB FINE_LIST_337
        FDB FINE_LIST_338
        FDB FINE_LIST_339
        FDB FINE_LIST_340
        FDB FINE_LIST_341
        FDB FINE_LIST_342
        FDB FINE_LIST_343
        FDB FINE_LIST_344
        FDB FINE_LIST_345
        FDB FINE_LIST_346
        FDB FINE_LIST_347
        FDB FINE_LIST_348
        FDB FINE_LIST_349
        FDB FINE_LIST_350
        FDB FINE_LIST_351
        FDB FINE_LIST_352
        FDB FINE_LIST_353
        FDB FINE_LIST_354
        FDB FINE_LIST_355
        FDB FINE_LIST_356
        FDB FINE_LIST_357
        FDB FINE_LIST_358
        FDB FINE_LIST_359
        FDB FINE_LIST_360
        FDB FINE_LIST_361
        FDB FINE_LIST_362
        FDB FINE_LIST_363
        FDB FINE_LIST_364
        FDB FINE_LIST_365
        FDB FINE_LIST_366
        FDB FINE_LIST_367
        FDB FINE_LIST_368
        FDB FINE_LIST_369
        FDB FINE_LIST_370
        FDB FINE_LIST_371
        FDB FINE_LIST_372
        FDB FINE_LIST_373
        FDB FINE_LIST_374
        FDB FINE_LIST_375
        FDB FINE_LIST_376
        FDB FINE_LIST_377
        FDB FINE_LIST_378
        FDB FINE_LIST_379
        FDB FINE_LIST_380
        FDB FINE_LIST_381
        FDB FINE_LIST_382
        FDB FINE_LIST_383
        FDB FINE_LIST_384
        FDB FINE_LIST_385
        FDB FINE_LIST_386
        FDB FINE_LIST_387
        FDB FINE_LIST_388
        FDB FINE_LIST_389
        FDB FINE_LIST_390
        FDB FINE_LIST_391
        FDB FINE_LIST_392
        FDB FINE_LIST_393
        FDB FINE_LIST_394
        FDB FINE_LIST_395
        FDB FINE_LIST_396
        FDB FINE_LIST_397
        FDB FINE_LIST_398
        FDB FINE_LIST_399
        FDB FINE_LIST_400
        FDB FINE_LIST_401
        FDB FINE_LIST_402
        FDB FINE_LIST_403
        FDB FINE_LIST_404
        FDB FINE_LIST_405
        FDB FINE_LIST_406
        FDB FINE_LIST_407
        FDB FINE_LIST_408
        FDB FINE_LIST_409
        FDB FINE_LIST_410
        FDB FINE_LIST_411
        FDB FINE_LIST_412
        FDB FINE_LIST_413
        FDB FINE_LIST_414
        FDB FINE_LIST_415
        FDB FINE_LIST_416
        FDB FINE_LIST_417
        FDB FINE_LIST_418
        FDB FINE_LIST_419
        FDB FINE_LIST_420
        FDB FINE_LIST_421
        FDB FINE_LIST_422
        FDB FINE_LIST_423
        FDB FINE_LIST_424
        FDB FINE_LIST_425
        FDB FINE_LIST_426
        FDB FINE_LIST_427
        FDB FINE_LIST_428
        FDB FINE_LIST_429
        FDB FINE_LIST_430
        FDB FINE_LIST_431
        FDB FINE_LIST_432
        FDB FINE_LIST_433
        FDB FINE_LIST_434
        FDB FINE_LIST_435
        FDB FINE_LIST_436
        FDB FINE_LIST_437
        FDB FINE_LIST_438
        FDB FINE_LIST_439
        FDB FINE_LIST_440
        FDB FINE_LIST_441
        FDB FINE_LIST_442
        FDB FINE_LIST_443
        FDB FINE_LIST_444
        FDB FINE_LIST_445
        FDB FINE_LIST_446
        FDB FINE_LIST_447
        FDB FINE_LIST_448
        FDB FINE_LIST_449
        FDB FINE_LIST_450
        FDB FINE_LIST_451
        FDB FINE_LIST_452
        FDB FINE_LIST_453
        FDB FINE_LIST_454
        FDB FINE_LIST_455
FINE_GROUP_14:
        FCB $20
        FDB FINE_LIST_456
        FDB FINE_LIST_457
        FDB FINE_LIST_458
        FDB FINE_LIST_459
        FDB FINE_LIST_460
        FDB FINE_LIST_461
        FDB FINE_LIST_462
        FDB FINE_LIST_463
        FDB FINE_LIST_464
        FDB FINE_LIST_465
        FDB FINE_LIST_466
        FDB FINE_LIST_467
        FDB FINE_LIST_468
        FDB FINE_LIST_469
        FDB FINE_LIST_470
        FDB FINE_LIST_471
        FDB FINE_LIST_472
        FDB FINE_LIST_473
        FDB FINE_LIST_474
        FDB FINE_LIST_475
        FDB FINE_LIST_476
        FDB FINE_LIST_477
        FDB FINE_LIST_478
        FDB FINE_LIST_479
        FDB FINE_LIST_480
        FDB FINE_LIST_481
        FDB FINE_LIST_482
        FDB FINE_LIST_483
        FDB FINE_LIST_484
        FDB FINE_LIST_485
        FDB FINE_LIST_486
        FDB FINE_LIST_487
        FDB FINE_LIST_488
        FDB FINE_LIST_489
        FDB FINE_LIST_490
        FDB FINE_LIST_491
        FDB FINE_LIST_492
        FDB FINE_LIST_493
        FDB FINE_LIST_494
        FDB FINE_LIST_495
        FDB FINE_LIST_496
        FDB FINE_LIST_497
        FDB FINE_LIST_498
        FDB FINE_LIST_499
        FDB FINE_LIST_500
        FDB FINE_LIST_501
        FDB FINE_LIST_502
        FDB FINE_LIST_503
        FDB FINE_LIST_504
        FDB FINE_LIST_505
        FDB FINE_LIST_506
        FDB FINE_LIST_507
        FDB FINE_LIST_508
        FDB FINE_LIST_509
        FDB FINE_LIST_510
        FDB FINE_LIST_511
        FDB FINE_LIST_512
        FDB FINE_LIST_513
        FDB FINE_LIST_514
        FDB FINE_LIST_515
        FDB FINE_LIST_516
        FDB FINE_LIST_517
        FDB FINE_LIST_518
        FDB FINE_LIST_519
        FDB FINE_LIST_520
        FDB FINE_LIST_521
        FDB FINE_LIST_522
        FDB FINE_LIST_523
        FDB FINE_LIST_524
        FDB FINE_LIST_525
        FDB FINE_LIST_526
        FDB FINE_LIST_527
        FDB FINE_LIST_528
        FDB FINE_LIST_529
        FDB FINE_LIST_530
        FDB FINE_LIST_531
        FDB FINE_LIST_532
        FDB FINE_LIST_533
        FDB FINE_LIST_534
        FDB FINE_LIST_535
        FDB FINE_LIST_536
        FDB FINE_LIST_537
        FDB FINE_LIST_538
        FDB FINE_LIST_539
        FDB FINE_LIST_540
        FDB FINE_LIST_541
        FDB FINE_LIST_542
        FDB FINE_LIST_543
        FDB FINE_LIST_544
        FDB FINE_LIST_545
        FDB FINE_LIST_546
        FDB FINE_LIST_547
        FDB FINE_LIST_548
        FDB FINE_LIST_549
        FDB FINE_LIST_550
        FDB FINE_LIST_551
        FDB FINE_LIST_552
        FDB FINE_LIST_553
        FDB FINE_LIST_554
        FDB FINE_LIST_555
        FDB FINE_LIST_556
        FDB FINE_LIST_557
        FDB FINE_LIST_558
        FDB FINE_LIST_559
        FDB FINE_LIST_560
        FDB FINE_LIST_561
        FDB FINE_LIST_562
        FDB FINE_LIST_563
        FDB FINE_LIST_564
        FDB FINE_LIST_565
        FDB FINE_LIST_566
        FDB FINE_LIST_567
        FDB FINE_LIST_568
        FDB FINE_LIST_569
        FDB FINE_LIST_570
        FDB FINE_LIST_571
        FDB FINE_LIST_572
        FDB FINE_LIST_573
        FDB FINE_LIST_574
        FDB FINE_LIST_575
        FDB FINE_LIST_576
        FDB FINE_LIST_577
        FDB FINE_LIST_578
        FDB FINE_LIST_579
        FDB FINE_LIST_580
        FDB FINE_LIST_581
        FDB FINE_LIST_582
        FDB FINE_LIST_583
FINE_GROUP_15:
        FCB $02
        FDB FINE_LIST_584
        FDB FINE_LIST_585
        FDB FINE_LIST_586
        FDB FINE_LIST_587
        FDB FINE_LIST_588
        FDB FINE_LIST_589
        FDB FINE_LIST_590
        FDB FINE_LIST_591
FINE_GROUP_24:
        FCB $20
        FDB FINE_LIST_592
        FDB FINE_LIST_593
        FDB FINE_LIST_594
        FDB FINE_LIST_595
        FDB FINE_LIST_596
        FDB FINE_LIST_597
        FDB FINE_LIST_598
        FDB FINE_LIST_599
        FDB FINE_LIST_600
        FDB FINE_LIST_601
        FDB FINE_LIST_602
        FDB FINE_LIST_603
        FDB FINE_LIST_604
        FDB FINE_LIST_605
        FDB FINE_LIST_606
        FDB FINE_LIST_607
        FDB FINE_LIST_592
        FDB FINE_LIST_593
        FDB FINE_LIST_594
        FDB FINE_LIST_595
        FDB FINE_LIST_596
        FDB FINE_LIST_597
        FDB FINE_LIST_598
        FDB FINE_LIST_599
        FDB FINE_LIST_600
        FDB FINE_LIST_601
        FDB FINE_LIST_602
        FDB FINE_LIST_603
        FDB FINE_LIST_604
        FDB FINE_LIST_605
        FDB FINE_LIST_606
        FDB FINE_LIST_607
        FDB FINE_LIST_608
        FDB FINE_LIST_609
        FDB FINE_LIST_610
        FDB FINE_LIST_611
        FDB FINE_LIST_612
        FDB FINE_LIST_613
        FDB FINE_LIST_614
        FDB FINE_LIST_615
        FDB FINE_LIST_616
        FDB FINE_LIST_617
        FDB FINE_LIST_618
        FDB FINE_LIST_619
        FDB FINE_LIST_620
        FDB FINE_LIST_621
        FDB FINE_LIST_622
        FDB FINE_LIST_623
        FDB FINE_LIST_608
        FDB FINE_LIST_609
        FDB FINE_LIST_610
        FDB FINE_LIST_611
        FDB FINE_LIST_612
        FDB FINE_LIST_613
        FDB FINE_LIST_614
        FDB FINE_LIST_615
        FDB FINE_LIST_616
        FDB FINE_LIST_617
        FDB FINE_LIST_618
        FDB FINE_LIST_619
        FDB FINE_LIST_620
        FDB FINE_LIST_621
        FDB FINE_LIST_622
        FDB FINE_LIST_623
        FDB FINE_LIST_624
        FDB FINE_LIST_625
        FDB FINE_LIST_626
        FDB FINE_LIST_627
        FDB FINE_LIST_628
        FDB FINE_LIST_629
        FDB FINE_LIST_630
        FDB FINE_LIST_631
        FDB FINE_LIST_632
        FDB FINE_LIST_633
        FDB FINE_LIST_634
        FDB FINE_LIST_635
        FDB FINE_LIST_636
        FDB FINE_LIST_637
        FDB FINE_LIST_638
        FDB FINE_LIST_639
        FDB FINE_LIST_624
        FDB FINE_LIST_625
        FDB FINE_LIST_626
        FDB FINE_LIST_627
        FDB FINE_LIST_628
        FDB FINE_LIST_629
        FDB FINE_LIST_630
        FDB FINE_LIST_631
        FDB FINE_LIST_632
        FDB FINE_LIST_633
        FDB FINE_LIST_634
        FDB FINE_LIST_635
        FDB FINE_LIST_636
        FDB FINE_LIST_637
        FDB FINE_LIST_638
        FDB FINE_LIST_639
        FDB FINE_LIST_640
        FDB FINE_LIST_641
        FDB FINE_LIST_642
        FDB FINE_LIST_643
        FDB FINE_LIST_644
        FDB FINE_LIST_645
        FDB FINE_LIST_646
        FDB FINE_LIST_647
        FDB FINE_LIST_648
        FDB FINE_LIST_649
        FDB FINE_LIST_650
        FDB FINE_LIST_651
        FDB FINE_LIST_652
        FDB FINE_LIST_653
        FDB FINE_LIST_654
        FDB FINE_LIST_655
        FDB FINE_LIST_640
        FDB FINE_LIST_641
        FDB FINE_LIST_642
        FDB FINE_LIST_643
        FDB FINE_LIST_644
        FDB FINE_LIST_645
        FDB FINE_LIST_646
        FDB FINE_LIST_647
        FDB FINE_LIST_648
        FDB FINE_LIST_649
        FDB FINE_LIST_650
        FDB FINE_LIST_651
        FDB FINE_LIST_652
        FDB FINE_LIST_653
        FDB FINE_LIST_654
        FDB FINE_LIST_655
RISE_TABLE:
        FDB FINE_PATTERN_1302
        FDB FINE_PATTERN_1303
        FDB FINE_PATTERN_683
        FDB FINE_PATTERN_662
        FDB FINE_PATTERN_666
        FDB FINE_PATTERN_670
        FDB FINE_PATTERN_1304
FINE_GROUPS:
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_2
        FDB FINE_GROUP_3
        FDB FINE_GROUP_4
        FDB FINE_GROUP_5
        FDB FINE_GROUP_6
        FDB FINE_GROUP_7
        FDB FINE_GROUP_8
        FDB FINE_GROUP_8
        FDB FINE_GROUP_10
        FDB FINE_GROUP_11
        FDB FINE_GROUP_12
        FDB FINE_GROUP_13
        FDB FINE_GROUP_14
        FDB FINE_GROUP_15
        FDB FINE_GROUP_5
        FDB FINE_GROUP_13
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_0
        FDB FINE_GROUP_24
        FDB FINE_GROUP_24
BACKGROUND:
BG_CELL_0:
        FCB $80
BG_CELL_1:
        FCB $80
BG_CELL_2:
        FCB $80
BG_CELL_3:
        FCB $80
BG_CELL_4:
        FCB $80
BG_CELL_5:
        FCB $80
BG_CELL_6:
        FCB $80
BG_CELL_7:
        FCB $80
BG_CELL_8:
        FCB $80
BG_CELL_9:
        FCB $80
BG_CELL_10:
        FCB $80
BG_CELL_11:
        FCB $80
BG_CELL_12:
        FCB $80
BG_CELL_13:
        FCB $80
BG_CELL_14:
        FCB $80
BG_CELL_15:
        FCB $80
BG_CELL_16:
        FCB $80
BG_CELL_17:
        FCB $80
BG_CELL_18:
        FCB $80
BG_CELL_19:
        FCB $80
BG_CELL_20:
        FCB $80
BG_CELL_21:
        FCB $80
BG_CELL_22:
        FCB $80
BG_CELL_23:
        FCB $80
BG_CELL_24:
        FCB $80
BG_CELL_25:
        FCB $80
BG_CELL_26:
        FCB $80
BG_CELL_27:
        FCB $80
BG_CELL_28:
        FCB $80
BG_CELL_29:
        FCB $80
BG_CELL_30:
        FCB $80
BG_CELL_31:
        FCB $80
BG_CELL_32:
        FCB $80
BG_CELL_33:
        FCB $80
BG_CELL_34:
        FCB $80
BG_CELL_35:
        FCB $80
BG_CELL_36:
        FCB $80
BG_CELL_37:
        FCB $80
BG_CELL_38:
        FCB $80
BG_CELL_39:
        FCB $80
BG_CELL_40:
        FCB $80
BG_CELL_41:
        FCB $80
BG_CELL_42:
        FCB $80
BG_CELL_43:
        FCB $80
BG_CELL_44:
        FCB $80
BG_CELL_45:
        FCB $80
BG_CELL_46:
        FCB $80
BG_CELL_47:
        FCB $80
BG_CELL_48:
        FCB $80
BG_CELL_49:
        FCB $80
BG_CELL_50:
        FCB $80
BG_CELL_51:
        FCB $80
BG_CELL_52:
        FCB $80
BG_CELL_53:
        FCB $80
BG_CELL_54:
        FCB $80
BG_CELL_55:
        FCB $80
BG_CELL_56:
        FCB $80
BG_CELL_57:
        FCB $80
BG_CELL_58:
        FCB $80
BG_CELL_59:
        FCB $80
BG_CELL_60:
        FCB $80
BG_CELL_61:
        FCB $80
BG_CELL_62:
        FCB $80
BG_CELL_63:
        FCB $80
BG_CELL_64:
        FCB $80
BG_CELL_65:
        FCB $80
BG_CELL_66:
        FCB $80
BG_CELL_67:
        FCB $80
BG_CELL_68:
        FCB $80
BG_CELL_69:
        FCB $80
BG_CELL_70:
        FCB $80
BG_CELL_71:
        FCB $80
BG_CELL_72:
        FCB $80
BG_CELL_73:
        FCB $80
BG_CELL_74:
        FCB $80
BG_CELL_75:
        FCB $80
BG_CELL_76:
        FCB $80
BG_CELL_77:
        FCB $80
BG_CELL_78:
        FCB $80
BG_CELL_79:
        FCB $80
BG_CELL_80:
        FCB $80
BG_CELL_81:
        FCB $80
BG_CELL_82:
        FCB $80
BG_CELL_83:
        FCB $80
BG_CELL_84:
        FCB $80
BG_CELL_85:
        FCB $80
BG_CELL_86:
        FCB $80
BG_CELL_87:
        FCB $80
BG_CELL_88:
        FCB $80
BG_CELL_89:
        FCB $80
BG_CELL_90:
        FCB $80
BG_CELL_91:
        FCB $80
BG_CELL_92:
        FCB $80
BG_CELL_93:
        FCB $80
BG_CELL_94:
        FCB $80
BG_CELL_95:
        FCB $80
BG_CELL_96:
        FCB $81
BG_CELL_97:
        FCB $81
BG_CELL_98:
        FCB $81
BG_CELL_99:
        FCB $81
BG_CELL_100:
        FCB $80
BG_CELL_101:
        FCB $80
BG_CELL_102:
        FCB $80
BG_CELL_103:
        FCB $80
BG_CELL_104:
        FCB $80
BG_CELL_105:
        FCB $80
BG_CELL_106:
        FCB $80
BG_CELL_107:
        FCB $81
BG_CELL_108:
        FCB $81
BG_CELL_109:
        FCB $81
BG_CELL_110:
        FCB $81
BG_CELL_111:
        FCB $81
BG_CELL_112:
        FCB $81
BG_CELL_113:
        FCB $81
BG_CELL_114:
        FCB $81
BG_CELL_115:
        FCB $81
BG_CELL_116:
        FCB $81
BG_CELL_117:
        FCB $80
BG_CELL_118:
        FCB $80
BG_CELL_119:
        FCB $80
BG_CELL_120:
        FCB $80
BG_CELL_121:
        FCB $80
BG_CELL_122:
        FCB $80
BG_CELL_123:
        FCB $80
BG_CELL_124:
        FCB $81
BG_CELL_125:
        FCB $81
BG_CELL_126:
        FCB $81
BG_CELL_127:
        FCB $81
BG_CELL_128:
        FCB $80
BG_CELL_129:
        FCB $80
BG_CELL_130:
        FCB $80
BG_CELL_131:
        FCB $80
BG_CELL_132:
        FCB $80
BG_CELL_133:
        FCB $80
BG_CELL_134:
        FCB $80
BG_CELL_135:
        FCB $80
BG_CELL_136:
        FCB $80
BG_CELL_137:
        FCB $80
BG_CELL_138:
        FCB $80
BG_CELL_139:
        FCB $80
BG_CELL_140:
        FCB $80
BG_CELL_141:
        FCB $80
BG_CELL_142:
        FCB $80
BG_CELL_143:
        FCB $80
BG_CELL_144:
        FCB $80
BG_CELL_145:
        FCB $80
BG_CELL_146:
        FCB $80
BG_CELL_147:
        FCB $80
BG_CELL_148:
        FCB $80
BG_CELL_149:
        FCB $80
BG_CELL_150:
        FCB $80
BG_CELL_151:
        FCB $80
BG_CELL_152:
        FCB $80
BG_CELL_153:
        FCB $80
BG_CELL_154:
        FCB $80
BG_CELL_155:
        FCB $80
BG_CELL_156:
        FCB $80
BG_CELL_157:
        FCB $80
BG_CELL_158:
        FCB $80
BG_CELL_159:
        FCB $80
BG_CELL_160:
        FCB $80
BG_CELL_161:
        FCB $80
BG_CELL_162:
        FCB $80
BG_CELL_163:
        FCB $80
BG_CELL_164:
        FCB $80
BG_CELL_165:
        FCB $80
BG_CELL_166:
        FCB $80
BG_CELL_167:
        FCB $80
BG_CELL_168:
        FCB $80
BG_CELL_169:
        FCB $80
BG_CELL_170:
        FCB $80
BG_CELL_171:
        FCB $80
BG_CELL_172:
        FCB $80
BG_CELL_173:
        FCB $80
BG_CELL_174:
        FCB $80
BG_CELL_175:
        FCB $80
BG_CELL_176:
        FCB $80
BG_CELL_177:
        FCB $80
BG_CELL_178:
        FCB $80
BG_CELL_179:
        FCB $80
BG_CELL_180:
        FCB $80
BG_CELL_181:
        FCB $80
BG_CELL_182:
        FCB $80
BG_CELL_183:
        FCB $80
BG_CELL_184:
        FCB $80
BG_CELL_185:
        FCB $80
BG_CELL_186:
        FCB $80
BG_CELL_187:
        FCB $80
BG_CELL_188:
        FCB $80
BG_CELL_189:
        FCB $80
BG_CELL_190:
        FCB $80
BG_CELL_191:
        FCB $80
BG_CELL_192:
        FCB $81
BG_CELL_193:
        FCB $81
BG_CELL_194:
        FCB $81
BG_CELL_195:
        FCB $81
BG_CELL_196:
        FCB $81
BG_CELL_197:
        FCB $81
BG_CELL_198:
        FCB $81
BG_CELL_199:
        FCB $81
BG_CELL_200:
        FCB $80
BG_CELL_201:
        FCB $80
BG_CELL_202:
        FCB $80
BG_CELL_203:
        FCB $80
BG_CELL_204:
        FCB $80
BG_CELL_205:
        FCB $80
BG_CELL_206:
        FCB $80
BG_CELL_207:
        FCB $80
BG_CELL_208:
        FCB $80
BG_CELL_209:
        FCB $80
BG_CELL_210:
        FCB $80
BG_CELL_211:
        FCB $80
BG_CELL_212:
        FCB $80
BG_CELL_213:
        FCB $80
BG_CELL_214:
        FCB $80
BG_CELL_215:
        FCB $80
BG_CELL_216:
        FCB $81
BG_CELL_217:
        FCB $81
BG_CELL_218:
        FCB $81
BG_CELL_219:
        FCB $81
BG_CELL_220:
        FCB $81
BG_CELL_221:
        FCB $81
BG_CELL_222:
        FCB $81
BG_CELL_223:
        FCB $81
BG_CELL_224:
        FCB $80
BG_CELL_225:
        FCB $80
BG_CELL_226:
        FCB $80
BG_CELL_227:
        FCB $80
BG_CELL_228:
        FCB $80
BG_CELL_229:
        FCB $80
BG_CELL_230:
        FCB $80
BG_CELL_231:
        FCB $80
BG_CELL_232:
        FCB $80
BG_CELL_233:
        FCB $80
BG_CELL_234:
        FCB $80
BG_CELL_235:
        FCB $80
BG_CELL_236:
        FCB $80
BG_CELL_237:
        FCB $80
BG_CELL_238:
        FCB $80
BG_CELL_239:
        FCB $80
BG_CELL_240:
        FCB $80
BG_CELL_241:
        FCB $80
BG_CELL_242:
        FCB $80
BG_CELL_243:
        FCB $80
BG_CELL_244:
        FCB $80
BG_CELL_245:
        FCB $80
BG_CELL_246:
        FCB $80
BG_CELL_247:
        FCB $80
BG_CELL_248:
        FCB $80
BG_CELL_249:
        FCB $80
BG_CELL_250:
        FCB $80
BG_CELL_251:
        FCB $80
BG_CELL_252:
        FCB $80
BG_CELL_253:
        FCB $80
BG_CELL_254:
        FCB $80
BG_CELL_255:
        FCB $80
BG_CELL_256:
        FCB $80
BG_CELL_257:
        FCB $80
BG_CELL_258:
        FCB $80
BG_CELL_259:
        FCB $80
BG_CELL_260:
        FCB $80
BG_CELL_261:
        FCB $80
BG_CELL_262:
        FCB $80
BG_CELL_263:
        FCB $80
BG_CELL_264:
        FCB $80
BG_CELL_265:
        FCB $80
BG_CELL_266:
        FCB $80
BG_CELL_267:
        FCB $80
BG_CELL_268:
        FCB $80
BG_CELL_269:
        FCB $80
BG_CELL_270:
        FCB $80
BG_CELL_271:
        FCB $80
BG_CELL_272:
        FCB $80
BG_CELL_273:
        FCB $80
BG_CELL_274:
        FCB $80
BG_CELL_275:
        FCB $80
BG_CELL_276:
        FCB $80
BG_CELL_277:
        FCB $80
BG_CELL_278:
        FCB $80
BG_CELL_279:
        FCB $80
BG_CELL_280:
        FCB $80
BG_CELL_281:
        FCB $80
BG_CELL_282:
        FCB $80
BG_CELL_283:
        FCB $80
BG_CELL_284:
        FCB $80
BG_CELL_285:
        FCB $80
BG_CELL_286:
        FCB $80
BG_CELL_287:
        FCB $80
BG_CELL_288:
        FCB $80
BG_CELL_289:
        FCB $80
BG_CELL_290:
        FCB $80
BG_CELL_291:
        FCB $80
BG_CELL_292:
        FCB $80
BG_CELL_293:
        FCB $80
BG_CELL_294:
        FCB $80
BG_CELL_295:
        FCB $80
BG_CELL_296:
        FCB $80
BG_CELL_297:
        FCB $80
BG_CELL_298:
        FCB $80
BG_CELL_299:
        FCB $80
BG_CELL_300:
        FCB $81
BG_CELL_301:
        FCB $81
BG_CELL_302:
        FCB $81
BG_CELL_303:
        FCB $81
BG_CELL_304:
        FCB $81
BG_CELL_305:
        FCB $81
BG_CELL_306:
        FCB $81
BG_CELL_307:
        FCB $81
BG_CELL_308:
        FCB $80
BG_CELL_309:
        FCB $80
BG_CELL_310:
        FCB $80
BG_CELL_311:
        FCB $80
BG_CELL_312:
        FCB $80
BG_CELL_313:
        FCB $80
BG_CELL_314:
        FCB $80
BG_CELL_315:
        FCB $80
BG_CELL_316:
        FCB $80
BG_CELL_317:
        FCB $80
BG_CELL_318:
        FCB $80
BG_CELL_319:
        FCB $80
BG_CELL_320:
        FCB $80
BG_CELL_321:
        FCB $80
BG_CELL_322:
        FCB $80
BG_CELL_323:
        FCB $80
BG_CELL_324:
        FCB $80
BG_CELL_325:
        FCB $80
BG_CELL_326:
        FCB $80
BG_CELL_327:
        FCB $80
BG_CELL_328:
        FCB $80
BG_CELL_329:
        FCB $80
BG_CELL_330:
        FCB $80
BG_CELL_331:
        FCB $80
BG_CELL_332:
        FCB $80
BG_CELL_333:
        FCB $80
BG_CELL_334:
        FCB $80
BG_CELL_335:
        FCB $80
BG_CELL_336:
        FCB $80
BG_CELL_337:
        FCB $80
BG_CELL_338:
        FCB $80
BG_CELL_339:
        FCB $80
BG_CELL_340:
        FCB $80
BG_CELL_341:
        FCB $80
BG_CELL_342:
        FCB $80
BG_CELL_343:
        FCB $80
BG_CELL_344:
        FCB $80
BG_CELL_345:
        FCB $80
BG_CELL_346:
        FCB $80
BG_CELL_347:
        FCB $80
BG_CELL_348:
        FCB $80
BG_CELL_349:
        FCB $80
BG_CELL_350:
        FCB $80
BG_CELL_351:
        FCB $80
BG_CELL_352:
        FCB $80
BG_CELL_353:
        FCB $80
BG_CELL_354:
        FCB $80
BG_CELL_355:
        FCB $80
BG_CELL_356:
        FCB $80
BG_CELL_357:
        FCB $80
BG_CELL_358:
        FCB $80
BG_CELL_359:
        FCB $80
BG_CELL_360:
        FCB $80
BG_CELL_361:
        FCB $80
BG_CELL_362:
        FCB $80
BG_CELL_363:
        FCB $80
BG_CELL_364:
        FCB $80
BG_CELL_365:
        FCB $80
BG_CELL_366:
        FCB $80
BG_CELL_367:
        FCB $80
BG_CELL_368:
        FCB $80
BG_CELL_369:
        FCB $80
BG_CELL_370:
        FCB $80
BG_CELL_371:
        FCB $80
BG_CELL_372:
        FCB $80
BG_CELL_373:
        FCB $80
BG_CELL_374:
        FCB $80
BG_CELL_375:
        FCB $80
BG_CELL_376:
        FCB $80
BG_CELL_377:
        FCB $80
BG_CELL_378:
        FCB $80
BG_CELL_379:
        FCB $80
BG_CELL_380:
        FCB $80
BG_CELL_381:
        FCB $80
BG_CELL_382:
        FCB $80
BG_CELL_383:
        FCB $80
BG_CELL_384:
        FCB $80
BG_CELL_385:
        FCB $80
BG_CELL_386:
        FCB $80
BG_CELL_387:
        FCB $80
BG_CELL_388:
        FCB $80
BG_CELL_389:
        FCB $80
BG_CELL_390:
        FCB $80
BG_CELL_391:
        FCB $80
BG_CELL_392:
        FCB $80
BG_CELL_393:
        FCB $80
BG_CELL_394:
        FCB $80
BG_CELL_395:
        FCB $80
BG_CELL_396:
        FCB $80
BG_CELL_397:
        FCB $80
BG_CELL_398:
        FCB $80
BG_CELL_399:
        FCB $80
BG_CELL_400:
        FCB $80
BG_CELL_401:
        FCB $80
BG_CELL_402:
        FCB $80
BG_CELL_403:
        FCB $80
BG_CELL_404:
        FCB $80
BG_CELL_405:
        FCB $80
BG_CELL_406:
        FCB $80
BG_CELL_407:
        FCB $80
BG_CELL_408:
        FCB $80
BG_CELL_409:
        FCB $80
BG_CELL_410:
        FCB $80
BG_CELL_411:
        FCB $80
BG_CELL_412:
        FCB $80
BG_CELL_413:
        FCB $80
BG_CELL_414:
        FCB $80
BG_CELL_415:
        FCB $80
BG_CELL_416:
        FCB $80
BG_CELL_417:
        FCB $80
BG_CELL_418:
        FCB $80
BG_CELL_419:
        FCB $80
BG_CELL_420:
        FCB $81
BG_CELL_421:
        FCB $81
BG_CELL_422:
        FCB $81
BG_CELL_423:
        FCB $81
BG_CELL_424:
        FCB $81
BG_CELL_425:
        FCB $81
BG_CELL_426:
        FCB $81
BG_CELL_427:
        FCB $81
BG_CELL_428:
        FCB $81
BG_CELL_429:
        FCB $81
BG_CELL_430:
        FCB $99
BG_CELL_431:
        FCB $9A
BG_CELL_432:
        FCB $9B
BG_CELL_433:
        FCB $81
BG_CELL_434:
        FCB $81
BG_CELL_435:
        FCB $81
BG_CELL_436:
        FCB $81
BG_CELL_437:
        FCB $81
BG_CELL_438:
        FCB $81
BG_CELL_439:
        FCB $81
BG_CELL_440:
        FCB $81
BG_CELL_441:
        FCB $81
BG_CELL_442:
        FCB $81
BG_CELL_443:
        FCB $81
BG_CELL_444:
        FCB $80
BG_CELL_445:
        FCB $80
BG_CELL_446:
        FCB $80
BG_CELL_447:
        FCB $80
BG_CELL_448:
        FCB $D2
BG_CELL_449:
        FCB $D7
BG_CELL_450:
        FCB $CC
BG_CELL_451:
        FCB $D0
BG_CELL_452:
        FCB $82
BG_CELL_453:
        FCB $CA
BG_CELL_454:
        FCB $CB
BG_CELL_455:
        FCB $D0
BG_CELL_456:
        FCB $D2
BG_CELL_457:
        FCB $CA
BG_CELL_458:
        FCB $CB
BG_CELL_459:
        FCB $CF
BG_CELL_460:
        FCB $82
BG_CELL_461:
        FCB $CA
BG_CELL_462:
        FCB $CC
BG_CELL_463:
        FCB $CF
BG_CELL_464:
        FCB $D2
BG_CELL_465:
        FCB $D7
BG_CELL_466:
        FCB $CB
BG_CELL_467:
        FCB $D0
BG_CELL_468:
        FCB $82
BG_CELL_469:
        FCB $CA
BG_CELL_470:
        FCB $CC
BG_CELL_471:
        FCB $D0
BG_CELL_472:
        FCB $D2
BG_CELL_473:
        FCB $D7
BG_CELL_474:
        FCB $CC
BG_CELL_475:
        FCB $CF
BG_CELL_476:
        FCB $82
BG_CELL_477:
        FCB $CA
BG_CELL_478:
        FCB $CB
BG_CELL_479:
        FCB $D0
BG_CELL_480:
        FCB $80
BG_CELL_481:
        FCB $80
BG_CELL_482:
        FCB $80
BG_CELL_483:
        FCB $80
BG_CELL_484:
        FCB $80
BG_CELL_485:
        FCB $80
BG_CELL_486:
        FCB $80
BG_CELL_487:
        FCB $80
BG_CELL_488:
        FCB $80
BG_CELL_489:
        FCB $80
BG_CELL_490:
        FCB $80
BG_CELL_491:
        FCB $80
BG_CELL_492:
        FCB $80
BG_CELL_493:
        FCB $80
BG_CELL_494:
        FCB $80
BG_CELL_495:
        FCB $80
BG_CELL_496:
        FCB $80
BG_CELL_497:
        FCB $80
BG_CELL_498:
        FCB $80
BG_CELL_499:
        FCB $80
BG_CELL_500:
        FCB $80
BG_CELL_501:
        FCB $80
BG_CELL_502:
        FCB $80
BG_CELL_503:
        FCB $80
BG_CELL_504:
        FCB $80
BG_CELL_505:
        FCB $80
BG_CELL_506:
        FCB $80
BG_CELL_507:
        FCB $80
BG_CELL_508:
        FCB $80
BG_CELL_509:
        FCB $80
BG_CELL_510:
        FCB $80
BG_CELL_511:
        FCB $80
SHADOW:
SH_CELL_0:
        FCB $80
SH_CELL_1:
        FCB $80
SH_CELL_2:
        FCB $80
SH_CELL_3:
        FCB $80
SH_CELL_4:
        FCB $80
SH_CELL_5:
        FCB $80
SH_CELL_6:
        FCB $80
SH_CELL_7:
        FCB $80
SH_CELL_8:
        FCB $80
SH_CELL_9:
        FCB $80
SH_CELL_10:
        FCB $80
SH_CELL_11:
        FCB $80
SH_CELL_12:
        FCB $80
SH_CELL_13:
        FCB $80
SH_CELL_14:
        FCB $80
SH_CELL_15:
        FCB $80
SH_CELL_16:
        FCB $80
SH_CELL_17:
        FCB $80
SH_CELL_18:
        FCB $80
SH_CELL_19:
        FCB $80
SH_CELL_20:
        FCB $80
SH_CELL_21:
        FCB $80
SH_CELL_22:
        FCB $80
SH_CELL_23:
        FCB $80
SH_CELL_24:
        FCB $80
SH_CELL_25:
        FCB $80
SH_CELL_26:
        FCB $80
SH_CELL_27:
        FCB $80
SH_CELL_28:
        FCB $80
SH_CELL_29:
        FCB $80
SH_CELL_30:
        FCB $80
SH_CELL_31:
        FCB $80
SH_CELL_32:
        FCB $80
SH_CELL_33:
        FCB $80
SH_CELL_34:
        FCB $80
SH_CELL_35:
        FCB $80
SH_CELL_36:
        FCB $80
SH_CELL_37:
        FCB $80
SH_CELL_38:
        FCB $80
SH_CELL_39:
        FCB $80
SH_CELL_40:
        FCB $80
SH_CELL_41:
        FCB $80
SH_CELL_42:
        FCB $80
SH_CELL_43:
        FCB $80
SH_CELL_44:
        FCB $80
SH_CELL_45:
        FCB $80
SH_CELL_46:
        FCB $80
SH_CELL_47:
        FCB $80
SH_CELL_48:
        FCB $80
SH_CELL_49:
        FCB $80
SH_CELL_50:
        FCB $80
SH_CELL_51:
        FCB $80
SH_CELL_52:
        FCB $80
SH_CELL_53:
        FCB $80
SH_CELL_54:
        FCB $80
SH_CELL_55:
        FCB $80
SH_CELL_56:
        FCB $80
SH_CELL_57:
        FCB $80
SH_CELL_58:
        FCB $80
SH_CELL_59:
        FCB $80
SH_CELL_60:
        FCB $80
SH_CELL_61:
        FCB $80
SH_CELL_62:
        FCB $80
SH_CELL_63:
        FCB $80
SH_CELL_64:
        FCB $80
SH_CELL_65:
        FCB $80
SH_CELL_66:
        FCB $80
SH_CELL_67:
        FCB $80
SH_CELL_68:
        FCB $80
SH_CELL_69:
        FCB $80
SH_CELL_70:
        FCB $80
SH_CELL_71:
        FCB $80
SH_CELL_72:
        FCB $80
SH_CELL_73:
        FCB $80
SH_CELL_74:
        FCB $80
SH_CELL_75:
        FCB $80
SH_CELL_76:
        FCB $80
SH_CELL_77:
        FCB $80
SH_CELL_78:
        FCB $80
SH_CELL_79:
        FCB $80
SH_CELL_80:
        FCB $80
SH_CELL_81:
        FCB $80
SH_CELL_82:
        FCB $80
SH_CELL_83:
        FCB $80
SH_CELL_84:
        FCB $80
SH_CELL_85:
        FCB $80
SH_CELL_86:
        FCB $80
SH_CELL_87:
        FCB $80
SH_CELL_88:
        FCB $80
SH_CELL_89:
        FCB $80
SH_CELL_90:
        FCB $80
SH_CELL_91:
        FCB $80
SH_CELL_92:
        FCB $80
SH_CELL_93:
        FCB $80
SH_CELL_94:
        FCB $80
SH_CELL_95:
        FCB $80
SH_CELL_96:
        FCB $80
SH_CELL_97:
        FCB $80
SH_CELL_98:
        FCB $80
SH_CELL_99:
        FCB $80
SH_CELL_100:
        FCB $80
SH_CELL_101:
        FCB $80
SH_CELL_102:
        FCB $80
SH_CELL_103:
        FCB $80
SH_CELL_104:
        FCB $80
SH_CELL_105:
        FCB $80
SH_CELL_106:
        FCB $80
SH_CELL_107:
        FCB $80
SH_CELL_108:
        FCB $80
SH_CELL_109:
        FCB $80
SH_CELL_110:
        FCB $80
SH_CELL_111:
        FCB $80
SH_CELL_112:
        FCB $80
SH_CELL_113:
        FCB $80
SH_CELL_114:
        FCB $80
SH_CELL_115:
        FCB $80
SH_CELL_116:
        FCB $80
SH_CELL_117:
        FCB $80
SH_CELL_118:
        FCB $80
SH_CELL_119:
        FCB $80
SH_CELL_120:
        FCB $80
SH_CELL_121:
        FCB $80
SH_CELL_122:
        FCB $80
SH_CELL_123:
        FCB $80
SH_CELL_124:
        FCB $80
SH_CELL_125:
        FCB $80
SH_CELL_126:
        FCB $80
SH_CELL_127:
        FCB $80
SH_CELL_128:
        FCB $80
SH_CELL_129:
        FCB $80
SH_CELL_130:
        FCB $80
SH_CELL_131:
        FCB $80
SH_CELL_132:
        FCB $80
SH_CELL_133:
        FCB $80
SH_CELL_134:
        FCB $80
SH_CELL_135:
        FCB $80
SH_CELL_136:
        FCB $80
SH_CELL_137:
        FCB $80
SH_CELL_138:
        FCB $80
SH_CELL_139:
        FCB $80
SH_CELL_140:
        FCB $80
SH_CELL_141:
        FCB $80
SH_CELL_142:
        FCB $80
SH_CELL_143:
        FCB $80
SH_CELL_144:
        FCB $80
SH_CELL_145:
        FCB $80
SH_CELL_146:
        FCB $80
SH_CELL_147:
        FCB $80
SH_CELL_148:
        FCB $80
SH_CELL_149:
        FCB $80
SH_CELL_150:
        FCB $80
SH_CELL_151:
        FCB $80
SH_CELL_152:
        FCB $80
SH_CELL_153:
        FCB $80
SH_CELL_154:
        FCB $80
SH_CELL_155:
        FCB $80
SH_CELL_156:
        FCB $80
SH_CELL_157:
        FCB $80
SH_CELL_158:
        FCB $80
SH_CELL_159:
        FCB $80
SH_CELL_160:
        FCB $80
SH_CELL_161:
        FCB $80
SH_CELL_162:
        FCB $80
SH_CELL_163:
        FCB $80
SH_CELL_164:
        FCB $80
SH_CELL_165:
        FCB $80
SH_CELL_166:
        FCB $80
SH_CELL_167:
        FCB $80
SH_CELL_168:
        FCB $80
SH_CELL_169:
        FCB $80
SH_CELL_170:
        FCB $80
SH_CELL_171:
        FCB $80
SH_CELL_172:
        FCB $80
SH_CELL_173:
        FCB $80
SH_CELL_174:
        FCB $80
SH_CELL_175:
        FCB $80
SH_CELL_176:
        FCB $80
SH_CELL_177:
        FCB $80
SH_CELL_178:
        FCB $80
SH_CELL_179:
        FCB $80
SH_CELL_180:
        FCB $80
SH_CELL_181:
        FCB $80
SH_CELL_182:
        FCB $80
SH_CELL_183:
        FCB $80
SH_CELL_184:
        FCB $80
SH_CELL_185:
        FCB $80
SH_CELL_186:
        FCB $80
SH_CELL_187:
        FCB $80
SH_CELL_188:
        FCB $80
SH_CELL_189:
        FCB $80
SH_CELL_190:
        FCB $80
SH_CELL_191:
        FCB $80
SH_CELL_192:
        FCB $80
SH_CELL_193:
        FCB $80
SH_CELL_194:
        FCB $80
SH_CELL_195:
        FCB $80
SH_CELL_196:
        FCB $80
SH_CELL_197:
        FCB $80
SH_CELL_198:
        FCB $80
SH_CELL_199:
        FCB $80
SH_CELL_200:
        FCB $80
SH_CELL_201:
        FCB $80
SH_CELL_202:
SHADOW_202:
        FCB $80
SH_CELL_203:
        FCB $80
SH_CELL_204:
        FCB $80
SH_CELL_205:
        FCB $80
SH_CELL_206:
        FCB $80
SH_CELL_207:
        FCB $80
SH_CELL_208:
        FCB $80
SH_CELL_209:
        FCB $80
SH_CELL_210:
        FCB $80
SH_CELL_211:
        FCB $80
SH_CELL_212:
        FCB $80
SH_CELL_213:
        FCB $80
SH_CELL_214:
        FCB $80
SH_CELL_215:
        FCB $80
SH_CELL_216:
        FCB $80
SH_CELL_217:
        FCB $80
SH_CELL_218:
        FCB $80
SH_CELL_219:
        FCB $80
SH_CELL_220:
        FCB $80
SH_CELL_221:
        FCB $80
SH_CELL_222:
        FCB $80
SH_CELL_223:
        FCB $80
SH_CELL_224:
        FCB $80
SH_CELL_225:
        FCB $80
SH_CELL_226:
        FCB $80
SH_CELL_227:
        FCB $80
SH_CELL_228:
        FCB $80
SH_CELL_229:
        FCB $80
SH_CELL_230:
        FCB $80
SH_CELL_231:
        FCB $80
SH_CELL_232:
        FCB $80
SH_CELL_233:
        FCB $80
SH_CELL_234:
        FCB $80
SH_CELL_235:
        FCB $80
SH_CELL_236:
        FCB $80
SH_CELL_237:
        FCB $80
SH_CELL_238:
        FCB $80
SH_CELL_239:
        FCB $80
SH_CELL_240:
        FCB $80
SH_CELL_241:
        FCB $80
SH_CELL_242:
        FCB $80
SH_CELL_243:
        FCB $80
SH_CELL_244:
        FCB $80
SH_CELL_245:
        FCB $80
SH_CELL_246:
        FCB $80
SH_CELL_247:
        FCB $80
SH_CELL_248:
        FCB $80
SH_CELL_249:
        FCB $80
SH_CELL_250:
        FCB $80
SH_CELL_251:
        FCB $80
SH_CELL_252:
        FCB $80
SH_CELL_253:
        FCB $80
SH_CELL_254:
        FCB $80
SH_CELL_255:
        FCB $80
SH_CELL_256:
        FCB $80
SH_CELL_257:
        FCB $80
SH_CELL_258:
        FCB $80
SH_CELL_259:
        FCB $80
SH_CELL_260:
        FCB $80
SH_CELL_261:
        FCB $80
SH_CELL_262:
        FCB $80
SH_CELL_263:
        FCB $80
SH_CELL_264:
        FCB $80
SH_CELL_265:
        FCB $80
SH_CELL_266:
        FCB $80
SH_CELL_267:
        FCB $80
SH_CELL_268:
        FCB $80
SH_CELL_269:
        FCB $80
SH_CELL_270:
        FCB $80
SH_CELL_271:
        FCB $80
SH_CELL_272:
        FCB $80
SH_CELL_273:
        FCB $80
SH_CELL_274:
        FCB $80
SH_CELL_275:
        FCB $80
SH_CELL_276:
        FCB $80
SH_CELL_277:
        FCB $80
SH_CELL_278:
        FCB $80
SH_CELL_279:
        FCB $80
SH_CELL_280:
        FCB $80
SH_CELL_281:
        FCB $80
SH_CELL_282:
        FCB $80
SH_CELL_283:
        FCB $80
SH_CELL_284:
        FCB $80
SH_CELL_285:
        FCB $80
SH_CELL_286:
        FCB $80
SH_CELL_287:
        FCB $80
SH_CELL_288:
        FCB $80
SH_CELL_289:
        FCB $80
SH_CELL_290:
        FCB $80
SH_CELL_291:
        FCB $80
SH_CELL_292:
        FCB $80
SH_CELL_293:
        FCB $80
SH_CELL_294:
        FCB $80
SH_CELL_295:
        FCB $80
SH_CELL_296:
        FCB $80
SH_CELL_297:
        FCB $80
SH_CELL_298:
        FCB $80
SH_CELL_299:
        FCB $80
SH_CELL_300:
        FCB $80
SH_CELL_301:
        FCB $80
SH_CELL_302:
        FCB $80
SH_CELL_303:
        FCB $80
SH_CELL_304:
        FCB $80
SH_CELL_305:
        FCB $80
SH_CELL_306:
        FCB $80
SH_CELL_307:
        FCB $80
SH_CELL_308:
        FCB $80
SH_CELL_309:
        FCB $80
SH_CELL_310:
        FCB $80
SH_CELL_311:
        FCB $80
SH_CELL_312:
        FCB $80
SH_CELL_313:
        FCB $80
SH_CELL_314:
        FCB $80
SH_CELL_315:
        FCB $80
SH_CELL_316:
        FCB $80
SH_CELL_317:
        FCB $80
SH_CELL_318:
        FCB $80
SH_CELL_319:
        FCB $80
SH_CELL_320:
        FCB $80
SH_CELL_321:
        FCB $80
SH_CELL_322:
        FCB $80
SH_CELL_323:
        FCB $80
SH_CELL_324:
        FCB $80
SH_CELL_325:
        FCB $80
SH_CELL_326:
        FCB $80
SH_CELL_327:
        FCB $80
SH_CELL_328:
        FCB $80
SH_CELL_329:
        FCB $80
SH_CELL_330:
        FCB $80
SH_CELL_331:
        FCB $80
SH_CELL_332:
        FCB $80
SH_CELL_333:
        FCB $80
SH_CELL_334:
        FCB $80
SH_CELL_335:
        FCB $80
SH_CELL_336:
        FCB $80
SH_CELL_337:
        FCB $80
SH_CELL_338:
        FCB $80
SH_CELL_339:
        FCB $80
SH_CELL_340:
        FCB $80
SH_CELL_341:
        FCB $80
SH_CELL_342:
        FCB $80
SH_CELL_343:
        FCB $80
SH_CELL_344:
        FCB $80
SH_CELL_345:
        FCB $80
SH_CELL_346:
        FCB $80
SH_CELL_347:
        FCB $80
SH_CELL_348:
        FCB $80
SH_CELL_349:
        FCB $80
SH_CELL_350:
        FCB $80
SH_CELL_351:
        FCB $80
SH_CELL_352:
        FCB $80
SH_CELL_353:
        FCB $80
SH_CELL_354:
        FCB $80
SH_CELL_355:
        FCB $80
SH_CELL_356:
        FCB $80
SH_CELL_357:
        FCB $80
SH_CELL_358:
        FCB $80
SH_CELL_359:
        FCB $80
SH_CELL_360:
        FCB $80
SH_CELL_361:
        FCB $80
SH_CELL_362:
        FCB $80
SH_CELL_363:
        FCB $80
SH_CELL_364:
        FCB $80
SH_CELL_365:
        FCB $80
SH_CELL_366:
        FCB $80
SH_CELL_367:
        FCB $80
SH_CELL_368:
        FCB $80
SH_CELL_369:
        FCB $80
SH_CELL_370:
        FCB $80
SH_CELL_371:
        FCB $80
SH_CELL_372:
        FCB $80
SH_CELL_373:
        FCB $80
SH_CELL_374:
        FCB $80
SH_CELL_375:
        FCB $80
SH_CELL_376:
        FCB $80
SH_CELL_377:
        FCB $80
SH_CELL_378:
        FCB $80
SH_CELL_379:
        FCB $80
SH_CELL_380:
        FCB $80
SH_CELL_381:
        FCB $80
SH_CELL_382:
        FCB $80
SH_CELL_383:
        FCB $80
SH_CELL_384:
        FCB $80
SH_CELL_385:
        FCB $80
SH_CELL_386:
        FCB $80
SH_CELL_387:
        FCB $80
SH_CELL_388:
        FCB $80
SH_CELL_389:
        FCB $80
SH_CELL_390:
        FCB $80
SH_CELL_391:
        FCB $80
SH_CELL_392:
        FCB $80
SH_CELL_393:
        FCB $80
SH_CELL_394:
        FCB $80
SH_CELL_395:
        FCB $80
SH_CELL_396:
        FCB $80
SH_CELL_397:
        FCB $80
SH_CELL_398:
        FCB $80
SH_CELL_399:
        FCB $80
SH_CELL_400:
        FCB $80
SH_CELL_401:
        FCB $80
SH_CELL_402:
        FCB $80
SH_CELL_403:
        FCB $80
SH_CELL_404:
        FCB $80
SH_CELL_405:
        FCB $80
SH_CELL_406:
        FCB $80
SH_CELL_407:
        FCB $80
SH_CELL_408:
        FCB $80
SH_CELL_409:
        FCB $80
SH_CELL_410:
        FCB $80
SH_CELL_411:
        FCB $80
SH_CELL_412:
        FCB $80
SH_CELL_413:
        FCB $80
SH_CELL_414:
        FCB $80
SH_CELL_415:
        FCB $80
SH_CELL_416:
        FCB $80
SH_CELL_417:
        FCB $80
SH_CELL_418:
        FCB $80
SH_CELL_419:
        FCB $80
SH_CELL_420:
        FCB $80
SH_CELL_421:
        FCB $80
SH_CELL_422:
        FCB $80
SH_CELL_423:
        FCB $80
SH_CELL_424:
        FCB $80
SH_CELL_425:
        FCB $80
SH_CELL_426:
        FCB $80
SH_CELL_427:
        FCB $80
SH_CELL_428:
        FCB $80
SH_CELL_429:
        FCB $80
SH_CELL_430:
        FCB $80
SH_CELL_431:
        FCB $80
SH_CELL_432:
        FCB $80
SH_CELL_433:
        FCB $80
SH_CELL_434:
        FCB $80
SH_CELL_435:
        FCB $80
SH_CELL_436:
        FCB $80
SH_CELL_437:
        FCB $80
SH_CELL_438:
        FCB $80
SH_CELL_439:
        FCB $80
SH_CELL_440:
        FCB $80
SH_CELL_441:
        FCB $80
SH_CELL_442:
        FCB $80
SH_CELL_443:
        FCB $80
SH_CELL_444:
        FCB $80
SH_CELL_445:
        FCB $80
SH_CELL_446:
        FCB $80
SH_CELL_447:
        FCB $80
SH_CELL_448:
        FCB $80
SH_CELL_449:
        FCB $80
SH_CELL_450:
        FCB $80
SH_CELL_451:
        FCB $80
SH_CELL_452:
        FCB $80
SH_CELL_453:
        FCB $80
SH_CELL_454:
        FCB $80
SH_CELL_455:
        FCB $80
SH_CELL_456:
        FCB $80
SH_CELL_457:
        FCB $80
SH_CELL_458:
        FCB $80
SH_CELL_459:
        FCB $80
SH_CELL_460:
        FCB $80
SH_CELL_461:
        FCB $80
SH_CELL_462:
        FCB $80
SH_CELL_463:
        FCB $80
SH_CELL_464:
        FCB $80
SH_CELL_465:
        FCB $80
SH_CELL_466:
        FCB $80
SH_CELL_467:
        FCB $80
SH_CELL_468:
        FCB $80
SH_CELL_469:
        FCB $80
SH_CELL_470:
        FCB $80
SH_CELL_471:
        FCB $80
SH_CELL_472:
        FCB $80
SH_CELL_473:
        FCB $80
SH_CELL_474:
        FCB $80
SH_CELL_475:
        FCB $80
SH_CELL_476:
        FCB $80
SH_CELL_477:
        FCB $80
SH_CELL_478:
        FCB $80
SH_CELL_479:
        FCB $80
SH_CELL_480:
        FCB $80
SH_CELL_481:
        FCB $80
SH_CELL_482:
        FCB $80
SH_CELL_483:
        FCB $80
SH_CELL_484:
        FCB $80
SH_CELL_485:
        FCB $80
SH_CELL_486:
HUD486:
        FCB $80
SH_CELL_487:
HUD487:
        FCB $80
SH_CELL_488:
HUD488:
        FCB $80
SH_CELL_489:
HUD489:
        FCB $80
SH_CELL_490:
        FCB $80
SH_CELL_491:
        FCB $80
SH_CELL_492:
        FCB $80
SH_CELL_493:
        FCB $80
SH_CELL_494:
        FCB $80
SH_CELL_495:
HUD495:
        FCB $80
SH_CELL_496:
        FCB $80
SH_CELL_497:
        FCB $80
SH_CELL_498:
        FCB $80
SH_CELL_499:
        FCB $80
SH_CELL_500:
        FCB $80
SH_CELL_501:
HUD501:
        FCB $80
SH_CELL_502:
        FCB $80
SH_CELL_503:
        FCB $80
SH_CELL_504:
        FCB $80
SH_CELL_505:
        FCB $80
SH_CELL_506:
        FCB $80
SH_CELL_507:
        FCB $80
SH_CELL_508:
        FCB $80
SH_CELL_509:
        FCB $80
SH_CELL_510:
        FCB $80
SH_CELL_511:
        FCB $80
SHADOW_END:
STATIC:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $FF,$FF,$AA,$55,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$0C,$33,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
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
FCB $00,$3C,$3C,$40,$40,$40,$40,$5C,$5C,$44,$44,$44,$44,$3C,$3C,$00
FCB $00,$38,$38,$44,$44,$44,$44,$7C,$7C,$44,$44,$44,$44,$44,$44,$00
FCB $00,$44,$44,$6C,$6C,$54,$54,$54,$54,$44,$44,$44,$44,$44,$44,$00
FCB $00,$44,$44,$44,$44,$44,$44,$44,$44,$44,$44,$28,$28,$10,$10,$00
FCB $00,$78,$78,$44,$44,$44,$44,$78,$78,$40,$40,$40,$40,$40,$40,$00
FCB $00,$7C,$7C,$40,$40,$40,$40,$78,$78,$40,$40,$40,$40,$40,$40,$00
        FCB $F0,$F7,$A0,$53,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$FF,$00,$FF,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $0F,$EF,$0A,$C5,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $01,$19,$19,$19,$DD,$CD,$ED,$6D,$6F,$3F,$3F,$3F,$3F,$3F,$1F,$1F
        FCB $00,$00,$00,$00,$00,$10,$38,$6C,$38,$10,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$92,$54,$38,$EE,$38,$54,$92,$00,$00,$00,$00,$00
        FCB $00,$00,$28,$10,$92,$44,$00,$C6,$00,$44,$92,$10,$28,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$00,$0F,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F0,$CF,$FF,$FF
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$F0,$C0
        FCB $3F,$0F,$03,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$C0,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$0F,$00,$0F,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$F0,$CF,$FF,$FF,$3F,$0F,$03,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$C0,$F0,$C0,$00,$C0,$F0,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0C,$03,$00,$03,$0C
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$0F,$FF,$CF,$FF,$FF
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F0,$C0,$00,$C0,$F0,$C0
        FCB $00,$00,$00,$0C,$03,$00,$03,$0C,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$03,$0F,$FF,$CF,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$F0,$C0,$00,$C0,$F0,$C0,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$03,$0F,$03
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$F3,$FF,$FF
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$F0,$00,$F0,$00
        FCB $00,$03,$0F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $FC,$F0,$C0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$03,$0F,$03,$00,$03,$0F,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$0F,$F3,$FF,$FF,$FC,$F0,$C0,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$F0,$00,$F0,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$0F,$03,$00,$03,$0F,$03
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$C0,$F0,$FF,$F3,$FF,$FF
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$30,$C0,$00,$C0,$30
        FCB $00,$00,$0F,$03,$00,$03,$0F,$03,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$C0,$F0,$FF,$F3,$FF,$FF,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$30,$C0,$00,$C0,$30,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$30,$78,$7C,$7C,$38
        FCB $01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$60
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$78,$78,$04,$04,$04,$04,$38
        FCB $38,$04,$04,$04,$04,$78,$78,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$60,$70,$60,$20,$F0,$20,$A0,$E0,$C0,$80,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$18
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$38,$38,$44,$44,$04,$04,$08
        FCB $00,$06,$0E,$06,$04,$0F,$04,$05,$07,$03,$01,$00,$00,$00,$00,$00
        FCB $80,$80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $08,$10,$10,$20,$20,$7C,$7C,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$1C,$E3,$00,$00,$00,$00,$00,$00,$F8,$00,$00,$00,$00
        FCB $00,$00,$00,$07,$18,$E0,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$07,$18,$E0,$00,$3F,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $80,$80,$98,$98,$98,$B8,$B0,$B0,$F0,$F7,$EE,$9C,$78,$F8,$F0,$E0
        FCB $1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F
        FCB $00,$00,$C0,$30,$0F,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$C0,$30,$0F,$00,$00,$00,$00,$00,$7C,$00,$00,$00,$00,$00
        FCB $E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0
        FCB $00,$00,$0C,$33,$C0,$00,$00,$00,$7E,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$01,$03,$03,$01,$01,$01,$01,$02,$00
        FCB $00,$18,$DC,$98,$C8,$FC,$C8,$E8,$F8,$F0,$E0,$C0,$40,$40,$40,$20
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$10,$10,$30,$30,$10,$10,$10
        FCB $10,$10,$10,$10,$10,$38,$38,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$1C,$E3,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
ATLAS_COUNT:
        FCB $58
TILEBUFFER:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
SLOT_KEYS:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
SLOT_FLAGS:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00
HASH_TABLE:
        ZMB 15
TITLE_BOOT_RESTORE:
        LDX #TITLE_RESTORE_STATIC
        LDA #$81
        STA <PATNO
        JMP TITLE_RESTORE_LOOP
        ZMB 104
OVER_WAIT_RELEASE:
        CLR <FLAPOLD
        JMP OVER_WAIT_TICK
        ZMB 23
TITLE_TILE_FILL:
        JSR TITLE_DECODE
        STA ,X+
        CMPX #TITLE_TILE_END
        BNE TITLE_TILE_FILL
        JMP TITLE_TILE_SEND
        ZMB 238
POP_AGE:
        TST <POP_TIME
        BEQ POP_AGE_DONE
        DEC <POP_TIME
POP_AGE_DONE:
        RTS
        ZMB 1
TITLE_BOOT:
        JSR TITLE_BLANK
        JSR COPY_SCREEN
        LDU #TITLE_STREAM
        LDA #$81
        JMP TITLE_INIT
        ZMB 63
TITLE_INIT:
        STA <PATNO
        LDA ,U+
        STA <BATCH
        CLR <RATEHI
        JMP TITLE_TILE
        ZMB 1
RETURN_RELEASE:
        JSR SCAN
        LDA <KEYS
        BITA #$08
        LBNE EXIT
        JMP RETURN_RELEASE_TEST
        ZMB 13
TITLE_SHOW:
        TST <OVER
        LBNE OVER_SHOW
        JSR PROMPT_UPLOAD
        JMP TITLE_SHOW_ROWS
        ZMB 1
TITLE_TILE_SEND:
        LDX #TILEBUFFER
        JSR TITLE_UPLOAD
        JMP TITLE_TILE_TEST
        ZMB 10
OVER_BOOT:
        LDU #OVER_STREAM
        LDA #$F4
        JMP TITLE_INIT
        ZMB 1
POP_SPAWN:
        JSR ADD_SCORE
        LDA <EGGCHAIN
        STA <POP_KIND
        LDA #$12
        STA <POP_TIME
        JMP POP_ROW
        ZMB 25
TITLE_ROWS_FILL:
        JSR TITLE_DECODE
        STA ,X+
        CMPX #TITLE_ROWS_END
        BNE TITLE_ROWS_FILL
        JMP TITLE_SHOW
        ZMB 1
POP_ABOVE:
        CMPY #SH_CELL_32
        LBLO RENDER_UPLOAD
        LEAY -32,Y
        JMP POP_ABOVE_CHECK
        ZMB 79
POP_ROW:
        LDA 1,X
        ANDA #$F0
        LDB #$02
        MUL
        ADDD #SHADOW
        STD <POP_CELL
        JMP POP_COL
        ZMB 1
POP_COL:
        LDA 0,X
        ADDA #$08
        LSRA
        LSRA
        LSRA
        CMPA #$1F
        BLO POP_COL_OK
        DECA
POP_COL_OK:
        JMP POP_SAVE
        ZMB 1
POP_COPY:
        LDD ,X++
        STD ,U++
        LDD ,X++
        STD ,U++
        LDA ,X
        STA ,U+
        JMP POP_PAD
        ZMB 1
POP_MAKE:
        LDU <NEWPTR
        LDD #$0000
        STD ,U++
        STD ,U++
        STA ,U+
        JMP POP_COPY
        ZMB 25
TITLE_TILE_NORMAL:
        LDA <PATNO
        CMPA #$F5
        LBNE TITLE_TILE
        JMP TITLE_ROWS_INIT
        ZMB 1
TITLE_NEW_BYTE:
        JSR TITLE_BYTE
        CMPA #$05
        LBNE TITLE_LITERAL
        JMP TITLE_REPEAT
        ZMB 1
TITLE_STREAM:
        FCB $0C,$05,$83,$0F,$0F,$0F,$05,$8C,$FF,$FF,$FF,$07,$05
        FDB $A8E8
        ZMB 1
        FCB $0B,$82,$3C,$3C,$05,$09,$40,$3C,$05,$82,$7C,$7C
        FDB $A8F8
        ZMB 92
TITLE_NONZERO:
        STA <RATEHI
        JSR TITLE_BYTE
        STA <RATELO
TITLE_LITERAL:
        RTS
        ZMB 1
        FCB $0C,$07,$03,$05,$83,$05,$03,$FF,$05,$07,$FE,$05,$83
        FDB $A992
        ZMB 1
        FCB $0B,$05,$03,$40,$78,$78,$05,$03,$40,$7C,$05,$88
        FDB $A934
        ZMB 36
TITLE_TILE_TEST:
        TST <OVER
        LBNE OVER_TILE_TEST
        JMP TITLE_TILE_NORMAL
        ZMB 1
        FCB $0B,$38,$38,$05,$87,$7C,$7C,$05,$03,$40,$78,$78
        FDB $AA77
        ZMB 27
TITLE_DECODE:
        TST <RATEHI
        LBEQ TITLE_NEW_BYTE
        DEC <RATEHI
        LDA <RATELO
        RTS
        ZMB 30
TITLE_REPEAT:
        JSR TITLE_BYTE
        TSTA
        LBMI TITLE_ZERO
        JMP TITLE_NONZERO
        ZMB 1
        FCB $0C,$F0,$F0,$F0,$05,$94,$01,$03,$03,$07,$05,$84,$01
        FDB $A9F7
        ZMB 1
POP_TEST:
        LDD ,Y
        CMPD #$8080
        LBEQ POP_SELECT
        JMP POP_ABOVE
        ZMB 30
TITLE_ZERO:
        ANDA #$7F
        STA <RATEHI
        CLRA
        STA <RATELO
        RTS
        ZMB 1
RETURN_TITLE:
        CLR <OVER
        JSR TITLE_BOOT
        JMP RETURN_RELEASE
        ZMB 1
TITLE_BYTE:
        LDA ,U+
        DEC <BATCH
        BNE TITLE_BYTE_DONE
        JMP TITLE_BYTE_NEXT
TITLE_BYTE_DONE:
        RTS
        ZMB 1
OVER_WAIT_TICK:
        LEAX -1,X
        LBEQ RETURN_TITLE
        JSR SCAN
        JMP OVER_WAIT_KEYS
        ZMB 1
        FCB $0C,$07,$0F,$1F,$3F,$7F,$FF,$FF,$FE,$FC,$FC,$05,$82
        FDB $AA67
        ZMB 1
OVER_TILE_TEST:
        TST <PATNO
        LBNE TITLE_TILE
        JMP TITLE_ROWS_INIT
        ZMB 75
TITLE_BYTE_NEXT:
        PSHS A
        LDU ,U
        LDA ,U+
        STA <BATCH
        PULS A
        RTS
        ZMB 1
        FCB $0C,$0F,$7F,$FF,$FF,$F8,$E0,$C0,$80,$05,$87,$FF,$FF
        FDB $AAA2
        ZMB 1
        FCB $0B,$05,$04,$40,$05,$82,$05,$0B,$40,$7C,$78,$05
        FDB $AB02
        ZMB 18
TITLE_RESTORE_LOOP:
        JSR TITLE_UPLOAD
        CMPX #ATLAS_COUNT
        BLO TITLE_RESTORE_LOOP
        RTS
        ZMB 2
        FCB $0C,$FF,$07,$05,$8B,$80,$F0,$FC,$FF,$FF,$3F,$1F,$0F
        FDB $AAB2
        ZMB 1
        FCB $0C,$07,$07,$03,$01,$01,$05,$86,$80,$C0,$E0,$F0,$F8
        FDB $AAC2
        ZMB 1
        FCB $0C,$FC,$FE,$FE,$FF,$05,$83,$FF,$FF,$FF,$3F,$05,$07
        FDB $AAD2
        ZMB 1
        FCB $0C,$1F,$05,$83,$FF,$FF,$FF,$F8,$05,$07,$F0,$05,$83
        FDB $AAE2
        ZMB 1
        FCB $0C,$7F,$7F,$7F,$03,$05,$07,$01,$05,$83,$FF,$FF,$FF
        FDB $AAF2
        ZMB 1
        FCB $0C,$FE,$05,$07,$FC,$05,$89,$01,$01,$03,$03,$03,$07
        FDB $AB20
        ZMB 1
        FCB $0B,$8E,$40,$05,$8E,$44,$05,$8E,$3C,$05,$8E,$7C
        FDB $AB11
        ZMB 1
        FCB $0B,$05,$8E,$9C,$2E,$81,$82,$83,$84,$85,$86,$87
        FDB $AB40
        ZMB 1
        FCB $0C,$05,$82,$01,$07,$1F,$3F,$7E,$FC,$F8,$F8,$F0,$F0
        FDB $AB30
        ZMB 1
        FCB $0C,$F0,$E0,$E0,$05,$82,$FF,$FF,$FF,$C3,$05,$8B,$80
        FDB $AB83
        ZMB 1
        FCB $0B,$88,$89,$8A,$81,$8B,$8C,$84,$80,$8D,$8E,$84
        FDB $AB5F
        ZMB 8
POP_SAVE:
        TFR A,B
        CLRA
        ADDD <POP_CELL
        STD <POP_CELL
        RTS
        ZMB 1
        FCB $0B,$8F,$90,$91,$92,$93,$80,$94,$95,$96,$97,$98
        FDB $AB93
        ZMB 2
TITLE_TILE:
        LDX #TILEBUFFER
        JMP TITLE_TILE_FILL
        ZMB 1
POP_SELECT:
        LDA <POP_KIND
        DECA
        ASLA
        LDX #POP_TABLE
        LDX A,X
        JMP POP_PAIR
        ZMB 1
        FCB $0C,$F0,$F8,$FC,$3F,$1F,$07,$03,$03,$01,$05,$85,$18
        FDB $AC68
        ZMB 1
        FCB $0B,$99,$00,$9C,$4F,$9A,$9B,$80,$9C,$9D,$80,$80
        FDB $AC05
        ZMB 23
POP_RIGHT:
        LDA <POP_KIND
        CMPA #$04
        BNE POP_RIGHT_GO
        LDX #POP_00
POP_RIGHT_GO:
        JMP POP_RIGHT_END
        ZMB 1
TITLE_SHOW_ROWS:
        LDX #TILEBUFFER
        JSR TEXT_ROWS
        JMP COPY_SCREEN
        ZMB 46
POP_TABLE:
        FDB POP_25,POP_50,POP_75,POP_10
        ZMB 1
        FCB $0B,$9E,$9F,$A0,$A1,$A2,$80,$80,$A3,$A4,$80,$A5
        FDB $AC14
        ZMB 1
        FCB $0B,$A6,$A7,$A8,$A9,$80,$AA,$AB,$AC,$00,$9C,$6F
        FDB $AC3B
        ZMB 1
POP_COMPOSE:
        LDX <NEWPTR
        STU <NEWPTR
        JMP POP_ALLOC
        ZMB 6
OVER_WAIT_FIRE:
        BITA #$04
        LBEQ OVER_WAIT_RELEASE
        JMP OVER_WAIT_HELD
        ZMB 2
        FCB $0B,$9A,$9B,$80,$AD,$AE,$80,$80,$80,$AF,$B0,$B1
        FDB $ACB6
        ZMB 1
POP_ABOVE_CHECK:
        LDD ,Y
        CMPD #$8080
        LBNE RENDER_UPLOAD
        JMP POP_SELECT
        ZMB 8
POP_CHECK:
        LDY <POP_CELL
        JMP POP_TEST
        ZMB 3
        FCB $0C,$38,$78,$05,$09,$F8,$05,$83,$05,$07,$FF,$FC,$F8
        FDB $AC86
        ZMB 1
        FCB $0A,$40,$38,$05,$8B,$38,$44,$44,$7C,$05,$8B
        FDB $ADA0
        ZMB 1
        FCB $0C,$F8,$F0,$05,$83,$05,$06,$FF,$05,$88,$05,$06,$FF
        FDB $AC96
        ZMB 1
        FCB $0C,$07,$0F,$3F,$7F,$FF,$05,$83,$05,$07,$FF,$F8,$F0
        FDB $ACA6
        ZMB 1
        FCB $0C,$C0,$80,$05,$82,$03,$05,$06,$FF,$05,$84,$38,$78
        FDB $ACDA
        ZMB 1
        FCB $0B,$B2,$80,$80,$B3,$A4,$80,$B4,$B5,$B6,$B7,$B8
        FDB $ACEA
        ZMB 1
TITLE_ROWS_INIT:
        LDX #TILEBUFFER
        JMP TITLE_ROWS_FILL
        ZMB 2
POP_PAD:
        LDD #$0000
        STD ,U++
        STD ,U++
        STD ,U++
        JMP POP_COMPOSE
        ZMB 1
        FCB $0C,$F8,$05,$04,$F0,$E0,$E0,$E0,$60,$05,$83,$05,$0F
        FDB $AD69
        ZMB 1
        FCB $0B,$80,$B9,$BA,$80,$80,$BB,$BC,$00,$9C,$8E,$BD
        FDB $AD79
        ZMB 51
POP_RESET:
        CLR <POP_TIME
        JMP WATER_RESET
        ZMB 10
OVER_SHOW:
        LDX #TILEBUFFER
        JMP TEXT_ROWS
        ZMB 6
        FCB $09,$FA,$FB,$FC,$FD,$FD,$80,$FD,$FA,$FE
        FDB $AD5C
        ZMB 10
        FCB $06,$FF,$FC,$05,$FF,$05,$A7
        FDB $B279
        ZMB 4
        FCB $0C,$03,$05,$0F,$FE,$07,$0F,$0F,$0F,$05,$03,$1F,$05
        FDB $ADAE
        ZMB 1
        FCB $0B,$BE,$BF,$80,$C0,$C1,$C2,$C3,$C4,$C5,$80,$C6
        FDB $ADBE
        ZMB 25
        FCB $0A,$38,$44,$05,$04,$40,$05,$8C,$50,$48,$44
        FDB $AE86
        ZMB 1
        FCB $0C,$07,$3F,$FC,$05,$04,$F8,$05,$09,$F0,$01,$05,$8E
        FDB $AE23
        ZMB 1
        FCB $0B,$C7,$C8,$C9,$CA,$CB,$CC,$CD,$CE,$CF,$D0,$D1
        FDB $ADD7
        ZMB 2
POP_RIGHT_END:
        JSR POP_MAKE
        JMP RENDER_UPLOAD
        ZMB 3
        FCB $0B,$80,$D2,$D3,$D4,$D5,$D6,$D7,$00,$9C,$D9,$D8
        FDB $AE33
        ZMB 50
OVER_WAIT_KEYS:
        LDA <KEYS
        BITA #$08
        LBNE EXIT
        JMP OVER_WAIT_FIRE
        ZMB 1
        FCB $0C,$05,$05,$FF,$05,$09,$7F,$00,$80,$80,$80,$05,$03
        FDB $AE76
        ZMB 1
        FCB $0B,$80,$80,$80,$D9,$DA,$DA,$DA,$00,$9C,$F9,$DB
        FDB $AEB2
        ZMB 53
        FCB $0C,$C0,$05,$07,$E0,$05,$0F,$1F,$05,$0F,$F0,$05,$0F
        FDB $AE94
        ZMB 1
        FCB $0A,$05,$8C,$40,$40,$7C,$05,$8C,$04,$04,$78
        FDB $AEA4
        ZMB 1
        FCB $0C,$01,$05,$0F,$FC,$05,$07,$07,$03,$03,$03,$01,$01
        FDB $AEE9
        ZMB 1
        FCB $0A,$05,$8C,$44,$44,$44,$05,$8C,$40,$44,$38
        FDB $AEF9
        ZMB 1
        FCB $0B,$80,$DC,$80,$DD,$DE,$DF,$E0,$00,$9D,$18,$E1
        FDB $AF27
        ZMB 2
POP_10:
        FCB $4E,$CA,$4A,$4A,$EE
        ZMB 12
OVER_WAIT_HELD:
        TST <FLAPOLD
        LBEQ NEWGAME
        JMP OVER_WAIT_TICK
        ZMB 2
RETURN_RELEASE_TEST:
        BITA #$04
        LBNE RETURN_RELEASE
        JMP TITLE_WAIT
        ZMB 2
        FCB $0C,$05,$82,$F0,$F0,$F0,$F8,$F8,$FC,$FE,$05,$07,$FF
        FDB $AF07
        ZMB 1
        FCB $0A,$05,$8C,$9C,$B8,$93,$94,$95,$91,$80,$8F
        FDB $B1B2
        ZMB 1
        FCB $0C,$7F,$05,$86,$80,$F0,$05,$06,$FF,$05,$89,$F0,$FC
        FDB $AF17
        ZMB 1
        FCB $0C,$05,$03,$FF,$05,$03,$78,$38,$38,$38,$05,$85,$80
        FDB $AF58
        ZMB 1
        FCB $0B,$80,$E2,$80,$E3,$E4,$E5,$E6,$E7,$00,$9D,$37
        FDB $AF44
        ZMB 15
        FCB $0B,$E8,$E9,$EA,$EB,$EC,$80,$ED,$80,$EE,$EF,$EA
        FDB $B048
        ZMB 6
        FCB $0C,$C0,$E0,$F0,$F0,$F0,$05,$05,$E0,$00,$00,$01,$01
        FDB $AF68
        ZMB 1
        FCB $0C,$01,$03,$03,$01,$03,$07,$0F,$1F,$1F,$3F,$7F,$7F
        FDB $AF78
        ZMB 1
        FCB $0C,$05,$07,$FF,$FE,$FC,$F8,$F8,$F0,$E0,$E0,$C0,$C0
        FDB $AF88
        ZMB 1
        FCB $0C,$C0,$80,$80,$05,$82,$05,$08,$3F,$05,$03,$1F,$0F
        FDB $AF98
        ZMB 1
        FCB $0C,$0F,$0F,$05,$0A,$F0,$05,$04,$F8,$05,$0A,$7F,$05
        FDB $AFA8
        ZMB 1
        FCB $0C,$04,$FF,$05,$08,$E0,$05,$03,$C0,$80,$80,$80,$05
        FDB $AFB8
        ZMB 1
        FCB $0C,$0E,$1F,$0F,$05,$0D,$F0,$F8,$F8,$05,$0C,$01,$03
        FDB $AFC8
        ZMB 1
        FCB $0C,$03,$03,$05,$89,$05,$05,$07,$3F,$1F,$07,$01,$05
        FDB $AFD8
        ZMB 1
        FCB $0C,$8A,$80,$05,$03,$FF,$3F,$07,$05,$89,$05,$05,$FF
        FDB $AFE8
        ZMB 1
        FCB $0C,$7F,$0F,$07,$03,$01,$01,$05,$83,$F0,$F0,$F8,$F8
        FDB $AFF8
        ZMB 1
        FCB $0C,$FC,$FC,$FC,$05,$07,$FE,$7E,$03,$03,$03,$05,$0A
        FDB $B008
        ZMB 1
        FCB $0C,$07,$03,$03,$FF,$FF,$05,$09,$FE,$05,$03,$FF,$05
        FDB $B018
        ZMB 1
        FCB $0C,$8C,$01,$03,$03,$05,$8D,$80,$C0,$05,$87,$02,$07
        FDB $B028
        ZMB 1
        FCB $0C,$0F,$0F,$07,$03,$01,$00,$03,$03,$03,$07,$07,$07
        FDB $B038
        ZMB 1
        FCB $0C,$0F,$0F,$1F,$3F,$FF,$FF,$FF,$FE,$F8,$00,$FE,$FE
        FDB $B066
        ZMB 1
        FCB $0B,$E9,$00,$9D,$57,$F0,$F1,$F2,$F3,$F4,$80,$80
        FDB $B057
        ZMB 1
        FCB $0B,$80,$F1,$F4,$F2,$F1,$00,$9D,$97,$FA,$FB,$FC
        FDB $B0A6
        ZMB 1
        FCB $0C,$FE,$FC,$FC,$FC,$F8,$F8,$F0,$F0,$E0,$C0,$80,$05
        FDB $B076
        ZMB 1
        FCB $0C,$82,$07,$07,$03,$03,$01,$05,$8A,$FC,$FC,$FC,$FE
        FDB $B086
        ZMB 1
        FCB $0C,$FF,$FF,$7F,$3F,$1F,$0F,$07,$01,$05,$89,$80,$C0
        FDB $B096
        ZMB 1
        FCB $0C,$E0,$F8,$FF,$FF,$7F,$0F,$05,$8B,$07,$FF,$FF,$FF
        FDB $B0F2
        ZMB 1
        FCB $0A,$FD,$FD,$80,$FD,$FA,$FE,$FF,$FC,$05,$82
        FDB $A865
        ZMB 21
POP_25:
        FCB $EE,$28,$EE,$82,$EE
        ZMB 10
POP_CAP:
        LDA <NEXTCODE
        CMPA #$13
        LBHS RENDER_UPLOAD
        JMP POP_CHECK
        ZMB 4
POP_PAIR:
        JSR POP_MAKE
        LEAY 1,Y
        LDX #POP_0
        JMP POP_RIGHT
        ZMB 1
        FCB $0C,$00,$00,$01,$01,$01,$03,$07,$07,$0F,$1F,$3F,$FF
        FDB $B102
        ZMB 1
        FCB $0C,$FF,$FC,$F0,$80,$00,$00,$FF,$FF,$FE,$FE,$FC,$F8
        FDB $B112
        ZMB 1
        FCB $0C,$F0,$E0,$C0,$80,$05,$85,$0F,$0F,$07,$07,$07,$03
        FDB $B122
        ZMB 1
        FCB $0C,$01,$05,$88,$F8,$F8,$F8,$FC,$FC,$FE,$FE,$FF,$FF
        FDB $B132
        ZMB 1
        FCB $0C,$3F,$1F,$0F,$01,$05,$8A,$80,$E0,$FF,$FF,$FF,$3F
        FDB $B142
        ZMB 1
        FCB $0C,$05,$89,$01,$07,$FF,$FF,$FF,$F8,$00,$00,$03,$07
        FDB $B152
        ZMB 1
        FCB $0C,$07,$0F,$0F,$1F,$3F,$7F,$FD,$F9,$E1,$C1,$01,$05
        FDB $B162
        ZMB 1
        FCB $0C,$82,$05,$06,$FC,$FE,$05,$04,$FF,$05,$8B,$05,$03
        FDB $B172
        ZMB 1
        FCB $0C,$F8,$05,$82,$05,$0C,$07,$06,$00,$00,$80,$80,$C0
        FDB $B182
        ZMB 1
        FCB $0C,$C0,$E0,$F0,$F8,$FC,$FE,$FF,$CF,$87,$01,$05,$8B
        FDB $B192
        ZMB 1
        FCB $0C,$C0,$FF,$FF,$FF,$3F,$05,$87,$01,$03,$07,$0F,$FF
        FDB $B1A2
        ZMB 1
        FCB $0C,$FF,$FE,$F8,$00,$00,$7E,$7E,$FC,$FC,$FC,$F8,$F8
        FDB $B1C0
        ZMB 1
        FCB $0A,$96,$91,$90,$00,$9C,$D7,$F4,$F5,$F6,$F7
        FDB $B1D0
        ZMB 1
        FCB $0C,$F0,$F0,$E0,$C0,$80,$05,$83,$03,$03,$01,$01,$05
        FDB $B1DE
        ZMB 1
        FCB $0A,$F7,$80,$F7,$F4,$F8,$F9,$F6,$00,$9C,$F7
        FDB $AD46
        ZMB 1
        FCB $0C,$8B,$05,$05,$FF,$7F,$3F,$3F,$1F,$07,$03,$05,$83
        FDB $B1EE
        ZMB 1
        FCB $0C,$80,$80,$80,$C0,$C0,$E0,$F0,$F0,$FC,$FE,$FF,$FF
        FDB $B1FE
        ZMB 1
        FCB $0C,$FF,$1F,$05,$8A,$03,$FF,$FF,$FF,$FE,$00,$00,$07
        FDB $B20E
        ZMB 1
        FCB $0C,$07,$0F,$0F,$1F,$3F,$3F,$7F,$FF,$FF,$FC,$F0,$C0
        FDB $B21E
        ZMB 1
        FCB $0C,$05,$82,$E0,$E0,$05,$03,$F0,$E0,$C0,$80,$05,$95
        FDB $B22E
        ZMB 1
        FCB $0C,$38,$05,$8E,$40,$05,$8E,$7C,$38,$05,$03,$44,$7C
        FDB $B249
        ZMB 1
POP_DRAW:
        TST <POP_TIME
        LBEQ RENDER_UPLOAD
        JMP POP_CAP
        ZMB 2
        FCB $0C,$7C,$05,$05,$44,$05,$87,$38,$38,$05,$88,$05,$0A
        FDB $B259
        ZMB 1
        FCB $0C,$40,$7C,$7C,$05,$82,$7C,$05,$03,$40,$78,$78,$05
        FDB $B269
        ZMB 1
        FCB $0C,$03,$40,$7C,$7C,$05,$82,$7C,$05,$03,$40,$78,$78
        FDB $B2A1
        ZMB 1
OVER_STREAM:
        FCB $0B,$05,$8B,$78,$44,$44,$78,$05,$8B,$78,$44,$44
        FDB $B364
        ZMB 1
GRACE_CHECK_X:
        LDA <PLAYER
        SUBA #$60
        CMPA #$20
        BHS GRACE_END
        JMP GRACE_CHECK_Y
        ZMB 2
GRACE_CHECK_Y:
        LDA <PLAYER_Y
        CMPA #$A8
        BHS GRACE_DONE
GRACE_END:
        CLR <INVUL
GRACE_DONE:
        JMP TROLL_STEP
        ZMB 1
        FCB $0C,$05,$05,$40,$05,$82,$7C,$05,$0B,$10,$05,$83,$3C
        FDB $B2C8
        ZMB 3
POP_50:
        FCB $EE,$8A,$EA,$2A,$EE
        ZMB 7
POP_00:
        FCB $EE,$AA,$AA,$AA,$EE
        ZMB 4
        FCB $0C,$3C,$05,$03,$40,$38,$38,$05,$03,$04,$78,$78,$05
        FDB $B2D8
        ZMB 1
        FCB $0C,$87,$38,$38,$05,$87,$78,$78,$05,$03,$44,$78,$78
        FDB $B2E8
        ZMB 1
        FCB $0C,$50,$50,$48,$48,$44,$44,$00,$00,$38,$38,$05,$09
        FDB $B2F8
        ZMB 1
        FCB $0C,$10,$38,$38,$00,$00,$3C,$3C,$05,$03,$40,$5C,$5C
        FDB $B31F
        ZMB 3
POP_75:
        FCB $EE,$28,$4E,$42,$4E
        ZMB 7
POP_0:
        FCB $E0,$A0,$A0,$A0,$E0
        ZMB 4
        FCB $0C,$05,$03,$44,$3C,$3C,$00,$00,$05,$05,$44,$7C,$7C
        FDB $B32F
        ZMB 1
        FCB $0C,$05,$05,$44,$00,$00,$7C,$7C,$05,$0B,$10,$05,$83
        FDB $B33F
        ZMB 1
        FCB $0C,$3C,$3C,$05,$03,$40,$38,$38,$05,$03,$04,$78,$05
        FDB $B373
        ZMB 14
OVER_WAIT:
        LDX #$0190
        JMP OVER_WAIT_KEYS
        ZMB 2
        FCB $0B,$78,$05,$8B,$7C,$40,$40,$78,$05,$8B,$3C,$40
        FDB $AC78
        ZMB 1
        FCB $0C,$82,$78,$78,$05,$03,$44,$78,$78,$05,$04,$40,$05
        FDB $B383
        ZMB 1
        FCB $0C,$82,$38,$38,$05,$03,$44,$7C,$7C,$05,$04,$44,$05
        FDB $A875
UPLOAD_QUEUE:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
ACTIVE_BG:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
DIRTY_LIST:
        ZMB 160
CREST_SELECT:
        STY <FASTPTR
        CMPX #PLAYER
        LBNE CREST_RETURN
        LDA <POSEID
        CMPA #$10
        LBHS CREST_RETURN
        CMPY >CREST_LASTLIST
        LBEQ CREST_USE_LIST
        STY >CREST_LASTLIST
        LDA <DX
        ANDA #$07
        STA >CREST_X
        LDA <DY
        ANDA #$0F
        STA >CREST_Y
        LDA <POSEID
        ASLA
        LDY #CREST_OFFSETS
        LDD A,Y
        ADDA >CREST_X
        ADDB >CREST_Y
        STD >CREST_X
        LSRA
        LSRA
        LSRA
        STA >CREST_CELL
        TFR B,A
        ANDA #$30
        ASLA
        ADDA >CREST_CELL
        STA >CREST_CELL
        CLR >CREST_FOUND
        LDY <FASTPTR
        LDU #CREST_LIST
CREST_NEXT:
        LDA ,Y+
        CMPA #$FF
        BEQ CREST_END
        STA ,U+
        LDX ,Y++
        CMPA >CREST_CELL
        BNE CREST_STORE
        INC >CREST_FOUND
        CMPX #$0100
        BHS CREST_SOURCE
        TFR X,D
        ANDB #$7F
        LDA #$10
        MUL
        ADDD #STATIC
        TFR D,X
CREST_SOURCE:
        JSR CREST_COPY
CREST_STORE:
        STX ,U++
        BRA CREST_NEXT
CREST_END:
        TST >CREST_FOUND
        BNE CREST_TERMINATE
        LDA >CREST_CELL
        STA ,U+
        LDX #STATIC
        JSR CREST_COPY
        STX ,U++
CREST_TERMINATE:
        LDA #$FF
        STA ,U
CREST_USE_LIST:
        LDY #CREST_LIST
        STY <FASTPTR
CREST_RETURN:
        RTS
CREST_COPY:
        CMPX >CREST_SOURCE_KEY
        BNE CREST_REBUILD
        LDD >CREST_X
        CMPD >CREST_PHASE_KEY
        BNE CREST_REBUILD
        LDX #CREST_BITMAP
        RTS
CREST_REBUILD:
        STX >CREST_SOURCE_KEY
        LDD >CREST_X
        STD >CREST_PHASE_KEY
        CLR >CREST_CACHECODE
        PSHS Y
        LDY #CREST_BITMAP
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDD ,X++
        STD ,Y++
        LDY #CREST_BITMAP
        LDA >CREST_X
        ANDA #$07
        LDX #CREST_MASKS
        LDB A,X
        LDA >CREST_Y
        ANDA #$0F
        ORB A,Y
        STB A,Y
        PULS Y
        LDX #CREST_BITMAP
        RTS
CREST_MUTABLE:
        CMPX #CREST_BITMAP
        BNE CREST_NOT_CACHEABLE
        LDY #CREST_CACHECODE
        JMP CREST_CACHE_LOOKUP
CREST_NOT_CACHEABLE:
        LDD #$0000
        JMP CREST_MUTABLE_CLEAR
CREST_RISE:
        CMPX #PLAYER
        LBNE DRAW_RISE
        LDA <SPAWNWAIT
        DECA
        ASLA
        LDY #CREST_RISE_TABLE
        LDX A,Y
        LDY #SH_CELL_399
        JSR LOG_CELL
        JMP COMPOSE_TILE
CREST_MASKS:
        FCB $80,$40,$20,$10,$08,$04,$02,$01
CREST_OFFSETS:
        FCB $0A,$08
        FCB $0A,$08
        FCB $0A,$08
        FCB $0A,$08
        FCB $0A,$08
        FCB $0A,$08
        FCB $0A,$08
        FCB $0B,$0B
        FCB $0D,$08
        FCB $0D,$08
        FCB $0D,$08
        FCB $0D,$08
        FCB $0D,$08
        FCB $0D,$08
        FCB $0D,$08
        FCB $0C,$0B
CREST_RISE_TABLE:
        FDB CREST_RISE_0
        FDB CREST_RISE_1
        FDB CREST_RISE_2
        FDB CREST_RISE_3
        FDB CREST_RISE_4
        FDB CREST_RISE_5
        FDB CREST_RISE_6
CREST_RISE_0:
        FCB $00,$00,$04,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30,$28,$28
CREST_RISE_1:
        FCB $00,$00,$00,$00,$04,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC,$78,$30
CREST_RISE_2:
        FCB $00,$00,$00,$00,$00,$00,$04,$06,$37,$26,$32,$3F,$32,$7A,$FE,$FC
CREST_RISE_3:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$04,$06,$37,$26,$32,$3F,$32,$7A
CREST_RISE_4:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$06,$37,$26,$32,$3F
CREST_RISE_5:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$06,$37,$26
CREST_RISE_6:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$04,$06
CREST_X:
        FCB $00
CREST_Y:
        FCB $00
CREST_CELL:
        FCB $00
CREST_FOUND:
        FCB $00
CREST_LASTLIST:
        FDB $0000
CREST_SOURCE_KEY:
        FDB $0000
CREST_PHASE_KEY:
        FDB $0000
CREST_CACHECODE:
        FCB $00
CREST_BITMAP:
        ZMB 16
CREST_LIST:
        ZMB 16
TROLL_AGE:
        LDA <TROLLTIME
        CMPA #$08
        BHS TROLL_AGE_DONE
        INCA
        STA <TROLLTIME
TROLL_AGE_DONE:
        RTS
DRAW_WATER_TROLL:
TROLL_UPDATE:
        LDA <TROLLTIME
        BNE TU_CHECK
        TST >GRIP_TOP
        BNE TU_DONE
TU_CHECK:
        LDA <PLAYER_Y
        CMPA #$88
        BLO TU_RESET
        LDA <PLAYER
        ADDA #$0A
        CMPA #$20
        BLO TU_REACH
        CMPA #$E0
        BLO TU_RESET
TU_REACH:
        LSRA
        LSRA
        LSRA
        STA <TROLLCOL
        JSR TROLL_WARN_AGE
        CMPA #$08
        BLO TU_MISS
        LDA #$01
        STA <TROLLED
        JSR GRIP_POSITION
        LDA <KEYS
        BITA #$04
        BNE TU_DONE
        LDX #PLAYER
        LDA 3,X
        CMPA #$18
        BGE TU_DONE
        LDA #$18
        STA 3,X
TU_DONE:
        RTS
TU_MISS:
        TST <TROLLED
        BEQ TU_DONE
TU_RESET:
        CLR <TROLLTIME
        CLR <TROLLED
        RTS
TROLL_WARN_AGE:
        JSR TROLL_AGE
        CMPA #$03
        BLO TROLL_SHORT
        CMPA #$06
        BLO TROLL_MEDIUM
        LDA #$9A
        BRA TROLL_CONTACT
TROLL_MEDIUM:
        LDA #$AA
        BRA TROLL_CONTACT
TROLL_SHORT:
        LDA #$BA
TROLL_CONTACT:
        TST <TROLLED
        BNE TROLL_CONTACT_Y
        PSHS A
        ADDA #$16
        STA >GRIP_TOP
        PULS A
TROLL_CONTACT_Y:
        TST <PLAYER_GROUND
        BEQ TROLL_AIR_CONTACT
        SUBA #$04
        BRA TROLL_CHECK_Y
TROLL_AIR_CONTACT:
        LDB <PLAYER_FLAP
        CMPB #$02
        BHS TROLL_CHECK_Y
        SUBA #$02
TROLL_CHECK_Y:
        CMPA <PLAYER_Y
        BLS TROLL_WARN_PULL
        CLRA
        RTS
TROLL_WARN_PULL:
        LDA #$08
        RTS
        ZMB 3
TOTALLO:
        FCB $00
TOTALHI:
        FCB $00
RATELO:
        FCB $00
RATEHI:
        FCB $00
PAIR_DX:
        FCB $00
LANCE_FIRST:
        FCB $00
LANCE_SECOND:
        FCB $00
GRAV_OVERRIDE:
        FCB $00
WAS_GROUND:
        FCB $00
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
OLDX:
        FCB $00
OLDMASK:
        FCB $00
NEWMASK:
        FCB $00
ENTERMASK:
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
TILE:
        FCB $00
OLDKEYFLAG:
        FCB $00
WRAP:
        FCB $00
NEXTSLOT:
        FCB $00
MERGESLOT:
        FCB $00
OVERFLOW:
        FCB $00
FLUSHSLOT:
        FCB $00
OLDPORTA:
        FCB $00
OLDPORTB:
        FCB $00
OLDLINES:
        FCB $00
OLDCLOCK:
        FCB $00
OLDCURSOR:
        FCB $00
OLDECHO:
        FCB $00
BANKA:
        FCB $00
BANKB:
        FCB $00
BANKC:
        FCB $00
BANK:
        FCB $00
NEXTCODE:
        FCB $00
CODEBASE:
        FCB $00
YOFF:
        FCB $00
TILECOL:
        FCB $00
TILEROW:
        FCB $00
NROWS:
        FCB $00
SCORETOP:
        FCB $00
HIGHTOP:
        FCB $00
HIGHLO:
        FCB $00
HIGHSCORE:
        FCB $00
WAVETIME:
        FCB $00
WAVEFLAGS:
        FCB $00
EGGCHAIN:
        FCB $00
DELAY:
        FCB $00
SKIDT:
        FCB $00
SPAWNWAIT:
        FCB $00
TROLLTIME:
        FCB $00
WAVEMOD:
        FCB $00
SURVIVE:
        FCB $00
WAVEAGE:
        FCB $00
TROLLCOL:
        FCB $00
OLDSPEED:
        FCB $00
TROLLED:
        FCB $00
BATCH:
        FCB $00
CACHECOUNT0:
        FCB $00
CACHECOUNT1:
        FCB $00
STAGEOLD:
        FCB $00
RENDERCOUNT:
        FCB $00
BGVALID:
        FCB $00
BGFLAGS:
        FCB $00
BGOVER:
        FCB $00
FULLCOPY:
        FCB $00
FASTCODE:
        FCB $00
FASTROW:
        FCB $00
FASTCOL:
        FCB $00
FREECODE:
        FCB $00
PHYSCODE:
        FCB $00
KEY_READY:
        FCB $00
KEY_DOWN:
        FCB $00
FLAP_PENDING:
        FCB $00
HUD_SCORETOP:
        FCB $00
HUD_SCOREHI:
        FCB $00
HUD_SCORELO:
        FCB $00
HUD_LIVES:
        FCB $00
HUD_WAVE:
        FCB $00
HUD_CHANGED:
        FCB $00
GLYPH_GEN:
        FCB $00
GLYPH_PREV:
        FCB $00
ROWOFF:
        FCB $00,$00
PTR:
        FCB $00,$00
OLDSTART:
        FCB $00,$00
NEWSTART:
        FCB $00,$00
NEWPTR:
        FCB $00,$00
ROWBASE:
        FCB $00,$00
LOGPTR:
        FCB $00,$00
DIRTYPTR:
        FCB $00,$00
OLDEND:
        FCB $00,$00
PHASEWORD:
        FCB $00,$00
SCRPTR:
        FCB $00,$00
SRCPTR:
        FCB $00,$00
DESTPTR:
        FCB $00,$00
TILEPTR:
        FCB $00,$00
TEMPWORD:
        FCB $00,$00
CACHEPTR:
        FCB $00,$00
LISTPTR:
        FCB $00,$00
OLDLISTEND:
        FCB $00,$00
DIRTYPTR2:
        FCB $00,$00
FASTPTR:
        FCB $00,$00
HASH_PTR:
        FCB $00,$00
FREEPTR:
        FCB $00,$00
CELLPTR:
        FCB $00,$00
MAPCELL:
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
PLAYER_YFRAC:
        FCB $00
PLAYER_FLAPAGE:
        FCB $00
PLAYER_TYPE:
        FCB $00
PLAYER_SKID:
        FCB $00
PLAYER_EXTRA:
        FCB $00,$00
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
ENEMY0_YFRAC:
        FCB $00
ENEMY0_FLAPAGE:
        FCB $00
ENEMY0_TYPE:
        FCB $00
ENEMY0_SKID:
        FCB $00
ENEMY0_EXTRA:
        FCB $00,$00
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
ENEMY1_YFRAC:
        FCB $00
ENEMY1_FLAPAGE:
        FCB $00
ENEMY1_TYPE:
        FCB $00
ENEMY1_SKID:
        FCB $00
ENEMY1_EXTRA:
        FCB $00,$00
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
ENEMY2_YFRAC:
        FCB $00
ENEMY2_FLAPAGE:
        FCB $00
ENEMY2_TYPE:
        FCB $00
ENEMY2_SKID:
        FCB $00
ENEMY2_EXTRA:
        FCB $00,$00
ENEMY3:
ENEMY3_X:
        FCB $00
ENEMY3_Y:
        FCB $00
ENEMY3_VX:
        FCB $00
ENEMY3_VY:
        FCB $00
ENEMY3_FACE:
        FCB $00
ENEMY3_FLAP:
        FCB $00
ENEMY3_STATE:
        FCB $00
ENEMY3_GROUND:
        FCB $00
ENEMY3_TIMER:
        FCB $00
ENEMY3_YFRAC:
        FCB $00
ENEMY3_FLAPAGE:
        FCB $00
ENEMY3_TYPE:
        FCB $00
ENEMY3_SKID:
        FCB $00
ENEMY3_EXTRA:
        FCB $00,$00
FXTIME:
        FCB $00
FXCELL:
        FCB $00,$00
XPHASE:
        FCB $00
DIRTY:
        FCB $00
SIDE_SPAN_PTRS:
        FDB SIDE_SPAN_0
        FDB SIDE_SPAN_1
        FDB SIDE_SPAN_2
        FDB SIDE_SPAN_3
        FDB SIDE_SPAN_4
        FDB SIDE_SPAN_5
        FDB SIDE_SPAN_6
        FDB SIDE_SPAN_7
        FDB SIDE_SPAN_8
        FDB SIDE_SPAN_9
        FDB SIDE_SPAN_10
        FDB SIDE_SPAN_11
        FDB SIDE_SPAN_12
        FDB SIDE_SPAN_13
        FDB SIDE_SPAN_14
        FDB SIDE_SPAN_15
        FDB SIDE_SPAN_16
GRIP_POSITION:
        LDA <PLAYER_Y
        TST <PLAYER_GROUND
        BEQ GRIP_AIR
        ANDA #$F0
        ADDA #$14
        BRA GRIP_ROUND
GRIP_AIR:
        ADDA #$0C
GRIP_ROUND:
        ADDA #$02
        ANDA #$FC
        CMPA #$A0
        BHS GRIP_MIN_OK
        LDA #$A0
GRIP_MIN_OK:
        CMPA #$DC
        BLS GRIP_SAVE
        LDA #$DC
GRIP_SAVE:
        STA >GRIP_TOP
        RTS
TROLL_GRIP_DRAW:
        LDA >GRIP_TOP
        LBEQ GRIP_DONE
        ANDA #$F0
        TFR A,B
        CLRA
        ASLB
        ROLA
        ADDD #SHADOW
        TFR D,Y
        LDA <TROLLCOL
        CMPA #$03
        BNE GRIP_RIGHT
        LDA #$02
GRIP_RIGHT:
        CMPA #$1F
        BNE GRIP_COL_OK
        LDA #$1E
GRIP_COL_OK:
        LEAY A,Y
        LDA >GRIP_TOP
        ANDA #$0C
        BEQ GRIP_STATIC
        SUBA #$04
        LDB #$10
        MUL
        ADDD #GRIP_PATTERNS
        TFR D,X
        JSR GRIP_DYNAMIC_PAIR
        LEAY 32,Y
        CMPY #SH_CELL_448
        BHS GRIP_DONE
        JSR GRIP_DYNAMIC_PAIR
        BRA GRIP_ARM_NEXT
GRIP_STATIC:
        LDD #$9CCD
        JSR GRIP_STATIC_PAIR
GRIP_ARM_NEXT:
        LEAY 32,Y
        CMPY #SH_CELL_448
        BHS GRIP_DONE
        LDD #$CED1
        JSR GRIP_STATIC_PAIR
        BRA GRIP_ARM_NEXT
GRIP_DONE:
        JSR SPLASH_DRAW
        LDX #ENEMY0
        RTS
GRIP_STATIC_PAIR:
        STD ,Y
        JSR LOG_CELL
        LEAY 1,Y
        JSR LOG_CELL
        LEAY -1,Y
        RTS
GRIP_DYNAMIC_PAIR:
        JSR GRIP_DYNAMIC_TILE
        LEAX 16,X
        LEAY 1,Y
        JSR GRIP_DYNAMIC_TILE
        LEAX 16,X
        LEAY -1,Y
        RTS
GRIP_DYNAMIC_TILE:
        JSR LOG_CELL
        PSHS X,Y
        JSR COMPOSE_TILE
        PULS X,Y
        RTS
EGG_SPLASH:
        LDA 0,X
        ADDA #$0C
        LSRA
        LSRA
        LSRA
        STA >SPLASH_COL
        LDA #$06
        STA >SPLASH_TIME
        CLR 6,X
        RTS
SPLASH_DRAW:
        LDA >SPLASH_TIME
        BEQ SPLASH_DONE
        CMPA #$04
        BLO SPLASH_LATE
        LDX #SPLASH_PATTERNS
        BRA SPLASH_POS
SPLASH_LATE:
        LDX #SPLASH_BOTTOM
SPLASH_POS:
        LDY #SH_CELL_416
        LDA >SPLASH_COL
        LEAY A,Y
        JMP SPLASH_DRAW_PAIR
SPLASH_DONE:
        RTS
GRIP_TOP:
        FCB $00
SPLASH_TIME:
        FCB $00
SPLASH_COL:
        FCB $00
SPLASH_PATTERNS:
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$10,$08,$42
SPLASH_LATE_PATTERN:
        FCB $24,$18,$7E,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
GRIP_PATTERNS:
        FCB $00,$00,$00,$00,$01,$19,$19,$19,$DD,$CD,$ED,$6D,$6F,$3F,$3F,$3F
        FCB $00,$00,$00,$00,$80,$80,$98,$98,$98,$B8,$B0,$B0,$F0,$F7,$EE,$9C
        FCB $3F,$3F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F
        FCB $78,$F8,$F0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$01,$19,$19,$19,$DD,$CD,$ED,$6D
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$98,$98,$98,$B8,$B0,$B0
        FCB $6F,$3F,$3F,$3F,$3F,$3F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F,$1F
        FCB $F0,$F7,$EE,$9C,$78,$F8,$F0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0,$E0
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$19,$19,$19
        FCB $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$80,$98,$98
        FCB $DD,$CD,$ED,$6D,$6F,$3F,$3F,$3F,$3F,$3F,$1F,$1F,$1F,$1F,$1F,$1F
        FCB $98,$B8,$B0,$B0,$F0,$F7,$EE,$9C,$78,$F8,$F0,$E0,$E0,$E0,$E0,$E0
START_COUNTDOWN:
        JSR RESPAWN
        CLR <PLAYER_STATE
        JSR NEW_WAVE
        JSR RENDER
        LDX #COUNT_CODES
COUNT_DIGIT:
        JSR FRAMEWAIT
        LDD ,X++
        STA >$BF4F
        STB >$BF6F
        LDB #$32
COUNT_WAIT:
        JSR FRAMEWAIT
        FCB $5A ; DECB
        BNE COUNT_WAIT
        CMPX #COUNT_CODES_END
        BLO COUNT_DIGIT
        JMP COUNT_FINISH
COUNT_CODES:
        FCB $C2,$C3,$C6,$C9,$D5,$D6
COUNT_CODES_END:
POP_LOG:
        JSR LOG_CELL
        JMP ALLOC_TILE
        END START
