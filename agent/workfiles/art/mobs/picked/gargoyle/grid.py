import sys,os; sys.path.insert(0,os.path.dirname(os.path.dirname(os.path.abspath(__file__))));import glyph
a,n=sys.argv[1],sys.argv[2]; fr=int(sys.argv[3]) if len(sys.argv)>3 else 0
g=glyph.load(a,n)[fr]
print('   '+''.join(str(x//10) for x in range(5,60)));print('   '+''.join(str(x%10) for x in range(5,60)))
for y in range(12,48): print('%2d '%y+''.join(g[y][5:60]))
