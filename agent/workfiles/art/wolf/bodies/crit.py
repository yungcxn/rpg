# the critic's boards: t/game.png the game's wolf strips, t/sets.png the older sets
from PIL import Image
S=Image.open('../../../assets/sheet.png').convert('RGBA'); G=Image.open('grass.png').convert('RGB').getpixel((3,3))
def cell(tx,ty,w,h,n):
    o=Image.new('RGBA',(w*16*n,h*16),G+(255,))
    o.alpha_composite(S.crop((tx*16,ty*16,(tx+w*n)*16,(ty+h)*16))); return o
rows=[]
for lv,r in ((1,96),(2,105),(3,114)):
    im=Image.new('RGB',(64*7,48),G); x=0
    for s in (cell(0,r,2,3,1),cell(66,r,2,3,1),cell(14,r,2,3,2),cell(70,r,2,3,2),cell(78,r,2,3,2)):
        im.paste(s.convert('RGB'),(x,0)); x+=s.width
    rows.append(im)
    im=Image.new('RGB',(64*7,48),G); im.paste(cell(0,r+3,4,3,3).convert('RGB'),(0,0)); im.paste(cell(24,r+3,4,3,3).convert('RGB'),(192,0)); rows.append(im)
o=Image.new('RGB',(448,48*6),G)
for i,m in enumerate(rows): o.paste(m,(0,48*i))
o.resize((448*4,48*24),0).save('r7_wolf/t/game.png')
