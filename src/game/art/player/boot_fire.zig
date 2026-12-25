//! the fire his boots strike as he leaps: burning grass at his third level, two furrows at the last

// drawn as picked (agent/workfiles/art/player/levels/fire.py, styles c and a), a frame two ticks
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../base/number.zig");
const Tongues = @import("../fx/Tongues.zig");

const Color = palette.Color;

/// frames it burns, then its ground cools, then is gone
pub const life = 45;
const cool = 46;
pub const gone_at = life + 52;
const fades_from = life + 16;
const fades = 34;

pub const Strike = struct {
    frame: u32,
    /// the way he leapt, of length 1
    way: [2]f64,
    /// the fifth level's furrows, else the grass
    furrows: bool,
    /// on grass there are stalks to burn
    grass: bool,
    /// frames since a foe last caught from it
    flared: u32,

    fn wide(self: Strike) f64 {
        return if (self.furrows) 1.25 else 1;
    }

    // past its size at once, then breathing, then sinking
    fn size(self: Strike, born: f64) f64 {
        const now = float(self.frame) - born;
        if (now < 0 or self.frame >= life) return 0;
        const surge = 1 + 0.75 * faded(&surge_at, now - 3);
        const up = @min(1, now / 3) * surge;
        const down = number.power(0.8, @min(1, float(life - self.frame) / 13));
        const breath = 1 + 0.1 * trig.sin(now * 0.9 + born);
        return (up * down * breath + 0.5 * faded(&flare_at, float(self.flared))) * self.wide();
    }

    fn heat(self: Strike) f64 {
        if (self.frame + 8 < life) return @min(1, float(self.frame) / 3);
        return @max(0, 1 - float(self.frame + 8 - life) / cool);
    }

    /// px its light reaches by night
    pub fn light(self: Strike) f64 {
        if (self.frame >= life) return 12 * self.heat();
        return (30 + 3 * trig.sin(float(self.frame) * 0.9)) * @min(1.3, self.size(0));
    }
};

const faded_frames = 48;
const surge_at = falling(@exp(-1.0 / 3.2));
const flare_at = falling(0.8);

fn falling(comptime keep: f64) [faded_frames]f64 {
    var out: [faded_frames]f64 = undefined;
    var now: f64 = 1;
    for (&out) |*value| {
        value.* = now;
        now *= keep;
    }
    return out;
}

fn faded(table: *const [faded_frames]f64, frames: f64) f64 {
    const at: usize = @intFromFloat(@max(0, frames));
    return if (at < faded_frames) table[at] else 0;
}

// a stalk of the grass he leaps from: where, how high, the frame it catches
const Stalk = struct { x: i32, y: i32, high: u8, born: f64 };
const stalks = [_]Stalk{
    .{ .x = 2, .y = 0, .high = 6, .born = 6.9 },
    .{ .x = -3, .y = 2, .high = 4, .born = 8.31 },
    .{ .x = 0, .y = -3, .high = 5, .born = 9.72 },
    .{ .x = 3, .y = 3, .high = 7, .born = 7.87 },
    .{ .x = -5, .y = -1, .high = 5, .born = 10.72 },
    .{ .x = 6, .y = -2, .high = 4, .born = 8.18 },
    .{ .x = -1, .y = 3, .high = 4, .born = 11.76 },
    .{ .x = -4, .y = -4, .high = 7, .born = 11.82 },
    .{ .x = 9, .y = 1, .high = 7, .born = 13.47 },
    .{ .x = -9, .y = 2, .high = 4, .born = 10.23 },
    .{ .x = 3, .y = -4, .high = 7, .born = 13.58 },
    .{ .x = 4, .y = 5, .high = 7, .born = 13.1 },
    .{ .x = -9, .y = -3, .high = 5, .born = 15.01 },
    .{ .x = 11, .y = 0, .high = 6, .born = 15.81 },
    .{ .x = -6, .y = 5, .high = 6, .born = 16.08 },
    .{ .x = -1, .y = -6, .high = 5, .born = 14.97 },
    .{ .x = 10, .y = 4, .high = 4, .born = 12.77 },
    .{ .x = -12, .y = 1, .high = 4, .born = 14.39 },
    .{ .x = 8, .y = -4, .high = 4, .born = 14.51 },
    .{ .x = 0, .y = 8, .high = 4, .born = 16.25 },
    .{ .x = -8, .y = -6, .high = 6, .born = 16.33 },
    .{ .x = 14, .y = 1, .high = 5, .born = 18.67 },
    .{ .x = -12, .y = 4, .high = 4, .born = 18.75 },
    .{ .x = 4, .y = -8, .high = 6, .born = 15.49 },
    .{ .x = 6, .y = 8, .high = 6, .born = 16.71 },
    .{ .x = -15, .y = -2, .high = 7, .born = 17.46 },
};
const stalk_burns = 13;
const stalk_falls = 34;

