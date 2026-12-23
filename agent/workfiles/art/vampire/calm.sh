#!/bin/bash
# calm.sh <regex> <scale> <cells a row>: the shots of all three facings in one picture, scratch/vampire-levels/p.png
cd ~/Documents/rpg; S=agent/scratch/vampire-levels
for f in down right up; do python3 agent/workfiles/art/vampire/puppet.py "($1)_$f" $S/p_$f.png $2 ${4:-123} $3 >/dev/null & done; wait
python3 - <<'P'
from PIL import Image
S='agent/scratch/vampire-levels/'; a=[Image.open(f'{S}p_{f}.png') for f in('down','right','up')]
o=Image.new('RGB',(a[0].width,sum(x.height for x in a)));y=0
for x in a: o.paste(x,(0,y)); y+=x.height
o.save(S+'p.png'); print(o.size)
P
