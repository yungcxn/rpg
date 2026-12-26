//! the sword in the zombie's back, drawn px by px: any level, side and length, on any frame of his

// the rule is agent/workfiles/art/zombie/game/blade.py; its cases: test_sunk_sword.txt
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const form_pack = @import("form_pack");
const number = @import("../../base/number.zig");
const ZombieShape = @import("Shape.zig");

const Color = palette.Color;
const levels = 3;
const deg = std.math.pi / 180.0;

/// where it goes through him on a frame, px round his feet, y down
pub const Place = struct {
    at: [2]f64,
    /// degrees his trunk tips it, all of him is tipped over
    lean: f64,
    turn: f64,
    /// px from there down to the grass
    high: f64,
    /// what is under the turf is not seen
    dug: bool,
    /// how far a haul has it out of his back
    notch: f64,
    /// 0 to 1: the whole of it stands in him as he lies
    stood: f64,
    /// degrees the hilt gives
    sheer: f64,
};

pub const Now = struct {
    level: u2,
    facing: form_pack.Facing,
    place: Place,
    /// 0: in him; 1: in to the guard; each more is a barb of his own black on the point
    out: f64 = 0,
    /// a blow has just driven it
    hot: bool = false,
    /// frames of 2 ticks
    clock: u32 = 0,

    const Seen = struct { angle: f64, share: f64 };

    fn reach(now: Now) [2]f64 {
        return reach_of(now.level, now.out);
    }

    // degrees its point goes down: it levels as it comes out, never into the grass by itself
    fn tilt(now: Now) f64 {
        const place = &now.place;
        var angle = number.mix(sits_at, levels_to, @min(1, now.out)) + place.lean;
        if (now.out > 0.5) {
            const over_grass = 2.5;
            const share = std.math.clamp((place.high - over_grass) / now.reach()[1], -1, 1);
            angle = @min(angle, trig.atan2(share, @sqrt(1 - share * share)) / deg);
        }
        return angle + place.turn;
    }

    // a px along it on the screen: its angle there, and how long it is seen
    fn seen(now: Now, angle: f64) Seen {
        const ahead = trig.cos(angle * deg);
        const down = trig.sin(angle * deg);
        const least: f64, const aside: [2]f64 = switch (now.facing) {
            .right => return .{ .angle = angle, .share = 1 },
            .down => .{ -0.9 * down, .{ -past_front[0], past_front[1] } },
            .up => .{ -1, .{ -past_back[0], -past_back[1] } },
        };
        const across = @max(ahead, least) * aside[0];
        const along = down + ahead * aside[1];
        const share = @max(0.3, trig.hypot(across, along));
        return .{ .angle = trig.atan2(along, across) / deg, .share = share };
    }

    fn at(now: Now, way: Seen, px: f64) [2]f64 {
        const angle = way.angle * deg;
        return .{
            now.place.at[0] + trig.cos(angle) * px * way.share,
            now.place.at[1] + trig.sin(angle) * px * way.share,
        };
    }

    // px of steel and px to the point that are seen
    fn over_turf(now: Now, tilted: f64) [2]f64 {
        const steel, const tip = now.reach();
        if (!now.place.dug or tilted <= 3) return .{ @min(steel, tip), tip };
        const shown = @min(tip, @max(0, (now.place.high + 1) / trig.sin(tilted * deg)));
        return .{ @min(steel, shown), shown };
    }

    /// where its point is, px round his feet
    pub fn point(now: Now) [2]f64 {
        const tilted = now.tilt();
        return now.at(now.seen(tilted), now.over_turf(tilted)[1]);
    }

    /// the part of it that is out: where it leaves him, its point
    pub fn line(now: Now) [2][2]f64 {
        const guard = 5;
        return .{ now.at(now.seen(now.tilt()), guard), now.point() };
    }

    /// from behind, and as he lies on his face, the hilt stands out of him toward the view
    pub fn hilt_before(now: Now) bool {
        return now.facing == .up or now.facing == .down and now.place.turn >= 50;
    }

    /// what sticks out of his back
    pub fn draw_hilt(now: Now, shape: *ZombieShape) void {
        const own = &blades[now.level - 1];
        const place = &now.place;
        const in = number.mix(own.seat, own.sunk, @min(1, now.out));
        const back = in + place.notch * own.notch + place.stood * (own.length - 2 * own.sunk);
        const tilted = now.tilt();
        const sheered = now.seen(tilted + place.sheer);
        const blade: Blade = .{
            .level = now.level,
            .angle = by_three(sheered.angle),
            // so long that nothing of its point is in him
            .length = 60,
            .black = place.notch >= 0.1 or place.stood >= 0.1,
            .clock = now.clock / 3 % 52,
            .from = 0,
            .to = halves(@max(1, back - 1.5)),
            .share = tenths(sheered.share),
        };
        const guard = whole(now.at(now.seen(tilted), -back));
        blade.draw(shape, guard);
        shape.outline(.ink);
        var hilt: ZombieShape = undefined;
        hilt.clear();
        blade.draw_grip(&hilt, guard);
        hilt.outline(.ink);
        shape.lay(&hilt);
    }

    /// what stands out at his chest
    pub fn draw_front(now: Now, shape: *ZombieShape) void {
        const tilted = now.tilt();
        const steel, const tip = now.over_turf(tilted);
        if (tip <= 5.5 and now.out <= 0.3) return;
        const way = now.seen(tilted);
        const bare = now.reach()[0];
        const blade: Blade = .{
            .level = now.level,
            .angle = by_three(way.angle),
            .length = halves(bare),
            .black = false,
            .clock = if (now.level > 1) now.clock / 3 % 52 else 0,
            // his body hides where it comes out
            .from = if (now.facing == .right) 4 else 2,
            .to = halves(steel),
            .share = tenths(way.share),
        };
        blade.draw(shape, whole(now.at(way, 0)));
        shape.outline(.ink);
        const more = tip - bare;
        if (more <= 1) return;
        const thorn: Thorn = .{
            .level = now.level,
            .angle = number.half_even(way.angle / 3) * 3,
            .long = number.half_even(more * way.share),
            .hot = now.hot,
            .clock = @floatFromInt(now.clock / 3 % 18),
        };
        const overlap: f64 = if (now.level == levels) 4 else 2;
        var barbs: ZombieShape = undefined;
        barbs.clear();
        thorn.draw(&barbs, whole(now.at(way, bare - overlap)));
        barbs.outline(.ink);
        shape.lay(&barbs);
    }
};

