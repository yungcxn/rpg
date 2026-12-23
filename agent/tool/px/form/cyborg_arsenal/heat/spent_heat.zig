//! the hot arm's heavies: the core spent as melt, as a bar let go whole, as steam; then it is dead

const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kicked = @import("kicked.zig");
const crucible = @import("crucible.zig");
const coil_rail = @import("coil_rail.zig");
const quench_block = @import("quench_block.zig");
const dead_arm = @import("dead_arm.zig");
const melt_pool = @import("melt_pool.zig");
const hot_iron = @import("hot_iron.zig");

const Cast = cyborg_ideas.Cast;
const Scene = kicked.Scene;
const float = hot_iron.float;
const ground = hot_iron.ground;

/// the strip opens with the core in the big one's plate, orange; he walks up and tears it out
fn torn_free(s: *Scene, big: usize) void {
    s.begins_stuck(big, 2);
    s.wait(1);
    s.walks(s.x + 12, 10, "ht_stride");
    s.draws(s.now - 4, s.now + 1);
    const at = s.foes[big].path.at(float(s.now));
    s.add(.{ .t = s.now - 4, .at = .{ at[0] - 8, 44 }, .aim = 180, .draw = kicked.chips });
    s.stand();
    s.wait(3);
}

/// the melt poured out under them; whoever it catches sinks in to the knees and strains twice in
/// vain, then the crust breaks up and throws him off
pub fn pour(cast: Cast, out: []Canvas, level: usize) !void {
    const start = ([3]f64{ 56, 48, 48 })[level - 1];
    var s: Scene = .init(cast, crucible.machine, level, start, if (level == 3) 3 else 1);
    const big = level == 2;
    const a = s.foe(([3]f64{ 94, 93, 86 })[level - 1], big);
    const b = if (big) a else s.foe(if (level == 3) 113 else 146, false);
    if (level == 3) _ = s.foe(140, false);
    if (big) torn_free(&s, a) else s.wait(if (level == 1) 5 else 2);
    const heat = s.heat(s.now);
    s.pose("ht_pour", 0, 4, 160);
    s.pose("ht_pour", 1, if (level == 3) 7 else 4, 178);
    s.add(.{
        .t = s.now,
        .at = .{ s.x, 44 },
        .heat = heat,
        .aim = 178,
        .pace = -165,
        .size = 19,
        .under = true,
        .draw = kicked.sweep,
    });
    s.pose("ht_pour", 2, 2, 55);
    const t = s.now;
    const n: usize = if (level == 3) 18 else 11;
    s.pose("ht_pour", 3, if (level == 3) 6 else n, 8);
    if (level == 3) s.walks(s.x + 10, n - 6, "ht_stride");
    s.add(.{ .t = t, .at = .{ 0, 0 }, .heat = heat, .life = n + 4, .draw = crucible.stream });
    s.pose("ht_pour", 4, 3, -20);

    const dead = s.now;
    const from = if (big) 77 else s.lips(t + 1)[0] + 8;
    const long = ([4]f64{ 0, 42, 34, 96 })[heat];
    const pace = ([4]f64{ 0, 4, 3, 5 })[heat];
    const breaks = dead + ([3]usize{ 24, 52, 14 })[level - 1];
    const spread: usize = if (level == 3) 9 else 0;
    s.add(.{
        .t = t + 1,
        .at = .{ from, ground },
        .size = long,
        .pace = pace,
        .heat = heat,
        .aim = float(spread),
        .seed = if (big) 9 else 4,
        .life = breaks - t - 1 + melt_pool.breaking,
        .under = true,
        .draw = melt_pool.draw,
    });
    const tugs = ([3][2]usize{ .{ 4, 15 }, .{ 0, 0 }, .{ 0, 0 } })[level - 1];
    for (s.foes[0..s.foes_n], 0..) |*foe, k| {
        const x = foe.path.at(0)[0];
        if (x - 7 > from + long or big and k != a) continue;
        const at = t + @as(usize, @intFromFloat(@max(1, (x - 7 - from) / pace)));
        if (big) continue;
        s.blow(k, at, .{
            .heat = heat,
            .far = 6,
            .up = 6 + 6 * float(heat),
            .long = 14,
            .aim = -60,
        });
        const goes = breaks + @as(usize, @intFromFloat(@floor(float(spread) *
            (1 - (x + 6 - from) / long))));
        foe.mired = .{ at + 14, goes };
        for (0..2) |try_| {
            const tug = if (level == 1) dead + tugs[try_] - 2 else goes - 26 + 13 * try_;
            if (tug < at + 15) continue;
            foe.tugs.add(tug);
            s.add(.{ .t = tug + 2, .at = .{ x + 6, ground + 1 }, .draw = melt_pool.strain });
        }
        s.blow(k, goes, .{ .heat = 1, .far = 0, .up = 0, .long = 0, .aim = -90, .size = 8 });
        if (level == 3 and k == a) foe.thrown(goes, 0, 14, 11) else {
            foe.thrown(goes, 96, 36, 26);
        }
    }
    if (big) {
        s.blow(a, t + 6, .{ .heat = heat, .far = 0, .aim = -60 });
        s.blow(a, t + 13, .{ .heat = heat, .far = 0, .aim = -110, .size = 12 });
        s.foes[a].mired = .{ t + 14, breaks };
        s.foes[a].strikes(dead + 17);
        for ([_]usize{ dead + 26, dead + 48 }) |tug| {
            s.add(.{ .t = tug, .at = .{ 91, ground + 1 }, .draw = melt_pool.strain });
        }
        s.blow(a, breaks, .{ .heat = 1, .far = 0, .aim = -90, .size = 8 });
        s.add(.{ .t = breaks, .at = .{ 87, 44 }, .aim = 180, .size = 12, .draw = kicked.chips });
    }
    if (level == 3) for (0..7) |k| s.add(.{
        .t = t + 3 + k * 3,
        .at = .{ from + 14 * float(k), ground - 4 },
        .heat = 2,
        .aim = -100,
        .size = 9,
        .draw = kicked.embers,
    });
    dead_arm.runs(&s, .{
        .foe = if (level == 1) b else a,
        .comes = if (level == 1) 20 else 34,
        .then = .{ .lies = 60, .far = if (big) 2 else 26, .up = 6, .sticks = big },
    });
    s.walks(s.x + 10, 12, "ht_stride");
    if (level == 1) s.draws(s.now - 5, s.now + 1);
    s.stand();
    return s.play(out);
}

