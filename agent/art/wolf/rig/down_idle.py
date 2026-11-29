exec(open('/tmp/rpgwolf/mk.py').read())
half = [
"................",  #0
"..........k.....",  #1 ear tip, upright
".........kpk....",  #2
".........kpuk...",  #3
"........kppuk.kk",  #4 head top between the ears
"........kprrkkrr",  #5
".......kprrrrrrr",  #6
".......kprrrrrrr",  #7
"......kkprrrrrrk",  #8 snout root
".....kpkkkrrrrko",  #9 brow, snout lit top
"....kppkssWkrkuo",  #10 eye beside the snout
"...kppprkkkrkuuo",  #11 cheek fluff, snout
"....kpprrrrrkuuu",  #12
".....kpprrrrkuuu",  #13
"......kpprrrkkkk",  #14 nose
"......kkpprrkwwk",  #15 jaw in shade
".....kppkkkkkWwk",  #16 fang, chin
"....kpppppppkkkk",  #17 mane
"...kpprrpppppppp",  #18
"..kprrrrrpprrrrr",  #19 shoulders, chest
"..kprrkrrrrrrrri",  #20
"..kprrkrrrrrrrii",  #21 arm
"..kprrkkrrrrrrri",  #22
"..kprrk.kkuuuuuu",  #23 trousers
"..kprrk.kuwuuuuu",  #24
".keeeek.kuwuuwuk",  #25 claws
".kekeek.kkwkkkpk",  #26 torn hem, thigh
".........kprrrk.",  #27
".........kpprrk.",  #28
".........kpprk..",  #29 shin
"........kkeekk..",  #30 paw
"................",  #31
]
g = mirror(half)
g = [list(r) for r in g]
for y in range(32):
    for x in range(16,31):
        c=g[y][x]
        if c=='i': g[y][x]='r'
        elif c=='o': g[y][x]='u'
        elif c=='u' and y<16 and g[y][x+1]=='k': g[y][x]='w'
        elif c=='r' and g[y][x+1] in 'k.': g[y][x]='p'
for (y,x) in [(6,10),(7,9),(19,5),(20,6),(19,13),(20,12)]:
    if g[y][x]=='r': g[y][x]='i'
g=[''.join(r) for r in g]
save('/home/can/Documents/rpg/agent/art/wolf/down_idle0.txt', g)
