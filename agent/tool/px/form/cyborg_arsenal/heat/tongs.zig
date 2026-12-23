//! the tongs: claws round a bare ember; its heavy is the fuse his heels draw through the grass

const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const dead_arm = @import("dead_arm.zig");
const iron_fire = @import("iron_fire.zig");
const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const Fx = kicked.Fx;
const float = hot_iron.float;
const ground = hot_iron.ground;

const cuff: hot_iron.Stamp = .{ .pivot = .{ 4, 3 }, .rows = &.{
    "..kkkk..",
    ".kppppk.",
    "yyppppnn",
    "oyppnnnn",
    "oonnnnnn",
    ".nnnnnn.",
    "..nnnn..",
} };

const ember: hot_iron.Stamp = .{ .pivot = .{ 2, 2 }, .rows = &.{
    "..22.",
    ".2112",
    "21110",
    "11100",
    ".000.",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = ember,
    .muzzle = .{ 12, 0 },
    .flare = flare,
    .strike = strike,
};

/// a beak while it is empty, a step wider open for each step of heat
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    const held = how.heat != null;
    const snaps: f64 = if (how.home < 4) 2 else 0;
    const open: f64 = if (held) 2.2 + 1.1 * float(heat) + how.load + snaps else 0.4;
    const trim = hot_iron.trims[pen.level - 1];
    cuff.put(pen, hand.at, hand.deg, ramp, .ink);
    for ([_]f64{ -1, 1 }) |side| {
        const root = hot_iron.local(hand.at, hand.deg, 3, side * 2);
        const knee = hot_iron.local(hand.at, hand.deg, 6, side * (3 + open));
        const tip = hot_iron.local(hand.at, hand.deg, 12 - open * 0.3, side * (open - 1.4));
        const back: Color = if (side < 0) .pink else .purple;
        kit.bar(pen.layer, root, knee, 3, 3, &.{ back, .navy });
        kit.bar(pen.layer, knee, tip, 3, 1, &.{ back, .navy });
        pen.layer.put(tip[0], tip[1], if (heat > 1) ramp[1] else trim[0]);
        pen.layer.put(knee[0], knee[1], trim[0]);
    }
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
    if (!held) return;
    const at = hot_iron.local(hand.at, hand.deg, 8, 0);
    if (heat > 0) kit.glow(pen.c, at[0], 4 + 3 * float(heat), hot_iron.light(heat));
    ember.put(pen, .{ @round(at[0]), @round(at[1]) }, 0, ramp, .ink);
    if (heat == 3) iron_fire.star(pen.layer, at, pen.t / 3 % 2, 3, 0, .sand);
    kit.lay(pen.c, pen.layer, if (heat == 3) .red else .ink, ground + 2);
    if (heat > 1) hot_iron.smoke(pen.c, .{ at[0], at[1] - 3 }, pen.t, 0.6);
}

/// no barrel round it: the fire opens as a fan between the claws
fn flare(pen: Pen, fx: Fx) void {
    const s = 10 + 5 * float(fx.heat);
    if (fx.age < 5) kit.glow(pen.c, fx.at[0] + 4, s * 1.5, hot_iron.light(fx.heat));
    iron_fire.tongue(pen, fx.at, fx.aim - 32, fx.age, s * 0.95, fx.heat, fx.seed + 3);
    iron_fire.tongue(pen, fx.at, fx.aim + 28, fx.age, s * 0.8, fx.heat, fx.seed + 5);
    iron_fire.tongue(pen, fx.at, fx.aim, fx.age, s * 1.25, fx.heat, fx.seed);
}

/// the ember bursts at its skin: a round fire, shards of it on arcs
fn strike(pen: Pen, fx: Fx) void {
    const s = fx.size * (0.8 + 0.28 * float(fx.heat));
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.7, hot_iron.light(fx.heat));
    iron_fire.boom(pen, fx.at, fx.age, .{ .size = s, .heat = fx.heat, .seed = fx.seed });
    if (fx.age > 2) hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{ .n = 4, .fan = 80 });
    iron_fire.shards(
        pen,
        fx.at,
        fx.age,
        4 + 2 * fx.heat,
        2.2 + 0.5 * float(fx.heat),
        fx.heat,
        fx.seed,
    );
}

