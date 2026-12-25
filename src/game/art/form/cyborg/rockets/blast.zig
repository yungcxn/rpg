//! what a rocket leaves where it ends: the star of fire, its smoke, plates of its hull, burnt grass

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");
const angles = @import("angles.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const Flare = struct {
    at: [2]f64,
    size: f64,
    // hot first
    ramp: []const Color,
    seed: usize,
    // the way it is blown, degrees, and how much of it goes there
    blown: f64 = -90,
    cone: f64 = 0.35,
    tongues: usize = 9,
};

const Tongue = struct { at: f64, wide: f64, far: f64 };
const most_tongues = 11;
pub const flare_frames = 9;

/// torn tongues out of one point, whole at once, then hollowed from the middle until only their
/// tips fly on; a dark edge all round keeps it off the grass and off its foe
pub fn flare(pen: anytype, scratch: *Scratch, how: Flare, age: usize) void {
    if (age > flare_frames) return;
    const k = float(age);
    const open = ([_]f64{ 0.8, 1.12, 1.2, 1.24, 1.26 })[@min(4, age)] + @max(0, k - 4) * 0.03;
    const eaten = if (age < 3) 0 else @min(1.3, (k - 1.8) * 0.17);
    const cool = @max(0, k - 0.6) * 0.42;
    const thin = 1 - @max(0, k - 3) * 0.1;
    var tongues: [most_tongues]Tongue = undefined;
    var longest: f64 = 0.62;
    const blown = std.math.degreesToRadians(how.blown);
    for (tongues[0..how.tongues], 0..) |*tongue, i| {
        const jitter = (noise(i, how.seed + 2) - 0.5) * 0.7;
        const at = blown + float(i) / float(how.tongues) * std.math.tau + jitter;
        const toward = 1 + how.cone * trig.cos(at - blown) * 0.9;
        const roll = noise(how.seed, i);
        tongue.* = .{
            .at = at,
            .wide = (0.34 + 0.24 * noise(how.seed + 4, i)) * thin,
            .far = (0.45 + 1.15 * roll * roll) * toward,
        };
        longest = @max(longest, 0.62 + tongue.far);
    }
    const last = float(how.ramp.len - 1);
    const reach = how.size * 3.4;
    const most = longest * how.size * open;
    const middle = [2]f64{ @round(how.at[0]), @round(how.at[1]) };
    const side: usize = @intFromFloat(@ceil(2 * reach) + 6);
    scratch.begin(.{ middle[0] - reach - 3, middle[1] - reach - 3 }, .{ side, side });
    var columns: [columns_most]f64 = undefined;
    const count = steps(&columns, reach);
    // nothing nearer than this is left of it
    const core = if (age < 3) 0 else eaten * 0.75 * 1.15 * how.size * 1.5;
    // colder than its last color it is gone
    const coldest = if (age > 3) last + 0.4 else std.math.inf(f64);
    const warms = 1.9 + k * 0.12;
    const sectors = sectors_of(tongues[0..how.tongues]);
    // its rays are eaten each at its own pace
    var holes: [23]f64 = undefined;
    for (&holes, 0..) |*hole, ray| {
        hole.* = eaten * (0.75 + 0.5 * noise(ray, how.seed + 8)) * 1.15;
    }
    for (columns[0..count]) |dy| {
        const down = if (dy > 0) dy * 1.5 else dy;
        if (@abs(down) > most) continue;
        const half = @sqrt(most * most - down * down) + 1;
        var x: usize = 0;
        while (x < count) : (x += angles.lanes) {
            if (columns[x + angles.lanes - 1] < -half) continue;
            if (columns[x] > half) break;
            const own_columns: *const [angles.lanes]f64 = columns[x..][0..angles.lanes];
            const dx: @Vector(angles.lanes, f64) = own_columns.*;
            const far = angles.length(dx, angles.all(down));
            const near = far * angles.all(1 / most);
            const past = @max(angles.all(0), far * angles.all(1 / how.size) - angles.all(1));
            // at an edge as far as can be it would be the hottest it can be here
            const hot = angles.all(cool) + near * near * angles.all(warms) + past * angles.all(0.5);
            const seen = (far <= angles.all(most)) & (far >= angles.all(core)) &
                (hot < angles.all(coldest));
            if (!@reduce(.Or, seen)) continue;
            const a = angles.angle(angles.all(down), dx);
            const edge = reached(&tongues, &sectors, a) * angles.all(how.size * open);
            const inside = seen & (far <= edge);
            if (!@reduce(.Or, inside)) continue;
            const part = far / edge;
            const heats: [angles.lanes]f64 = angles.all(cool) +
                part * part * angles.all(warms) + past * angles.all(0.5);
            const rays: [angles.lanes]f64 = a;
            const long: [angles.lanes]f64 = far;
            const burning: [angles.lanes]bool = inside;
            for (burning, heats, rays, long, own_columns) |burns, heat, at, d, across| {
                if (!burns) continue;
                if (heat >= coldest) continue;
                if (age >= 3) {
                    const ray: usize = @intFromFloat((at + 4) * 3.2);
                    if (d / (how.size * 1.5) < holes[ray]) continue;
                }
                const pick: usize = @intFromFloat(std.math.clamp(heat, 0, last));
                scratch.put(middle[0] + across, middle[1] + dy, how.ramp[pick]);
            }
        }
    }
    scratch.lay(pen, .wine, middle[1] + 2 * reach);
}

