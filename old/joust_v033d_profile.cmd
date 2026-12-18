bpclear
bpset 0x5108,1,{logerror "JPROF,P,%016X,%X,%X,%X,%X,%X,%X,%X\n",totalcycles,b@0xb90b,b@0xb910,b@0xb99e,b@0xb9ad,b@0xb9bc,b@0xb9cb,b@0xb9da;g}
bpset 0x62f2,1,{logerror "JPROF,R,%016X\n",totalcycles;g}
bpset 0x659f,1,{logerror "JPROF,Q,%016X,%X,%X,%X,%X,%X\n",totalcycles,w@0xb986,b@0xb957,b@0xb92c,w@0xb988,w@0xb98a;g}
bpset 0x65dc,1,{logerror "JPROF,D,%016X\n",totalcycles;g}
bpset 0x6823,1,{logerror "JPROF,E,%016X\n",totalcycles;g}
bpset 0x62e5,1,{logerror "JPROF,W,%016X\n",totalcycles;g}
bpset 0x62f1,1,{logerror "JPROF,w,%016X\n",totalcycles;g}
bpset 0x65e8,1,{logerror "JPROF,U1,%016X\n",totalcycles;g}
bpset 0x668c,1,{logerror "JPROF,u1,%016X\n",totalcycles;g}
bpset 0x668d,1,{logerror "JPROF,U2,%016X\n",totalcycles;g}
bpset 0x676e,1,{logerror "JPROF,u2,%016X\n",totalcycles;g}
bpset 0x619f,1,{logerror "JPROF,S,%016X\n",totalcycles;g}
bpset 0x621b,1,{logerror "JPROF,s,%016X\n",totalcycles;g}
bpset 0x6a1a,1,{logerror "JPROF,M,%016X\n",totalcycles;g}
bpset 0x6a64,1,{logerror "JPROF,H,%016X\n",totalcycles;g}
bpset 0x69a6,1,{logerror "JPROF,C,%016X\n",totalcycles;g}
