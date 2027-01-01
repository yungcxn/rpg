# colony_ways.py (after tight.py): the Colony's sheets from scratch/alien/tight into assets/alien; what colonybead_<l>.num.txt says of a frame goes into its marks:
# way: how much of start, of goal moves it along (hundredths); rise: the same for its height; tall: its height in the sheet, twice its size (less than 0: behind the foe)
import shutil, os
T='/home/can/Documents/rpg/agent/scratch/alien/tight/'; A='/home/can/Documents/rpg/assets/alien/'
START={1:{'right':15},2:{'right':16},3:{'right':16}}; n=0
for l in (1,2,3):
    for s in ('colony','colonybead','colonyfx'):
        shutil.copy(f'{T}{s}_{l}.png',A)
        if s!='colonybead': shutil.copy(f'{T}{s}_{l}.txt',A)
    num={}
    for L in open(f'{T}colonybead_{l}.num.txt'):
        w=L.split()
        if len(w)<4 or w[3]!='way': continue
        cs,cg,a,us,uh,h,ac=map(float,w[4:11]); R=float(w[w.index('size')+1])
        su={'right':15 if l==1 else 16,'down':9,'up':31}[w[1]]; hi=us*su+uh*9+h
        m=lambda x,y:f'{104+round(x)},{124+round(y)}'
        num[w[0],w[1],w[2]]=f'way {m(cs*100,cg*100)} rise {m(us*100,uh*100)} tall {m(hi,(-2 if "behind" in w else 2)*R)} '
    out=[]
    for L in open(f'{T}colonybead_{l}.txt'):
        w=L.split(' ',3)
        if L.startswith('body') or len(w)<4 or (w[0],w[1],w[2]) not in num: out.append(L); continue
        q=num[w[0],w[1],w[2]]; i=L.index(' hit ') if ' hit ' in L else L.index(' at '); out.append(L[:i+1]+q+L[i+1:]); n+=1
    open(f'{A}colonybead_{l}.txt','w').writelines(out)
print(n)
