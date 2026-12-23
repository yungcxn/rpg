import sets
for k in 'ab':
  for f in ('down','right'):
    for ps in (('wrist',),('wrist','ankle')):
        for p,fr in sets.settled(f,ps,(0,)*8,k).items(): print(k,f,len(ps)+1,p,' '.join('%.0f,%.0f'%(q[0],q[1]-q[2]) for q in fr[0]), 'moved', max(abs(a-b) for x in fr for u,v in zip(x,fr[0]) for a,b in zip(u,v)))
