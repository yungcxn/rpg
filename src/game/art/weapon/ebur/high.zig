//! Ebur's high arrows by rule: the bow tipped up, the arrow that climbs, falls and stands, its mark

const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const number = @import("../../base/number.zig");
const Cutout = @import("../Cutout.zig");

/// a film frame of the clips is two ticks
pub const film_ticks = 2;

/// the bow before him, tipped up: how far, and the string drawn back or not
pub const Tip = struct { degrees: f64, drawn: bool };

const limb_long = 11.5;

/// the grip at the middle
pub fn bow(out: *Cutout, level: u2, tip: Tip) void {
    const turn: Cutout.Turn = .of(tip.degrees);
    out.shape(turn, .{ .from = -8, .to = 11, .across = 12 }, Bow{ .level = level, .tip = tip });
    out.outline();
}

const Bow = struct {
    level: u2,
    tip: Tip,

    pub fn color(self: Bow, along: f64, across: f64) Color {
        const aside = @abs(across);
        const bend: f64 = if (self.tip.drawn) 7 else 5;
        const limb = 3.5 - (across / 11) * (across / 11) * bend;
        if (aside <= limb_long and @abs(along - limb) < 1.15) {
            if (aside < 2) return .sand;
            const outer = along > limb;
            return switch (self.level) {
                0 => if (outer) .snow else .sand,
                1 => if (outer) .orange else .red,
                2, 3 => .snow,
            };
        }
        const near = 1 - aside / limb_long;
        const tied: f64 = if (self.tip.drawn) -3.4 else -1.5;
        const pulled: f64 = if (self.tip.drawn) -7 else -2.5;
        if (near > 0 and @abs(along - (tied + (pulled - tied) * near)) < 0.6) {
            return if (self.level >= 2) .snow else .navy;
        }
        if (!self.tip.drawn or aside >= 0.7 or along <= -7) return .clear;
        return switch (self.level) {
            0 => if (along > 8) .sky else .rust,
            1 => if (along > 8) .orange else .rust,
            2, 3 => .snow,
        };
    }
};

/// his arm up to the grip at the middle, from `shoulder`
pub fn arm(out: *Cutout, shoulder: [2]i32) void {
    const steps = 30;
    for (0..steps + 1) |step| {
        const share = @as(f64, @floatFromInt(step)) / steps;
        const x = @as(f64, @floatFromInt(shoulder[0])) * (1 - share);
        const sag = 2 * trig.sin(share * std.math.pi);
        const y = @as(f64, @floatFromInt(shoulder[1])) * (1 - share) + sag;
        const bare = share > 0.78;
        const at = [2]i32{ Cutout.half_even(x), Cutout.half_even(y) };
        out.set(at, if (bare) .orange else .red);
        out.set(.{ at[0], at[1] + 1 }, if (bare) .sand else .wine);
    }
}

/// px of an arrow from its tail to its head
pub const shaft = 15;
/// px of a level 3 arrow as it comes down: as big as he is
const spear_long = 32;

// a straight line of px `rule` gives a width and a color by its share and side
fn limb_of(out: *Cutout, from: [2]f64, to: [2]f64, rule: anytype) void {
    const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
    const long = trig.hypot(off[0], off[1]);
    if (long < 0.5) return;
    const aside = [2]f64{ -off[1] / long, off[0] / long };
    const steps: u32 = @intFromFloat(@ceil(long * 1.4));
    for (0..steps) |step| {
        const share = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const wide: f64 = rule.width(share);
        if (wide <= 0) continue;
        const at = [2]f64{ from[0] + off[0] * share, from[1] + off[1] * share };
        const halves: u32 = @intFromFloat(@round(wide * 2));
        for (0..halves + 1) |half| {
            const over = @as(f64, @floatFromInt(half)) / 2 - wide / 2;
            const side = over / @max(0.5, wide / 2);
            const color: Color = rule.color(share, side);
            if (color == .clear) continue;
            out.set(.{
                Cutout.half_even(at[0] + aside[0] * over),
                Cutout.half_even(at[1] + aside[1] * over),
            }, color);
        }
    }
}

const Shaft = struct {
    level: u2,
    // its vanes are nearer the eye than its head
    from_above: bool,

    pub fn width(self: Shaft, share: f64) f64 {
        if (self.level >= 2) return 1.2;
        return if (share < 0.3 and !self.from_above) 1.6 else 1;
    }

    pub fn color(self: Shaft, share: f64, side: f64) Color {
        if (self.level >= 2 or share <= 0.06) return .snow;
        const ivory = self.level == 0;
        if (share < 0.3) {
            if (side < 0) return .red;
            return if (ivory) .peach else .orange;
        }
        if (share < 0.8) return if (ivory) .rust else .wine;
        if (!ivory) return .sand;
        return if (side < 0) .sky else .blue;
    }
};