// the burnt patch round him: the frame the fire reaches a px, null never
const ash_half = [2]i32{ 17, 10 };
const Ash = struct { reached: f64, speckle: f64 };
const ash: [2 * ash_half[1] + 1][2 * ash_half[0] + 1]?Ash = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [2 * ash_half[1] + 1][2 * ash_half[0] + 1]?Ash = undefined;
    for (&out, 0..) |*row, down| for (row, 0..) |*px, across| {
        const x = @as(i32, across) - ash_half[0];
        const y = @as(i32, down) - ash_half[1];
        const ragged = (number.soft_noise(x + 50, y + 50, 4) - 0.5) * 0.7;
        const far = trig.hypot(float(x) / 15, float(y) / 8.5) + ragged;
        px.* = if (far < 0.9)
            .{ .reached = 2 + far * 17, .speckle = number.noise(x, y, 1) }
        else
            null;
    };
    break :blk out;
};

/// what the fire does to the ground at `at`, flat on it
pub fn ground(pen: anytype, at: [2]f64, strike: Strike) void {
    if (strike.furrows) torn(pen, at, strike) else burnt(pen, at, strike);
}

fn stays(strike: Strike, x: i32, y: i32) bool {
    const gone = (float(strike.frame) - fades_from) / fades;
    return gone <= 0 or number.kept(x + 40, y + 40, 1.05 - gone);
}

fn burnt(pen: anytype, at: [2]f64, strike: Strike) void {
    const now = float(strike.frame);
    for (&ash, 0..) |*row, down| for (row, 0..) |maybe, across| {
        const px = maybe orelse continue;
        const x = @as(i32, @intCast(across)) - ash_half[0];
        const y = @as(i32, @intCast(down)) - ash_half[1];
        if (now < px.reached or !stays(strike, x, y)) continue;
        const flickers = (strike.frame + across + 1) % 9 < 4 and strike.frame < life + 24;
        const glows = px.speckle > 0.9 and strike.heat() > 0 and flickers;
        const edge = now - px.reached;
        const color: Color = color: {
            if (glows) break :color .orange;
            if (edge < 2) break :color if (px.speckle > 0.5) .sand else .orange;
            if (edge < 5 and px.speckle > 0.3) break :color .red;
            if (px.speckle > 0.34) break :color .wine;
            if (px.speckle > 0.16) break :color .ink;
            // here the grass still stands
            continue;
        };
        put(pen, at, x, y, color);
    };
}

// px between the furrows' middles and his, how far they run behind him and ahead
const furrow_off = 3;
const furrow_back = 21;
const furrow_ahead = [2]f64{ 1, 4 };
const furrow_wobble = [2]f64{ 1.43, 3.9 };
const furrow_box = 26;

fn torn(pen: anytype, at: [2]f64, strike: Strike) void {
    const heat = strike.heat();
    var y: i32 = -furrow_box;
    while (y <= furrow_box) : (y += 1) {
        var x: i32 = -furrow_box;
        while (x <= furrow_box) : (x += 1) {
            const along = float(x) * strike.way[0] + float(y) * strike.way[1];
            if (float(strike.frame) < 1 + @abs(along) * 0.18) continue;
            const across = float(y) * strike.way[0] - float(x) * strike.way[1];
            const cut = furrow(along, across) orelse continue;
            if (cut == .lip and number.noise(x, y, 7) > 0.75) continue;
            if (!stays(strike, x, y)) continue;
            const flicker = 0.72 + 0.4 * number.noise(x, y, strike.frame / 3);
            put(pen, at, x, y, switch (cut) {
                .lip => .rust,
                .in => glow(heat * (1 - @abs(along) * 0.028) * flicker),
            });
        }
    }
}

const Cut = enum { in, lip };

fn furrow(along: f64, across: f64) ?Cut {
    var out: ?Cut = null;
    for ([2]f64{ -furrow_off, furrow_off }, 0..) |off, side| {
        if (along < -furrow_back - 0.5 or along > furrow_ahead[side] + 0.5) continue;
        const wander = trig.sin(along * 0.55 + furrow_wobble[side]) * 0.8;
        const run = std.math.clamp((along + furrow_back + 1.5) / (furrow_back + 5), 0, 1);
        const half = 1.5 * trig.sin(std.math.pi * run) + 0.35;
        const from = @abs(across - off - wander);
        if (from <= half) return .in;
        if (from <= half + 1) out = .lip;
    }
    return out;
}