/// the whole bar let go: it strings up who stands on its line, carries them off and bursts
/// under each of them in turn
pub fn skewer(cast: Cast, out: []Canvas, level: usize) !void {
    const big = level == 2;
    const hot: usize = if (level == 3) 3 else 1;
    var s: Scene = .init(cast, coil_rail.machine, level, ([3]f64{ 66, 56, 48 })[level - 1], hot);
    const a = s.foe(([3]f64{ 114, 114, 88 })[level - 1], big);
    const b = s.foe(([3]f64{ 206, 152, 114 })[level - 1], false);
    if (level == 3) _ = s.foe(140, false);
    if (big) torn_free(&s, a) else s.wait(if (level == 1) 5 else 2);
    const heat = s.heat(s.now);
    s.pose("ht_lance", 0, 5, 0);
    s.pose("ht_lance", 1, ([3]usize{ 4, 8, 11 })[level - 1], -4);
    const t = s.now;
    s.emptied = t;
    s.pose("ht_lance", 2, 3, 0);
    const lip = s.lips(t);
    const far = ([3]f64{ 54, 62, 88 })[level - 1];
    const n: usize = ([3]usize{ 9, 7, 13 })[level - 1];
    const ends = t + n + ([3]usize{ 5, 12, 6 })[level - 1];
    const start = lip[0] + 4;
    s.add(.{
        .t = t,
        .at = .{ start, lip[1] },
        .size = far,
        .pace = float(n),
        .heat = heat,
        .life = ends - t,
        .under = true,
        .draw = coil_rail.skewer,
    });
    s.add(.{ .t = t, .at = lip, .heat = heat - 1, .under = true, .draw = coil_rail.flare });
    s.slides(s.x - ([4]f64{ 0, 14, 20, 10 })[heat], 14, if (level == 3) 0 else 4, .out);
    for (s.foes[0..s.foes_n], 0..) |*foe, k| {
        const x = foe.path.at(float(t))[0];
        if (x > 176) continue;
        var hit = t;
        while (hit < t + n and
            start + coil_rail.skewer_far(far, float(n), float(hit - t)) < x - 6) hit += 1;
        s.blow(k, hit, .{ .heat = heat, .far = 0, .up = 0, .long = 1, .size = 9 });
        if (big) continue;
        const hang = if (level == 3) 73 - 28 * float(k) else 12;
        var step = hit + 1;
        while (step <= t + n) : (step += 1) foe.path.add(.{
            .t = float(step),
            .x = @max(x, start + coil_rail.skewer_far(far, float(n), float(step - t)) - hang),
            .up = 3,
        });
        foe.held = .{ .from = hit + 1, .to = ends + 3 * k, .deg = -10 + 10 * float(k) };
        const last = foe.path.at(999)[0];
        foe.path.add(.{ .t = float(ends + 3 * k), .x = last, .up = 3 });
        s.add(.{
            .t = ends + 3 * k,
            .at = .{ last, 44 },
            .heat = heat,
            .under = true,
            .draw = coil_rail.shatter,
        });
        const back = level == 3 and k == 0;
        foe.thrown(ends + 3 * k, if (back) -8 else 76, if (back) 26 else 40, 24);
    }
    if (big) {
        for ([_]f64{ 124, 148 }, 0..) |x, k| s.add(.{
            .t = ends + k * 3,
            .at = .{ x, 44 },
            .heat = heat,
            .under = true,
            .draw = coil_rail.shatter,
        });
        s.blow(a, ends, .{ .heat = heat, .far = 6, .size = 12 });
        s.add(.{ .t = ends, .at = .{ 118, 40 }, .size = 12, .draw = kicked.chips });
        s.foes[b].thrown(ends + 3, 60, 26, 24);
    }
    s.pose("ht_lance", 3, 8, 0);
    s.pose("ht_kick", 2, 3, 0);
    if (level == 1) s.foes[b].goes(s.now + 4, s.now + 42, s.x + 22);
    if (big) s.foes[a].stomps(s.now + 14, 9, 3, s.x + 26);
    dead_arm.runs(&s, .{
        .foe = if (level == 1) b else a,
        .comes = if (level == 1) 40 else 32,
        .first = if (level == 1) 12 else 7,
        .second = if (level == 1) 10 else 6,
        .then = if (big) .{ .lies = 60, .far = 2, .sticks = true } else .{
            .lies = 104,
            .far = 18,
            .up = 5,
            .hop = 4,
            .rest = 62,
            .stands = 5,
            .straight = true,
        },
    });
    if (!big) {
        s.stand();
        s.wait(1);
        s.walks(s.x + 9, 10, "ht_stride");
        const home = s.now + 1;
        s.draws(home - 6, home);
        const foe: usize = if (level == 1) b else a;
        s.blow(foe, home - 3, .{ .heat = 0, .far = -3, .up = 5, .long = 9, .aim = 180 });
    }
    s.stand();
    return s.play(out);
}

