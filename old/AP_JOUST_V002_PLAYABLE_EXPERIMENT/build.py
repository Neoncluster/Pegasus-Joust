from pathlib import Path
import struct, hashlib, zlib
P=Path(__file__).resolve().parent
# Native MC6809 machine-code emitter. Every instruction is emitted alongside its source mnemonic.
base=0x5000; b=bytearray(); labels={}; fix=[]; listing=[]
def label(n): labels[n]=base+len(b); listing.append(n+':')
def emit(s,*v): listing.append('        '+s); b.extend(v)
def word(n): return [(n>>8)&255,n&255]
def ref(op,n,s):
    listing.append('        '+s+('' if s.endswith(('>','#')) else ' ')+(n if isinstance(n,str) else f'${n:04X}')); b.extend(op)
    if isinstance(n,str): fix.append((len(b),n,'abs'));b.extend([0,0])
    else:b.extend(word(n))
def ext(s,n): ref([{'LDA':0xb6,'LDB':0xf6,'LDD':0xfc,'LDX':0xbe,'STA':0xb7,'STB':0xf7,'STD':0xfd,'STX':0xbf,'CLR':0x7f,'INC':0x7c,'DEC':0x7a,'TST':0x7d,'ADDA':0xbb,'SUBA':0xb0,'CMPA':0xb1,'CMPB':0xf1,'BITA':0xb5,'CMPD':0x10,'ADDD':0xf3}[s]] if s!='CMPD' else [0x10,0xb3],n,s+' >')
def imm(s,n):
    op={'LDA':0x86,'LDB':0xc6,'ANDA':0x84,'ORA':0x8a,'ADDA':0x8b,'SUBA':0x80,'CMPA':0x81,'CMPB':0xc1,'ANDB':0xc4,'BITA':0x85,'EORA':0x88,'ADDB':0xcb,'ORCC':0x1a,'ANDCC':0x1c}[s];emit(f'{s} #${n&255:02X}',op,n&255)
def iw(s,n):ref({'LDX':[0x8e],'LDY':[0x10,0x8e],'LDU':[0xce],'LDD':[0xcc],'CMPX':[0x8c],'ADDD':[0xc3]}[s],n,s+' #')
def j(s,n):ref([{'JSR':0xbd,'JMP':0x7e}[s]],n,s)
def branch(s,n):
    code={'BRA':0x16,'BSR':0x17,'BEQ':0x27,'BNE':0x26,'BMI':0x2b,'BPL':0x2a,'BLO':0x25,'BHS':0x24,'BHI':0x22,'BLS':0x23,'BGE':0x2c,'BLT':0x2d,'BGT':0x2e,'BLE':0x2f}[s]; listing.append('        L'+s+' '+n);b.extend([code] if s in ('BRA','BSR') else [0x10,code]);fix.append((len(b),n,'rel'));b.extend([0,0])
def one(s):emit(s,{'RTS':0x39,'CLRA':0x4f,'CLRB':0x5f,'INCA':0x4c,'DECA':0x4a,'INCB':0x5c,'DECB':0x5a,'LSRA':0x44,'LSRB':0x54,'ASLA':0x48,'ASLB':0x58,'MUL':0x3d,'TSTA':0x4d,'TSTB':0x5d}[s])
def raw(s,*v):emit(s,*v)
def data(n,seq):label(n); seq=bytes(seq); b.extend(seq);listing.extend('        FCB '+','.join(f'${x:02X}' for x in seq[i:i+16]) for i in range(0,len(seq),16))