/// px of steel out of his chest, px to the point
pub fn reach_of(level: u2, out: f64) [2]f64 {
    const own = &blades[level - 1];
    const steel = number.mix(own.nose, own.length - own.sunk, @min(1, out));
    return .{ steel, steel + @max(0, out - 1) * own.barb };
}

/// degrees it sits in him at rest, and driven in to the guard
const sits_at = 26;
const levels_to = 5;
// a px ahead on the screen: it goes past him to his left, further from behind, or his head would
// hide it
const past_front = [2]f64{ @sin(24 * deg), 0.95 * @cos(24 * deg) };
const past_back = [2]f64{ @sin(36 * deg), 0.95 * @cos(36 * deg) };

const Own = struct {
    length: f64,
    wide: f64,
    /// px a barb makes it longer, a notch of a haul
    barb: f64,
    notch: f64,
    /// px of the grip, half of the guard, the pommel
    grip: f64,
    guard: f64,
    pommel: f64,
    /// px from his middle back to the guard and ahead to the point at rest
    seat: f64,
    nose: f64,
    /// back to the guard once a blow drove it in
    sunk: f64,
};
const blades = [levels]Own{ .{
    .length = 18,
    .wide = 1.6,
    .barb = 5,
    .notch = 4,
    .grip = 6.5,
    .guard = 3.6,
    .pommel = 1.7,
    .seat = 5.6,
    .nose = 4.5,
    .sunk = 3.8,
}, .{
    .length = 26,
    .wide = 2.6,
    .barb = 5,
    .notch = 4,
    .grip = 7.5,
    .guard = 4.6,
    .pommel = 1.9,
    .seat = 7,
    .nose = 5,
    .sunk = 4.2,
}, .{
    .length = 33,
    .wide = 4.7,
    .barb = 4.6,
    .notch = 4.3,
    .grip = 8.5,
    .guard = 8.2,
    .pommel = 2.5,
    .seat = 8.4,
    .nose = 9,
    .sunk = 4.6,
} };

