//! what Fallow cuts: stalks and teasels lying across the way, standing, falling; heads that cling

// ported from agent/workfiles/art/weapons/fallow.py stalk, Stand, head_ and fallow_pick.py teasel,
// straws, BURR, POP

const std = @import("std");
const Color = @import("palette").Color;
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const grain = @import("../../base/grain.zig").at;
const Cutout = @import("../Cutout.zig");

const depth = 0.55;

/// one stalk's px, the later over the earlier, and ink round them
pub const Bits = struct {
    n: u8,
    at: [room][2]i16,
    color: [room]Color,

    // past it nothing more is drawn: a stalk is 90 at most
    pub const room = 120;

    pub fn begin(bits: *Bits) void {
        bits.n = 0;
    }

    pub fn set(bits: *Bits, x: f64, y: f64, color: Color) void {
        if (bits.n == room) return;
        bits.at[bits.n] = .{ @intCast(Cutout.half_even(x)), @intCast(Cutout.half_even(y)) };
        bits.color[bits.n] = color;
        bits.n += 1;
    }

    pub fn inked(bits: *const Bits, pen: anytype) void {
        for (bits.at[0..bits.n]) |at| {
            const x: f64 = @floatFromInt(at[0]);
            const y: f64 = @floatFromInt(at[1]);
            pen.put(x + 1, y, .ink);
            pen.put(x - 1, y, .ink);
            pen.put(x, y + 1, .ink);
            pen.put(x, y - 1, .ink);
        }
        bits.bare(pen);
    }

    pub fn bare(bits: *const Bits, pen: anytype) void {
        for (bits.at[0..bits.n], bits.color[0..bits.n]) |at, color| {
            pen.put(@floatFromInt(at[0]), @floatFromInt(at[1]), color);
        }
    }
};

fn of(look: u8, salt: i64) f64 {
    return grain(look, 3, salt);
}

const Lie = struct { level: u2, look: u8, turned: bool, broken: bool };

/// a cut stalk lying across the way round `at`, its foot up, its head to the viewer
pub fn lying(bits: *Bits, at: [2]f64, how: Lie) void {
    if (how.level == 2) return teasel(bits, at, how);
    const level: f64 = @floatFromInt(how.level);
    const middle: f64 = if (how.turned) 40 else 58;
    const angle = std.math.degreesToRadians(middle + 30 * of(how.look, 1) - 15);
    const u = trig.cos(angle);
    const v = trig.sin(angle);
    const more: f64 = if (how.turned) 1 else 0;
    const long = 13 + @floor(of(how.look, 2) * 4.99) + level + more;
    const body: [3]Color = if (how.level == 0)
        .{ .wine, .sand, .orange }
    else
        .{ .ink, .lime, .navy };
    var j: f64 = 0;
    while (j < long) : (j += 1) {
        var y = v * (j - long / 2) * 0.85;
        // trodden on its head hangs off the break
        if (how.broken and j > long / 2) y -= (j - long / 2) * 1.1;
        const x = at[0] + u * (j - long / 2);
        const under = if (how.turned) [2]f64{ x, at[1] + y + 1 } else [2]f64{ x + 1, at[1] + y };
        bits.set(under[0], under[1], if (j > 1) body[2] else body[0]);
        bits.set(x, at[1] + y, if (j < 2) body[0] else body[1]);
    }
    const tip = [2]f64{
        at[0] + u * (long / 2 - 1),
        at[1] + v * (long / 2 - 1) * 0.85 - if (how.broken) long * 0.5 else 0,
    };
    const crown: []const Dot = if (how.level == 0) &.{
        .{ 0, 0, .sand }, .{ 1, 1, .sand }, .{ 0, 1, .orange }, .{ 1, 2, .sand }, .{ 2, 2, .rust },
    } else &.{
        .{ -1, 2, .navy }, .{ 1, 3, .navy },  .{ 3, 2, .navy }, .{ -1, 1, .snow },
        .{ 1, 2, .snow },  .{ 3, 1, .snow },  .{ 0, 0, .snow }, .{ 2, 0, .snow },
        .{ 1, 1, .sky },   .{ 2, 1, .green }, .{ 0, 1, .lime },
    };
    for (crown) |dot| bits.set(tip[0] + dot[0], tip[1] + dot[1], dot[2]);
}

const Dot = struct { f64, f64, Color };

