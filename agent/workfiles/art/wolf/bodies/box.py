import sys; sys.path.insert(0,'..'); import glyph
for f in('down','right'):
    for s in 'abcd':
        o=[]
        for l in '123':
            xs=set();ys=set()
            for g in glyph.load('r7_wolf',f'{s}_{f}_{l}'):
                for y,r in enumerate(g):
                    for x,c in enumerate(r):
                        if c!='.': xs.add(x);ys.add(y)
            o.append(f'{max(xs)-min(xs)+1}x{48-min(ys)} x{min(xs)}-{max(xs)}')
        print(f,s,*o,sep='  ')