const Line = struct {
    start: f64,
    back: f64,
    flies: usize,
    held: usize,
    runs: usize,
    foes: [4]f64,
    size: f64,
};

const lines = [3]Line{
    .{
        .start = 96,
        .back = 48,
        .flies = 13,
        .held = 0,
        .runs = 11,
        .foes = .{ 122, 0, 0, 0 },
        .size = 15,
    },
    .{
        .start = 108,
        .back = 68,
        .flies = 15,
        .held = 14,
        .runs = 14,
        .foes = .{ 134, 170, 0, 0 },
        .size = 19,
    },
    .{
        .start = 118,
        .back = 88,
        .flies = 17,
        .held = 16,
        .runs = 17,
        .foes = .{ 143, 178, 214, 0 },
        .size = 24,
    },
};

/// the core set at their feet, the kick throws him clear, his heels draw a line to it; the spark
/// runs back along the line and it all goes up under whoever came after him
pub fn fuse(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    const line = lines[level - 1];
    var s: kicked.Scene = .init(cast, machine, level, line.start, level);
    for (line.foes[0..level]) |x| _ = s.foe(x, false);
    const core = line.start + 17;
    const t = sets(&s, line, core);
    // they pick themselves up and come after him, onto the line
    const burst = s.now + line.held + line.runs;
    for (0..level) |k| {
        const it = &s.foes[k];
        const x = it.path.at(0)[0];
        it.path.add(.{ .t = float(t + 2), .x = x });
        it.path.add(.{ .t = float(t + 8), .x = x + 7 - 2 * float(k), .ease = .out });
        it.hits.add(t + 2);
        it.goes(t + 12, burst - 1, core + ([3]f64{ 3, -30, 33 })[k]);
    }
    lights_it(&s, line, core, level);
    const passes = burst - line.runs / 4;
    if (level > 1) {
        s.add(.{
            .t = passes,
            .at = .{ core - 20, ground - 3 },
            .heat = 1,
            .size = 7,
            .draw = strike,
        });
    }
    for (0..level) |k| {
        const at = burst + ([3]usize{ 1, 2, 3 })[k];
        const far = ([3]f64{ 26, -14, 60 })[k] * if (level == 1) @as(f64, 1.5) else 1;
        s.foes[k].glows = .{ burst - 6, burst };
        s.foes[k].thrown(at, far, ([3]f64{ 44, 30, 26 })[k], ([3]usize{ 32, 26, 24 })[k]);
    }
    after(&s, t, burst);
    return s.play(out);
}

/// nothing lifts a big one: it comes on with the core between its feet, goes off, it falls
pub fn fuse_big(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    var line = lines[level - 1];
    line.held = 12;
    var s: kicked.Scene = .init(cast, machine, level, line.start, level);
    const it = s.foe(line.start + 28, true);
    const core = line.start + 17;
    const t = sets(&s, line, core);
    const burst = s.now + line.held + line.runs;
    s.foes[it].hits.add(t + 2);
    s.foes[it].stomps(t + 14, 9, 2, core + 3);
    s.foes[it].blows.add(burst + 3);
    lights_it(&s, line, core, level);
    s.blow(it, burst + 1, .{ .heat = 0, .size = 6, .far = 16 });
    s.foes[it].lies = .{ burst + 5, 126 };
    s.add(.{
        .t = burst + 6,
        .at = .{ core + 20, ground },
        .size = 20,
        .under = true,
        .draw = dusts,
    });
    after(&s, t, burst);
    return s.play(out);
}

