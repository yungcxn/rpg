//! the breech: a long gun arm whose barrel slams back; its heavy turns the kick round and rides it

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

const sleeve: hot_iron.Stamp = .{ .pivot = .{ 4, 4 }, .rows = &.{
    "..yyyy.....",
    ".kkkkkkkk..",
    "kpppppppnn.",
    "kp......pn.",
    "pp......nn.",
    "pn......nn.",
    ".nnnnnnnnn.",
    "..oo..oo...",
} };

const barrel: hot_iron.Stamp = .{ .pivot = .{ 0, 3 }, .rows = &.{
    "......yo..",
    "......ky..",
    "kkkkkkkpp.",
    "pppppppnee",
    "nnnnnnnnee",
    "......no..",
    "......oo..",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = .{ .pivot = .{ 3, 2 }, .rows = &.{ ".22222.", "2111112", "1111110", ".00000." } },
    .muzzle = .{ 14, 0 },
    .flare = flare,
    .strike = strike,
};

/// the barrel stands back at a shot and eases out; the window lengthens and the seam lights by heat
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    const slam: f64 = if (how.shot < 10) ([10]f64{ 5, 5, 5, 4, 4, 3, 2, 2, 1, 1 })[how.shot] else 0;
    const at = hot_iron.local(hand.at, hand.deg, 5 - slam, 0);
    barrel.put(pen, at, hand.deg, ramp, if (how.heat != null and heat > 1) ramp[1] else .ink);
    sleeve.put(pen, hand.at, hand.deg, ramp, .ink);
    const long = if (how.heat == null) 0 else ([4]usize{ 2, 3, 5, 6 })[heat];
    for (0..6) |i| for (0..3) |down| {
        const lit = how.heat != null and i < long;
        const own: Color = if (heat == 0) .purple else ramp[2 - down];
        const p = hot_iron.local(hand.at, hand.deg, float(i) - 2, float(down) - 1);
        pen.layer.put(p[0], p[1], if (lit) own else .ink);
    };
    if (how.load > 0 or heat == 3) for (0..6) |i| {
        const p = hot_iron.local(hand.at, hand.deg, 6 + float(i), 0);
        if (float(i) < 6 * @max(how.load, 0.7)) pen.layer.put(p[0], p[1], ramp[2]);
    };
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
    if (heat > 1 and !how.dead) hot_iron.smoke(pen.c, pen.lip, pen.t, 0.5);
}

/// a tongue ahead and two short ones thrown back out of the fork: the brake at work
fn flare(pen: Pen, fx: Fx) void {
    const s = 11 + 6 * float(fx.heat);
    if (fx.age < 5) kit.glow(pen.c, fx.at[0] + 6, s * 1.5, hot_iron.light(fx.heat));
    iron_fire.tongue(pen, fx.at, fx.aim - 125, fx.age, s * 0.7, fx.heat, fx.seed + 3);
    iron_fire.tongue(pen, fx.at, fx.aim + 125, fx.age, s * 0.5, fx.heat, fx.seed + 5);
    iron_fire.tongue(pen, fx.at, fx.aim, fx.age, s * 1.2, fx.heat, fx.seed);
    iron_fire.star(pen.c, fx.at, fx.age, s * 0.6, 0, hot_iron.light(fx.heat));
}

/// the slug drives on: the fire goes through the foe and out behind it
fn strike(pen: Pen, fx: Fx) void {
    const s = fx.size * (0.75 + 0.28 * float(fx.heat));
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.7, hot_iron.light(fx.heat));
    iron_fire.boom(pen, fx.at, fx.age, .{ .size = s, .heat = fx.heat, .seed = fx.seed, .aim = 0 });
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = -50,
        .fan = 60,
        .speed = 2.4 + 0.5 * float(fx.heat),
    });
}

const reach = [3][3]f64{ .{ 46, 0, 0 }, .{ 34, 42, 0 }, .{ 30, 36, 46 } };
const foes_at = [3][3]f64{ .{ 66, 0, 0 }, .{ 62, 94, 0 }, .{ 58, 88, 124 } };