/// the plug rammed into the ground: steam throws off whoever stands round him, and at white it
/// boils up again under each where they came down
pub fn quench(cast: Cast, out: []Canvas, level: usize) !void {
    const big = level == 2;
    const x0 = ([3]f64{ 72, 58, 72 })[level - 1];
    var s: Scene = .init(cast, quench_block.machine, level, x0, if (level == 3) 3 else 1);
    const a = s.foe(([3]f64{ 102, 104, 108 })[level - 1], big);
    _ = s.foe(([3]f64{ 40, 36, 48 })[level - 1], false);
    if (level == 3) _ = s.foe(133, false);
    if (big) torn_free(&s, a) else s.wait(if (level == 1) 5 else 2);
    if (level > 1) {
        const from = s.now;
        s.walks(s.x + 8, if (big) 8 else 12, "ht_stride");
        for (0..4) |k| s.add(.{
            .t = from + k * 3,
            .at = .{ s.x - 8 + 2 * float(k), ground },
            .heat = 2,
            .life = 20,
            .under = true,
            .draw = quench_block.cloak,
        });
    }
    const heat = s.heat(s.now);
    s.pose("ht_quench", 0, 2, 30);
    s.pose("ht_pour", 1, if (level == 1) 4 else 5, 178);
    s.add(.{
        .t = s.now,
        .at = .{ s.x, 42 },
        .heat = heat,
        .aim = 178,
        .pace = 225,
        .size = 19,
        .under = true,
        .draw = kicked.sweep,
    });
    s.pose("ht_quench", 1, 2, -76);
    s.pose("ht_quench", 2, 1, 60);
    const t = s.now;
    s.emptied = t;
    const far = 28 + 8 * float(heat);
    s.add(.{
        .t = t,
        .at = .{ s.x + 8, ground - 4 },
        .size = far,
        .heat = heat,
        .under = true,
        .draw = quench_block.crown,
    });
    s.pose("ht_quench", 2, 4, 60);
    s.pose("ht_quench", 3, if (level == 1) 8 else 5, 55);
    s.pose("ht_quench", 4, 3, 45);
    for (s.foes[0..s.foes_n], 0..) |*foe, k| {
        const x = foe.path.at(float(t))[0];
        const away: f64 = if (x < s.x) -1 else 1;
        const gap = @abs(x - s.x);
        const hit = t + 1 + @as(usize, @intFromFloat(gap / 24));
        s.blow(k, hit, .{
            .heat = heat,
            .far = away * if (big and k == a) @as(f64, 12) else ([3]f64{ 44, 60, 20 })[level - 1],
            .up = ([3]f64{ 20, 26, 24 })[level - 1],
            .long = ([3]usize{ 20, 22, 16 })[level - 1],
            .aim = if (away < 0) 180 else 0,
            .size = 7,
        });
        if (big and k == a) s.add(.{
            .t = t + 1,
            .at = .{ x, 40 },
            .size = 12,
            .draw = kicked.chips,
        });
        if (level != 3) continue;
        const under = hit + 17;
        const rise: usize = 24;
        s.add(.{
            .t = under,
            .at = .{ foe.path.at(float(under))[0], ground },
            .size = ([3]f64{ 38, 32, 30 })[k],
            .pace = float(rise),
            .heat = 3,
            .life = 34,
            .under = true,
            .draw = quench_block.geyser,
        });
        foe.thrown(under + 1, if (k == a) 4 else away * 46, 40, rise);
    }
    if (big) s.foes[a].stomps(s.now + 16, 9, 2, s.x + 26);
    dead_arm.runs(&s, .{
        .foe = a,
        .comes = if (level == 3) 34 else 22,
        .then = .{ .lies = 60, .far = if (big) 2 else 24, .up = 6, .sticks = true },
    });
    s.walks(s.x + 6, 10, "ht_stride");
    s.stand();
    return s.play(out);
}
