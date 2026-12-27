# zoom.py [fits] [move phase]: every fit, levels 1 2 3, front side back at 8x -> scratch/fighter/zoom.png
import sys; import man as kit; from fits import figure; from PIL import Image
sets = sys.argv[1] if len(sys.argv) > 1 else 'abcdef'; mv, ph = (sys.argv[2], int(sys.argv[3])) if len(sys.argv) > 3 else ('idle', 0); inv = {c: r[:3] for r, c in kit.stage.BACK.items()}
W, H = 32, 32; o = Image.new('RGB', (W * 9, H * len(sets)), (136, 196, 77))
for r, s in enumerate(sets):
    for i, v in enumerate(('down', 'right', 'up')):
        for l in (1, 2, 3):
            for (x, y), q in figure(s, l, v, mv, ph).items():
                X, Y = (i * 3 + l - 1) * W + 16 + x, r * H + 30 + y
                if 0 <= X < o.width and 0 <= Y < o.height: o.putpixel((X, Y), inv[q])
o.resize((o.width * 6, o.height * 6), 0).save(f'{kit.ROOT}/agent/scratch/fighter/zoom.png')
