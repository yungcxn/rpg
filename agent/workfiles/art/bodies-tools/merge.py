# merge.py <morph>: the strips and page.txt lines of <morph>_ae and <morph>_fj into <morph>/ (sets the morph keeps stay)
import glob, os, shutil, sys
D = os.path.dirname(os.path.abspath(__file__)); m = sys.argv[1]; os.makedirs(f'{D}/{m}/raw', exist_ok=True)
page = {l[0]: l for l in open(f'{D}/{m}/page.txt') if '|' in l} if os.path.exists(f'{D}/{m}/page.txt') else {}
face, fly = {}, []
for a in (f'{m}_ae', f'{m}_fj', f'{m}_ce'):  # a later one wins (dragon c and e)
    if not os.path.isdir(f'{D}/{a}'): continue
    for p in glob.glob(f'{D}/{a}/raw/?_*_?.png'):
        n = os.path.basename(p); shutil.copy(p, f'{D}/{m}/raw/{n}'); shutil.copy(f'{D}/{a}/{n}', f'{D}/{m}/{n}')
    mine = sorted({os.path.basename(p)[0] for p in glob.glob(f'{D}/{a}/raw/?_*_?.png')})
    for l in open(f'{D}/{a}/face.txt') if os.path.exists(f'{D}/{a}/face.txt') else []:
        w = l.split()
        if w and w[0] == 'face':
            for k in (mine if w[1] == '*' else [w[1]]): face[k, w[2]] = ' '.join(['face', k] + w[2:7])
    if os.path.exists(f'{D}/{a}/float.txt'): fly += open(f'{D}/{a}/float.txt').read().split()
    page.update({l[0]: l for l in open(f'{D}/{a}/page.txt') if '|' in l})
open(f'{D}/{m}/page.txt', 'w').writelines(page[k].rstrip('\n') + '\n' for k in sorted(page)); print(m, ''.join(sorted(page)))
if face: open(f'{D}/{m}/face.txt', 'w').write('\n'.join(face[k] for k in sorted(face)) + '\n')
if fly: open(f'{D}/{m}/float.txt', 'w').write(' '.join(sorted(set(fly))) + '\n')