// few angles and lengths, so that it does not crawl from frame to frame
fn by_three(angle: f64) f64 {
    return number.past(number.half_even(angle / 3) * 3, 360);
}

fn halves(px: f64) f64 {
    return number.half_even(px * 2) / 2;
}

fn tenths(share: f64) f64 {
    return number.half_even(share * 10) / 10;
}

fn whole(at: [2]f64) [2]i32 {
    return .{ int(number.half_even(at[0])), int(number.half_even(at[1])) };
}

fn int(value: f64) i32 {
    return @intFromFloat(value);
}

fn floored(value: f64) i32 {
    return int(@floor(value));
}

/// the px of a turned box, `from .. to` along it and `half` to each side
const Turned = struct {
    cos: f64,
    sin: f64,
    low: [2]i32,
    high: [2]i32,

    fn of(angle: f64, from: f64, to: f64, half: f64) Turned {
        const c = trig.cos(angle * deg);
        const s = trig.sin(angle * deg);
        const aside = [2]f64{ @abs(s) * half, @abs(c) * half };
        return .{
            .cos = c,
            .sin = s,
            .low = .{
                floored(@min(from * c, to * c) - aside[0]),
                floored(@min(from * s, to * s) - aside[1]),
            },
            .high = .{
                floored(@max(from * c, to * c) + aside[0]) + 1,
                floored(@max(from * s, to * s) + aside[1]) + 1,
            },
        };
    }

    // px along it and across it
    fn in(turned: Turned, x: i32, y: i32) [2]f64 {
        const right: f64 = @floatFromInt(x);
        const down: f64 = @floatFromInt(y);
        return .{
            right * turned.cos + down * turned.sin,
            -right * turned.sin + down * turned.cos,
        };
    }
};

fn paint(shape: *ZombieShape, turned: Turned, middle: [2]i32, look: anytype) void {
    var y = turned.low[1];
    while (y <= turned.high[1]) : (y += 1) {
        var x = turned.low[0];
        while (x <= turned.high[0]) : (x += 1) {
            const u, const v = turned.in(x, y);
            const color: Color = look.color(u, v) orelse continue;
            shape.put(middle[0] + x, middle[1] + y, color);
        }
    }
}

const Blade = struct {
    level: u2,
    angle: f64,
    length: f64,
    black: bool,
    clock: u32,
    /// the part of it that is seen
    from: f64,
    to: f64,
    /// seen shortened
    share: f64,

    fn draw(blade: Blade, shape: *ZombieShape, middle: [2]i32) void {
        const widest = 6;
        const to = @min(blade.to, blade.length) * blade.share;
        const turned: Turned = .of(blade.angle, 0, to, widest);
        const steel: Steel = .{ .blade = blade, .lit = lit(turned) };
        paint(shape, turned, middle, steel);
    }

    fn draw_grip(blade: Blade, shape: *ZombieShape, middle: [2]i32) void {
        const own = &blades[blade.level - 1];
        const turned: Turned = .of(blade.angle, -own.grip - 3, 4, own.guard + 1);
        const grip: Grip = .{ .level = blade.level, .own = own, .lit = lit(turned) };
        paint(shape, turned, middle, grip);
    }

    // the side of it the light from the upper left falls on
    fn lit(turned: Turned) f64 {
        return if (turned.sin * 0.55 - turned.cos * 0.84 > 0) 1 else -1;
    }
};

const Grip = struct {
    level: u2,
    own: *const Own,
    lit: f64,

    fn color(grip: Grip, u: f64, v: f64) ?Color {
        const q = v * grip.lit;
        const own = grip.own;
        const last = grip.level == levels;
        if (u >= @as(f64, if (last) 3.6 else 1.4)) return null;
        if (grip.guards(u, v)) return tone(q, own.guard * 0.1, -own.guard * 0.6);
        if (last) {
            // a flat block with corners
            const block = u >= -own.grip - 2.4 and u <= -own.grip + 1.4 and @abs(v) <= 3.3;
            const dark: f64 = if (u > -own.grip - 1.4) -1.6 else 1.6;
            if (block) return tone(q, 1.6, dark);
        } else if (trig.hypot(u + own.grip, v * 0.9) <= own.pommel) {
            return tone(q - u - own.grip, 0.6, -1.2);
        }
        const half: f64 = if (last) 1.7 else 1.2;
        if (u <= -own.grip or u >= 0 or @abs(v) > half) return null;
        const wound = grip.level > 1 and number.past(number.half_even(u), 3) != 0;
        if (q > 0.75 and wound) return .orange;
        return if (q > -0.4) .rust else .wine;
    }

    // the last one has lost an arm and both bend to the blade: it never stands there as a cross
    fn guards(grip: Grip, u: f64, v: f64) bool {
        if (grip.level < levels) return @abs(u) <= 1.1 and @abs(v) <= grip.own.guard;
        const bent = u - 0.3 * @abs(v) + 0.6;
        if (bent < -1.6 or bent > 1.6 or v > grip.own.guard) return false;
        return -4.2 - number.noise(int(@trunc(u + 9)), 4, 0) * 1.6 < v;
    }

    fn tone(q: f64, bright: f64, dark: f64) Color {
        if (q > bright) return .orange;
        return if (q > dark) .rust else .wine;
    }
};

