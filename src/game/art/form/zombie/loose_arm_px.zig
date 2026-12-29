//! the zombie's own arm off him, by the pen: sleeve, bones, joints and the hand, at any bend

// the rule is agent/workfiles/art/zombie/game/limb.py; its cases: test_loose_arm.txt. px round
// (0, 0) of the places its joints are given in
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const loose_arm = @import("loose_arm.zig");
const ZombieShape = @import("Shape.zig");

const Color = palette.Color;
const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;

pub const Look = struct {
    level: u2,
    hand: loose_arm.Pointing,
    /// 0 to 1, how far its fingers are open
    open: f64,
    /// frames of 2 ticks
    frame: u32,
    /// frames since the cold spark left its shoulder end (level 3), 14 and more: none
    spark: u32 = no_spark,
    /// his hand is shut round its shoulder end
    held: bool = false,
    walks: ?Walk = null,
    /// how much its fingers stir by themselves
    alive: f64 = 0,

    pub const no_spark = 14;
    pub const Walk = struct { step: f64, to_right: bool };
};

const skin = [levels][3]Color{
    .{ .peach, .peach, .purple }, .{ .sand, .orange, .rust }, .{ .navy, .navy, .ink },
};
const cloth = [levels][3]Color{
    .{ .rust, .wine, .wine }, .{ .rust, .wine, .wine }, .{ .wine, .wine, .navy },
};
const torn = [levels][3]Color{
    .{ .rust, .rust, .wine }, .{ .rust, .rust, .wine }, .{ .wine, .wine, .navy },
};

pub fn draw(out: *ZombieShape, joints: *const loose_arm.Joints, look: Look) void {
    const level = look.level;
    const bones: usize = joints.bones;
    var room: [joints.room.len][2]f64 = undefined;
    for (&room, joints.room) |*seen, at| seen.* = .{ at[0], at[1] - at[2] };
    const seen = room[0 .. bones + 1];

    for (0..bones) |nth| bone(out, level, nth, seen[nth], seen[nth + 1]);
    torn_end(out, level, seen[0], seen[1]);
    for (seen[1..bones]) |at| knob(out, level, at);
    if (level == 3 and look.spark < runs_down) spark_px(out, seen, look.spark);

    var tips: Tips = .{};
    if (look.walks) |walk| {
        fingers_down(out, level, seen[bones], joints.wrist()[1] + 1, look.frame, walk, &tips);
    } else hand(out, seen[bones], look, &tips);
    if (level == 3 and look.spark >= runs_down and look.spark < Look.no_spark) {
        arcs(out, &tips, look.frame);
    }
    if (look.held) his_fingers(out, seen[0]);
}

/// px on the ground under it: it is low enough there to throw a shade
pub fn shade(joints: *const loose_arm.Joints, into: anytype) void {
    const low = 13;
    const steps = 11;
    const all = joints.all();
    for (all[0 .. all.len - 1], all[1..]) |a, b| for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / steps;
        if (number.mix(a[2], b[2], share) >= low) continue;
        const x = whole(number.mix(a[0], b[0], share));
        const y = whole(number.mix(a[1], b[1], share));
        for ([_]i32{ -1, 0, 1 }) |aside| into.put(x + aside, y);
    };
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

// a part laid on the rest in a line of its own: parts stay apart
fn lay(out: *ZombieShape, part: *ZombieShape) void {
    part.edge(.ink);
    out.lay(part);
}

// px of a bone: `share` along it, `aside` to its side
const Along = struct {
    from: [2]f64,
    unit: [2]f64,
    gap: f64,

    fn of(a: [2]f64, b: [2]f64) Along {
        const gap = trig.hypot(b[0] - a[0], b[1] - a[1]);
        const is = if (gap == 0) 1 else gap;
        return .{ .from = a, .unit = .{ (b[0] - a[0]) / is, (b[1] - a[1]) / is }, .gap = is };
    }

    fn at(own: Along, share: f64, aside: f64) [2]f64 {
        return .{
            number.half_even(own.from[0] + own.unit[0] * own.gap * share - own.unit[1] * aside),
            number.half_even(own.from[1] + own.unit[1] * own.gap * share + own.unit[0] * aside),
        };
    }

    fn put(own: Along, shape: *ZombieShape, share: f64, aside: f64, color: Color) void {
        const place = own.at(share, aside);
        shape.put_at(place[0], place[1], color);
    }
};

