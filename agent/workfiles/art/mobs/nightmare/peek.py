import sys; from PIL import Image  # peek.py <strip> <frame w> <out> <scale> <cols> frames...
im = Image.open(sys.argv[1]); w, k, c = int(sys.argv[2]), int(sys.argv[4]), int(sys.argv[5]); fs = [int(q) for q in sys.argv[6:]]; h = im.height
o = Image.new('RGB', (c * (w + 2), -(-len(fs) // c) * (h + 2)), (255, 0, 255))
for j, f in enumerate(fs): o.paste(im.crop((f * w, 0, f * w + w, h)), (j % c * (w + 2), j // c * (h + 2)))
o.resize((o.width * k, o.height * k), 0).save(sys.argv[3])