const Steel = struct {
    blade: Blade,
    lit: f64,

    fn color(steel: Steel, along: f64, v: f64) ?Color {
        const blade = &steel.blade;
        const length = blade.length;
        const u = along / blade.share;
        if (u < blade.from or u > blade.to or u < 0 or u > length) return null;
        if (blade.level == levels) {
            const broken = 4.2 * number.noise(floored((v + 9) / 2.2), 3, 0);
            if (u > length - 1.5 - broken - (v + 5) * 0.35) return null;
        }
        const cutting, const back = edges(blade.level, u, length);
        if (v < -back or v > cutting) return null;
        const across = v / (if (v > 0) cutting else back) * steel.lit;
        const clock: f64 = @floatFromInt(blade.clock);
        const black = blade.black and u > 1.6 * trig.sin(v * 1.7 + u) - 0.8;
        if (blade.level == levels) return slab(u, v, across, clock, black);
        if (black) {
            if (across > 0.1 and number.past(u - clock * 0.8, 11) < 1.2) return .snow;
            return if (across > 0.2) .navy else .ink;
        }
        if (blade.level == 1) return rusty(u, v, across, length);
        if (@abs(v + 0.5) < 0.62 and u > 2 and u < length * 0.8) {
            return if (number.past(u + clock * -1.6, 8) < 2.2) .pink else .purple;
        }
        if (v > cutting - 1.15) return .snow;
        if (across > 0.1) return .sky;
        return if (across > -0.7) .blue else .navy;
    }

    fn rusty(u: f64, v: f64, across: f64, length: f64) Color {
        const rust = number.soft_noise(
            int(number.half_even(u)),
            int(number.half_even(v * 2)) + 30,
            11,
        );
        if (u > length * 0.3 and u < length * 0.52 and rust > 0.56) return .ink;
        if (rust > 0.62) return if (rust > 0.72) .orange else .rust;
        if (across > 0.35) return .snow;
        return if (across > -0.5) .sky else .blue;
    }

    fn slab(u: f64, v: f64, across: f64, clock: f64, black: bool) Color {
        const off = crack(u, v);
        const cracked: f64 = if (black) 0.6 else 1.25;
        const glow = if (off < cracked) 0.5 + 0.5 * trig.sin(clock * 0.8 - u * 0.32) else 0;
        if (black) {
            if (off < 0.6) return if (glow > 0.55) .sky else .blue;
            const gleams = number.past(u - clock * 0.9, 13) < 1.7;
            if (across > 0.25 and across < 0.6 and gleams) return .snow;
            const chipped = across < -0.8 and number.noise(floored(u / 3), 5, 0) > 0.5;
            return if (across > 0.55 or chipped) .navy else .ink;
        }
        if (off < 0.62) return if (glow > 0.3) .snow else .sky;
        if (off < 1.25 and glow > 0.6 or across > 0.8) return .sky;
        return if (across > 0.15) .blue else .navy;
    }
};

