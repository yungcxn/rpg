//! what the three changes share: the man, him without the arm, the arm by itself, steam, his lens

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");

const Cast = kit.Cast;
const Color = palette.Color;
const float = kit.float;
const ground = kit.ground;

/// where he stands in every strip
pub const middle = 80;
/// the change in starts, he is the cyborg, the change back starts, he is the man again
pub const in = 10;
pub const changed = 46;
pub const back = 78;
pub const undone = 102;

pub const Beat = struct { at: usize, frame: u8 };

/// the frame of the last beat that has begun
pub fn frame_at(beats: []const Beat, t: usize) u8 {
    var frame = beats[0].frame;
    for (beats) |beat| if (t >= beat.at) {
        frame = beat.frame;
    };
    return frame;
}

pub fn breath(t: usize) u8 {
    return @intCast(t / 12 % 2);
}

pub fn man(frame: u8) kit.Pose {
    return at("man", frame);
}

pub fn at(move: []const u8, frame: u8) kit.Pose {
    return .{ .move = move, .frame = frame, .x = middle, .key = 0, .age = 0 };
}

/// the change's last pose, then his idle
pub fn settled(move: []const u8, frame: u8, t: usize) kit.Pose {
    return if (t < changed) at(move, frame) else at("idle", breath(t));
}

pub fn idle(c: Canvas, cast: Cast, t: usize) void {
    cyborg_ideas.body(c, cast, at("idle", breath(t)), null);
}

/// the px of a pose where `shown` holds, moved by `off`
pub fn figure(
    c: Canvas,
    cast: Cast,
    pose: kit.Pose,
    off: [2]f64,
    context: anytype,
    comptime look: fn (@TypeOf(context), x: f64, y: f64, color: Color) ?Color,
) void {
    const rig = cast.rig(pose.move);
    const left = pose.x - rig.spec.center;
    const top = ground - rig.spec.ground;
    for (rig.frames[pose.frame], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const x = left + float(i);
        const y = top + float(j);
        const own: Color = @fromBackingInt(@as(u4, @intCast(index)));
        const color = look(context, x, y, own) orelse continue;
        const down = y + @round(off[1]);
        if (down <= ground + 1) c.put(x + @round(off[0]), down, color);
    };
}

pub fn whole(c: Canvas, cast: Cast, pose: kit.Pose, off: [2]f64) void {
    figure(c, cast, pose, off, {}, plain);
}

fn plain(_: void, _: f64, _: f64, color: Color) ?Color {
    return color;
}

pub fn shade(c: Canvas, half: f64) void {
    form_fx.shade(c, middle, ground + 1, half);
}

/// how bright a color of the arm is, 0 its darkest
fn step_of(color: Color) usize {
    return switch (color) {
        .clear, .ink, .wine, .navy => 0,
        .purple, .blue, .rust, .red, .green => 1,
        .pink, .sky, .orange, .lime => 2,
        .sand, .peach, .snow => 3,
    };
}

/// the arm's heat, cold to white: its four tones dark to light
const heats = [_][4]Color{
    .{ .wine, .purple, .purple, .pink },
    .{ .wine, .red, .red, .orange },
    .{ .red, .orange, .orange, .sand },
    .{ .orange, .sand, .sand, .snow },
    .{ .sand, .snow, .snow, .snow },
};

/// the arm at a heat of 0 (cold, its own colors) to 5, its far end `lag` cooler than its shoulder
pub const Heat = struct {
    heat: f64,
    lag: f64 = 0,
    shoulder: [2]f64 = .{ 0, 0 },

    pub fn look(how: Heat, x: f64, y: f64, color: Color) ?Color {
        const far = std.math.hypot(x - how.shoulder[0], y - how.shoulder[1]) / 12;
        const now = how.heat - how.lag * (1 - @min(1, far)) + 0.4 * (cell(x, y) - 0.5);
        if (now < 0.5) return color;
        const tones = heats[@min(heats.len - 1, @as(usize, @intFromFloat(now - 0.5)))];
        if (color == .ink) return if (now > 3.5) .orange else .ink;
        return tones[step_of(color)];
    }
};

fn cell(x: f64, y: f64) f64 {
    return kit.noise(@intFromFloat(@max(0, x) / 2), @intFromFloat(@max(0, y) / 2));
}

/// the arm from its shoulder on, 0 nothing to 1 the whole of it, its open rim lit
pub const Grown = struct {
    part: f64,
    shoulder: [2]f64,
    rim: ?Color = null,

    pub fn look(how: Grown, x: f64, y: f64, color: Color) ?Color {
        const far = std.math.hypot(x - how.shoulder[0], y - how.shoulder[1]) / reach;
        if (far > how.part) return null;
        if (how.rim) |rim| if (far > how.part - 0.12 and how.part < 1) return rim;
        return color;
    }
};
const reach = 12.5;