// `wide` px, its tones across it from the lit upper left to the dark side
fn line(shape: *ZombieShape, a: [2]f64, b: [2]f64, wide: f64, tones: [3]Color) void {
    const gap = trig.hypot(b[0] - a[0], b[1] - a[1]);
    const is = if (gap == 0) 1 else gap;
    const steps = @max(1, number.count_of(is * 2));
    var across = [2]f64{ -(b[1] - a[1]) / is, (b[0] - a[0]) / is };
    if (across[1] + across[0] * 0.6 < 0) across = .{ -across[0], -across[1] };
    for (tones, 0..) |color, nth| {
        const off = (@as(f64, @floatFromInt(nth)) + 0.5) * wide / tones.len - wide / 2;
        for (0..steps + 1) |i| {
            const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
            shape.put(
                @intFromFloat(@floor(a[0] + (b[0] - a[0]) * share + across[0] * off + 0.5)),
                @intFromFloat(@floor(a[1] + (b[1] - a[1]) * share + across[1] * off + 0.5)),
                color,
            );
        }
    }
}

fn disc(shape: *ZombieShape, at: [2]f64, radius: f64, tones: [3]Color) void {
    const reach: i32 = @intFromFloat(@ceil(radius));
    var y = -reach;
    while (y <= reach) : (y += 1) {
        var x = -reach;
        while (x <= reach) : (x += 1) {
            if (@as(f64, @floatFromInt(x * x + y * y)) > radius * radius + 0.3) continue;
            const down: f64 = @floatFromInt(x + y);
            const dark: usize = if (down > radius * 0.6) 2 else 1;
            const tone = if (down < -radius * 0.5) 0 else dark;
            shape.put(whole(at[0]) + x, whole(at[1]) + y, tones[tone]);
        }
    }
}

// cloth and skin; yellow hide, wired; bone in black sinew
fn bone(out: *ZombieShape, level: u2, nth: usize, a: [2]f64, b: [2]f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    const own: Along = .of(a, b);
    const tones = skin[level - 1];
    const upper = nth == 0;
    switch (level) {
        0 => unreachable,
        1 => {
            line(&part, a, b, if (upper) 3.2 else 3, tones);
            if (upper) {
                line(&part, a, own.at(0.4, 0), 4.4, cloth[level - 1]);
                own.put(&part, 0.52, 1.6, .wine);
                own.put(&part, 0.56, 1.8, .wine);
                own.put(&part, 0.4, -1.2, .wine);
            }
        },
        2 => {
            line(&part, a, b, if (upper) 3.6 else 3, tones);
            own.put(&part, 0.5, -1.6, .snow);
            own.put(&part, 0.5, 1.6, .snow);
            own.put(&part, 0.5, 0, .ink);
            own.put(&part, 0.5 + 1.2 / own.gap, -1.2, .snow);
            if (upper) {
                line(&part, a, own.at(0.36, 0), 4.4, cloth[level - 1]);
                own.put(&part, 0.4, 1.2, .wine);
                own.put(&part, 0.42, -1, .wine);
            }
        },
        3 => {
            line(&part, a, b, if (nth < 3) 3.6 else 3, tones);
            const steps = number.count_of(own.gap * 2) + 1;
            for (0..steps) |i| {
                const share = @as(f64, @floatFromInt(i)) / own.gap / 2;
                if (share > 0.42 and share < 0.52) continue;
                own.put(&part, share, -0.5, if (share < 0.8) .snow else .sky);
            }
            for (0..steps) |i| {
                const share = @as(f64, @floatFromInt(i)) / own.gap / 2;
                if (share > 0.2 and share < 0.9) own.put(&part, share, 1.1, .wine);
            }
            if (upper) {
                line(&part, a, own.at(0.3, 0), 4.8, cloth[level - 1]);
                own.put(&part, 0.36, 1.5, .wine);
                own.put(&part, 0.34, -1.4, .wine);
            }
        },
    }
    lay(out, &part);
}

fn torn_end(out: *ZombieShape, level: u2, root: [2]f64, next: [2]f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    const own: Along = .of(next, root);
    const reach = 2.4 + 0.5 * @as(f64, @floatFromInt(level));
    const to = [2]f64{ root[0] + own.unit[0] * reach, root[1] + own.unit[1] * reach };
    line(&part, root, to, if (level < 3) 3.4 else 3.8, torn[level - 1]);
    const end = [2]f64{
        root[0] + own.unit[0] * (reach + 0.6),
        root[1] + own.unit[1] * (reach + 0.6),
    };
    const bare: Color = if (level > 1) .sky else .peach;
    for ([_]f64{ -1.2, 0, 1 }, [_]Color{ .rust, .snow, bare }) |aside, color| {
        part.put_at(end[0] - own.unit[1] * aside, end[1] + own.unit[0] * aside, color);
    }
    lay(out, &part);
}

