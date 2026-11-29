exec(open('/tmp/rpgwolf/mk.py').read())
half = [
"................",  #0
"..........k.....",  #1 ear tip
".........kpk....",  #2
".........kprk...",  #3 ear back, fur
"........kpprk.kk",  #4
"........kprrkkrr",  #5
".......kprrrrrrr",  #6
".......kprrrrrrr",  #7
"......kprrrrrrrr",  #8
".....kpprrrrrrrr",  #9
"....kpppprrrrrrr",  #10 cheek fluff from behind
"...kpppprrrrrrrr",  #11
"....kpppprrrrrrr",  #12
".....kpppprrrrrr",  #13
"......kppppprrrr",  #14 nape
"......kkppppppprp",  #15 mane
]
half=[r[:16] for r in half]
half += [
".....kppppppppppp"[:16],  #16
"....kppppppppppp",  #17
"...kpprrpppppppp",  #18
"..kprrrrrprrrrpp",  #19 shoulders, spine stripe
"..kprrkrrrrrrrpp",  #20
"..kprrkrrrrrrrrp",  #21
"..kprrkkrrrrrrrp",  #22
"..kprrk.kkuuuuuu",  #23 trousers
"..kprrk.kuwuuuuu",  #24
".keeeek.kuwuuwuk",  #25 claws
".kekeek.kkwkkkpk",  #26 hem, tail root
".........kprrrkp",  #27 thighs, tail
".........kpprrkp",  #28
".........kpprk.k",  #29
"........kkeekk..",  #30
"................",  #31
]
g = mirror(half)
g=[list(r) for r in g]
# the tail hangs a little to the left, bushy, purple tipped pink
tail = {26:"kpk",27:"kprk",28:"kprk",29:"kpik",30:".kk"}
for y,s in tail.items():
    x0 = 14
    for i,c in enumerate(s):
        if c!='.': g[y][x0+i]=c
# light from the upper left
for y in range(32):
    for x in range(16,31):
        c=g[y][x]
        if c=='r' and g[y][x+1] in 'k.': g[y][x]='p'
for (y,x) in [(6,10),(7,9),(8,9),(19,5),(20,6)]:
    if g[y][x]=='r': g[y][x]='i'
g=[''.join(r) for r in g]
save('/home/can/Documents/rpg/agent/art/wolf/up_idle0.txt', g)
