from reed_moves import *
from reed_shapes import cell, SHADE
from PIL import Image
OUT = os.path.join(ROOT, 'agent/scratch/fighter/reed')
def strip(seqs, name, k=4, level=2):
    R = []
    for names in seqs:
        P = [Q[n] for n in names.split()]; R.append([cell(56, 50, SHADE, Body(level, P[i].mix(P[i + 1], t), Canes(level)).px, at=(26, 44)) for i in range(len(P) - 1) for t in ((0, .5) if i < len(P) - 2 else (0, .5, 1))])
    w = max(map(len, R)); o = Image.new('RGB', (w * 57, len(R) * 51)); [o.paste(im, (x * 57, y * 51)) for y, r in enumerate(R) for x, im in enumerate(r)]; o.resize((o.width * k, o.height * k), 0).save(f'{OUT}/{name}.png'); print(o.width * k, o.height * k)
if __name__ == '__main__': strip(['stance draw1 elbow draw2 loose draw3', 'draw1 raised skyward draw1 shoved low', 'turn4 raised wheel draw1 turn2 heel', 'stance ready start bound start heels', 'start arrow draw3 start ram start', 'start rise tread rise draw3 palms', 'draw1 raise_ lifts pulls start', 'elbow turn2 away heel away'], 'blend', 3)
