# ground.py: the idle strips' grass version again: his foot shadow under him alone, the chain's own shadow under each link (a chain lies further back than his feet)
from PIL import Image
from eng import glyph
def under(chain, taken):
    """the dithered row pairs right below what lies: chain px and all px drawn -> shadow px"""
    return {(x, y + d) for x, y in chain for d in (1, 2) if (x + y + d) % 2 and (x, y + 1) not in taken and (x, y + d) not in taken}
if __name__ == '__main__':
    for k in 'abc':
        for f in ('down', 'right'):
            for l in (1, 2, 3):
                raw, body = (Image.open(f'{d}/{k}_{f}_{l}.png').convert('RGBA') for d in ('raw', 'body')); body = Image.open(f'body/raw/{k}_{f}_{l}.png').convert('RGBA') if body.getchannel('A').getextrema()[0] else body
                o = glyph.on_grass(body); n = raw.width // 64
                for i in range(n):
                    px = lambda im: {(x, y) for x in range(64) for y in range(48) if im.getpixel((i * 64 + x, y))[3]}
                    a, b = px(raw), px(body)
                    for x, y in under(a - b, a):
                        if y < 48: o.putpixel((i * 64 + x, y), glyph.RGB['n'])
                o.paste(raw, (0, 0), raw); o.save(f'{k}_{f}_{l}.png')
