exec(open('/tmp/rpgwolf/mk.py').read())
g = [
#0         1         2         3
#01234567890123456789012345678901
"................................",  #0
"...............k................",  #1 near ear tip
"............k.kpk...............",  #2 far ear
"...........kpkkpuk..............",  #3
"...........kprkpuuk.............",  #4
"..........kprrkpuukk............",  #5
"..........kprrrrrrrrk...........",  #6 skull
".........kprrrrrrrrrrk..........",  #7
".........kprrrrrrrrrrrkkkk......",  #8 snout top
"........kpprrrrrkkkrruuuook.....",  #9 brow, snout lit
".......kpppprrrksWkruuuuuukk....",  #10 eye, snout
"......kpppprrrrrkkruuuuuuukk....",  #11 nose tip
".......kpppprrrrrrrkwwwkkkk.....",  #12 jaw shade
"........kpppprrrrrrkwWwk........",  #13 fang
".........kppppprrrrrkkkk........",  #14 chin
"........kpppppppppppk...........",  #15 mane
".......kpppppppppprrpk..........",  #16
"......kpprrppppprrrrrrk.........",  #17 shoulder
"......kprrrrrrrrrrrkrrrk........",  #18 chest, near arm
"......kprrrrrrrrrrkprrrk........",  #19
"....kkkpprrrrrrrrrkprrrrk.......",  #20 tail root
"...kpppkpprrrrrrrkkpprrrk.......",  #21 arm forward
"..kpprppkkuuuuuuuukkpprrrk......",  #22 trousers
".kpprrpkkuwuuuuuuuuukprrk.......",  #23
".kprrpk.kuwuuuuuwuukeeeek.......",  #24 claws
".kpprk..kkwkkkkkkwkekeek........",  #25 torn hem
"..kpik..kpppkkprrrrrk...........",  #26 far thigh, near thigh
"...kk...kpppk.kpprrrk...........",  #27
"........kppk...kpprk............",  #28 shins (hocks back)
"........kppk...kpprk............",  #29
".......kkeeek..kkeeekk..........",  #30 paws, toes right
"................................",  #31
]
g=[list(r) for r in g]
for (y,x) in [(7,12),(8,12),(18,9),(19,9),(17,17),(22,4),(23,4)]:
    if g[y][x]=='r': g[y][x]='i'
g=[''.join(r) for r in g]
save('/home/can/Documents/rpg/agent/art/wolf/right_idle0.txt', g)