# Keyboard routine from V0.01
def scan_code():
    label('SCAN');raw('PSHS CC',0x34,0x01);imm('ORCC',0x50);ext('LDA',0xe602);imm('ANDA',7);ext('STA','CTRL');ext('CLR','KEYS');imm('LDA',0xbf);ext('STA',0xe600);ext('LDA','CTRL');imm('ORA',8);ext('STA',0xe602);ext('LDA',0xe602);raw('COMA',0x43);ext('STA','KEYRAW');imm('BITA',0x20);branch('BEQ','NOLEFT');imm('LDA',1);ext('STA','KEYS');label('NOLEFT');ext('LDA','KEYRAW');imm('BITA',0x80);branch('BEQ','NOESC');ext('LDA','KEYS');imm('ORA',8);ext('STA','KEYS');label('NOESC');ext('LDA','CTRL');ext('STA',0xe602);ext('LDA',0xe602);raw('COMA',0x43);imm('BITA',0x10);branch('BEQ','NOFLAP');ext('LDA','KEYS');imm('ORA',4);ext('STA','KEYS');label('NOFLAP');imm('LDA',0x7f);ext('STA',0xe600);ext('LDA','CTRL');imm('ORA',8);ext('STA',0xe602);ext('LDA',0xe602);raw('COMA',0x43);imm('BITA',0x20);branch('BEQ','NORIGHT');ext('LDA','KEYS');imm('ORA',2);ext('STA','KEYS');label('NORIGHT');ext('LDA','CTRL');ext('STA',0xe602);imm('LDA',0);ext('STA',0xe600);raw('PULS CC,PC',0x35,0x81)
