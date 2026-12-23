# flat.py <out>: today's wolf and the five sets in black, down 1 2 3, right 1 2 3; and one row of level 3 side by side
import sys; sys.path.insert(0,'..'); import glyph; from PIL import Image
K=4; R=[('wolf_ae','d')]+[('r7_wolf',s) for s in 'abcd']; o=Image.new('RGB',(384,48*6),(170,170,170))
for r,(a,s) in enumerate(R):
    for c,(f,l) in enumerate((f,l) for f in('down','right') for l in '123'):
        for y,q in enumerate(glyph.load(a,f'{s}_{f}_{l}')[0]):
            for x,v in enumerate(q):
                if v!='.': o.putpixel((c*64+x,r*48+y),(0,0,0))
o.resize((384*K,288*K),0).save(sys.argv[1])
