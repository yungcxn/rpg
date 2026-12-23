# zoom.py <sets> <frame> <scale> [levels]: big, down then right -> z.png
import sys; from PIL import Image
S,fr,K=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); L=sys.argv[4] if len(sys.argv)>4 else '123'
o=Image.new('RGB',(56*len(L)*2,34*len(S)))
for r,s in enumerate(S):
    for i,(f,l) in enumerate([(f,l) for f in ('down','right') for l in L]): o.paste(Image.open(f'{s}_{f}_{l}.png').crop((fr*64+4,14,fr*64+60,48)),(i*56,r*34))
o.resize((o.width*K,o.height*K),0).save('z.png')
