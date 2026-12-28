# w_crack_clips.py: all clips of Cracked Air by name: the look (w_crack_look.py), then rule and fight of a, b, c
def __getattr__(n):
    if n == 'SCENES':
        import importlib; out = dict(look=importlib.import_module('w_crack_look').look)
        for q in 'abc':
            try: m = importlib.import_module('w_crack_' + q)
            except ModuleNotFoundError: continue
            out.update(m.SCENES)
        return out
    raise AttributeError(n)