// level 3's, thin and combed one way, its head big and purple; without it a bare broken neck
fn teasel(bits: *Bits, at: [2]f64, how: Lie) void {
    const middle: f64 = if (how.turned) 24 else 40;
    const angle = std.math.degreesToRadians(middle + 8 * of(how.look, 1) - 4);
    const u = trig.cos(angle);
    const v = trig.sin(angle) * 0.9;
    const long = 11 + @floor(of(how.look, 2) * 2.99);
    const shown = if (how.broken) long - 3 else long;
    var j: f64 = 0;
    while (j < shown) : (j += 1) {
        const x = at[0] + u * (j - long / 2);
        const y = at[1] + v * (j - long / 2);
        bits.set(x, y + 1, .ink);
        bits.set(x, y, if (j < 2) .lime else .navy);
    }
    if (how.broken) return;
    const fat = [7]f64{ 1.2, 2.2, 2.6, 2.6, 2.2, 1.4, 0.5 };
    for ([2]bool{ true, false }) |rim| for (fat, 0..) |wide, i| {
        const along: f64 = @floatFromInt(i);
        var across: f64 = -3;
        while (across <= 3) : (across += 1) {
            if (@abs(across) > wide) continue;
            const x = at[0] + u * (long / 2 + along) + v * across * 0.9;
            const y = at[1] + v * (long / 2 + along) - u * across * 0.9;
            if (rim) {
                if (@abs(across) + 1 <= wide and i > 0 and i < 6) continue;
                for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |beside| {
                    bits.set(x + beside[0], y + beside[1], .ink);
                }
                continue;
            }
            const lit = across > 0 and @rem(along + across, 2) == 0;
            bits.set(x, y, if (lit) .pink else .purple);
        }
    };
    bits.set(at[0] + u * (long / 2 - 0.5) + 3, at[1] + v * (long / 2 - 0.5) - 2, .lime);
}

pub const Stands = struct {
    level: u2,
    nth: u8,
    /// degrees on the ground it leans, how far: 0 upright, 90 it lies
    way: f64,
    lean: f64,
    /// px long
    high: f64,
    lies: bool,
    /// of the spin's round
    round: bool = false,
};

/// a stalk out of the ground at `at`
pub fn standing(bits: *Bits, at: [2]f64, how: Stands) void {
    const tilt = std.math.degreesToRadians(how.lean);
    const way = std.math.degreesToRadians(how.way);
    const out = trig.sin(tilt);
    const u = out * trig.cos(way);
    const v = out * trig.sin(way) * depth - trig.cos(tilt);
    if (how.round and how.level == 0) return straws(bits, at, .{ u, v }, how.high, how.nth);
    const count = @max(2, @round(how.high));
    const leaf_at = @round(count * @as(f64, if (how.nth % 2 == 1) 0.55 else 0.35));
    var j: f64 = 0;
    while (j < count) : (j += 1) {
        const x = at[0] + u * j;
        const y = at[1] + v * j;
        const whole: u32 = @intFromFloat(j);
        const wood = wood_of(how, whole);
        if (how.lies) {
            bits.set(x, y + 1, wood[1]);
        } else if (how.level == 2 and j < count * 0.5) {
            bits.set(x + 1, y, wood[1]);
        } else if (j == leaf_at) {
            const side: f64 = if (how.nth % 2 == 1) 1 else -1;
            const leaf = ([3]Color{ .orange, .green, .navy })[how.level];
            for ([3]f64{ 1, 2, 3 }, [3]f64{ 1, 1, 0 }) |off, up| {
                bits.set(x + side * off, y - up, leaf);
            }
        }
        bits.set(x, y, wood[0]);
    }
    const over = @abs(u) > 0.5 and @abs(out) >= 0.6;
    const flip: f64 = if (u < 0 and how.lean > 50) -1 else 1;
    head(bits, .{ at[0] + u * count, at[1] + v * count }, how.level, how.nth, over, flip);
}

fn wood_of(how: Stands, j: u32) [2]Color {
    if (j == 0 and how.lies) return ([3][2]Color{
        .{ .sand, .orange }, .{ .snow, .green }, .{ .lime, .wine },
    })[how.level];
    return switch (how.level) {
        0 => .{ if (j > 3) .sand else .orange, .orange },
        1 => .{
            if (j % 5 < 3) .lime else .green,
            if ((j + how.nth) % 6 == 0) .purple else .green,
        },
        2 => .{ if (how.lies and j % 7 == 3) .purple else .navy, .wine },
        else => unreachable,
    };
}