/// down, the shot into the grass, the long flight back; the heels plough the fuse
fn sets(s: *kicked.Scene, line: Line, core: f64) usize {
    s.wait(4);
    s.loads = s.now;
    s.pose("ht_fuse", 0, 7, 50);
    const t = s.now;
    s.add(.{ .t = t, .at = s.lips(t - 1), .heat = s.level, .aim = 38, .draw = flare });
    s.add(.{
        .t = t,
        .at = .{ core, ground - 3 },
        .heat = s.level,
        .size = 8,
        .under = true,
        .draw = strike,
    });
    s.add(.{ .t = t, .at = .{ s.x, ground }, .size = 18, .under = true, .draw = dusts });
    s.spent = t;
    const air = line.flies / 2;
    s.slides(s.x - line.back * 0.6, air, 16, .out);
    s.pose("ht_fuse", 1, air, -20);
    s.slides(s.x - line.back * 0.4, line.flies - air, 0, .out);
    s.add(.{
        .t = s.now,
        .at = .{ s.x + line.back * 0.4, ground },
        .size = line.back * 0.4,
        .heat = 2,
        .under = true,
        .draw = kicked.skid,
    });
    s.pose("ht_fuse", 2, line.flies - air, 10);
    return t;
}

/// the line glows from the core to his heel; held, the spark sits there; let go, it runs
fn lights_it(s: *kicked.Scene, line: Line, core: f64, heat: usize) void {
    const t = s.spent.?;
    const go = s.now + line.held;
    const ends = go + line.runs;
    s.add(.{
        .t = t + 1,
        .at = .{ core, s.x },
        .size = float(ends - t),
        .aim = float(go - t),
        .heat = heat,
        .life = ends - t + 20,
        .under = true,
        .draw = furrow,
    });
    s.add(.{
        .t = t + 1,
        .at = .{ core, ground },
        .heat = heat,
        .life = ends - t - 1,
        .draw = lies,
    });
    s.add(.{
        .t = s.now,
        .at = .{ s.x + 8, core },
        .aim = float(line.held),
        .size = float(line.runs),
        .heat = heat,
        .life = line.held + line.runs,
        .draw = runs,
    });
    // the spark under his hand, he draws breath over it; then he looks after it
    while (s.now + 5 <= ends) {
        const kneels = s.now < go;
        s.pose("ht_fuse", if (kneels) 3 else 4, 3, 24);
        s.pose("ht_fuse", if (kneels) 5 else 6, 3, 26);
    }
    s.now = ends;
    s.add(.{
        .t = ends,
        .at = .{ core, ground - 7 },
        .heat = heat,
        .size = line.size,
        .draw = goes_up,
    });
    s.add(.{
        .t = ends,
        .at = .{ core, ground },
        .size = line.size * 1.7,
        .under = true,
        .draw = dusts,
    });
    // the line itself goes up after it, from the core back to him
    for (0..([4]usize{ 0, 0, 2, 5 })[heat]) |k| s.add(.{
        .t = ends + 4 + k * 3,
        .at = .{ core - 19 - 11 * float(k), ground - 4 },
        .heat = if (heat == 3 and k < 3) 2 else 1,
        .size = 9 - float(k),
        .draw = strike,
    });
}

/// he stays down behind his arm until the new core comes
fn after(s: *kicked.Scene, t: usize, burst: usize) void {
    s.now = burst;
    s.pose("ht_fuse", 2, 5, 14);
    s.pose("ht_fuse", 4, 6, 24);
    const ready = @max(t + 60, s.now + 6);
    s.beats.add(.{ .t = s.now, .move = "ht_drag", .count = 6, .pace = 4, .aim = 50 });
    s.slides(s.x + 8, ready - s.now, 0, .even);
    s.now = ready;
    dead_arm.wakes(s);
    s.walks(s.x + 16, 12, "ht_stride", 0);
    s.stand();
}

fn dusts(pen: Pen, fx: Fx) void {
    iron_fire.ring(pen.c, fx.at[0], fx.age, fx.size, hot_iron.dust, fx.seed);
}