/// one of two bodies along a slanted seam that crosses him from the front, 0 to 1
pub const Seam = struct {
    part: f64,
    inside: bool,
    light: Color = .snow,

    pub fn look(how: Seam, x: f64, y: f64, color: Color) ?Color {
        const across = (middle + 12 - x + (y - ground) * 0.35 + 8) / 34;
        if (how.inside != (across < how.part)) return null;
        const lit = across > how.part - 0.07 and y > ground - 13 and color != .ink;
        return if (how.inside and lit) how.light else color;
    }
};

pub fn shoulder(cast: Cast, pose: kit.Pose) [2]f64 {
    return cast.mark("paul", pose);
}

pub fn fist(cast: Cast, pose: kit.Pose) [2]f64 {
    return cast.mark("fist", pose);
}

/// where the lens sits: the foremost red px of the drawn head
fn lens(cast: Cast, pose: kit.Pose) [2]f64 {
    const rig = cast.rig(pose.move);
    const neck = cast.mark("neck", pose)[1];
    var best: [2]f64 = .{ 0, 0 };
    for (rig.frames[pose.frame], 0..) |row, j| for (row, 0..) |index, i| {
        if (index != @backingInt(Color.red)) continue;
        const x = pose.x - rig.spec.center + float(i);
        const y = ground - rig.spec.ground + float(j);
        if (y < neck - 1 and x > best[0]) best = .{ x, y };
    };
    return best;
}

/// the lens boots: a short red flare, a long one, then it stays lit
pub fn boot(c: Canvas, cast: Cast, pose: kit.Pose, age: usize) void {
    const p = lens(cast, pose);
    const lit = switch (age) {
        0, 3, 4, 7, 8, 9 => true,
        else => false,
    };
    if (!lit) return;
    const wide: f64 = if (age >= 7) 5 - float(age - 7) else 2;
    // a lying cross of red light with a white heart
    form_fx.star(c, p[0], p[1], wide, @min(2, wide * 0.6), &.{ .snow, .red, .red });
    c.put(p[0], p[1], .snow);
}

pub const Steam = struct {
    n: usize = 5,
    aim: f64 = -90,
    fan: f64 = 30,
    size: f64 = 2.6,
    life: f64 = 14,
};

/// white clouds out of a joint: they shoot out, slow, rise, thin to nothing
pub fn steam(c: Canvas, from: [2]f64, age: usize, seed: usize, how: Steam) void {
    for (0..how.n) |k| {
        const late = k / 2;
        if (age < late) continue;
        const u = float(age - late) / (how.life * (0.7 + 0.5 * kit.noise(k + seed, 6)));
        if (u >= 1) continue;
        const aim = how.aim + (kit.noise(k * 3 + seed, 2) - 0.5) * 2 * how.fan;
        const far = (5 + 7 * kit.noise(k * 5 + seed, 8)) * ease.out(.cubic, u);
        const p = kit.polar(from, aim, far);
        const r = how.size * (0.55 + 0.75 * @sin(u * std.math.pi));
        const keep = if (u < 0.55) 1 else 1 - (u - 0.55) * 1.9;
        c.disc(p[0], p[1] - u * u * 7 + 1, r, .sky, keep);
        c.disc(p[0] - 0.5, p[1] - u * u * 7, r * 0.75, .snow, keep);
    }
}

/// him shaken a px to the side on the first frames after a blow
pub fn jolt(t: usize, blows: []const usize) f64 {
    for (blows) |blow| if (kit.since(t, blow)) |age| {
        if (age == 0) return -1;
        if (age == 1) return 1;
    };
    return 0;
}

pub const Roll = struct { wide: f64 = 30, tall: f64 = 6, life: f64 = 15, seed: usize = 0 };

/// dust driven along the ground to both sides, one low cloud each: its head tall and lumpy, its
/// tail let go, then torn open
pub fn roll(c: Canvas, x: f64, age: usize, how: Roll) void {
    const u = float(age + 1) / how.life;
    if (u >= 1) return;
    const front = how.wide * ease.out(.cubic, u);
    const tail = front * @max(0, u - 0.15) * 0.9;
    for ([_]f64{ -1, 1 }, 0..) |side, half| {
        var far = tail;
        while (far <= front) : (far += 1) {
            const v = (far - tail) / @max(1, front - tail);
            const head = if (v > 0.8) @sqrt((1 - v) / 0.2) else 1;
            const lump = @sin(far * 0.8 + float(how.seed + half * 3)) + @sin(far * 0.37) * 0.8;
            const high = (how.tall * (0.3 + 0.7 * v) + lump) * head * (1 - 0.4 * u);
            var up: f64 = 0;
            while (up <= high) : (up += 1) {
                const column: usize = @intFromFloat(far / 2);
                const row: usize = @intFromFloat(up / 2);
                if (kit.noise(column + how.seed * 7 + half * 40, row) < (u - 0.35) * 1.6) continue;
                const light = up / @max(1, high);
                const low: Color = if (light > 0.3) .sand else .rust;
                c.put(x + side * far, ground + 1 - up, if (light > 0.78) .peach else low);
            }
        }
    }
}
