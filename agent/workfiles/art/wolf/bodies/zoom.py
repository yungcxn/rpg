# zoom.py <out> <scale> <set><d|r><level>[frame] ..: single cells big, on grass
import sys; sys.path.insert(0,'..')
from PIL import Image
import glyph, go
from multiprocessing import Pool
if __name__=='__main__':
    K=int(sys.argv[2]); ks=[(a[0],{'d':'down','r':'right'}[a[1]],int(a[2]),int(a[3]) if len(a)>3 else 0) for a in sys.argv[3:]]
    g=Image.open('../grass.png').convert('RGB'); o=Image.new('RGB',(40*len(ks),42))
    with Pool(12) as p: R=p.map(go.one,ks)
    for i,(k,r) in enumerate(R):
        c=g.copy(); [c.putpixel((x,y),glyph.RGB[q]) for y,l in enumerate(r) for x,q in enumerate(l) if q!='.']; o.paste(c.crop((12,6,52,48)),(40*i,0))
    o.resize((o.width*K,o.height*K),0).save(sys.argv[1])
