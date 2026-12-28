//! glass on a foe: the wall round its shape, the slab on a big one's front, the wall in pieces

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const pipe_glass = @import("glass.zig");
const pipe_gilding = @import("gilding.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// a foe's own px, 0 where it has none: `px` lies on the world at `corner`
pub const Shell = struct {
    px: []const u8,
    w: usize,
    h: usize,
    corner: [2]usize = .{ 0, 0 },

    fn drawn(shell: Shell, x: usize, y: usize) bool {
        return shell.px[y * shell.w + x] != 0;
    }
};

/// where it stands: its middle, the ground, how high over it; the way it looks
pub const Stand = struct { x: f64, ground: f64, lift: f64 = 0, flip: bool = false };
pub const Glaze = struct { layers: f64, heat: f64, cracked: f64 = 0 };

// px the wall loses with each row under the ground's line
const closes_in = 0.7;
// rows it may lie on the grass under its foe's own cell
const under_px = 4;

/// a foe under glass: a wall round its shape, thicker a layer, light caught along the back
pub fn coated(pen: anytype, shell: Shell, stand: Stand, level: usize, coat: Glaze) void {
    const ramp = pipe_glass.ramp_of(coat.heat);
    const veins = pipe_gilding.threads(level, coat.heat);
    const most = shell.corner[1] + shell.h + under_px;
    const top: usize = @intFromFloat(@max(0, stand.ground - 27 - stand.lift));
    const x0 = @max(shell.corner[0], @as(usize, @intFromFloat(@max(0, stand.x - 22))));
    const facing: f64 = if (stand.flip) -1 else 1;
    for (@max(shell.corner[1], top)..@min(most, top + 31)) |y| {
        for (x0..@min(shell.corner[0] + shell.w, x0 + 45)) |x| {
            const column = x - shell.corner[0];
            const row = y - shell.corner[1];
            const inside = if (row < shell.h) shell.px[row * shell.w + column] else 0;
            const at = [2]f64{ float(x), float(y) };
            const back = back_light(.{
                (at[0] - stand.x) * facing,
                at[1] - stand.ground + stand.lift,
            });
            if (inside != 0) {
                const lit = back and coat.heat < 0.55;
                const shown: Color = @fromBackingInt(@as(u4, @intCast(inside)));
                const wet = shown != .ink and shown != .snow and shown != .navy and
                    pen.kept(at[0], at[1], 0.2 + 0.16 * coat.layers);
                if (lit) {
                    pen.put(at[0], at[1], ramp[0]);
                } else if (coat.heat <= 0.15) {
                    pen.put(at[0], at[1], palette.cold[inside]);
                } else pen.put(at[0], at[1], if (wet) ramp[2] else shown);
                continue;
            }
            const low_down: f64 = if (at[1] > stand.ground - 6) 0.6 else 0;
            const thick = 0.6 + coat.layers + 0.9 * cyborg_ink.noise(x / 3, 5) + low_down;
            if (at[1] <= stand.ground and dripping(shell, column, row, x, coat.layers)) {
                pen.put(at[0], at[1], ramp[if (x % 2 == 0) 1 else 2]);
                continue;
            }
            // on the grass it closes in under the feet, round as above
            const wall_px = thick - closes_in * @max(0, at[1] - stand.ground);
            if (wall_px <= 0) continue;
            const near = nearest(shell, column, row, wall_px) orelse continue;
            const low = near.dx + near.dy < 0;
            // its lowest row has none under it to be the rim
            const hem = at[1] >= stand.ground and near.dy < 0;
            const rim_px: f64 = if (hem) 1 + closes_in else 0.9;
            const brim = near.far > wall_px - rim_px;
            const above: usize = if (near.dy > 0.5) 0 else 1;
            const wall: usize = if (low) 2 else above;
            const vein = (x * 2 + y * 3) / 7 % 4;
            const gilt = brim and coat.heat <= 0.55 and vein < veins.len;
            pen.put(at[0], at[1], if (gilt) veins[vein] else ramp[if (brim) 3 else wall]);
        }
    }
    if (coat.cracked > 0) {
        const from = [2]f64{ stand.x - 13, stand.ground - 9 - stand.lift };
        pipe_glass.cracks(pen, from, coat.cracked, 24, 3, stand.ground);
    }
}

// one bent light along the round of the back, broken once
fn back_light(at: [2]f64) bool {
    const p = [2]f64{ (at[0] + 2) / 10, (at[1] + 5) / 9.5 };
    const far = trig.hypot(p[0], p[1]);
    if (far < 0.62 or far > 0.8) return false;
    const degrees = std.math.radiansToDegrees(trig.atan2(p[1], p[0]));
    return degrees > -160 and degrees < -88 or degrees > -74 and degrees < -58;
}

// the glass runs down and stands off the rim in drops
fn dripping(shell: Shell, column: usize, row: usize, x: usize, layers: f64) bool {
    if (x % 5 > 1) return false;
    const long: usize = @intFromFloat(@round((1 + layers) * (0.6 + cyborg_ink.noise(x / 5, 3))));
    for (1..long + 1) |up| if (shell.drawn(column, row -| up)) return true;
    return false;
}

const Near = struct { far: f64, dx: f64, dy: f64 };

fn nearest(shell: Shell, x: usize, y: usize, within: f64) ?Near {
    var best: ?Near = null;
    const span: usize = @intFromFloat(@ceil(within));
    for (@min(shell.h, y -| span)..@min(shell.h, y + span + 1)) |j| {
        for (x -| span..@min(shell.w, x + span + 1)) |i| {
            if (!shell.drawn(i, j)) continue;
            const dx = float(i) - float(x);
            const dy = float(j) - float(y);
            const far = trig.hypot(dx, dy);
            if (far > within or (best != null and best.?.far <= far)) continue;
            best = .{ .far = far, .dx = dx, .dy = dy };
        }
    }
    return best;
}

const sector_span = 40;
/// frames the wall takes to fly off
pub const husk_frames = 6;
const Piece = struct { at: [2]f64, sector: u8, rim: bool };

/// the coat springs off what it held: the wall in pieces, the foe seen between them
pub fn husk(
    layer: anytype,
    pen: anytype,
    shell: Shell,
    stand: Stand,
    level: usize,
    burst: struct { layers: f64, age: usize },
) void {
    const age = burst.age;
    if (age >= husk_frames) return;
    const heart = [2]f64{ stand.x, stand.ground - 8 - stand.lift };
    var wall: [1200]Piece = undefined;
    var n: usize = 0;
    const thick = 1.6 + burst.layers;
    const x0 = @max(shell.corner[0], @as(usize, @intFromFloat(@max(0, stand.x - 22))));
    const top: usize = @intFromFloat(@max(0, heart[1] - 19));
    const gap = 0.05 + 0.05 * float(age);
    for (@max(shell.corner[1], top)..@min(shell.corner[1] + shell.h, top + 32)) |y| {
        for (x0..@min(shell.corner[0] + shell.w, x0 + 45)) |x| {
            const column = x - shell.corner[0];
            const row = y - shell.corner[1];
            if (shell.drawn(column, row) or n == wall.len) continue;
            const near = nearest(shell, column, row, thick) orelse continue;
            const at = [2]f64{ float(x), float(y) };
            const angle = trig.atan2(at[1] - heart[1], at[0] - heart[0]);
            const degrees = std.math.radiansToDegrees(angle);
            const around = if (degrees < 0) degrees + 360 else degrees;
            const turn = around / sector_span;
            if (turn - @floor(turn) < gap) continue;
            wall[n] = .{ .at = at, .sector = @intFromFloat(turn), .rim = near.far > thick - 1.2 };
            n += 1;
        }
    }
    const veins = pipe_gilding.threads(level, 0);
    for (wall[0..n]) |piece| {
        if (age > 3 and piece.sector % 2 == age % 2) continue;
        const far = (1.5 + 2.4 * float(age)) * (0.7 + 0.6 * cyborg_ink.noise(piece.sector, 9));
        const out = cyborg_ink.polar(.{ 0, 0 }, (float(piece.sector) + 0.5) * sector_span, far);
        const own = switch (veins.len) {
            0 => .sky,
            1 => veins[0],
            else => veins[piece.sector & 1],
        };
        const tone: Color = if (piece.sector % 3 == 0 or age == 0) .snow else own;
        const color: Color = if (piece.rim) tone else .blue;
        layer.put(@round(piece.at[0] + out[0]), @round(piece.at[1] + out[1]), color);
    }
    layer.lay(pen, .navy, stand.ground + 2);
}

// a big one's front from under its horn down to its feet, over the ground
pub const plate_top = 18;
const plate_rows = 17;
const seam_from = 38;
pub const Front = [plate_rows]?f64;

/// the glass set where it hit: a slab on its front, thick in the middle, running down in drops
pub fn slab(
    layer: anytype,
    pen: anytype,
    front: Front,
    ground: f64,
    level: usize,
    coat: Glaze,
) void {
    const ramp = pipe_glass.ramp_of(coat.heat);
    const veins = pipe_gilding.threads(level, coat.heat);
    var edge: f64 = front[plate_rows / 2] orelse return;
    for (front) |side| if (side) |x| {
        edge = @min(edge, x);
    };
    for (0..plate_rows) |row| {
        const across = float(row) / (plate_rows - 1) * 2 - 1;
        const bulge = @sqrt(@max(0, 1 - across * across));
        const thick = (2.2 + 2.4 * coat.layers) * bulge + cyborg_ink.noise(row / 3, 7);
        const y = ground - plate_top + float(row);
        const back = edge + 6 - 2 * across * across;
        var x = back - thick - 3;
        while (x < back) : (x += 1) {
            const into = x - (back - thick - 3);
            const deep: usize = if (into < thick * 0.7 + 1) 1 else 2;
            const wall = if (into < 2) 0 else deep;
            layer.put(x, y, ramp[wall]);
            const slant = float(seam_from + row) * 1.6 + x;
            const seam = slant - 9 * @floor(slant / 9);
            if (veins.len > 0 and seam < 1.3 and into > 1) layer.put(x, y, veins[0]);
        }
    }
    for ([2]f64{ 1, 5 }, 0..) |off, k| {
        const long = 2 + coat.layers * (1 + float(k));
        const top = [2]f64{ edge + off, ground - plate_top + plate_rows - 2 };
        const tones = [2]Color{ ramp[1], ramp[2] };
        cyborg_ink.bar(layer, top, .{ top[0], top[1] + long }, 2, 1.4, &tones);
    }
    layer.lay(pen, ramp[3], ground + 1);
    if (coat.cracked <= 0) return;
    pipe_glass.cracks(pen, .{ edge - 3, ground - 13 }, coat.cracked, 16, 3, ground);
}

test "coat: under a foe that fills its cell the glass closes in round, its rim all the way" {
    const t = @import("std").testing;
    const cell_px = 32;
    const Glass = struct {
        rows: [cell_px + 8]struct { n: usize = 0, rim: usize = 0 } = @splat(.{}),
        pub fn put(glass: *@This(), _: f64, y: f64, color: Color) void {
            const row = &glass.rows[@intFromFloat(y)];
            row.n += 1;
            row.rim += @intFromBool(color == pipe_glass.ramp_of(1)[3]);
        }
        pub fn kept(_: *@This(), _: f64, _: f64, _: f64) bool {
            return false;
        }
    };
    var px: [cell_px * cell_px]u8 = @splat(0);
    for (16..cell_px) |y| @memset(px[y * cell_px + 8 ..][0..16], 1);
    const shell: Shell = .{ .px = &px, .w = cell_px, .h = cell_px };
    for (1..4) |layers| {
        var glass: Glass = .{};
        const how: Glaze = .{ .layers = @floatFromInt(layers), .heat = 1 };
        coated(&glass, shell, .{ .x = 16, .ground = cell_px - 1 }, 1, how);
        var last: usize = glass.rows.len - 1;
        while (glass.rows[last].n == 0) last -= 1;
        try t.expect(last >= cell_px and last < cell_px + under_px);
        try t.expectEqual(glass.rows[last].n, glass.rows[last].rim);
    }
}
