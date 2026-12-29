//! the box's arms by the pen: dead flesh, rotten flesh or bone, their nails; its threads, its chain

// the rule: Limb.px and Jaw.whip of agent/workfiles/art/zombie/boxjaw.py, Share.chain of
// game/jaws.py
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const nailed_box = @import("nailed_box.zig");
const pen = @import("hanged/pen.zig");

const Color = palette.Color;
const levels = zombie_pack.levels;

/// of an arm from the light into the dark
const lit = [levels][3]Color{ pen.colors("euw"), pen.colors("uwn"), pen.colors("Wsu") };
const elbows = [levels]Color{ .wine, .navy, .sand };
const nails = [levels]Color{ .sand, .sand, .ink };
const thick = [levels]f64{ 4.4, 4.8, 4.6 };
const fingers = [levels]f64{ 5, 6.5, 8 };

/// `grain`: the px of the world its (0, 0) is, what is torn and rotten hangs on them
pub fn draw(out: *ZombieShape, reach: *const nailed_box.Reach, grain: [2]i32) void {
    if (pen.far_of(reach.from, reach.tip) < 3) return;
    const elbow = reach.elbow();
    if (elbow) |at| {
        bone(out, reach, reach.from, at, .upper);
        sleeve(out, reach, grain);
    }
    bone(out, reach, elbow orelse reach.from, reach.tip, .fore);
    if (elbow) |at| knob(out, reach.level, at);
    hand(out, reach, elbow orelse reach.from);
    out.outline(.ink);
}

const Part = enum { upper, fore };

// px of a bone: `share` along it, `aside` to its side, bowed a little
const Along = struct {
    from: [2]f64,
    to: [2]f64,
    side: [2]f64,
    bow: f64,

    fn of(a: [2]f64, b: [2]f64, part: Part) Along {
        const long = pen.far_of(a, b);
        const is = if (long == 0) 1 else long;
        const x = (b[0] - a[0]) / is;
        const y = (b[1] - a[1]) / is;
        const bows = @min(2.2, long * 0.06);
        return .{
            .from = a,
            .to = b,
            .side = if (x >= 0) .{ -y, x } else .{ y, -x },
            .bow = if (part == .fore) -bows else bows,
        };
    }

    fn put(own: *const Along, out: *ZombieShape, share: f64, aside: f64, color: Color) void {
        const off = own.bow * trig.sin(share * std.math.pi) + aside;
        const at = pen.mixed(own.from, own.to, share);
        out.put_at(at[0] + own.side[0] * off, at[1] + own.side[1] * off, color);
    }
};

fn bone(
    out: *ZombieShape,
    reach: *const nailed_box.Reach,
    a: [2]f64,
    b: [2]f64,
    part: Part,
) void {
    const long = pen.far_of(a, b);
    const own: Along = .of(a, b, part);
    const steps = @max(1, number.count_of(long * 2));
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const along: i32 = @intFromFloat(number.half_even(@as(f64, @floatFromInt(i)) / 2));
        const cut: Cut = .{
            .own = &own,
            .share = share,
            .along = along,
            .part = part,
            .nth = reach.nth,
        };
        switch (reach.level) {
            0 => unreachable,
            1, 2 => cut.flesh(out, reach.level),
            3 => cut.bony(out, long),
        }
    }
}

// a bone at one place along it
const Cut = struct {
    own: *const Along,
    share: f64,
    along: i32,
    part: Part,
    nth: u32,

    // it swells and thins and is torn at its edge
    fn flesh(cut: *const Cut, out: *ZombieShape, level: u2) void {
        const share = cut.share;
        const along: f64 = @floatFromInt(cut.along);
        const lower: u32 = @backingInt(cut.part);
        const swells = switch (cut.part) {
            .upper => 0.78 + 0.3 * trig.sin(std.math.pi * @min(1, share * 1.15)),
            .fore => if (share < 0.6)
                1.06 * number.power(1.2, trig.sin(std.math.pi * (0.28 + 0.5 * share)))
            else
                number.mix(0.84, 0.5, (share - 0.6) / 0.4),
        };
        const torn: f64 = if (level == 1) 1 else 2;
        const rough = number.soft_noise_at(along * 1.7, 0, cut.nth + 5 * lower) - 0.5;
        const wide = thick[level - 1] * swells + rough * torn;
        // here it is off the bone
        const bare = level == 2 and
            number.soft_noise_at(along * 0.7, 9, 3 + cut.nth + lower) > 0.64;
        const tones = &lit[level - 1];
        var aside = -wide / 2;
        while (aside <= wide / 2) : (aside += 0.5) {
            const dark: usize = if (aside < wide * 0.24) 1 else 2;
            const tone = tones[if (aside < -wide * 0.2) 0 else dark];
            const row: i32 = @intFromFloat(number.half_even(aside));
            const spot = level == 1 and number.noise(cut.along, row, cut.nth) > 0.93;
            const plain: Color = if (spot) .wine else tone;
            const color = if (bare) bone_at(aside, tones[2]) else plain;
            cut.own.put(out, share, aside, color);
        }
    }

    fn bone_at(aside: f64, dark: Color) Color {
        if (@abs(aside) < 1) return .sand;
        return if (aside > 0) .navy else dark;
    }

    // a shaft between two knobs, two of them below the elbow
    fn bony(cut: *const Cut, out: *ZombieShape, long: f64) void {
        const own = cut.own;
        const share = cut.share;
        const knobs = @max(0, 1 - @min(share, 1 - share) * long / 3.2);
        const two = cut.part == .fore and share > 0.1 and share < 0.92;
        if (two) {
            own.put(out, share, 0, .ink);
            cut.shaft(out, -1.5 - knobs * 0.3, 1);
            cut.shaft(out, 1.5 + knobs * 0.3, 1);
        } else cut.shaft(out, 0, 1.7 + 2.6 * knobs);
        // sinew that still hangs on it
        const lower: u32 = @backingInt(cut.part);
        if (number.noise(@divFloor(cut.along, 3), 4, cut.nth + lower) <= 0.74) return;
        own.put(out, share, 2.4, .navy);
        own.put(out, share, 1.4, .navy);
    }

    fn shaft(cut: *const Cut, out: *ZombieShape, off: f64, wide: f64) void {
        var aside = -wide / 2;
        while (aside <= wide / 2) : (aside += 0.5) {
            const thin = wide <= 1;
            const bright = aside < 0 or (thin and off < 0);
            const plain: Color = if (thin or aside < wide * 0.3) .sand else .rust;
            cut.own.put(out, cut.share, off + aside, if (bright) .snow else plain);
        }
    }
};

