# usage: python3 agent/drafts/hot_calls.py <release fast librpg.so with dwarf> /home/can/Documents/rpg/
# per source line: memcpy, memset, libm calls and integer divides (perf-fixmes hot-calls-tool)
import sys, re, subprocess, collections
binary, root = sys.argv[1], sys.argv[2]
targets = ("memcpy", "memset", "memmove", "fmodf", "fmod", "sinf", "cosf", "tanf", "expf", "exp",
           "powf", "pow", "logf", "log", "atan2f", "atan2", "sincosf", "exp2f", "log2f", "floorf",
           "ceilf", "roundf", "truncf", "__udivti3", "__divti3", "__umodti3")
p = subprocess.Popen(["objdump", "-d", "-l", "--no-show-raw-insn", "-M", "intel", binary],
                     stdout=subprocess.PIPE, text=True)
where, func = "?", "?"
recent = collections.deque(maxlen=6)
hits = collections.defaultdict(lambda: collections.Counter())
sizes = collections.defaultdict(set)
funcs = collections.defaultdict(set)
for line in p.stdout:
    line = line.rstrip("\n")
    m = re.match(r"^[0-9a-f]+ <(.+)>:$", line)
    if m:
        func = m.group(1); recent.clear(); continue
    if line.startswith("/") and re.search(r":\d+", line):
        where = re.sub(r" \(discriminator \d+\)", "", line); continue
    m = re.match(r"^\s+[0-9a-f]+:\s+(.*)$", line)
    if not m:
        continue
    ins = m.group(1)
    if root not in where:
        recent.append(ins); continue
    short = where.split(root, 1)[1]
    kind = None
    cm = re.match(r"call\s+[0-9a-f]+ <([^>]+)>", ins)
    name = cm.group(1) if cm else ""
    norm = {"memcpyFast": "memcpy", "fastMemset": "memset", "memmoveFast": "memmove"}
    leaf = name.replace("@plt", "").split(".")[-1]
    leaf = norm.get(leaf, leaf)
    if cm and (leaf in targets or leaf in ("sincosf", "__tls_get_addr", "__errno_location",
                                           "rem_pio2f")):
        kind = leaf
        if kind in ("memcpy", "memset", "memmove"):
            for prev in reversed(recent):
                sm = re.match(r"mov\s+edx,\s*(0x[0-9a-f]+|\d+)$", prev)
                if sm:
                    sizes[(short, kind)].add(int(sm.group(1), 0)); break
    elif re.match(r"(i?div)\s", ins):
        kind = "int_div"
    elif re.match(r"rep stos", ins):
        kind = "rep_stos"
    elif re.match(r"rep movs", ins):
        kind = "rep_movs"
    if kind:
        hits[short][kind] += 1
        funcs[(short, kind)].add(func)
    recent.append(ins)
rows = []
for short, c in hits.items():
    for kind, n in c.items():
        s = sorted(sizes.get((short, kind), []))
        fs = sorted(funcs[(short, kind)])
        rows.append((kind, short, n, s, fs))
rows.sort(key=lambda r: (r[0], -max(r[3] or [0]), r[1]))
for kind, short, n, s, fs in rows:
    print(f"{kind}\t{short}\tsites={n}\tbytes={','.join(map(str, s)) or '-'}\tin={';'.join(fs)[:160]}")
