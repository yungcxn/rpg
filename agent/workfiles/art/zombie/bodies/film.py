# film.py <set> <level> <step> <scale>: the drag strip as a sheet -> z.png
import sys; from PIL import Image
k,l,st,K=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); im=Image.open(f'{k}_drag_{l}.png'); idx=list(range(int(sys.argv[5]) if len(sys.argv)>5 else 0,96,st))[:16]
o=Image.new('RGB',(128*4,72*((len(idx)+3)//4)))
for n,i in enumerate(idx): o.paste(im.crop((i*128,0,i*128+128,72)),(n%4*128,n//4*72))
o.resize((o.width*K,o.height*K),0).save('z.png')
