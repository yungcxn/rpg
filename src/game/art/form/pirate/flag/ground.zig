//! what the flag does to the ground and to the body it strikes: wind, laid grass, fires, cracks

// pure drawings of a place, a look, an age in strip frames and a seed: nothing once their time is
// over. they lie on the field: an ellipse of it is 0.42 as deep as it is wide

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const Cloth = @import("Cloth.zig");
const number = @import("../../../base/number.zig");
const Scrap = @import("Scraps/Scrap.zig");
const scraps_shape = @import("Scraps/shape.zig");
const Color = palette.Color;

pub const gust_life = 10;
pub const mark_life = 40;
pub const crown_life = 4;
/// how long a crack takes to run out, and from its opening to its last px
const seam_runs = 9;
pub const seam_open_life = 34;

const field_depth = 0.42;

/// grass laid flat, a few clods in it
const Torn = struct {
    // px to both sides of the place, along the look
    spread: f64 = 10,
    life: f64 = 30,
};

/// small fires that stand in the grass
const Flames = struct {
    count: u8,
    // px along the look, px across it
    spread: f64,
    wide: f64 = 6,
    high: f64 = 5,
    life: f64 = 22,
};

/// px along a look and across it, as they lie in the picture
fn on_field(look: [2]f64, along: f64, across: f64) [2]f64 {
    return .{
        along * look[0] - across / field_depth * look[1],
        along * look[1] * field_depth + across * @abs(look[0]),
    };
}

fn spot(pen: anytype, at: [2]f64) scraps_shape.Spot(@TypeOf(pen)) {
    return .{ .pen = pen, .at = .{ number.half_even(at[0]), number.half_even(at[1]) } };
}

/// one breath of wind round his feet: the grass lies down in a wave that runs out from the pole
pub fn gust(on: anytype, at: [2]f64, level: u2, age: u32, seed: u32) void {
    if (age > gust_life) return;
    const Tuft = struct { aim: f64, off: f64, long: f64 };
    const pen = spot(on, at).in_light(&.{});
    var rolls: number.Rolls = .init(seed);
    var tufts: [26]Tuft = undefined;
    var count: usize = 0;
    for (0..tufts.len) |i| {
        if (rolls.unit() >= 0.6) continue;
        tufts[count] = .{
            .aim = cyborg_ink.float(i) * std.math.tau / tufts.len + rolls.between(-0.1, 0.1),
            .off = rolls.between(-13, 4),
            .long = @floatFromInt(rolls.whole(3, 7)),
        };
        count += 1;
    }
    const gone = cyborg_ink.float(age) / gust_life;
    const reach = Cloth.reach[level - 1] + 8;
    const out = 9 + (reach - 9) * (1 - number.power(1.7, 1 - gone));
    // roots first, the first tuft's over the later ones': the blades lie over them all
    for ([_]bool{ true, false }) |roots| for (0..count) |k| {
        const tuft = tufts[if (roots) count - 1 - k else k];
        const thirds: i32 = @rem(@as(i32, @intFromFloat(tuft.aim * 9)), 3);
        if (gone > 0.7 and cyborg_ink.float(thirds) < (gone - 0.7) * 10) continue;
        const x = trig.cos(tuft.aim) * (out + tuft.off);
        const y = trig.sin(tuft.aim) * (out + tuft.off) * field_depth;
        const way: f64 = if (x > 0) 1 else -1;
        for (0..number.count_of(tuft.long * (1 - gone * 0.3))) |i| {
            const far = cyborg_ink.float(i);
            const top = number.half_even(y - @max(0, 1.6 - far * 0.7));
            if (roots) {
                pen.put(x + far * way, top + 1, if (i < 2) .green else .lime);
            } else pen.put(x + far * way, top, .green);
        }
    };
}

/// what a run, the pole or a man does to the turf: grass laid along `look`, soon up again
pub fn torn(on: anytype, at: [2]f64, look: [2]f64, age: u32, seed: u32, how: Torn) void {
    if (cyborg_ink.float(age) >= how.life) return;
    const pen = spot(on, at).in_light(&.{});
    var rolls: number.Rolls = .init(seed);
    // up and down the blades lie crooked: a straight one would be a dash
    const steep = look[0] == 0;
    const way: f64 = if (look[0] + look[1] < 0) -1 else 1;
    for (0..number.count_of(how.spread * 0.9)) |_| {
        const along = rolls.between(-how.spread, how.spread) * rolls.between(0.3, 1);
        const across: f64 = @floatFromInt(rolls.whole(-3, 3));
        const long = rolls.whole(2, 4);
        const clod = rolls.unit();
        const gone = cyborg_ink.float(age) / (rolls.between(0.35, 1) * how.life);
        if (gone >= 1) continue;
        const place = on_field(look, number.half_even(along), across);
        const x = number.half_even(place[0]);
        const y = number.half_even(place[1]);
        const shown = long - @intFromBool(gone >= 0.6);
        for (0..@intCast(shown)) |i| {
            const far = cyborg_ink.float(i) * way;
            const risen: f64 = if (i > 1) 1 else 0;
            if (steep) pen.put(x + risen, y + far, .green) else pen.put(x + far, y - risen, .green);
        }
        if (clod >= 0.3 or gone >= 0.7) continue;
        const beside: Color = if (clod < 0.15) .wine else .green;
        pen.put(x, y, .wine);
        if (steep) pen.put(x, y - way, beside) else pen.put(x - way, y, beside);
        pen.put(x, y + 1, .green);
    }
}

