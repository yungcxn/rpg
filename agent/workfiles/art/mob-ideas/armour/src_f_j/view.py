# view.py <out> <scale> <folder/name:frame> ..: strips' frames side by side on grass -> v/<out>.png
import sys
from PIL import Image
import os
D='/home/can/Documents/rpg/agent/scratch/bodies/'
o,k,*n=sys.argv[1:];k=int(k)
rows=[[]]
for q in n:
    if q=='/': rows.append([]);continue
    p,_,i=q.partition(':');i=int(i or 0);im=Image.open(D+p+'.png').convert('RGB');rows[-1].append(im.crop((i*64+8,14,i*64+56,48)))
w=max(len(r) for r in rows);O=Image.new('RGB',(48*w,34*len(rows)),(63,158,89))
for y,r in enumerate(rows):
    for x,im in enumerate(r):O.paste(im,(x*48,y*34))
O.resize((O.width*k,O.height*k),0).save(D+'armour_fj/v/'+o+'.png')