fn glow(hot: f64) Color {
    if (hot > 0.92) return .snow;
    if (hot > 0.68) return .sand;
    if (hot > 0.42) return .orange;
    if (hot > 0.2) return .red;
    return if (hot > 0.02) .wine else .ink;
}

// where the furrows' fires stand along them, how high and wide, the side each is on
const Root = struct { along: f64, side: f64, high: f64, wide: f64, seed: f64 };
const roots = [_]Root{
    .{ .along = -3, .side = -1, .high = 7, .wide = 2.7, .seed = -3 },
    .{ .along = -9, .side = -1, .high = 9, .wide = 1.8, .seed = -2 },
    .{ .along = -14, .side = -1, .high = 5, .wide = 2.1, .seed = -1 },
    .{ .along = 0, .side = 1, .high = 12, .wide = 2.7, .seed = 3 },
    .{ .along = -6, .side = 1, .high = 6, .wide = 1.8, .seed = 4 },
    .{ .along = -11, .side = 1, .high = 8, .wide = 2.1, .seed = 5 },
    .{ .along = -15, .side = 1, .high = 4, .wide = 1.4, .seed = 6 },
};

/// a spot the fire stands on, off its middle
pub fn root(way: [2]f64, furrows: bool, pick: usize) [2]f64 {
    if (!furrows) return .{ 0, 0 };
    const one = roots[pick % roots.len];
    // up and down the screen they stand further apart and lower, or one hides the other
    const steep = @abs(way[0]) < 0.5;
    const off = one.side * furrow_off * @as(f64, if (steep) 1.5 else 1.07);
    return .{ way[0] * one.along - way[1] * off, way[1] * one.along + way[0] * off };
}

pub const Side = enum { behind, before };

/// the stalks on the far or the near side of the fire, green, burning, charred
pub fn grass(pen: anytype, at: [2]f64, strike: Strike, side: Side) void {
    if (strike.furrows or !strike.grass) return;
    for (stalks, 0..) |stalk, i| {
        if ((stalk.y < 0) != (side == .behind)) continue;
        const age = float(strike.frame) - stalk.born;
        const high = float(stalk.high);
        if (age < 0) {
            for (0..stalk.high) |up| put(pen, at, stalk.x, stalk.y - int(up), .navy);
            put(pen, at, stalk.x + 1, stalk.y + 1 - int(stalk.high), .navy);
        } else if (age < stalk_burns) {
            for (0..stalk.high - 1) |up| put(pen, at, stalk.x, stalk.y - int(up), .ink);
        } else if (age < stalk_falls + float(i % 9)) {
            const bent = @min(3, (age - stalk_burns) / 6) * @as(f64, if (i % 2 == 1) 1 else -1);
            const left = @max(1, number.count_of(high - 1 - (age - stalk_burns) / 7));
            for (0..left) |up| {
                const share = float(up) / high;
                const x = stalk.x + @as(i32, @intFromFloat(number.half_even(bent * share * share)));
                const charred = float(up) < high - 2 or age > 22;
                put(pen, at, x, stalk.y - int(up), if (charred) .ink else .red);
            }
        }
    }
}

/// the fire itself, grown in `tongues`
pub fn flames(pen: anytype, at: [2]f64, strike: Strike, tongues: *Tongues) void {
    if (strike.frame >= life) return;
    const now = float(strike.frame);
    tongues.begin();
    if (strike.furrows) {
        const steep = @abs(strike.way[0]) < 0.5;
        for (roots, 0..) |one, pick| {
            const spot = root(strike.way, true, pick);
            const size = strike.size(2 + @abs(one.along) * 0.35);
            tongues.grow(.{
                .x = spot[0],
                .y = spot[1],
                .high = one.high * size * @as(f64, if (steep) 0.8 else 1),
                .wide = one.wide * widened(size),
                .seed = one.seed,
            }, now);
        }
    } else {
        const size = strike.size(1);
        tongues.grow(.{
            .x = 0,
            .y = 0,
            .high = 11 * size,
            .wide = 3.2 * widened(size),
            .seed = 0,
        }, now);
        for (stalks, 0..) |stalk, i| {
            const age = now - stalk.born;
            if (age < 0 or age >= stalk_burns) continue;
            const flares = trig.sin(@min(1, (age + 1.5) / 14) * std.math.pi);
            tongues.grow(.{
                .x = float(stalk.x),
                .y = float(stalk.y),
                .high = float(stalk.high + 4) * flares,
                .wide = 1.7,
                .seed = float(i),
            }, now);
        }
    }
    tongues.draw(pen, at);
}

fn widened(size: f64) f64 {
    return @min(1.25, 0.45 + 0.55 * size);
}