/// they lick and go out one by one; they stand, so they are drawn with what stands
pub fn flames(pen: anytype, at: [2]f64, look: [2]f64, age: u32, seed: u32, how: Flames) void {
    if (cyborg_ink.float(age) >= how.life) return;
    const Lick = struct { off: [2]f64, life: f64, high: f64, beat: f64 };
    var rolls: number.Rolls = .init(seed);
    var licks: [8]Lick = undefined;
    for (licks[0..how.count]) |*lick| {
        const along = rolls.between(-how.spread, how.spread);
        const across = rolls.between(-how.wide, how.wide) * 0.5;
        lick.* = .{
            .off = on_field(look, along, across),
            .life = rolls.between(0.35, 1) * how.life,
            .high = rolls.between(0.5, 1) * how.high,
            .beat = @floatFromInt(rolls.whole(0, 9)),
        };
    }
    std.sort.insertion(Lick, licks[0..how.count], {}, struct {
        fn before(_: void, a: Lick, b: Lick) bool {
            return a.off[1] < b.off[1];
        }
    }.before);
    var scratch: Scratch = undefined;
    const now = cyborg_ink.float(age);
    for (licks[0..how.count]) |lick| {
        if (now >= lick.life) continue;
        const gone = now / lick.life;
        const high = @max(1, lick.high * @min(1, 0.4 + now / 3) * (1 - gone * gone));
        const own = spot(pen, .{ at[0] + lick.off[0], at[1] + lick.off[1] });
        const apart = own.apart(&scratch, 12);
        for (0..number.count_of(high) + 1) |row| {
            const r = cyborg_ink.float(row);
            const up = r / high;
            const bend = number.half_even(trig.sin((now + lick.beat) * 0.8 + r * 0.7) * r * 0.3);
            const body: Color = if (up < 0.7) scraps_shape.fire[1] else scraps_shape.fire[2];
            if (up < 0.45 and high > 2) {
                apart.put(bend - 1, -r, body);
                apart.put(bend + 1, -r, body);
            }
            apart.put(bend, -r, if (up < 0.35) scraps_shape.fire[0] else body);
        }
        own.edged(&scratch, scraps_shape.fire_edge);
    }
}

/// where the hem went over the grass: a half ring before him, laid flat; level 2 leaves embers
pub fn mark(pen: anytype, at: [2]f64, look: [2]f64, level: u2, age: u32, seed: u32) void {
    if (age >= mark_life) return;
    for (0..5) |i| {
        const place = on_hem(at, look, level, i);
        const own = part_seed(seed, i);
        torn(pen, place, look, age, own, .{ .spread = 6, .life = 26 });
        if (level == 2) embers(pen, place, age, own);
    }
}

pub const mark_fire_life = 24;

/// level 3: its three rows of cold fire, standing in the ring
pub fn mark_fire(pen: anytype, at: [2]f64, look: [2]f64, age: u32, seed: u32) void {
    if (age >= mark_fire_life) return;
    for (1..4) |i| {
        flames(pen, on_hem(at, look, 3, i), look, age, part_seed(seed, i), .{
            .count = 4,
            .spread = 6,
            .life = mark_fire_life,
        });
    }
}

// the five places of the half ring
fn on_hem(at: [2]f64, look: [2]f64, level: u2, i: usize) [2]f64 {
    const aim = std.math.degreesToRadians(cyborg_ink.float(i) * 30 - 60);
    const reach = Cloth.reach[level - 1];
    const off = on_field(look, trig.cos(aim) * reach * 0.8, trig.sin(aim) * reach * 0.2);
    return .{ at[0] + off[0], at[1] + off[1] + 3 };
}

fn part_seed(seed: u32, i: usize) u32 {
    return seed *% 5 +% @as(u32, @intCast(i));
}

