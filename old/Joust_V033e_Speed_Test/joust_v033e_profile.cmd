bpclear
bpset 0x510d,1,{logerror "JPROF,P,%016X,%X,%X,%X,%X,%X,%X,%X\n",totalcycles,b@0xb90b,b@0xb910,b@0xb99e,b@0xb9ad,b@0xb9bc,b@0xb9cb,b@0xb9da;g}
bpset 0x62f7,1,{logerror "JPROF,R,%016X\n",totalcycles;g}
bpset 0x6587,1,{logerror "JPROF,Q,%016X,%X,%X,%X,%X,%X\n",totalcycles,w@0xb986,b@0xb957,b@0xb92c,w@0xb988,w@0xb98a;g}
bpset 0x65c4,1,{logerror "JPROF,D,%016X\n",totalcycles;g}
bpset 0x680b,1,{logerror "JPROF,E,%016X\n",totalcycles;g}
bpset 0x62ea,1,{logerror "JPROF,W,%016X\n",totalcycles;g}
bpset 0x62f6,1,{logerror "JPROF,w,%016X\n",totalcycles;g}
bpset 0x65d0,1,{logerror "JPROF,U1,%016X\n",totalcycles;g}
bpset 0x6674,1,{logerror "JPROF,u1,%016X\n",totalcycles;g}
bpset 0x6675,1,{logerror "JPROF,U2,%016X\n",totalcycles;g}
bpset 0x6756,1,{logerror "JPROF,u2,%016X\n",totalcycles;g}
bpset 0x61a4,1,{logerror "JPROF,S,%016X\n",totalcycles;g}
bpset 0x6220,1,{logerror "JPROF,s,%016X\n",totalcycles;g}
bpset 0x69d6,1,{logerror "JPROF,M,%016X\n",totalcycles;g}
bpset 0x6a1e,1,{logerror "JPROF,H,%016X\n",totalcycles;g}
bpset 0x6962,1,{logerror "JPROF,C,%016X\n",totalcycles;g}