fn knob(out: *ZombieShape, level: u2, at: [2]f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    switch (level) {
        0 => unreachable,
        1 => disc(out, at, 1, skin[0]),
        2 => {
            disc(&part, at, 1.9, skin[1]);
            lay(out, &part);
            out.put(whole(at[0]) - 1, whole(at[1]), .snow);
            out.put(whole(at[0]) + 1, whole(at[1]), .snow);
        },
        3 => {
            disc(&part, at, 1.5, .{ .snow, .snow, .navy });
            lay(out, &part);
        },
    }
}

/// frames the spark runs down it, joint to joint; then from finger to finger
const runs_down = 7;

fn spark_px(out: *ZombieShape, seen: []const [2]f64, frames: u32) void {
    const bones: f64 = @floatFromInt(seen.len - 1);
    const place = @as(f64, @floatFromInt(frames)) / runs_down * bones;
    const nth: usize = @intFromFloat(place);
    const share = place - @floor(place);
    const x = number.mix(seen[nth][0], seen[nth + 1][0], share);
    const y = number.mix(seen[nth][1], seen[nth + 1][1], share);
    disc(out, .{ x, y }, 2.2, .{ .snow, .snow, .sky });
    const rays = [_][2]i32{
        .{ -3, -1 }, .{ 3, 1 }, .{ 1, -3 }, .{ -1, 3 }, .{ 2, -2 }, .{ -2, 2 },
    };
    for (rays) |ray| out.put(whole(x) + ray[0], whole(y) + ray[1], .snow);
}

const Tips = struct {
    room: [5][2]f64 = undefined,
    n: usize = 0,

    fn add(tips: *Tips, at: [2]f64) void {
        tips.room[tips.n] = at;
        tips.n += 1;
    }
};

fn from_left(_: void, a: [2]i32, b: [2]i32) bool {
    return if (a[0] == b[0]) a[1] < b[1] else a[0] < b[0];
}

// a cold thread jumps from finger to finger
fn arcs(out: *ZombieShape, tips: *const Tips, frame: u32) void {
    var room: [5][2]i32 = undefined;
    const ends = room[0..tips.n];
    for (ends, tips.room[0..tips.n]) |*end, tip| end.* = .{ whole(tip[0]), whole(tip[1]) };
    std.mem.sort([2]i32, ends, {}, from_left);
    for (ends[0 .. ends.len - 1], ends[1..]) |a, b| {
        const steps = @max(@abs(b[0] - a[0]), @abs(b[1] - a[1]), 1);
        for (0..steps + 1) |i| {
            const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
            const inside = i > 0 and i < steps;
            const shakes: f64 = if (inside)
                @as(f64, @floatFromInt((i * 7 + frame) % 3)) - 1
            else
                0;
            const x = number.mix(@floatFromInt(a[0]), @floatFromInt(b[0]), share);
            const y = number.mix(@floatFromInt(a[1]), @floatFromInt(b[1]), share);
            const bow = trig.sin(share * std.math.pi) * -3;
            out.put_at(x, y + bow + shakes, if ((i + frame) % 3 != 0) .snow else .sky);
        }
    }
}

fn his_fingers(out: *ZombieShape, root: [2]f64) void {
    var part: ZombieShape = undefined;
    part.clear();
    const x = whole(root[0]);
    const y = whole(root[1]);
    part.put(x - 1, y, .peach);
    part.put(x, y, .peach);
    part.put(x - 1, y + 1, .purple);
    part.put(x, y + 1, .peach);
    lay(out, &part);
}

/// half as wide, the palm
const palm_wide = [levels]f64{ 2.2, 2.6, 3 };
const palm_long = [levels]f64{ 3, 3.4, 4 };
/// how many bones a finger has
const finger_bones = [levels]usize{ 2, 3, 4 };