from PIL import Image
# 16 frames, 8 subcell phases, dictionary of 16-byte character patterns.
im=Image.open(P/'sprites.png').convert('1'); assert im.size==(272,48)
patterns=[bytes(16)]; lookup={patterns[0]:0}; phases=[]
for f in range(16):
 for yp in range(0,16,4):
  for xp in (0,4):
   for ty in range(3):
    for tx in range(5):
     p=bytes(sum((int(bool(im.getpixel((f%8*34+x,f//8*24+y)))) if 0<=x<34 and 0<=y<24 else 0)<<(7-k) for k in range(8) for x,y in [(tx*8+k-xp,ty*16+j-yp)]) for j in range(16))
     if p not in lookup:lookup[p]=len(patterns);patterns.append(p)
     phases.append(lookup[p])
# Static patterns: blank, platform, lava, egg, glyphs. Font rows in 5x7.
font={'0':['01110','10001','10011','10101','11001','10001','01110'],'1':['00100','01100','00100','00100','00100','00100','01110'],'2':['01110','10001','00001','00010','00100','01000','11111'],'3':['11110','00001','00001','01110','00001','00001','11110'],'4':['00010','00110','01010','10010','11111','00010','00010'],'5':['11111','10000','10000','11110','00001','00001','11110'],'6':['01110','10000','10000','11110','10001','10001','01110'],'7':['11111','00001','00010','00100','01000','01000','01000'],'8':['01110','10001','10001','01110','10001','10001','01110'],'9':['01110','10001','10001','01111','00001','00001','01110'],'S':['01111','10000','10000','01110','00001','00001','11110'],'C':['01111','10000','10000','10000','10000','10000','01111'],'O':['01110','10001','10001','10001','10001','10001','01110'],'R':['11110','10001','10001','11110','10100','10010','10001'],'E':['11111','10000','10000','11110','10000','10000','11111'],'L':['10000','10000','10000','10000','10000','10000','11111'],'W':['10001','10001','10001','10101','10101','11011','10001'],'G':['01111','10000','10000','10111','10001','10001','01111'],'A':['01110','10001','10001','11111','10001','10001','10001'],'M':['10001','11011','10101','10101','10001','10001','10001'],'V':['10001','10001','10001','10001','10001','01010','00100'],'P':['11110','10001','10001','11110','10000','10000','10000'],'F':['11111','10000','10000','11110','10000','10000','10000']}
static=[bytes(16),bytes([255,255,0xAA,0x55,0x92,0x44,0x28,0x10]+[0]*8),bytes([0x10,0x38,0x14,0x2A,0x5A,0x7D,0xFF,0xDB]*2),bytes([0,0,0,0,0x18,0x24,0x42,0x42,0x42,0x24,0x18,0,0,0,0,0])]
glyph={' ':0x80}
for c,rows in font.items():glyph[c]=0x80+len(static);static.append(bytes([0]+[int(r,2)<<2 for r in rows for _ in range(2)]+[0]))
assert len(static)<=32
platforms=[(64,0,40),(64,72,160),(64,224,256),(112,0,48),(112,184,248),(144,88,152),(208,40,216)]
bg=[0x80]*512
for y,l,r in platforms:
 for x in range(l//8,r//8):bg[y//16*32+x]=0x81
for x in range(32):bg[14*32+x]=0x82
for i,c in enumerate('SCORE 0000   L 3   W 1'):bg[480+i]=glyph[c]
# Helpers
E=ext; I=imm; W=iw; B=branch; J=j; O=one; R=raw

def set8(n,v):I('LDA',v);E('STA',n)
def ix(s,off):
 op={'LDA':0xa6,'LDB':0xe6,'STA':0xa7,'STB':0xe7,'CLR':0x6f,'INC':0x6c,'DEC':0x6a,'TST':0x6d,'ADDA':0xab,'SUBA':0xa0,'CMPA':0xa1}[s];assert 0<=off<16;R(f'{s} {off},X',op,off)
def ldax(n):W('LDX',n)
def init_actor(n,x,y,face=0):
 ldax(n);I('LDA',x);ix('STA',0);I('LDA',y);ix('STA',1)
 for k in (2,3,5,7,8):ix('CLR',k)
 I('LDA',face);ix('STA',4);I('LDA',1);ix('STA',6);ix('STA',7)
def ptrdata(n,ids):
 label(n)
 for i in ids:
  listing.append('        FDB PATTERNS+'+str(i*16) if i else '        FDB 0');fix.append((len(b),f'PAT_{i}','abs')) if i else None;b.extend([0,0])
# Startup
label('START');R('ORCC #$10',0x1a,0x10);R('ANDCC #$BF',0x1c,0xbf)
set8(0xbdd7,255);E('CLR',0xbdd5);E('CLR',0xbde0);set8(0xbdf8,16)
W('LDX','STATIC');E('CLR','PATNO');label('UPLOAD');E('LDA','PATNO');R('JSR [$F818]',0xad,0x9f,0xf8,0x18);E('INC','PATNO');E('LDA','PATNO');I('CMPA',len(static));B('BLO','UPLOAD')
E('LDA',0xe602);I('ORA',2);E('STA',0xe602)
# Cache reset on entry, retain valid cache during game restart.
W('LDX','CACHE');I('LDB',120);label('CACHE_RESET');R('CLR ,X+',0x6f,0x80);O('DECB');B('BNE','CACHE_RESET');
label('NEWGAME');set8('LIVES',3);set8('WAVE',1);E('CLR','SCOREHI');E('CLR','SCORELO');E('CLR','FLAPOLD');E('CLR','TICK');E('CLR','OVER');J('JSR','RESPAWN');J('JSR','NEW_WAVE');J('JSR','RENDER');E('LDA',0xbdc2);E('STA','LAST')
label('LOOP');E('LDA',0xbdc2);E('SUBA','LAST');I('CMPA',2);B('BLO','LOOP');E('LDA',0xbdc2);E('STA','LAST');J('JSR','SCAN');E('LDA','KEYS');I('BITA',8);B('BNE','EXIT');E('TST','OVER');B('BEQ','PLAY');E('LDA','KEYS');I('BITA',4);B('BEQ','OVER_RELEASE');E('TST','FLAPOLD');B('BEQ','NEWGAME');B('BRA','LOOP');label('OVER_RELEASE');E('CLR','FLAPOLD');B('BRA','LOOP')
label('PLAY');E('INC','TICK');E('TST','INVUL');B('BEQ','NOINV');E('DEC','INVUL');label('NOINV');ldax('PLAYER');E('LDA','KEYS');I('ANDA',3);I('CMPA',1);B('BEQ','LEFT');I('CMPA',2);B('BEQ','RIGHT');ix('LDA',2);B('BEQ','H_DONE');B('BMI','FRIC_NEG');O('DECA');B('BRA','SAVEVX');label('FRIC_NEG');O('INCA');B('BRA','SAVEVX');label('LEFT');ix('CLR',4);ix('LDA',2);I('CMPA',0xfc);B('BEQ','H_DONE');O('DECA');B('BRA','SAVEVX');label('RIGHT');I('LDA',1);ix('STA',4);ix('LDA',2);I('CMPA',4);B('BEQ','H_DONE');O('INCA');label('SAVEVX');ix('STA',2);label('H_DONE');E('LDA','KEYS');I('BITA',4);B('BEQ','RELEASE');E('TST','FLAPOLD');B('BNE','PMOVE');set8('FLAPOLD',1);J('JSR','FLAP');B('BRA','PMOVE');label('RELEASE');E('CLR','FLAPOLD');label('PMOVE');J('JSR','PHYS');ix('LDA',1);I('CMPA',216);B('BLO','ENEMIES');J('JSR','DEATH');E('TST','OVER');B('BNE','FRAME');
label('ENEMIES')
for i in range(3):
 ldax('ENEMY'+str(i));I('LDA',i*13);E('STA','AIOFF');J('JSR','ENEMY_STEP');E('TST','OVER');B('BNE','FRAME')
# all enemies collected => wave
for i in range(3):E('TST','ENEMY'+str(i)+'_STATE');B('BNE','FRAME')
E('LDA','WAVE');I('CMPA',9);B('BEQ','WAVECAP');E('INC','WAVE');label('WAVECAP');J('JSR','NEW_WAVE');
label('FRAME');J('JSR','RENDER');B('BRA','LOOP')
label('EXIT');E('LDA',0xe602);I('ANDA',0xfd);E('STA',0xe602);R('JMP [$F822]',0x6e,0x9f,0xf8,0x22)
label('RESPAWN');init_actor('PLAYER',104,184,1);set8('INVUL',45);O('RTS')
label('NEW_WAVE');init_actor('ENEMY0',16,40,1);init_actor('ENEMY1',194,88,0);init_actor('ENEMY2',100,120,0);E('LDA','WAVE');I('CMPA',1);B('BNE','NW_DONE');E('CLR','ENEMY2_STATE');label('NW_DONE');O('RTS')
label('DEATH');E('DEC','LIVES');B('BEQ','DEAD');J('JSR','RESPAWN');O('RTS');label('DEAD');set8('OVER',1);set8('FLAPOLD',1);E('CLR','PLAYER_STATE');O('RTS')
label('FLAP');I('LDA',0xf8);ix('STA',3);I('LDA',6);ix('STA',5);O('RTS')
# actor physics X preserved; floor top 208; y<=216 for render. Gravity every other tick.
label('PHYS');ix('LDA',0);ix('ADDA',2);ix('STA',0);ix('TST',5);B('BEQ','NOSTROKE');ix('DEC',5);label('NOSTROKE');E('LDA','TICK');I('BITA',1);B('BNE','GRAVDONE');ix('LDA',3);I('CMPA',6);B('BGE','GRAVDONE');ix('INC',3);label('GRAVDONE');ix('LDA',1);E('STA','OLDY');ix('CLR',7);ix('LDA',3);B('BMI','UP');ix('ADDA',1);I('CMPA',216);B('BLO','STOREY');I('LDA',216);B('BRA','STOREY');label('UP');ix('ADDA',1);B('BLO','STOREY');O('CLRA');ix('CLR',3);label('STOREY');ix('STA',1);ix('LDA',3);B('BMI','PHYS_DONE');ix('LDA',0);I('ADDA',17);E('STA','CENTER')
for i,(y,l,r) in enumerate(platforms):
 nxt=f'PLAT{i}';E('LDA','OLDY');I('CMPA',y-24);B('BHI',nxt);ix('LDA',1);I('CMPA',y-24);B('BLO',nxt);E('LDA','CENTER')
 if l:I('CMPA',l);B('BLO',nxt)
 if r<256:I('CMPA',r);B('BHS',nxt)
 I('LDA',y-24);ix('STA',1);ix('CLR',3);I('LDA',1);ix('STA',7);B('BRA','PHYS_DONE');label(nxt)
label('PHYS_DONE');O('RTS')
# AI, collision, eggs. Signed shortest horizontal wrap distance. Collision uses body region, not full wings.
label('ENEMY_STEP');ix('LDA',6);B('BEQ','ESTEP_DONE');I('CMPA',2);B('BEQ','EGG_STEP');E('LDA','PLAYER');ix('SUBA',0);B('BMI','AI_LEFT');I('LDA',1);ix('STA',4);I('LDA',2);B('BRA','AI_VX');label('AI_LEFT');ix('CLR',4);I('LDA',0xfe);label('AI_VX');ix('STA',2);E('LDA','TICK');E('ADDA','AIOFF');I('ANDA',15);B('BNE','AI_MOVE');ix('LDA',1);E('CMPA','PLAYER_Y');B('BHI','AI_FLAP');I('CMPA',100);B('BLO','AI_MOVE');label('AI_FLAP');J('JSR','FLAP');label('AI_MOVE');J('JSR','PHYS');ix('LDA',1);I('CMPA',216);B('BLO','COMBAT');I('LDA',144);ix('STA',1);J('JSR','FLAP');label('COMBAT');E('TST','INVUL');B('BNE','ESTEP_DONE');J('JSR','NEAR_X');B('BHS','ESTEP_DONE');E('LDA','PLAYER_Y');ix('SUBA',1);B('BMI','PLAYER_ABOVE');I('CMPA',19);B('BHS','ESTEP_DONE');I('CMPA',5);B('BLO','BOUNCE');J('JSR','DEATH');O('RTS');label('PLAYER_ABOVE');I('CMPA',0xed);B('BLO','ESTEP_DONE');I('CMPA',0xfb);B('BHI','BOUNCE');I('LDA',2);ix('STA',6);ix('CLR',2);ix('CLR',3);ix('CLR',8);I('LDA',0x10);J('JSR','ADD_SCORE');O('RTS');label('BOUNCE');ix('LDA',2);R('NEGA',0x40);ix('STA',2);E('LDA','PLAYER_VX');R('NEGA',0x40);E('STA','PLAYER_VX');O('RTS')
label('EGG_STEP');J('JSR','PHYS');ix('LDA',1);I('CMPA',216);B('BLO','EGG_NEAR');I('LDA',184);ix('STA',1);I('LDA',104);ix('STA',0);ix('CLR',3);label('EGG_NEAR');J('JSR','NEAR_X');B('BHS','EGG_TIMER');E('LDA','PLAYER_Y');ix('SUBA',1);B('BPL','EGG_ABS');R('NEGA',0x40);label('EGG_ABS');I('CMPA',20);B('BHS','EGG_TIMER');ix('CLR',6);I('LDA',0x25);J('JSR','ADD_SCORE');O('RTS');label('EGG_TIMER');ix('INC',8);ix('LDA',8);I('CMPA',125);B('BLO','ESTEP_DONE');I('LDA',1);ix('STA',6);J('JSR','FLAP');label('ESTEP_DONE');O('RTS')
label('NEAR_X');E('LDA','PLAYER');ix('SUBA',0);B('BPL','NX_POS');R('NEGA',0x40);label('NX_POS');I('CMPA',21);O('RTS')
# Packed BCD score, add hundreds/tens via add to high byte (100 or 250? high byte units hundreds, use 01/02, low 00/50). here A=10 =>100; A=25=>250.
label('ADD_SCORE');R('PSHS A',0x34,2);I('ANDA',15);O('ASLA');O('ASLA');O('ASLA');O('ASLA');E('ADDA','SCORELO');R('DAA',0x19);E('STA','SCORELO');B('BHS','SCORE_NOCARRY');I('LDA',1);B('BRA','SCORE_CARRY');label('SCORE_NOCARRY');O('CLRA');label('SCORE_CARRY');E('STA','SCORECARRY');R('PULS A',0x35,2);O('LSRA');O('LSRA');O('LSRA');O('LSRA');E('ADDA','SCORECARRY');E('ADDA','SCOREHI');R('DAA',0x19);E('STA','SCOREHI');O('RTS')
scan_code()
# Rendering: copy background to shadow; render sprites into shadow and upload changed PCG patterns.
label('RENDER');W('LDX','BACKGROUND');W('LDY','SHADOW');label('BGLOOP');R('LDD ,X++',0xec,0x81);R('STD ,Y++',0xed,0xa1);ref([0x10,0x8c],'SHADOW_END','CMPY #');B('BLO','BGLOOP')
# HUD BCD digits
for n,pos in [('SCOREHI',486),('SCORELO',488)]:
 E('LDA',n);O('LSRA');O('LSRA');O('LSRA');O('LSRA');I('ADDA',glyph['0']);E('STA','HUD'+str(pos));E('LDA',n);I('ANDA',15);I('ADDA',glyph['0']);E('STA','HUD'+str(pos+1))
for n,pos in [('LIVES',495),('WAVE',501)]:E('LDA',n);I('ADDA',glyph['0']);E('STA','HUD'+str(pos))
for i,n in enumerate(['ENEMY0','ENEMY1','ENEMY2','PLAYER']):
 ldax(n);set8('SLOT',0xa0+i*15);W('LDD',i*30);E('STD','CACHEOFF');J('JSR','DRAW_ACTOR')
E('TST','OVER');B('BEQ','SHOW');W('LDX','OVER_TEXT');W('LDY','SHADOW');R('LEAY 202,Y',0x31,0xa9,0,202);I('LDB',9);label('OVERLOOP');R('LDA ,X+',0xa6,0x80);R('STA ,Y+',0xa7,0xa0);O('DECB');B('BNE','OVERLOOP');label('SHOW');W('LDX','SHADOW');W('LDY',0xbe00);label('SHOWLOOP');R('LDD ,X++',0xec,0x81);R('CMPD ,Y',0x10,0xa3,0xa4);B('BEQ','SAME');R('STD ,Y',0xed,0xa4);label('SAME');R('LEAY 2,Y',0x31,0x22);R('CMPY #$C000',0x10,0x8c,0xc0,0);B('BLO','SHOWLOOP');O('RTS')
label('DRAW_ACTOR');ix('LDA',6);B('BEQ','DRAW_RETURN');ix('LDA',0);E('STA','DX');O('LSRA');O('LSRA');O('LSRA');E('STA','COL0');ix('LDA',1);E('STA','DY');I('ANDA',0xf0);R('TFR A,B',0x1f,0x89);O('CLRA');O('ASLB');R('ROLA',0x49);E('STD','ROWOFF');ix('LDA',6);I('CMPA',2);B('BEQ','DRAW_EGG');
# choose animation based on grounded, flap timer and tick. Frame 0 idle, 1/2 run, 3/4/5 flap, 6 glide.
ix('LDA',7);B('BEQ','AIR');ix('LDA',2);B('BEQ','IDLE');E('LDA','TICK');I('ANDA',4);O('LSRA');O('LSRA');O('INCA');B('BRA','POSE');label('IDLE');O('CLRA');B('BRA','POSE');label('AIR');ix('LDA',5);B('BEQ','GLIDE');I('CMPA',5);B('BHS','WUP');I('CMPA',3);B('BHS','WMID');I('LDA',5);B('BRA','POSE');label('WUP');I('LDA',3);B('BRA','POSE');label('WMID');I('LDA',4);B('BRA','POSE');label('GLIDE');ix('LDA',3);I('CMPA',4);B('BGE','LANDPOSE');I('LDA',6);B('BRA','POSE');label('LANDPOSE');I('LDA',7);label('POSE');E('STA','POSEID');ix('LDA',4);B('BEQ','FACE_OK');E('LDA','POSEID');I('ADDA',8);E('STA','POSEID');label('FACE_OK');E('LDA','POSEID');O('ASLA');O('ASLA');O('ASLA');E('STA','PHASE');E('LDA','DY');I('ANDA',12);O('LSRA');E('ADDA','PHASE');E('STA','PHASE');E('LDA','DX');I('ANDA',4);O('LSRA');O('LSRA');E('ADDA','PHASE');I('LDB',30);O('MUL');W('LDX','PHASES');R('LEAX D,X',0x30,0x8b);E('STX','PTR');E('LDD','CACHEOFF');W('LDX','CACHE');R('LEAX D,X',0x30,0x8b);E('STX','CPTR');set8('ROWS',3)
label('DRAWROW');E('LDA','COL0');E('STA','COL');set8('COLS',5);label('DRAWCELL');E('LDX','PTR');R('LDD ,X++',0xec,0x81);E('STX','PTR');E('STD','PATPTR');R('CMPD #0',0x10,0x83,0,0);B('BEQ','NEXTCELL');E('LDX','CPTR');R('CMPD ,X',0x10,0xa3,0x84);B('BEQ','CACHED');R('STD ,X',0xed,0x84);E('LDX','PATPTR');E('LDA','SLOT');I('ANDA',0x7f);R('JSR [$F818]',0xad,0x9f,0xf8,0x18);label('CACHED');E('LDD','ROWOFF');ref([0xfb],'COL','ADDB >');R('ADCA #0',0x89,0);W('LDX','SHADOW');R('LEAX D,X',0x30,0x8b);E('LDA','SLOT');R('STA ,X',0xa7,0x84);label('NEXTCELL');E('INC','SLOT');E('LDX','CPTR');R('LEAX 2,X',0x30,0x02);E('STX','CPTR');E('LDA','COL');O('INCA');I('ANDA',31);E('STA','COL');E('DEC','COLS');B('BNE','DRAWCELL');E('LDD','ROWOFF');W('ADDD',32);E('STD','ROWOFF');E('DEC','ROWS');B('BNE','DRAWROW');label('DRAW_RETURN');O('RTS')
label('DRAW_EGG');E('LDA','DX');I('ADDA',16);O('LSRA');O('LSRA');O('LSRA');E('STA','COL');E('LDA','DY');I('ADDA',16);I('ANDA',0xf0);R('TFR A,B',0x1f,0x89);O('CLRA');O('ASLB');R('ROLA',0x49);ref([0xfb],'COL','ADDB >');R('ADCA #0',0x89,0);W('LDX','SHADOW');R('LEAX D,X',0x30,0x8b);I('LDA',0x83);R('STA ,X',0xa7,0x84);O('RTS')
# Data and aliases
for n in ['PATNO','LIVES','WAVE','SCOREHI','SCORELO','SCORECARRY','FLAPOLD','TICK','OVER','INVUL','LAST','KEYS','OLDY','CENTER','AIOFF','CTRL','KEYRAW','SLOT','DX','DY','COL0','COL','ROWS','COLS','POSEID','PHASE']:data(n,[0])
for n in ['CACHEOFF','ROWOFF','PTR','CPTR','PATPTR']:data(n,[0,0])
for n in ['PLAYER','ENEMY0','ENEMY1','ENEMY2']:
 label(n);data(n+'_X',[0]);data(n+'_Y',[0]);data(n+'_VX',[0]);data(n+'_VY',[0]);data(n+'_FACE',[0]);data(n+'_FLAP',[0]);data(n+'_STATE',[0]);data(n+'_GROUND',[0]);data(n+'_TIMER',[0])
data('CACHE',[0]*120);data('BACKGROUND',bg);label('SHADOW');
for k in range(512):
 if k in [486,487,488,489,495,501]:label('HUD'+str(k))
 b.append(0x80);listing.append('        FCB $80')
label('SHADOW_END');data('OVER_TEXT',[glyph[c] for c in 'GAME OVER']);data('STATIC',b''.join(static));ptrdata('PHASES',phases);label('PATTERNS')
for i,p in enumerate(patterns):data('PAT_'+str(i),p)
# Fix references and validate memory and cell ranges
for pos,n,kind in fix:
 v=labels[n] if kind=='abs' else labels[n]-(base+pos+2);assert kind=='abs' or -32768<=v<=32767;b[pos:pos+2]=struct.pack('>H',v&65535)
assert base+len(b)<=0xbd00,(hex(base+len(b)),len(b))
for x in range(256):
 for y in range(217):
  assert all(0<=y//16*32+row*32+(x//8+c)%32<512 for row in range(3) for c in range(5))
  assert ((y+16)//16)*32+((x+16)&255)//8<512
for f in range(16):
 for yp in range(0,16,4):
  for xp in (0,4):
   for y in range(24):
    for x in range(34):
     xx=x+xp;yy=y+yp;idx=(f*8+yp//2+xp//4)*15+(yy//16)*5+xx//8
     assert bool(patterns[phases[idx]][yy%16] & (128>>(xx%8)))==bool(im.getpixel((f%8*34+x,f//8*24+y)))
(P/'joust_v002.bin').write_bytes(b);(P/'joust_v002.asm').write_text('; AP Joust experimental native 6809\n        ORG $5000\n'+'\n'.join(listing)+'\n        END START\n');(P/'symbols.txt').write_text('\n'.join(f'{k} {v:04X}' for k,v in labels.items()))
print(f'{len(b)} bytes ${base:04X}-${base+len(b)-1:04X}, {len(patterns)} distinct source patterns, {len(static)} static UDGs + 60 actor slots, CRC32 {zlib.crc32(b):08X}')
print('PASS: source sprite reconstruction for every frame/phase; all screen addresses bounded; all machine-code label fixups resolved.')