const columns_most = 96;

// each px from -reach to reach, whole lanes of them: how many
fn steps(out: *[columns_most]f64, reach: f64) usize {
    var n: usize = 0;
    var at = -reach;
    while (at <= reach) : (at += 1) {
        out[n] = at;
        n += 1;
    }
    while (n % angles.lanes != 0) : (n += 1) out[n] = out_of_reach;
    return n;
}

const out_of_reach = 1000;

// which tongues may be met in each part of a turn, a bit a tongue
const sector_count = 64;
const Sectors = [sector_count]u16;

const per_radian = @as(comptime_float, sector_count) / std.math.tau;

fn sectors_of(tongues: []const Tongue) Sectors {
    var out: Sectors = @splat(0);
    for (tongues, 0..) |tongue, i| {
        const from = (tongue.at - tongue.wide + std.math.tau) * per_radian;
        const to = (tongue.at + tongue.wide + std.math.tau) * per_radian;
        const first: usize = @intFromFloat(from - 1);
        for (first..@as(usize, @intFromFloat(to + 2))) |sector| {
            out[sector % sector_count] |= @as(u16, 1) << @intCast(i);
        }
    }
    return out;
}

// how far the tongues go at the angles `a`, 1 the star's size
fn reached(
    tongues: *const [most_tongues]Tongue,
    sectors: *const Sectors,
    a: @Vector(angles.lanes, f64),
) @Vector(angles.lanes, f64) {
    const turns = (a + angles.all(std.math.tau)) * angles.all(per_radian);
    var met: u16 = 0;
    inline for (0..angles.lanes) |lane| {
        const sector: u32 = @intFromFloat(turns[lane]);
        met |= sectors[sector % sector_count];
    }
    var long = angles.all(0.62);
    while (met != 0) : (met &= met - 1) {
        const tongue = tongues[@ctz(met)];
        const off = @abs(turned(a - angles.all(tongue.at)));
        const share = @max(angles.all(0), angles.all(1) - off * angles.all(1 / tongue.wide));
        const far = angles.all(0.62) + angles.all(tongue.far) * share * @sqrt(share);
        long = @max(long, far);
    }
    return long;
}

// an angle less than three half turns off brought to half a turn each way
fn turned(a: @Vector(angles.lanes, f64)) @Vector(angles.lanes, f64) {
    const turn = angles.all(std.math.tau);
    const under = @select(f64, a > angles.all(std.math.pi), a - turn, a);
    return @select(f64, under < angles.all(-std.math.pi), under + turn, under);
}