// how far the blade reaches to its cutting side and to its back at u
fn edges(level: u2, u: f64, length: f64) [2]f64 {
    const wide = blades[level - 1].wide;
    switch (level) {
        1 => {
            const big = @abs(u - length * 0.42) < 1.1;
            const small = @abs(u - length * 0.74) < 0.8;
            const lesser: f64 = if (small) 1.1 else 0;
            const notch = if (big) 1.5 else lesser;
            const thins = @min(1, (length - u) / 4.5 + 0.12);
            return .{ (wide - notch) * thins, wide * thins };
        },
        2 => {
            // teeth broken out of it: gaps of uneven width and depth
            const tooth = 4.6;
            const nth = @floor(u / tooth);
            const in = u - nth * tooth;
            const gone = in < 3.2 and number.noise(int(nth), 7, 0) > 0.28;
            const gap = if (gone) 1.9 * smooth(@min(in, 3.2 - in) / 1.1 + 0.3) else 0;
            return .{
                (wide + 0.4 - gap) * @min(1, (length - u) / 7 + 0.1),
                (wide - 0.2) * @min(1, (length - u) / 4 + 0.2),
            };
        },
        else => {
            const own = wide + 0.9 * u / @max(1, length);
            return .{
                own - @as(f64, if (@abs(u - 13) < 1.6) 1.3 else 0),
                own - @as(f64, if (@abs(u - 22) < 1.4) 1.4 else 0),
            };
        },
    }
}

fn smooth(share: f64) f64 {
    const a = std.math.clamp(share, 0, 1);
    return a * a * (3 - 2 * a);
}

// px to the break in the slab: one long way that forks
fn crack(u: f64, v: f64) f64 {
    const way = 1.7 * (@abs(number.past(u + 2, 9) - 4.5) / 2.25 - 1);
    const off = @abs(v - way);
    const first = if (u > 8 and u < 13) @abs(v - way - (u - 8) * 0.8) else 9;
    const second = if (u > 17 and u < 23) @abs(v - way + (u - 17) * 0.75) else 9;
    return @min(off, first, second);
}

/// his black set hard on the point: a barb a step, each hooked back, one up, one down
const Thorn = struct {
    level: u2,
    angle: f64,
    long: f64,
    hot: bool,
    clock: f64,

    const claws = 6;
    const wide = [levels]f64{ 1.9, 2.7, 4.3 };
    const gleams = [levels]Color{ .orange, .peach, .snow };
    const rims = [levels]Color{ .rust, .purple, .blue };

    fn draw(thorn: Thorn, shape: *ZombieShape, middle: [2]i32) void {
        const widest = 9;
        paint(shape, .of(thorn.angle, -claws, thorn.long, widest), middle, thorn);
    }

    fn color(thorn: Thorn, u: f64, v: f64) ?Color {
        if (u > thorn.long or u < -claws) return null;
        const at = thorn.level - 1;
        const level: f64 = @floatFromInt(thorn.level);
        const step = blades[at].barb;
        const along = @max(0, u) + 0.55 * @abs(v);
        const nth = @floor(along / step);
        const q = along / step - nth;
        const thins = 1 - 0.5 * @min(1, @max(0, u) / @max(12, thorn.long));
        const own = wide[at] * thins * (1.3 - 0.62 * q);
        const hook = (1.3 + 0.5 * level) * (1 - q) * @sqrt(1 - q);
        const up = number.past(nth, 2) == 1;
        const ends = @min(1, (thorn.long - u) / (3.2 + level * 0.7) + 0.08);
        const low = (if (up) own else own + hook) * ends;
        const high = (if (up) own + hook else own) * ends;
        if (u < 0) return if (thorn.claws_at(u, v, low, high)) .ink else null;
        if (v < -low or v > high) return null;
        const f = (v + low) / @max(0.1, high + low);
        const gleams_now = thorn.hot or number.past(u * 0.7 - thorn.clock, 11) < 1.6;
        if (gleams_now and f > 0.2 and f < 0.5) return gleams[at];
        const rim: f64 = if (thorn.level == levels) 0.17 else 0.26;
        if (thorn.level > 1 and (f < rim or q < 0.16 and f < 0.7)) return rims[at];
        return if (f < 0.4) .navy else .ink;
    }

    // it holds on to the steel
    fn claws_at(thorn: Thorn, u: f64, v: f64, low: f64, high: f64) bool {
        const torn = number.noise(int(@trunc(v * 0.7 + 9)), 3, thorn.level);
        if (u <= -claws + 5 * torn) return false;
        const outer = v < -low * 0.35 or v > high * 0.3;
        return outer and v > -low * 0.9 and v < high * 0.9;
    }
};

test {
    _ = @import("test_sunk_sword.zig");
}
