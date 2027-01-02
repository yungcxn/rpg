//! the nerve as its mockup draws it: cords out of their points, what runs in them, torn strands

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const Filament = @import("Filament.zig");
const NerveCanvas = @import("NerveCanvas.zig");

const Color = palette.Color;

/// light that runs along it from him outward, or home
pub const Pulse = struct { at: f64, home: bool = false, size: f64 = 1 };
/// what he feeds it: thick near him, the thinner the more foes it has passed
pub const Lump = struct { at: f64, passed: u8 = 0 };

pub const Now = struct {
    level: u2,
    /// frames
    clock: u32,
    /// a free foe is in reach of its end
    next: bool = false,
    leaps: bool = false,
    /// 0 to 1: how torn it is, how dark while it is fed through
    fray: f64 = 0,
    dim: f64 = 0,
    pulses: []const Pulse = &.{},
    lumps: []const Lump = &.{},
};

pub const Kind = union(enum) {
    link,
    /// its free end
    tail,
    /// torn off: 0 fresh, 1 gone
    dead: f64,
};

/// frames two ends have to find each other
pub const join_frames = 20;
const thick = [_]f64{ 1.9, 2.9, 4.0 };
/// places on a cord at most, two a px: of a longer one the rest is not drawn
const most_places = 480;

const Heat = struct { hot: f64 = 0, wide: f64 = 0 };

fn heat_at(pulses: []const Pulse, d: f64) Heat {
    var out: Heat = .{};
    for (pulses) |pulse| {
        const behind = if (pulse.home) d - pulse.at else pulse.at - d;
        if (behind <= -4 or behind >= 20) continue;
        const own = if (behind < 5) 1.3 else 1.3 * (1 - (behind - 5) / 15);
        out.hot = @max(out.hot, own * @min(1, pulse.size));
        const swell = if (behind < 6) 1.8 else 0.8 * (1 - behind / 20);
        out.wide = @max(out.wide, pulse.size * swell);
    }
    return out;
}

const lump_wide = [_]f64{ 6.6, 4.4, 3.4, 2.4 };

fn lump_at(now: *const Now, d: f64, order: usize, wide: f64) Heat {
    var deep: f64 = 0;
    for (now.lumps) |lump| {
        const reach = 12.5 - 2 * whole(lump.passed);
        const off = @abs(d - lump.at);
        if (off < reach) deep = @max(deep, 1 - off / reach);
    }
    if (deep == 0) return .{};
    const most = lump_wide[@min(order, 3)] + 0.35 * whole(now.level) - wide;
    const share = @min(1, deep * 1.9);
    // to the power of three quarters
    const root = @sqrt(share);
    return .{ .hot = deep, .wide = @max(0, most) * root * @sqrt(root) * @min(1, d / 7) };
}

const Places = struct { at: [most_places]@Vector(3, f64) = undefined, n: usize = 0 };

// smooth through its points, a place every half px
fn curve(rope: *const Filament, out: *Places) void {
    const n = rope.n;
    out.n = 0;
    for (0..n - 1) |i| {
        const a = rope.p[i -| 1];
        const b = rope.p[i];
        const c = rope.p[i + 1];
        const d = rope.p[@min(i + 2, n - 1)];
        const steps: usize = @intFromFloat(@max(1, number.half_even(Filament.len(c - b) * 1.9)));
        const along = c - a;
        const bends = Filament.splat(2) * a - Filament.splat(5) * b + Filament.splat(4) * c - d;
        const turns = Filament.splat(3) * b - a - Filament.splat(3) * c + d;
        const each = 1 / whole(steps);
        for (0..steps) |step| {
            if (out.n == most_places) return;
            const t = whole(step) * each;
            const straight = Filament.splat(2) * b + along * Filament.splat(t);
            const squared = Filament.splat(t * t);
            const cubed = Filament.splat(t * t * t);
            out.at[out.n] = Filament.splat(0.5) * (straight + bends * squared + turns * cubed);
            out.n += 1;
        }
    }
    if (out.n == most_places) return;
    out.at[out.n] = rope.p[n - 1];
    out.n += 1;
}

const Strand = struct { px: NerveCanvas.Px, color: Color };
const most_strands = 64;
const strand = [_]Color{ .pink, .peach, .snow, .snow, .peach, .peach, .pink, .purple };