pub fn thorn(
    pen: anytype,
    at: [2]f64,
    a: f64,
    from: f64,
    to: f64,
    fat: f64,
    color: Color,
) void {
    const way = [2]f64{ trig.cos(a), trig.sin(a) };
    var d = from;
    while (d <= to) : (d += 0.5) {
        const part = (d - from) / @max(1, to - from);
        const rise = if (from > 0) @min(1, part * 4) else 1;
        const half = fat * (1 - part) * rise;
        var v = -half;
        while (v <= half) : (v += 0.5) {
            pen.put(at[0] + way[0] * d - way[1] * v, at[1] + way[1] * d + way[0] * v, color);
        }
    }
}

/// `x`, `y` on the grass; r px wide at once, gone after `life` frames
const Scorch = struct { x: f64, y: f64, r: f64, life: f64, seed: usize };

const ember_frames = 16;

/// burnt grass: a torn flat patch with tongues, eaten from its rim
pub fn scorch(on: anytype, how: Scorch, age: usize) void {
    const pen = cyborg_ink.in_light(on, &.{.orange});
    const k = float(age);
    if (k > how.life) return;
    const grown = how.r * @min(1, (k + 1) / 3);
    const kept = @min(1, 2 * (1 - k / how.life));
    var dy: f64 = -3;
    while (dy <= 4) : (dy += 1) {
        var dx = -how.r * 1.4;
        while (dx <= how.r * 1.4) : (dx += 1) {
            const y = how.y + 1 + dy;
            const lane: usize = @intFromFloat(@abs(dx) / 2 + if (dx < 0) @as(f64, 40) else 0);
            const torn = 0.75 + 0.5 * noise(lane, how.seed);
            const d = trig.hypot(dx / torn, dy * 2.8) / @max(1, grown);
            if (d > 1) continue;
            const px = @round(how.x) + dx;
            if (!pen.kept(px, y, kept * (1.5 - d))) continue;
            const cell: usize = @intFromFloat((dx + 60) * 11 + (dy + 5) * 131);
            const ember = age < ember_frames and noise(cell / 2, how.seed + age / 4) > 0.88;
            const burnt: Color = if (d < 0.55) .ink else .wine;
            pen.put(px, y, if (ember) .orange else burnt);
        }
    }
}

const dust_frames = 13;

/// dust pushed out flat to both sides: spikes first, then balls, the middle empty
pub fn dust(
    on: anytype,
    x: f64,
    y: f64,
    big: f64,
    age: usize,
    seed: usize,
    tones: [3]Color,
) void {
    const pen = cyborg_ink.in_light(on, &.{});
    if (age > dust_frames) return;
    const k = float(age);
    const far = 5 + 14 * big * ease.out(.cubic, k / dust_frames);
    for ([2]f64{ -1, 1 }) |side| {
        if (age < 3) for (0..3) |i| {
            const s = float(i);
            const a: f64 = if (side > 0) -0.2 - s * 0.32 else std.math.pi + 0.2 + s * 0.32;
            const from = [2]f64{ x + side * 3, y };
            const half = (1.5 - s * 0.3) * big;
            thorn(pen, from, a, 2, far + 5 - s * 3, half + 0.8, tones[2]);
            thorn(pen, from, a, 2, far + 3 - s * 3, half, tones[0]);
        } else for ([3]Color{ tones[2], tones[1], tones[0] }, 0..) |tone, pass| for (0..3) |i| {
            const s = float(i);
            const roll = noise(i, seed + @as(usize, if (side > 0) 7 else 0));
            const r = (2.5 - s * 0.7) * big * (1.1 - k / dust_frames) * (0.7 + 0.6 * roll);
            const px = x + side * (far - s * (2 + 2 * roll) * big);
            const py = y - r * 0.7 - roll * k * 0.22;
            const grown = ([3]f64{ 0.8, 0, -0.35 * r - 0.3 })[pass];
            if (r < 0.6 or r + grown < 0.4) continue;
            const up = float(pass) * 0.25;
            cyborg_ink.disc(pen, px - up, py - up, r + grown, tone, 1);
        };
    }
}

pub const dust_tones = [3]Color{ .peach, .rust, .wine };