// from its back, at any angle, the fingers shut over what is before it; its lit side is up
fn hand(out: *ZombieShape, at: [2]f64, look: Look, tips: *Tips) void {
    const own: Hand = .{
        .level = look.level,
        .at = at,
        .degrees = look.hand.degrees,
        .cos = trig.cos(look.hand.degrees * deg),
        .sin = trig.sin(look.hand.degrees * deg),
    };
    const nth = look.level - 1;
    const wide = palm_wide[nth];
    const deep = palm_long[nth];
    const side: f64 = @floatFromInt(@backingInt(look.hand.side));
    const reach = loose_arm.hand_long[nth] - deep + 0.6;
    const shut = 1 - look.open;
    const thumb = reach * @as(f64, if (look.level < 3) 0.95 else 0.85);
    tips.add(own.finger(out, .{
        .base = .{ deep * 0.35, wide * side * 0.9 },
        .degrees = side * (62 - 20 * shut),
        .long = thumb,
        .curl = -side * (18 + 44 * shut),
        .thumb = true,
    }));
    const roots: []const f64 = switch (look.level) {
        0 => unreachable,
        1 => &.{ -1.8, 0, 1.8 },
        2 => &.{ -2.4, -0.8, 0.8, 2.4 },
        3 => &.{ -2.7, -0.9, 0.9, 2.7 },
    };
    const spread = ([levels]f64{ 24, 30, 34 })[nth];
    const curls = ([levels]f64{ 62, 46, 38 })[nth];
    const now = @as(f64, @floatFromInt(look.frame)) * 0.11;
    for (roots, 0..) |root, j| {
        const apart = root / roots[roots.len - 1];
        const stirs = look.alive * trig.sin(now + @as(f64, @floatFromInt(j)) * 1.3);
        const open = std.math.clamp(look.open + stirs, 0, 1.1);
        const bent = 1 - open;
        tips.add(own.finger(out, .{
            .base = .{ deep - 0.4, root * 0.9 },
            .degrees = apart * spread * open,
            .long = reach * (1 - 0.13 * @abs(apart - 0.2)) * (1 - 0.22 * bent),
            .curl = side * (bent * curls + 3 * apart),
        }));
    }
    own.palm(out);
}

const Hand = struct {
    level: u2,
    at: [2]f64,
    degrees: f64,
    cos: f64,
    sin: f64,

    const Finger = struct {
        base: [2]f64,
        degrees: f64,
        long: f64,
        /// degrees each bone of it is bent on
        curl: f64,
        thumb: bool = false,
    };

    fn finger(own: *const Hand, out: *ZombieShape, how: Finger) [2]f64 {
        var part: ZombieShape = undefined;
        part.clear();
        const n = finger_bones[own.level - 1];
        const bones = if (how.thumb) @max(2, n - 1) else n;
        const length = how.long / @as(f64, @floatFromInt(n));
        const base = how.base;
        var from = [2]f64{
            own.at[0] + own.cos * base[0] - own.sin * base[1],
            own.at[1] + own.sin * base[0] + own.cos * base[1],
        };
        var bent = how.degrees;
        for (0..bones) |nth| {
            const angle = (own.degrees + bent) * deg;
            const to = [2]f64{
                from[0] + trig.cos(angle) * length,
                from[1] + trig.sin(angle) * length,
            };
            const last = nth + 1 == bones;
            const gap = trig.hypot(to[0] - from[0], to[1] - from[1]);
            const steps = @max(1, number.count_of(gap * 2));
            for (0..steps + 1) |i| {
                const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
                const color: Color = switch (own.level) {
                    0 => unreachable,
                    1 => if (last and i == steps and !how.thumb) .purple else .peach,
                    2 => fleshy: {
                        if (!last) break :fleshy .sand;
                        break :fleshy if (i + 2 > steps) .ink else .orange;
                    },
                    3 => bony: {
                        if (!last) break :bony if (i == steps) .blue else .snow;
                        break :bony if (i + 3 > steps) .sky else .snow;
                    },
                };
                part.put_at(
                    number.mix(from[0], to[0], share),
                    number.mix(from[1], to[1], share),
                    color,
                );
            }
            from = to;
            bent += how.curl;
        }
        lay(out, &part);
        return from;
    }

    fn palm(own: *const Hand, out: *ZombieShape) void {
        var part: ZombieShape = undefined;
        part.clear();
        const wide = palm_wide[own.level - 1];
        const deep = palm_long[own.level - 1];
        const tones: [3]Color = if (own.level < 3) .{
            skin[own.level - 1][0],
            skin[own.level - 1][0],
            skin[own.level - 1][if (own.level == 1) 2 else 1],
        } else @splat(.ink);
        const reach = 9;
        var y: f64 = -reach;
        while (y <= reach) : (y += 1) {
            var x: f64 = -reach;
            while (x <= reach) : (x += 1) {
                const ahead = x * own.cos + y * own.sin;
                const aside = -x * own.sin + y * own.cos;
                const widens = 0.72 + 0.28 * @min(1, @max(0, ahead) / deep * 1.4);
                if (ahead < -1.4 or ahead > deep or @abs(aside) > wide * widens + 0.2) continue;
                const px = number.half_even(own.at[0]) + x;
                const py = number.half_even(own.at[1]) + y;
                const lit = (-y * 0.8 - x * 0.5) / wide;
                const dark: usize = if (lit > -0.7) 1 else 2;
                const tone = if (lit > 0.15) 0 else dark;
                const color = own.on_palm(px - own.at[0], py - own.at[1]) orelse tones[tone];
                part.put_at(px, py, color);
            }
        }
        lay(out, &part);
    }

    // a seam at the wrist; four bones on a dark back, ice between
    fn on_palm(own: *const Hand, x: f64, y: f64) ?Color {
        const ahead = x * own.cos + y * own.sin;
        const aside = -x * own.sin + y * own.cos;
        switch (own.level) {
            0 => unreachable,
            1 => return null,
            2 => return if (@abs(ahead - 0.2) < 0.5) .rust else null,
            3 => {
                if (@abs(number.past(aside + 3.6, 1.8) - 0.9) < 0.45 and ahead > 0.4) return .snow;
                return if (ahead > -0.6) .navy else .ink;
            },
        }
    }
};