/// one cord drawn for a frame
const Stroke = struct {
    canvas: *NerveCanvas,
    now: *const Now,
    kind: Kind,
    rope_turn: u16,
    // the order its ground rows came in: of two at one px the later row lies above
    rank: [256]u8 = @splat(none),
    ranks: u8 = 0,

    const none = 0xff;

    fn put(self: *Stroke, x: f64, y: f64, ground: i32, color: Color) void {
        const px = self.place(x, y, ground);
        self.draw(px, color);
    }

    fn place(self: *Stroke, x: f64, y: f64, ground: i32) NerveCanvas.Px {
        const slot: u8 = @truncate(@as(u32, @bitCast(ground)));
        if (self.rank[slot] == none) {
            self.rank[slot] = self.ranks;
            self.ranks = @min(self.ranks + 1, none - 1);
        }
        return .{ .x = px_of(x), .y = px_of(y), .ground = ground, .turn = self.rope_turn << 8 |
            self.rank[slot] };
    }

    fn draw(self: *Stroke, px: NerveCanvas.Px, color: Color) void {
        switch (self.kind) {
            .link, .tail => {},
            // it is eaten
            .dead => |share| if (share > 0.55) {
                if (number.noise(px.x, px.y, 2) <= (share - 0.55) * 2.2) return;
            },
        }
        self.canvas.put(px, color);
    }
};

/// a cord, the `order`-th from him, its first px `from` px along the nerve: where it ends; `turn`:
/// of two cords the later one lies above
pub fn cord(
    canvas: *NerveCanvas,
    now: *const Now,
    rope: *const Filament,
    kind: Kind,
    order: usize,
    from: f64,
    turn: u8,
) f64 {
    const level = now.level;
    const t = whole(now.clock);
    var places: Places = undefined;
    places.n = 0;
    curve(rope, &places);
    const at = places.at[0..places.n];
    var stroke: Stroke = .{ .canvas = canvas, .now = now, .kind = kind, .rope_turn = turn };
    const wide = @max(1.2, thick[level - 1] * (1 - 0.12 * whole(@min(order, 4))));
    const is_dead = kind == .dead;
    // one end of it is free
    const is_tail = kind == .tail or is_dead;
    const sings = rope.tight > 0.55 and !is_tail;
    const shivers = if (sings) trig.sin(t * 2.6) * 1.7 * rope.tight else 0;
    const open = if (rope.gap == 0 or is_tail) 0 else opening(rope.gap, t);
    const fray = if (is_tail) 0 else now.fray * fray_by[@min(order, 3)];
    const last_place = whole(@max(1, at.len - 1));
    var strands: [most_strands]Strand = undefined;
    var strand_count: usize = 0;
    var d = from;
    var before = at[0];
    for (at, 0..) |place, i| {
        d += Filament.len(place - before);
        before = place;
        const back = at[i -| 3];
        const ahead = at[@min(at.len - 1, i + 3)];
        const along = [2]f64{ ahead[0] - back[0], (ahead[1] - ahead[2]) - (back[1] - back[2]) };
        const long = @sqrt(along[0] * along[0] + along[1] * along[1]);
        const per = 1 / if (long == 0) 1 else long;
        var across = [2]f64{ -along[1] * per, along[0] * per };
        if (across[1] + across[0] * 0.6 < 0) across = .{ -across[0], -across[1] };
        const share = whole(i) / last_place;
        var heat: Heat = if (is_dead) .{} else heat_at(now.pulses, d);
        const has_lumps = now.lumps.len > 0 and kind == .link;
        const lump: Heat = if (has_lumps) lump_at(now, d, order, wide) else .{};
        heat.wide = @max(heat.wide, lump.wide);
        var height = place[2];
        canvas.shades(px_of(place[0]), px_of(place[1]) + 1);
        if (open > 0) {
            // one fell between them: two ends that rear up and feel for each other
            const off = @abs(share - 0.5) - open / 2;
            if (off < 0) continue;
            const rears = @max(0, 1 - off / 0.3);
            height += 15 * number.power(1.6, rears) * @min(1, open / 0.2);
            if (off < 0.07) heat.hot = @max(heat.hot, 0.95);
        }
        const ground = px_of(place[1] + 0.3);
        var x = place[0];
        var y = place[1] - height;
        if (sings) {
            const sways = shivers * trig.sin(share * std.math.pi);
            x += across[0] * sways;
            y += across[1] * sways;
            const bright = (i + now.clock * 3) % 11 < 8;
            stroke.put(x, y, ground, if (bright) .snow else .pink);
            continue;
        }
        if (rope.glow > 0) heat.hot = @max(heat.hot, 1);
        const ring = d - 13 * @floor(d / 13);
        const knot = level == 2 and ring > 0 and ring < 5;
        var w = (if (is_tail) wide * (1 - 0.45 * share) else wide) + heat.wide;
        if (knot) w += 2.6;
        const beat = blk: {
            const runs = d * 0.06 - t * 0.11;
            break :blk runs - 3 * @floor(runs / 3);
        };
        const tone: Tone = .{
            .level = level,
            .dead = if (is_dead) kind.dead else null,
            .lump = lump.hot,
            .heat = heat.hot,
            .knot = knot,
            .beat = beat,
            .dark = now.dim > 0.5 and !is_dead and lump.hot <= 0.06 and heat.hot <= 0.2 and !knot,
        };
        const over_w = 1 / @max(0.6, w);
        var q = -w / 2;
        while (q <= w / 2) : (q += 0.5) {
            const color = tone.at((q + w / 2) * over_w);
            stroke.put(x + across[0] * q, y + across[1] * q, ground, color);
        }
        // hairs of the nerve stand off it and feel
        if (level == 3 and !is_dead and i % 17 == 9 and w < 9) {
            const side: f64 = if (i / 17 % 2 == 1) 1 else -1;
            var way = turned(.{ across[0] * side, across[1] * side }, 0.5 *
                trig.sin(t * 0.16 + whole(i)));
            var hx = x + way[0] * wide / 2;
            var hy = y + way[1] * wide / 2;
            const hot = [_]Color{ .pink, .snow, .snow, .snow };
            const cool = [_]Color{ .navy, .blue, .pink, .snow };
            for (if (heat.hot < 0.5) cool else hot) |color| {
                hx += way[0];
                hy += way[1];
                way = turned(way, 0.25 * side);
                stroke.put(hx, hy, ground, color);
            }
        }
        // torn strands: what the feeding cost the nerve
        if (now.fray <= 0.02 or fray == 0 or i % 8 != 3 or d <= 6) continue;
        const bit: i32 = @divFloor(@as(i32, @intFromFloat(d)), 4);
        if (number.noise(bit, @intCast(order), 71) >= fray) continue;
        const side: f64 = if (number.noise(bit, @intCast(order), 5) > 0.4) 1 else -1;
        const leans = 0.5 * (number.noise(bit, 3, 0) - 0.5) + 0.25 * trig.sin(t * 0.2 + whole(i));
        var way = turned(.{ across[0] * side, across[1] * side }, leans);
        var sx = x + way[0] * w / 2;
        var sy = y + way[1] * w / 2;
        const curls = (0.35 + 0.3 * number.noise(bit, 9, 0)) * @as(f64, if (i % 16 < 8) 1 else -1);
        for (strand[0 .. 5 + @as(usize, level)], 0..) |color, k| {
            sx += way[0];
            sy += way[1];
            if (k > 1) way = turned(way, curls);
            if (strand_count == most_strands) break;
            const px = stroke.place(sx, sy, ground);
            strands[strand_count] = .{ .px = px, .color = color };
            strand_count += 1;
        }
    }
    for (strands[0..strand_count]) |own| stroke.draw(own.px, own.color);
    if (is_tail) fingers(&stroke, at, now);
    return d;
}
const fray_by = [_]f64{ 1, 0.5, 0.28, 0.14 };