const shard_rows = [_][]const []const u8{
    &.{ "kkk...", "kaakk.", ".kabbk", "..kkkk" },
    &.{ "..kk", ".kak", "kabk", "kbk.", "kk.." },
    &.{ "...kkk", ".kkabk", "kaabk.", "kkkk.." },
    &.{ "kkk.", "kaak", ".kbk", "..kk" },
};

const glows = [_][2]Color{
    .{ .sand, .orange }, .{ .orange, .red }, .{ .orange, .rust }, .{ .rust, .wine },
    .{ .wine, .ink },
};

const Plates = struct {
    // where it burst, and the grass under it
    at: [2]f64,
    ground: f64,
    level: usize,
    seed: usize,
    // the sides they fly off to by turns, or one alone; the share of its way a near one goes
    only: ?f64 = null,
    back: f64 = 1,
};

/// frames the last of them lies there
pub const plate_frames = 44;

/// torn corners of its hull, glowing: they spin off flat to both sides, bounce, lie in the grass
/// and cool
pub fn plates(pen: anytype, how: Plates, age: usize) void {
    if (age < 2) return;
    const count: usize = ([3]usize{ 2, 3, 3 })[how.level - 1];
    const k = float(age - 2);
    for (0..count) |i| {
        const roll = noise(i, how.seed + 20);
        const side: f64 = how.only orelse if ((i + how.seed) % 2 == 0) 1 else -1;
        const share: f64 = if (side < 0) how.back else 1;
        const out = side * share * (1.5 + 0.2 * float(how.level) + 0.9 * roll);
        const from = [2]f64{ how.at[0] + side * 11, how.at[1] + 2 };
        const up = 1.4 + 1.6 * noise(how.seed + 20, i);
        const fall = 0.3;
        const floor = how.ground + 1 + @round(roll * 3);
        const land = (up + @sqrt(up * up + 2 * fall * (floor - from[1]))) / fall;
        const leap = 6.0;
        const lain = k - land - leap;
        if (lain > 11) continue;
        const flown = @min(k, land);
        const x = from[0] + out * flown + out * 0.4 * std.math.clamp(k - land, 0, leap);
        const bounced = floor - 0.33 * @max(0, k - land) * @max(0, -lain);
        const y = if (k < land) from[1] - up * flown + fall * flown * flown / 2 else bounced;
        const step: usize = @intFromFloat(@min(k, land + leap) / 2);
        const tones = glows[@intFromFloat(@min(4, k / 6))];
        if (lain > 7) {
            cyborg_ink.line(pen, x - 1, y - 1, x + 1, y - 1, &.{tones[1]});
            continue;
        }
        // two loose embers behind it, never a tail
        if (k > 2 and k < land) for ([2]f64{ 2.6, 4.4 }, [2]Color{ .orange, .rust }) |late, tone| {
            const then = k - late;
            if (then < 0) continue;
            pen.put(from[0] + out * then, from[1] - up * then + fall * then * then / 2, tone);
        };
        plate(pen, shard_rows[(i + step) % shard_rows.len], .{ x, y - 2 }, tones);
        if (how.level == 3 and k >= land and k < land + 4) for ([2]f64{ -1, 1 }) |way| {
            const far = 2 + (k - land) * 1.4;
            const spark: Color = if (k < land + 2) .sand else .orange;
            cyborg_ink.line(
                pen,
                x + way * far,
                floor - far * 0.8,
                x + way * (far + 2),
                floor - far - 1,
                &.{spark},
            );
        };
    }
}

fn plate(pen: anytype, rows: []const []const u8, at: [2]f64, tones: [2]Color) void {
    const left = @round(at[0] - float(rows[0].len) / 2);
    const top = @round(at[1] - float(rows.len) / 2);
    for (rows, 0..) |row, j| for (row, 0..) |letter, i| {
        const color: Color = switch (letter) {
            'k' => .ink,
            'a' => tones[0],
            'b' => tones[1],
            else => continue,
        };
        pen.put(left + float(i), top + float(j), color);
    };
}