/// one kick a step of heat, all of them forward: shoulder first, the row heaped up before him
pub fn ram(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    var s: kicked.Scene = .init(cast, machine, level, 26, level);
    for (foes_at[level - 1][0..level]) |x| _ = s.foe(x, false);
    digs_in(&s, level);
    var taken: usize = 0;
    var caught: [3]usize = undefined;
    for (0..level) |k| {
        const t = s.now;
        const from = s.x;
        kick(&s, reach[level - 1][k], level, k);
        while (taken < level and foes_at[level - 1][taken] < s.x + 14) : (taken += 1) {
            const x = foes_at[level - 1][taken];
            const part = @max(0, (x - 14 - from) / (s.x - from));
            caught[taken] = t + 1 + @as(usize, @intFromFloat(part * part * 5));
            s.blow(taken, caught[taken], .{
                .heat = level - 1,
                .size = 11,
                .far = 0,
                .up = 0,
                .long = 1,
            });
        }
    }
    const ends = s.now;
    // each caught one rides on before his shoulder, turned over by it, until he plants his heels
    for (0..level) |k| {
        const it = &s.foes[k];
        var t = caught[k] + 2;
        while (t < ends) : (t += 2) it.path.add(.{
            .t = float(t),
            .x = s.path.at(float(t))[0] + 15 + 5 * float(level - 1 - k),
            .up = 3 + 7 * float(level - 1 - k),
        });
        it.tumbles.add(.{ caught[k] + 1, ends, 3 });
        it.thrown(ends + 2 * (level - 1 - k), 34 + 34 * float(k), 40 - 12 * float(k), 26);
    }
    plants(&s, level);
    dead_arm.runs(&s, .{ .foe = 0, .comes = 30, .then = .{ .foe = 0, .far = 30, .up = 8 } });
    s.stand();
    return s.play(out);
}

/// it can not be carried: every kick goes into its plate, the last one lays it on its back
pub fn ram_big(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    var s: kicked.Scene = .init(cast, machine, level, 36, level);
    const it = s.foe(82, true);
    s.foes[it].blows.add(20);
    digs_in(&s, 1);
    kick(&s, 32, level, 0);
    s.blow(it, s.now - 5, .{ .heat = 1, .size = 12, .far = 8 });
    s.pose("ht_ram", 3, 3, 172);
    kick(&s, 14, level, 1);
    s.blow(it, s.now - 6, .{ .heat = 2, .size = 15, .far = 16 });
    const fell = s.now - 1;
    s.add(.{ .t = s.now - 1, .at = .{ 108, ground }, .size = 20, .under = true, .draw = dusts });
    s.slides(s.x - 12, 6, 6, .out);
    plants(&s, level);
    s.spent = s.now;
    dead_arm.hangs(&s, 60);
    dead_arm.wakes(&s);
    s.foes[it].lies = .{ fell, s.now - 3 };
    s.stand();
    return s.play(out);
}

fn digs_in(s: *kicked.Scene, level: usize) void {
    s.wait(4);
    s.loads = s.now;
    s.pose("ht_ram", 0, 4, 150);
    if (level > 1) s.add(.{ .t = s.now, .at = .{ s.x, ground }, .life = 12, .draw = strains });
    for (0..level * 2 - 1) |k| {
        const sinks = k % 2 == 0;
        s.pose("ht_ram", 1, if (sinks) 3 else 2, if (sinks) 165 else 160);
    }
}

fn kick(s: *kicked.Scene, far: f64, level: usize, k: usize) void {
    const t = s.now;
    s.add(.{ .t = t, .at = s.lips(t - 1), .heat = level, .aim = 176, .draw = flare });
    s.add(.{
        .t = t,
        .at = .{ s.x - 4, ground },
        .size = 14 + 4 * float(k),
        .under = true,
        .draw = dusts,
    });
    s.add(.{
        .t = t + 1,
        .at = .{ s.x, ground },
        .size = far,
        .heat = level,
        .under = true,
        .draw = track,
    });
    s.slides(s.x + far, 8, 2, .out);
    s.pose("ht_ram", 2, 5, 176);
    s.pose("ht_ram", 3, 3, 172);
}

fn plants(s: *kicked.Scene, level: usize) void {
    s.add(.{ .t = s.now, .at = .{ s.x + 10, ground }, .size = 14, .under = true, .draw = dusts });
    s.slides(s.x + 4 * float(level), 6, 0, .out);
    s.pose("ht_ram", 4, 6, 140);
    s.pose("ht_ram", 5, 3, 70);
}

fn dusts(pen: Pen, fx: Fx) void {
    iron_fire.ring(pen.c, fx.at[0], fx.age, fx.size, hot_iron.dust, fx.seed);
}

fn strains(pen: Pen, fx: Fx) void {
    kit.clods(pen.c, .{
        fx.at[0] - 6,
        ground,
    }, fx.age, fx.seed, .{ .n = 4, .lean = -1.4, .grass = true });
}

/// the grass laid flat and burnt under his flight
fn track(pen: Pen, fx: Fx) void {
    const drawn = fx.size * @min(1, (float(fx.age) + 2) / 7);
    const tone: Color = if (fx.age < 7) hot_iron.light(fx.heat) else .wine;
    hot_iron.scar(pen.c, fx.at[0], fx.at[0] + drawn, 2, 1.2 - float(fx.age) / 36, .{ tone, .rust });
}