/// his arrow as he shoots it, `way` degrees on the screen, its head at the middle
pub fn arrow(out: *Cutout, level: u2, way: f64, from_above: bool) void {
    const turn: Cutout.Turn = .of(way);
    const ahead = [2]f64{ turn.cos, turn.sin };
    const tail = [2]f64{ -ahead[0] * shaft, -ahead[1] * shaft };
    limb_of(out, tail, .{ 0, 0 }, Shaft{ .level = level, .from_above = from_above });
    for (1..4) |k| {
        const back: f64 = @floatFromInt(k);
        for ([2]f64{ -1, 1 }) |side| {
            if (level >= 2) {
                out.set(turn.at(-back, back * side), if (k < 3) .snow else .sand);
            } else if (k > 1) {
                const lit: Color = if (level == 0) .sky else .sand;
                const dark: Color = if (level == 0) .blue else .orange;
                out.set(turn.at(-back, (back - 1) * side), if (side > 0) dark else lit);
            }
        }
    }
    if (level < 2) for ([2]f64{ 1, 2 }) |k| for ([2]f64{ -1.6, 1.6 }) |side| {
        out.set(turn.at(k * shaft / 12 - shaft, side), .red);
    };
    out.outline();
}

const Spear = struct {
    long: f64,
    seen: f64,

    pub fn color(self: Spear, along: f64, across: f64) Color {
        const back = -along;
        if (back < -1 or back > self.seen) return .clear;
        const aside = @abs(across);
        if (back < 7) {
            if (aside >= 0.6 + back * 0.5) return .clear;
            return if (across < 0.5) .snow else .sand;
        }
        const vane = back - aside * 1.6;
        const on_vane = vane > self.long - 15 and vane < self.long - 3 and
            aside >= 0.6 and aside < 3.6 and aside < (vane - self.long + 15) * 0.7;
        if (on_vane) {
            const row = Cutout.half_even(vane);
            if (@rem(row, 3) == 0) return .ink;
            return if (across < 0) .sand else .orange;
        }
        return if (aside < 0.6) .snow else .clear;
    }
};

/// the arrow of light as it comes down, its head at the middle; `gone` px of its end went to light
pub fn spear(out: *Cutout, way: f64, gone: f64) void {
    const rule: Spear = .{ .long = spear_long, .seen = spear_long - gone };
    out.shape(.of(way), .{ .from = -spear_long, .to = 1, .across = 6 }, rule);
    out.outline();
}

/// the air the climbing arrow drags, `long` px behind it
pub fn climb_trail(out: *Cutout, level: u2, way: f64, from: f64, to: f64) void {
    const turn: Cutout.Turn = .of(way);
    limb_of(
        out,
        .{ turn.cos * from, turn.sin * from },
        .{ turn.cos * to, turn.sin * to },
        Climbing{ .level = level },
    );
}

const Climbing = struct {
    level: u2,

    pub fn width(_: Climbing, share: f64) f64 {
        return 0.6 + 2 * share;
    }

    pub fn color(self: Climbing, share: f64, _: f64) Color {
        return switch (self.level) {
            0 => if (share > 0.4) .snow else .peach,
            1 => burns(share > 0.7, share > 0.4),
            2, 3 => if (share > 0.3) .snow else .sand,
        };
    }
};

/// what it drags as it comes down from `from` to `to` over the middle, `age` film frames old
pub fn fall_trail(out: *Cutout, level: u2, from: [2]f64, to: [2]f64, age: f64) void {
    limb_of(out, from, to, Falling{ .level = level, .age = age });
    if (level == 1) rim(out);
}