/// frames the fire takes to jump onto a foe, a foe is dragged through it
pub const jump_frames = 6;
pub const sickle_frames = 9;

/// the bow of fire from `from` to the back of a foe standing at `at`, in its `frame`
pub fn jump(pen: anytype, at: [2]f64, from: [2]f64, frame: u32) void {
    const now = float(frame);
    const head = @min(1, (now + 2) / 5);
    const tail = @max(0, (now - 2) / 4);
    const off = [2]f64{ from[0] - at[0], from[1] - at[1] };
    inline for (.{ Pass.ink, Pass.rim, Pass.fire, Pass.heart }) |pass| {
        for (0..41) |step| {
            const share = float(step) / 40;
            const u = tail + (head - tail) * share;
            const arch = 11 * trig.sin(u * std.math.pi);
            const x = off[0] * (1 - u);
            const y = (off[1] - 5) * (1 - u) - 9 * u - arch;
            const wide = @max(0.6, 2.4 * trig.sin(std.math.pi * @min(1, share + 0.12)));
            round(pen, .{ at[0] + x, at[1] + y }, wide, pass);
        }
    }
}

const Pass = enum { ink, rim, fire, heart };

fn round(pen: anytype, middle: [2]f64, wide: f64, comptime pass: Pass) void {
    const reach: f64 = switch (pass) {
        .ink => wide + 1,
        .rim => wide,
        .fire => wide * 0.75,
        .heart => wide * 0.4,
    };
    const color: Color = switch (pass) {
        .ink => .ink,
        .rim => .orange,
        .fire => .sand,
        .heart => .snow,
    };
    var y: f64 = -4;
    while (y <= 4) : (y += 1) {
        var x: f64 = -4;
        while (x <= 4) : (x += 1) {
            if (x * x + y * y > reach * reach) continue;
            pen.put(number.half_even(middle[0] + x), number.half_even(middle[1] + y), color);
        }
    }
}

/// a sickle of fire his coat's hem drags through a foe standing at `at`: its inner rim white hot,
/// the outer torn into teeth that lag behind
pub fn sickle(pen: anytype, at: [2]f64, way: [2]f64, frame: u32) void {
    if (frame >= sickle_frames) return;
    const now = float(frame);
    const middle = [2]f64{ at[0] + way[0] * now * 1.5, at[1] + way[1] * now * 1.5 - 8 };
    const inked = frame < jump_frames;
    if (inked) blades(pen, middle, way, now, true);
    blades(pen, middle, way, now, false);
}

fn blades(pen: anytype, middle: [2]f64, way: [2]f64, now: f64, comptime inks: bool) void {
    const aim = trig.atan2(way[1], way[0]);
    const radius = 11 + now * 1.1;
    const frame: u32 = @intFromFloat(now);
    var step: i32 = -60;
    while (step <= 60) : (step += 1) {
        const share = float(step) / 60;
        const torn_off = (now - 2) / 9 * 0.8;
        if (number.noise(@divFloor(step, 3), int(frame / 2), 2) < torn_off) continue;
        const lag: f64 = if (step > 0) 1 else -1;
        const angle = aim + share * 1.25 + 0.1 * now * lag;
        const fat = 1 - number.power(1.7, @abs(share));
        const tooth = number.power(1.5, @abs(trig.sin(float(step) * 0.17 + now * 0.5))) * 5.5 * fat;
        const wide = 1.6 * fat * (1 - now / 11) +
            tooth * @min(1, 0.4 + now * 0.2) * (1 - now / 13);
        const turn = [2]f64{ trig.cos(angle), trig.sin(angle) * 0.85 };
        var out: f64 = 0;
        while (out <= @ceil(wide * 2)) : (out += 1) {
            const deep = out / 2 / @max(0.6, wide);
            if (deep > 1) continue;
            const far = radius - 3 + out / 2;
            const x = middle[0] + turn[0] * far;
            const y = middle[1] + turn[1] * far;
            if (inks) {
                for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |side| {
                    pen.put(number.half_even(x) + side[0], number.half_even(y) + side[1], .ink);
                }
                continue;
            }
            const shown = if (now < 5) deep else @max(0.2, deep);
            pen.put(number.half_even(x), number.half_even(y), hem(shown));
        }
    }
}

fn hem(deep: f64) Color {
    if (deep < 0.2) return .snow;
    if (deep < 0.45) return .sand;
    return if (deep < 0.75) .orange else .red;
}

fn put(pen: anytype, at: [2]f64, x: i32, y: i32, color: Color) void {
    pen.put(at[0] + float(x), at[1] + float(y), color);
}

fn float(value: anytype) f64 {
    return @floatFromInt(value);
}

fn int(value: anytype) i32 {
    return @intCast(value);
}