// a stalk's top: a nodding ear, an umbel of white dots on rays, a teasel in its bracts
fn head(bits: *Bits, at: [2]f64, level: u2, nth: u8, over: bool, flip: f64) void {
    const side: f64 = if (nth % 3 != 0) 1 else -1;
    switch (level) {
        0 => if (over) {
            for (0..10) |i| bits.set(
                at[0] + flip * num(i % 5),
                at[1] + num(i / 5),
                if ((i / 5 + i % 5) % 2 == 0) .sand else .orange,
            );
            bits.set(at[0] + flip * 6, at[1] - 1, .sand);
        } else {
            for (0..10) |i| {
                const down = num(i / 2);
                bits.set(
                    at[0] + side * @floor(down / 2) + num(i % 2),
                    at[1] - 2 + down,
                    if ((i / 2 + i % 2) % 2 == 1) .sand else .orange,
                );
            }
            bits.set(at[0] + side * 3, at[1] - 3, .sand);
            bits.set(at[0] - side, at[1] - 3, .sand);
        },
        1 => if (over) {
            for (0..9) |i| bits.set(
                at[0] + flip * num(i % 3),
                at[1] + num(i / 3) - 1,
                if (i % 2 == 1) .snow else .green,
            );
        } else {
            for (0..5) |i| {
                const a = num(i) - 2;
                bits.set(at[0] + a, at[1] + 1 - @as(f64, if (@abs(a) > 1) 1 else 0), .green);
            }
            for (0..5) |i| {
                const a = 2 * num(i) - 4;
                const ray: Color = if (@rem(a, 4) != 0) .sky else .lime;
                bits.set(at[0] + a, at[1] - 2 + @abs(a) / 2, ray);
                bits.set(at[0] + a, at[1] - 3 + @abs(a) / 2, .snow);
            }
        },
        2 => {
            const wide: []const f64 = if (over) &.{ 0, 1, 1, 1, 0 } else &.{ 1, 2, 2, 2, 1, 0 };
            for (wide, 0..) |most, b| {
                var a = -most;
                while (a <= most) : (a += 1) {
                    if (over) {
                        const lit: Color = if (a < 0) .pink else .purple;
                        bits.set(at[0] + flip * num(b), at[1] + a, lit);
                        continue;
                    }
                    const lit = (a < 0 and b >= 2 and b <= 4) or @mod(a + num(b), 4) == 0;
                    bits.set(at[0] + a, at[1] - num(b), if (lit) .pink else .purple);
                }
            }
            if (over) return bits.set(at[0] + flip * 5, at[1], .lime);
            for ([5][2]f64{
                .{ 0, -6 }, .{ -4, -2 }, .{ 4, -2 }, .{ -3, 0 }, .{ 3, 0 },
            }) |bract| bits.set(at[0] + bract[0], at[1] + bract[1], .lime);
        },
        else => unreachable,
    }
}

// level 1's of the round: a thin straw and a short one beside it, slim ears with long awns
fn straws(bits: *Bits, at: [2]f64, way: [2]f64, high: f64, nth: u8) void {
    const steep = @abs(way[0]) < @abs(way[1]);
    const short: f64 = if (nth % 2 == 0) 3 else -3;
    for ([2]f64{ 0, short }, [2]f64{ high, high * 0.55 }, [2]usize{ 7, 5 }) |off, long, ear| {
        const x = at[0] + if (steep) off else 0;
        const y = at[1] + if (steep) 0 else off;
        const steps: usize = @intFromFloat(@round(long));
        for (0..steps + 1) |i| {
            const j = num(i);
            const px = [2]f64{ x + way[0] * j, y + way[1] * j };
            bits.set(px[0], px[1], if (j < long * 0.5) .orange else .sand);
        }
        for (0..ear) |i| {
            const j = long + num(i);
            const side: f64 = if (i % 2 == 1) 1 else -1;
            bits.set(x + way[0] * j, y + way[1] * j, if (i % 2 == 1) .sand else .orange);
            if (i == 0 or i == ear - 1) continue;
            bits.set(x + way[0] * j - way[1] * side, y + way[1] * j + way[0] * side, .sand);
        }
    }
}

fn num(i: usize) f64 {
    return @floatFromInt(i);
}