// the flame's own dark edge, not ink
fn rim(out: *Cutout) void {
    const rows = [2]i32{ out.from[0], out.to[0] };
    const columns = [2]i32{ out.from[1], out.to[1] };
    var row = rows[0];
    while (row < rows[1]) : (row += 1) {
        var column = columns[0];
        while (column < columns[1]) : (column += 1) {
            const at = [2]i32{ column - Cutout.middle, row - Cutout.middle };
            const color = out.get(at);
            if (color == .clear or color == .wine) continue;
            for ([4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |off| {
                const beside = [2]i32{ at[0] + off[0], at[1] + off[1] };
                if (out.get(beside) == .clear) out.set(beside, .wine);
            }
        }
    }
}

// a flame's core, its body, its edge
fn burns(core: bool, body: bool) Color {
    if (core) return .sand;
    return if (body) .orange else .red;
}

fn shines(share: f64, side: f64) Color {
    if (share < 0.4 and side < 0.3) return .snow;
    return if (share < 0.75) .sand else .orange;
}

const Falling = struct {
    level: u2,
    age: f64,

    pub fn width(self: Falling, share: f64) f64 {
        const widest: f64 = switch (self.level) {
            0 => 2.4,
            1 => 5.4 * (0.6 + 0.7 * number.soft_noise_at(share * 20 - self.age * 4, 2, 5)),
            2, 3 => 4.6,
        };
        return widest * (1 - share) + 0.5;
    }

    pub fn color(self: Falling, share: f64, side: f64) Color {
        const torn_from: f64 = if (self.level >= 2) 0.5 else 0.45;
        const grain: f64 = if (self.level >= 2) 34 else 40;
        const loss: f64 = if (self.level >= 2) 0.3 else 0.25;
        const row: i32 = @intFromFloat(@trunc(side * 2));
        const along: i32 = @trunc(share * grain);
        if (share > torn_from and number.kept(along, row + 2, share - loss)) return .clear;
        const off = @abs(side);
        return switch (self.level) {
            0 => if (share < 0.6) .snow else .peach,
            1 => burns(off < 0.45 and share < 0.6, off < 0.8 and share < 0.8),
            2, 3 => shines(share, side),
        };
    }
};

/// the coal catches as it strikes: a torn bloom of flame, its tongues blown up off the ground
pub fn bloom(out: *Cutout, age: u32) void {
    const size = 1.2;
    const long = ([bloom_frames]f64{ 8, 15, 17, 14, 9 })[age] * size;
    const wide = ([bloom_frames]f64{ 5, 7.5, 7, 5.4, 3 })[age] * size;
    const rule: Bloom = .{ .long = long, .wide = wide, .size = size, .age = @floatFromInt(age) };
    out.shape(.of(90), .{ .from = -long, .to = 5 * size, .across = 12 }, rule);
    out.outline();
}
pub const bloom_frames = 5;

const Bloom = struct {
    long: f64,
    wide: f64,
    size: f64,
    age: f64,

    pub fn color(self: Bloom, along: f64, across: f64) Color {
        const back = 5 * self.size - along;
        const share = back / (self.long + 5 * self.size);
        if (share < 0 or share > 1) return .clear;
        const swells = trig.sin(@min(1, share * 2.6 + 0.12) * std.math.pi / 2.0);
        const thins = 1 - share * @sqrt(share);
        const tongues = 0.6 + 0.8 * number.soft_noise_at(back - self.age * 3, across * 0.8, 5);
        const off = @abs(across) / @max(0.2, self.wide * swells * thins * tongues);
        if (off > 1) return .clear;
        return burns(off < 0.5 and share < 0.6, off < 0.8);
    }
};

/// turf thrown up in a jagged crown round a level 3 arrow, `age` film frames old
pub fn clods(out: *Cutout, turf: Turf, age: u32) void {
    const grows = ([clod_frames]f64{ 0.4, 1, 0.7, 0.45 })[age];
    const off = ([clod_frames]f64{ 1, 4, 9, 13 })[age];
    for (
        [4]f64{ -158, -122, -60, -22 },
        [4]f64{ 8, 11, 12, 9 },
    ) |way, long| {
        const turn: Cutout.Turn = .of(way);
        const end = off + long * grows;
        limb_of(
            out,
            .{ turn.cos * off, turn.sin * off },
            .{ turn.cos * end, turn.sin * end },
            Clod{ .turf = turf, .age = age },
        );
    }
    out.outline();
}
pub const clod_frames = 4;

const Clod = struct {
    turf: Turf,
    age: u32,

    pub fn width(self: Clod, share: f64) f64 {
        return 6.4 * (1 - share) * ([clod_frames]f64{ 1, 1, 0.8, 0.6 })[self.age] + 0.6;
    }

    pub fn color(self: Clod, _: f64, side: f64) Color {
        if (self.age == 0) return .snow;
        return if (side < 0) self.turf.lip else self.turf.side;
    }
};

/// the colors a ground shows where an arrow tears it: its hole, its side, its lip, its tufts
pub const Turf = struct { deep: Color, side: Color, lip: Color, tuft: Color };

/// the ground where it fell: a tuft thrown open, a scorched splash, a deep gouge with a lip of
/// sod; it goes px by px once `left` is under one
pub fn torn(pen: anytype, at: [2]f64, level: u2, turf: Turf, age: u32, left: f64) void {
    const seed: u32 = @intFromFloat(@abs(at[0]));
    if (level >= 2) return gouge(pen, at, turf, age, left, seed);
    const rays: u32 = if (level == 0) 5 else 7;
    for (0..rays) |k| {
        const own = number.noise(@intCast(k), 1, seed) * 0.6 - 0.3;
        const turn = @as(f64, @floatFromInt(k)) * std.math.tau / @as(f64, if (level == 0) 5 else 7);
        const long = 5 + 4 * number.noise(@intCast(k), 2, seed) +
            1.5 * @as(f64, @floatFromInt(level + 1));
        const ahead = [2]f64{ trig.cos(turn + own), trig.sin(turn + own) * 0.45 };
        for (0..@intFromFloat(@round(long))) |i| {
            const out: f64 = @floatFromInt(i);
            const thick: u32 = if (out < long * 0.5) 2 else 1;
            for (0..thick) |row| {
                const x: f64 = @round(ahead[0] * out);
                const y: f64 = @round(ahead[1] * out) + @as(f64, @floatFromInt(row));
                if (left < 1 and !number.kept(px(x) + 20, px(y) + 20, left)) continue;
                const ivory = if (out < long * 0.6) turf.side else turf.tuft;
                const scorched: Color = if (out < long * 0.5) .navy else .wine;
                const cold = if (level == 0) ivory else scorched;
                const glows = level == 1 and age < glow_frames and
                    @mod(px(x) + px(y), 3) == 0;
                pen.put(at[0] + x, at[1] + y, if (glows) .orange else cold);
            }
        }
    }
}
/// film frames a mark still glows
pub const glow_frames = 14;

fn px(v: f64) i32 {
    return @intFromFloat(v);
}

fn gouge(pen: anytype, at: [2]f64, turf: Turf, age: u32, left: f64, seed: u32) void {
    var i: i32 = -9;
    while (i < 13) : (i += 1) {
        const off = @as(f64, @floatFromInt(i - 2)) / 11;
        const round = 1 - off * off;
        const own = 0.7 + 0.4 * number.noise(i, 3, seed);
        const wide = if (round > 0) 4.4 * @sqrt(round) * own else 0;
        var j: i32 = -4;
        while (j < 5) : (j += 1) {
            const down: f64 = @floatFromInt(j);
            const on_lip = (j > 0 and down <= wide * 0.75 + 2) or
                (i > 8 and @abs(down) <= wide + 1);
            const in_hole = @abs(down) <= wide * 0.75;
            if (!in_hole and !on_lip) continue;
            const inner = if (j < 1 and i < 7) turf.deep else turf.side;
            const color = if (in_hole) inner else turf.lip;
            if (left < 1 and !number.kept(i + 20, j + 20, left)) continue;
            const hot = age < hot_frames and color == turf.deep;
            pen.put(at[0] + @as(f64, @floatFromInt(i)), at[1] + down, if (hot) .sand else color);
        }
    }
}
const hot_frames = 9;

/// the climbing arrow's shadow on the ground: `share` of its way to where it will fall, the
/// arrow's head toward `ahead`; small and dark as it comes near the ground again, flecked
/// with `shine` from level 2 on: that is seen by night too
pub fn shade(
    pen: anytype,
    shine: @TypeOf(pen),
    at: [2]f64,
    ahead: [2]f64,
    level: u2,
    share: f64,
    twinkle: u32,
) void {
    const grows: f64 = if (level >= 2) 2 else 0;
    const long = 12 + (5 - 12) * share * share + grows;
    const reach: i32 = @intFromFloat(@round(long));
    var a = -reach;
    while (a <= reach) : (a += 1) {
        const along: f64 = @floatFromInt(a);
        const vanes: f64 = if (a < 3 - reach) 1 else 0;
        const wide = 2.4 * (1 - @abs(along) / (long + 1)) + vanes;
        var b: i32 = -2;
        while (b <= 2) : (b += 1) {
            const aside: f64 = @floatFromInt(b);
            if (@abs(aside) > wide) continue;
            const x = at[0] + ahead[0] * along + ahead[1] * aside;
            const y = at[1] + ahead[1] * along + ahead[0] * aside;
            const dot = level >= 1 and @mod(a + b + @as(i32, @intCast(twinkle)), 9) == 0;
            if (dot) {
                shine.put(x, y, if (level == 1) .orange else .sand);
                continue;
            }
            if (share > 0.5) pen.put(x, y, .navy) else pen.shade(x, y);
        }
    }
}