fn embers(pen: anytype, at: [2]f64, age: u32, seed: u32) void {
    var scratch: Scratch = undefined;
    var rolls: number.Rolls = .init(seed +% 1);
    const how: Scrap.Throw = .{ .count = 2, .power = 1, .lift = 0.8, .life = 16, .rest = 16 };
    const nowhere: Scrap.Home = .{ .place = at, .ground = at[1] };
    for (0..how.count) |i| {
        var ember: Scrap = .thrown(&rolls, .ember, at, how, i);
        for (0..age + 1) |_| if (!ember.over()) ember.step(nowhere, Scrap.no_wind);
        if (!ember.over()) scraps_shape.draw(pen, &scratch, &ember);
    }
}

/// tongues of fire that burst off a struck body to all sides, thin out from the middle; `middle`
/// the body's, `size` the blow's, 1 a light
pub fn crown(pen: anytype, middle: [2]f64, level: u2, size: f64, age: u32, seed: u32) void {
    if (age >= crown_life) return;
    const radius = ([3]f64{ 7, 9, 11 })[level - 1] * @sqrt(size);
    const grown = radius * ([crown_life]f64{ 0.6, 1, 1.12, 1.15 })[age];
    const hole = ([crown_life]f64{ 0, 0.15, 0.5, 0.66 })[age];
    var rays: [20]f64 = undefined;
    for (&rays, 0..) |*ray, i| {
        ray.* = grown * (0.4 + 0.95 * number.noise(@intCast(i), @bitCast(seed), 0));
    }
    var scratch: Scratch = undefined;
    const own = spot(pen, middle);
    const apart = own.apart(&scratch, 28);
    const box = @min(26, @ceil(grown * 1.35 * 1.15));
    var y = -@min(22, box);
    while (y <= @min(22, box)) : (y += 1) {
        var x = -box;
        while (x <= box) : (x += 1) {
            const far = trig.hypot(x, y);
            const turned = (trig.atan2(y, x) + 4) * 2.4 + cyborg_ink.float(age) * 0.3;
            const ray = rays[@intFromFloat(turned)] * @as(f64, if (y < 0) 1.15 else 0.8);
            if (far > ray or far < ray * hole) continue;
            const out = far / ray;
            const outer: Color = if (out < 0.88) .orange else .red;
            const inner: Color = if (out < 0.5) .snow else .sand;
            apart.put(x, y, if (out < 0.7) inner else outer);
        }
    }
    own.edged(&scratch, .ink);
}

/// the turf cracks where a dead man will come: jagged seams run out, light in them; `opened` frames
/// ago he broke it open, then it closes over
pub fn seam(on: anytype, at: [2]f64, age: u32, opened: ?u32, seed: u32) void {
    const open = opened orelse 0;
    if (open > seam_open_life) return;
    const pen = spot(on, at).in_light(&.{.sand});
    var rolls: number.Rolls = .init(seed);
    var cracks: [5][10][2]f64 = undefined;
    var lengths: [5]usize = undefined;
    for (&cracks, &lengths, 0..) |*crack, *length, i| {
        var turn = cyborg_ink.float(i) * std.math.tau / 5 + rolls.between(-0.3, 0.3);
        crack[0] = .{ 0, 0 };
        length.* = @intCast(rolls.whole(6, 9) + 1);
        for (crack[0 .. length.* - 1], crack[1..length.*]) |last, *next| {
            turn += rolls.between(-0.7, 0.7);
            next.* = .{ last[0] + trig.cos(turn) * 1.7, last[1] + trig.sin(turn) * 0.8 };
        }
    }
    const closing = cyborg_ink.float(open -| 20) / (seam_open_life - 20);
    const wide = @min(1, cyborg_ink.float(age) / seam_runs) * (1 - closing);
    // the edges, the first drawn over the later ones, then the cracks over them all
    for (0..5) |k| {
        const crack = &cracks[4 - k];
        const shown = number.count_of(cyborg_ink.float(lengths[4 - k]) * wide);
        for (0..shown) |j| {
            const x, const y = crack[shown - 1 - j];
            pen.put(x, number.half_even(y) - 1, .lime);
            pen.put(x, number.half_even(y) + 1, .wine);
        }
    }
    for (&cracks, lengths) |*crack, length| {
        const shown = number.count_of(cyborg_ink.float(length) * wide);
        for (crack[0..shown], 0..) |place, j| {
            const lit = j >= 3 and open == 0 and (j + age / 3) % 4 == 0;
            pen.put(place[0], place[1], if (lit) .sand else .ink);
        }
    }
    if (open == 0) return;
    const ground_x: i32 = @intFromFloat(pen.at[0]);
    var x: i32 = -10;
    while (x <= 10) : (x += 1) {
        var y: i32 = -4;
        while (y <= 4) : (y += 1) {
            const far = trig.hypot(cyborg_ink.float(x) / 9, cyborg_ink.float(y) / 3.4) +
                (number.soft_noise(x + ground_x, y, 3) - 0.5) * 0.5;
            if (far >= wide) continue;
            pen.put(@floatFromInt(x), @floatFromInt(y), if (far < wide * 0.6) .ink else .wine);
        }
    }
}