// the hand on its fingers seen from the side: its back up, the knuckles high, the tips in the grass
fn fingers_down(
    out: *ZombieShape,
    level: u2,
    at: [2]f64,
    ground: f64,
    frame: u32,
    walk: Look.Walk,
    tips: *Tips,
) void {
    const long = loose_arm.hand_long[level - 1];
    const base = @min(ground, at[1] + long * 0.8);
    const spread = long * @as(f64, if (level < 3) 0.62 else 0.74);
    const way: f64 = if (walk.to_right) 1 else -1;
    const strides = @min(1, walk.step);
    for ([_]u8{ 4, 0, 3, 1, 2 }) |j| {
        const nth: f64 = @floatFromInt(j);
        const apart = (nth - 2) / 2;
        const phase = @as(f64, @floatFromInt(frame)) * 0.32 * walk.step + nth * 2.4;
        const lift = @max(0, trig.sin(phase)) * 2.6 * strides;
        const goes = trig.cos(phase) * 2.2 * strides * way;
        const nearer: f64 = if (j == 1 or j == 3) 1 else 0;
        const tip = [2]f64{ at[0] + apart * spread * 1.15 + goes, base + nearer - lift };
        const knuckle = [2]f64{
            at[0] + apart * spread * 0.8 + goes * 0.4,
            at[1] - long * 0.16 - (1 - @abs(apart)) * long * 0.1 - lift * 0.4 + @abs(apart) * 0.8,
        };
        var part: ZombieShape = undefined;
        part.clear();
        for ([_][2][2]f64{ .{ at, knuckle }, .{ knuckle, tip } }, 0..) |own, half| {
            const last = half == 1;
            const gap = trig.hypot(own[1][0] - own[0][0], own[1][1] - own[0][1]);
            const steps = @max(1, number.count_of(gap * 2));
            for (0..steps + 1) |i| {
                const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
                const color: Color = switch (level) {
                    0 => unreachable,
                    1 => if (last and i + 2 > steps) .purple else .peach,
                    2 => nailed: {
                        if (!last) break :nailed .sand;
                        const nail = @as(f64, @floatFromInt(i)) >
                            @as(f64, @floatFromInt(steps)) * 0.7;
                        break :nailed if (nail) .ink else .orange;
                    },
                    3 => bony: {
                        if (!last) break :bony .snow;
                        if (i == 0) break :bony .blue;
                        break :bony if (i + 3 > steps) .sky else .snow;
                    },
                };
                part.put_at(
                    number.mix(own[0][0], own[1][0], share),
                    number.mix(own[0][1], own[1][1], share),
                    color,
                );
            }
        }
        lay(out, &part);
        tips.add(tip);
    }
    var part: ZombieShape = undefined;
    part.clear();
    const back: [3]Color = switch (level) {
        0 => unreachable,
        1 => .{ .peach, .peach, .purple },
        2 => .{ .sand, .sand, .orange },
        3 => .{ .snow, .navy, .ink },
    };
    disc(&part, .{ at[0], at[1] - 0.5 }, ([levels]f64{ 2, 2.6, 3.2 })[level - 1], back);
    lay(out, &part);
}