// what is left of a sleeve, torn
fn sleeve(out: *ZombieShape, reach: *const nailed_box.Reach, grain: [2]i32) void {
    const long: [2]f64 = switch (reach.level) {
        0, 3 => return,
        1 => .{ 12, 5 },
        2 => .{ 5, 7 },
    };
    var each = out.drawn();
    while (each.next()) |px| {
        const at = [2]f64{ @floatFromInt(px.x), @floatFromInt(px.y) };
        const torn = long[1] * number.noise(px.x + grain[0], 3, 0);
        if (pen.far_of(at, reach.from) >= long[0] + torn) continue;
        const thread = reach.level == 1 and @mod(px.x + px.y + grain[0] + grain[1], 4) == 0;
        out.put(px.x, px.y, if (thread) .wine else .navy);
    }
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

const Round = struct {
    radius: f64,
    bright: Color,
    plain: Color,
    dark: Color,
    /// px up its lit side from which on it is bright
    from: i32,
};

fn disc(out: *ZombieShape, at: [2]f64, how: Round) void {
    var x: i32 = -2;
    while (x <= 2) : (x += 1) {
        var y: i32 = -2;
        while (y <= 2) : (y += 1) {
            if (@as(f64, @floatFromInt(x * x + y * y)) > how.radius * how.radius) continue;
            const down = x + y;
            const shaded = if (down > 1) how.dark else how.plain;
            const color = if (down < -how.from) how.bright else shaded;
            const off = [2]f64{ @floatFromInt(x), @floatFromInt(y) };
            out.put_at(at[0] + off[0], at[1] + off[1], color);
        }
    }
}

// the elbow is a bone under skin
fn knob(out: *ZombieShape, level: u2, at: [2]f64) void {
    const middle = [2]f64{ number.half_even(at[0]), number.half_even(at[1]) };
    disc(out, middle, .{
        .radius = 2.3,
        .bright = .sand,
        .plain = if (level == 1) lit[0][0] else .sand,
        .dark = elbows[level - 1],
        .from = 1,
    });
}

fn hand(out: *ZombieShape, reach: *const nailed_box.Reach, from: [2]f64) void {
    const level = reach.level;
    const at = reach.tip;
    disc(out, at, .{
        .radius = if (level < 3) 1.9 else 2.3,
        .bright = lit[level - 1][0],
        .plain = lit[level - 1][1],
        .dark = lit[level - 1][1],
        .from = 0,
    });
    const angle = trig.atan2(at[1] - from[1], at[0] - from[0]);
    const long = fingers[level - 1] * 0.55;
    for ([_]f64{ -1.05, -0.36, 0.3, 0.95 }) |spread| {
        const root = goes(at, angle + spread * 0.3, 1.5);
        const first = angle + spread * (0.35 + 0.65 * reach.open);
        const middle = goes(root, first, long);
        const shuts: f64 = if (spread < 0) 1 else -1;
        const end = goes(middle, first + (1.5 * (1 - reach.open) - 0.25) * shuts, long);
        finger(out, root, middle, lit[level - 1][0]);
        finger(out, middle, end, lit[level - 1][1]);
        out.put_at(end[0], end[1], nails[level - 1]);
    }
}

fn goes(from: [2]f64, angle: f64, px: f64) [2]f64 {
    return .{ from[0] + trig.cos(angle) * px, from[1] + trig.sin(angle) * px };
}

fn finger(out: *ZombieShape, a: [2]f64, b: [2]f64, color: Color) void {
    const steps = @max(1, number.count_of(pen.far_of(a, b) * 2));
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const at = pen.mixed(a, b, share);
        out.put_at(at[0], at[1], color);
    }
}

/// px a hand goes in 3 frames for it to leave threads
pub const threads_from = 14;

/// the way it came, a few torn threads; `frame`: they flicker by it
pub fn draw_threads(
    out: *ZombieShape,
    level: u2,
    was: [2]f64,
    tip: [2]f64,
    frame: u32,
) void {
    const steps = number.count_of(pen.far_of(was, tip));
    for ([_]i32{ -2, 1 }) |aside| for (0..steps) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const third: i32 = @intCast(i / 3);
        if (number.noise(third, aside, frame) >= 0.25 + 0.6 * share) continue;
        const at = pen.mixed(was, tip, share);
        out.put(whole(at[0]), whole(at[1]) + aside, lit[level - 1][1]);
    };
}

/// from his hand to its ring
pub fn draw_chain(out: *ZombieShape, from: [2]f64, to: [2]f64) void {
    const low = [2]f64{ (from[0] + to[0]) / 2, @max(from[1], to[1]) + 4 };
    var each: pen.Curve = .{ .points = &.{ from, low, to } };
    var i: usize = 0;
    while (each.next()) |at| : (i += 1) {
        out.put_at(at[0], at[1], if (i / 3 % 2 == 1) .sky else .blue);
    }
    out.outline(.ink);
}