// how wide two ends stand apart, a share of the cord
fn opening(gap: u8, t: f64) f64 {
    const left = whole(gap);
    const shuts = number.power(0.6, left / 9);
    return (0.44 + 0.05 * trig.sin(t * 0.5)) * @min(1, (join_frames - left + 1) / 3) * shuts;
}

// its end: three soft ones that open toward who is next
fn fingers(stroke: *Stroke, at: []const @Vector(3, f64), now: *const Now) void {
    const is_dead = stroke.kind == .dead;
    const end = at[at.len - 1];
    const back = at[if (at.len > 5) at.len - 5 else 0];
    const along = [2]f64{ end[0] - back[0], (end[1] - end[2]) - (back[1] - back[2]) };
    const long = @sqrt(along[0] * along[0] + along[1] * along[1]);
    const way: [2]f64 = if (long == 0) .{ 1, 0 } else .{ along[0] / long, along[1] / long };
    const feels = now.next and !is_dead;
    const opens = if (feels) 0.55 + 0.2 * trig.sin(whole(now.clock) * 0.3) else 0;
    const spread = if (now.leaps) 0.15 else 0.35 + opens;
    const ground = px_of(end[1] + 0.3);
    const soft = [_]Color{ .navy, .purple, .pink, .snow, .snow, .snow };
    for ([_]f64{ -1, 0, 1 }) |side| {
        var goes = turned(way, side * spread * 1.2);
        var x = end[0];
        var y = end[1] - end[2];
        for (0..@as(usize, 3) + now.level - @intFromBool(side == 0)) |k| {
            x += goes[0];
            y += goes[1];
            goes = turned(goes, -side * 0.3);
            const tone = @min(5, if (k > 0) k + 3 - now.level else 0);
            stroke.put(x, y, ground, if (is_dead) .navy else soft[tone]);
        }
    }
}