fn lies(pen: Pen, fx: Fx) void {
    const at = [2]f64{ @round(fx.at[0]), ground - 1 };
    const beats = fx.age / 4 % 2 == 0;
    kit.glow(pen.c, at[0], 9 + 3 * float(fx.heat), hot_iron.light(fx.heat));
    ember.put(pen, at, 0, hot_iron.heats[if (beats) fx.heat else @max(1, fx.heat - 1)], .ink);
    kit.lay(pen.c, pen.layer, if (fx.heat == 3) .red else .ink, ground + 2);
    hot_iron.smoke(pen.c, .{ at[0], at[1] - 2 }, pen.t, 0.8);
}

/// torn as far as he has come, glowing till the spark has eaten it, black behind the spark
fn furrow(pen: Pen, fx: Fx) void {
    const age = float(fx.age);
    const core = fx.at[0];
    const heel = @max(fx.at[1], pen.lip[0] - 14);
    const run = @max(0, age - fx.aim) / (fx.size - fx.aim);
    const eaten = fx.at[1] + (core - fx.at[1]) * @min(1, run * run);
    var x = @min(heel, core);
    while (x < core) : (x += 1) {
        const cell: usize = @intFromFloat(@abs(x));
        if (age > fx.size and hot_iron.noise(cell / 2, 4) < (age - fx.size) / 20) continue;
        const burnt = run > 0 and x < eaten;
        const wave = @round(0.7 * @sin(x * 0.35));
        const hot: Color = if (hot_iron.noise(cell, fx.age / 3) > 0.45) .orange else .red;
        pen.c.put(x, ground + wave, if (burnt) .ink else hot);
        const seam: Color = if (cell % 5 == 0) .sand else hot;
        pen.c.put(x, ground + 1 + wave, if (burnt) .wine else seam);
        pen.c.put(x, ground + 2 + wave, .wine);
        if (cell % 3 == 0) pen.c.put(x, ground - 1 + wave, .rust);
    }
}

fn runs(pen: Pen, fx: Fx) void {
    const u = @max(0, float(fx.age) - fx.aim) / fx.size;
    const x = fx.at[0] + (fx.at[1] - fx.at[0]) * u * u;
    if (u > 0) hot_iron.comb(pen, .{ x, ground - 1 }, 0, 26 * u, 1, .{ .red, .orange, .sand });
    iron_fire.spark(pen, @round(x), if (fx.age % 6 < 3) fx.heat else @max(1, fx.heat - 1));
}

/// the great one: a second fire opens inside the first as that tears
fn goes_up(pen: Pen, fx: Fx) void {
    const s = fx.size;
    if (fx.age < 9) kit.glow(pen.c, fx.at[0], s * 2.2, hot_iron.light(fx.heat));
    iron_fire.boom(pen, .{
        fx.at[0],
        fx.at[1] - 3,
    }, fx.age, .{ .size = s, .heat = fx.heat, .seed = fx.seed, .life = 20, .rise = 16 });
    if (fx.age > 5) iron_fire.boom(pen, .{
        fx.at[0] + 3,
        fx.at[1] - 6,
    }, fx.age - 5, .{
        .size = s * 0.6,
        .heat = fx.heat,
        .seed = fx.seed + 5,
        .life = 17,
        .rise = 20,
    });
    iron_fire.star(pen.c, .{ fx.at[0], fx.at[1] - 4 }, fx.age, s * 1.1, 0, .sand);
    iron_fire.shards(
        pen,
        fx.at,
        fx.age,
        7 + 3 * fx.heat,
        3.4 + 0.6 * float(fx.heat),
        fx.heat,
        fx.seed,
    );
    if (fx.age < 5) return;
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{ .n = 11, .fan = 85, .speed = 5 });
    kit.clods(pen.c, .{
        fx.at[0],
        ground,
    }, fx.age, fx.seed, .{ .n = 6 + 2 * fx.heat, .up = 4, .out = 2.4 });
}