const burrs = [2][7]*const [7:0]u8{
    .{ "..k.k..", ".kpipk.", "kpiWipk", "kpiiipk", "kppippk", ".kpppk.", "..k.k.." },
    .{ ".k.k...", "..kkkk.", "kkpiipk", ".kpWipk", ".kpiipk", "k.kppk.", "..kkk.." },
};
const pops = .{
    [9]*const [9:0]u8{
        "..k.k.k..", ".kkkpkkk.", "kkpiiipkk", ".kiWWWik.", "kpiWWWipk",
        ".kiWWWik.", "kkpiiipkk", ".kkkpkkk.", "..k.k.k..",
    },
    [9]*const [11:0]u8{
        "..kk...kk..", ".kpik.kipk.", "kpiWk.kWipk", ".kkk...kkk.", ".....W.....",
        ".kkk...kkk.", "kpiWk.kWipk", ".kpik.kipk.", "..kk...kk..",
    },
    [9]*const [13:0]u8{
        ".kk.......kk.", "kipk.....kpik", ".kk.......kk.", ".............", "......p......",
        ".............", ".kk.......kk.", "kppk.....kppk", ".kk.......kk.",
    },
};

fn letter(at: u8) Color {
    return switch (at) {
        'k' => .ink,
        'p' => .purple,
        'i' => .pink,
        'W' => .snow,
        'n' => .navy,
        else => .clear,
    };
}

fn art(pen: anytype, at: [2]f64, rows: anytype) void {
    const wide = rows[0].len;
    for (rows, 0..) |row, down| for (row, 0..) |one, across| {
        const color = letter(one);
        if (color == .clear) continue;
        pen.put(
            at[0] + num(across) - @as(f64, @floatFromInt(wide / 2)),
            at[1] + num(down) - @as(f64, @floatFromInt(rows.len / 2)),
            color,
        );
    };
}

/// a teasel head as it hangs on a hide
pub fn burr(pen: anytype, at: [2]f64, nth: usize) void {
    art(pen, at, burrs[nth % burrs.len]);
}

/// a head that swells, splits and is gone, `share` of its ticks done
pub fn pop(pen: anytype, at: [2]f64, share: f64) void {
    if (share < 0.34) return art(pen, at, pops[0]);
    if (share < 0.67) return art(pen, at, pops[1]);
    art(pen, at, pops[2]);
}

/// degrees a stalk leans `age` film frames after it came up: it swings in, then sways
pub fn sways(age: f64, beat: f64, roll: f64) f64 {
    if (age < 2) return 76;
    return 76 * quick.exp(@floatCast(-(age - 1) * 0.42)) * trig.cos((age - 1) * 0.9) +
        5 * trig.sin(beat * 0.16 + roll * 6) + (roll - 0.5) * 46;
}

/// how far over one is `age` film frames after it began to fall, and the bounce as it lands
pub fn falls(age: f64) struct { over: f64, bounce: f64 } {
    const share = @min(1, age / 5);
    const after = age - 5;
    const bounce = if (after > 0) @max(0, 9 - 5 * @abs(after - 2)) else 0;
    return .{ .over = share * share, .bounce = bounce };
}

const Counts = struct {
    low: f64 = 0,
    high: f64 = 0,
    n: u32 = 0,

    pub fn put(self: *Counts, _: f64, y: f64, _: Color) void {
        self.low = @min(self.low, y);
        self.high = @max(self.high, y);
        self.n += 1;
    }
};

test "fallow: every stalk has room, lies flat and stands tall" {
    const t = std.testing;
    for (0..3) |i| for (0..24) |look| for ([_]bool{ false, true }) |flag| {
        const level: u2 = @intCast(i);
        var bits: Bits = undefined;
        bits.begin();
        lying(&bits, .{ 0, 0 }, .{
            .level = level,
            .look = @intCast(look),
            .turned = flag,
            .broken = look % 2 == 0,
        });
        try t.expect(bits.n > 15 and bits.n < Bits.room);
        for ([_]f64{ 0, 90 }) |lean| {
            var up: Bits = undefined;
            up.begin();
            standing(&up, .{ 0, 0 }, .{
                .level = level,
                .nth = @intCast(look),
                .way = 0,
                .lean = lean,
                .high = 26,
                .lies = lean == 90,
                .round = flag,
            });
            try t.expect(up.n > 20 and up.n < Bits.room);
            var counts: Counts = .{};
            up.inked(&counts);
            if (lean == 90) try t.expect(counts.low > -9) else try t.expect(counts.low < -20);
        }
    };
}