const Tone = struct {
    level: u2,
    dead: ?f64,
    lump: f64,
    heat: f64,
    knot: bool,
    beat: f64,
    dark: bool,

    // `v` 0 to 1 across it, from its lit side on
    inline fn at(self: *const Tone, v: f64) Color {
        if (self.dead) |share| {
            const third: usize = @min(2, @as(usize, @intFromFloat(v * 3)));
            const fresh = [_]Color{ .blue, .navy, .wine };
            const gone = [_]Color{ .navy, .navy, .ink };
            return if (share < 0.5) fresh[third] else gone[third];
        }
        if (self.lump > 0.06) {
            const m = self.lump * 1.5 + 0.42 - @abs(v - 0.38) * 1.1;
            if (m > 0.6) return .snow;
            if (m > 0.38) return .peach;
            return if (m > 0.16) .pink else .purple;
        }
        if (self.heat > 0.85) return if (v > 0.12 and v < 0.85) .snow else .pink;
        if (self.heat > 0.45) {
            if (v > 0.3 and v < 0.6) return .snow;
            return if (v < 0.75) .pink else .purple;
        }
        if (self.heat > 0.2) return if (v > 0.2 and v < 0.7) .pink else .purple;
        const cool = self.cold(v);
        return if (self.dark) darker(cool) else cool;
    }

    inline fn cold(self: *const Tone, v: f64) Color {
        const beat = self.beat;
        switch (self.level) {
            0 => unreachable,
            1 => {
                if (v < 0.4) return .blue;
                return if (beat < 0.5 and v < 0.8) .pink else .navy;
            },
            2 => {
                if (self.knot) {
                    if (v < 0.28) return .blue;
                    if (v > 0.35 and v < 0.66) return .pink;
                    return if (v < 0.75) .purple else .navy;
                }
                if (v < 0.36) return .blue;
                return if (v < 0.6 and beat < 1.4) .purple else .navy;
            },
            3 => {
                if (v < 0.16) return .sky;
                if (v < 0.32) return .blue;
                if (v < 0.62) {
                    if (beat < 0.5) return .snow;
                    return if (beat < 1.9) .pink else .purple;
                }
                return if (v < 0.74 and beat < 1) .purple else .navy;
            },
        }
    }
};

fn darker(color: Color) Color {
    return switch (color) {
        .sky => .blue,
        .snow => .pink,
        .pink => .purple,
        .blue => .navy,
        .purple => .wine,
        .navy, .ink, .wine, .red, .rust, .green => color,
        .orange, .lime, .sand, .peach, .clear => color,
    };
}

/// its last shape once more, thinner and torn: `age` 0 to 3 frames
pub fn ghost(canvas: *NerveCanvas, rope: *const Filament, age: u32, him: [2]f64) void {
    var places: Places = undefined;
    places.n = 0;
    curve(rope, &places);
    const tones = [_]Color{ .pink, .pink, .purple, .navy };
    const gone = whole(age);
    for (places.at[0..places.n], 0..) |place, i| {
        const y = place[1] - place[2];
        const share = whole(i) / whole(places.n);
        if (share <= 0.3) continue;
        if (number.soft_noise_at(place[0], y, age) >= 0.25 + 0.9 * share - 0.16 * gone) continue;
        const row: f64 = @floatFromInt(px_of(y));
        const column: f64 = @floatFromInt(px_of(place[0]));
        // never over his face
        if (@abs(column - him[0]) <= 9 and row <= him[1] - 14 and row >= him[1] - 28) continue;
        canvas.put(.{
            .x = px_of(place[0]),
            .y = px_of(y),
            .ground = px_of(him[1]) - 1,
            .turn = std.math.maxInt(u16),
        }, tones[age]);
    }
}

fn turned(way: [2]f64, angle: f64) [2]f64 {
    const c = trig.cos(angle);
    const s = trig.sin(angle);
    return .{ way[0] * c - way[1] * s, way[0] * s + way[1] * c };
}

fn px_of(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

fn whole(value: anytype) f64 {
    return @floatFromInt(value);
}
