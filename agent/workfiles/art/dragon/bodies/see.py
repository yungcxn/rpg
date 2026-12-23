# see.py <strips "a1 a3 .."> [frame=0] [scale=7] [per row=3]: down row over right row -> t.png
import sys
sys.path.insert(0,'.')
from PIL import Image
L=sys.argv[1].split(); f=int((sys.argv+['0','0'])[2]) if len(sys.argv)>2 else 0; K=int(sys.argv[3]) if len(sys.argv)>3 else 7; N=int(sys.argv[4]) if len(sys.argv)>4 else 3
rows=[L[i:i+N] for i in range(0,len(L),N)]; o=Image.new('RGB',(64*N,96*len(rows)))
for r,row in enumerate(rows):
    for c,n in enumerate(row):
        for q,g in enumerate(('down','right')): o.paste(Image.open(f'r5_dragon/{n[0]}_{g}_{n[1]}.png').convert('RGB').crop((f*64,0,f*64+64,48)),(c*64,r*96+q*48))
o.resize((o.width*K,o.height*K),0).save('r5_dragon/t.png')