const small_skull = [_][]const u8{
    ".WWWWW.", "WWWWWWW", "WkkWkkW", "WkkWkkW", "WWWkWWW", ".WWWWW.", ".WkWkW.",
};

/// the black cloth left on a foe's head, skull and all: `head` the top of it, `look` the
/// foe's, `time` any count of strip frames (the cloth stirs by it)
pub fn hood(on: anytype, head: [2]f64, look: [2]f64, level: u2, time: u32) void {
    const pen = spot(on, head).in_light(&.{});
    const turned = @as(i32, @intFromBool(look[0] > 0)) - @intFromBool(look[0] < 0);
    const skull_x = -3 - turned;
    var x: i32 = -7;
    while (x <= 7) : (x += 1) {
        const stirs = @mod(x * 5 + @as(i32, @intCast(time / 5)), 3);
        const long = 11 - @divTrunc(@as(i32, @intCast(@abs(x))), 3) + stirs;
        var y: i32 = 0;
        while (y < long) : (y += 1) {
            const fold = @mod(x + @divTrunc(y, 3) + @as(i32, @intCast(time / 6)), 6) == 0;
            const cloth: Color = if (fold) .wine else .ink;
            const gold = level > 1 and y == long - 1;
            const shown = if (gold) .sand else skull_at(x - skull_x, y - 2) orelse cloth;
            pen.put(@floatFromInt(x), @floatFromInt(y), shown);
        }
    }
}

fn skull_at(x: i32, y: i32) ?Color {
    if (x < 0 or y < 0 or x >= small_skull[0].len or y >= small_skull.len) return null;
    return switch (small_skull[@intCast(y)][@intCast(x)]) {
        'W' => .snow,
        'k' => .ink,
        else => null,
    };
}

// a pen that sums up what it is given: another px or color, another sum
const Print = struct {
    sum: *u64,

    pub fn put(print: Print, x: f64, y: f64, color: Color) void {
        const place = [3]i32{ @intFromFloat(x), @intFromFloat(y), @backingInt(color) };
        print.sum.* = std.hash.Wyhash.hash(print.sum.*, std.mem.asBytes(&place));
    }
};

const ahead: [2]f64 = .{ 1, 0 };

test "ground: the marks keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: Print = .{ .sum = &sum };
    for (0..36) |n| {
        const age: u32 = @intCast(n);
        for (1..4) |l| {
            const level: u2 = @intCast(l);
            gust(pen, .{ 40.4, 68 }, level, age, 9);
            mark(pen, .{ 40.4, 68 }, ahead, level, age, 9);
            crown(pen, .{ 80.4, 60.5 }, level, 1.4, age, 33);
            hood(pen, .{ 80.4, 60.5 }, .{ -1, 0 }, level, age);
        }
        mark_fire(pen, .{ 40.4, 68 }, ahead, age, 9);
        seam(pen, .{ 30.5, 66.4 }, age, if (age > 18) age - 18 else null, 6);
    }
    try t.expectEqual(@as(u64, 6299323568743429108), sum);
}

test "ground: every mark is over at its time, in all four looks" {
    const t = std.testing;
    const at: [2]f64 = .{ 40, 68 };
    var sum: u64 = 0;
    const pen: Print = .{ .sum = &sum };
    for ([_][2]f64{ ahead, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        for (0..40) |seed| for (1..4) |l| {
            const level: u2 = @intCast(l);
            const own: u32 = @intCast(seed);
            sum = 0;
            gust(pen, at, level, gust_life + 1, own);
            mark(pen, at, look, level, mark_life, own);
            mark_fire(pen, at, look, mark_fire_life, own);
            torn(pen, at, look, 30, own, .{});
            crown(pen, at, level, 1, crown_life, own);
            seam(pen, at, 90, seam_open_life + 1, own);
            try t.expectEqual(0, sum);
            mark(pen, at, look, level, 0, own);
            try t.expect(sum != 0);
        };
    }
    // not one ember is cut off by the ring's own end
    sum = 0;
    for (0..200) |seed| embers(pen, at, mark_life - 1, @intCast(seed));
    try t.expectEqual(0, sum);
}
