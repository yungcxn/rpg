import sys
# build a symmetric frame from a left half (16 cols) and optional overrides
def mirror(half):
    out=[]
    for r in half:
        assert len(r)==16,(r,len(r))
        out.append(r+r[::-1])
    return out
def over(g, patches):
    g=[list(r) for r in g]
    for (y,x,s) in patches:
        for i,c in enumerate(s):
            if c!='_': g[y][x+i]=c
    return [''.join(r) for r in g]
def save(name, g):
    assert len(g)==32 and all(len(r)==32 for r in g), [len(r) for r in g]
    open(name,'w').write('\n'.join(g)+'\n')
