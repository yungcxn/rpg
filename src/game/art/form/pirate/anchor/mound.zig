//! the hump over the anchor: turf that cracks, water, black water under a fluke

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const Turn = @import("forged/Turn.zig");
const fluke = @import("mound/fluke.zig");
const Color = palette.Color;

pub const Hump = struct {
    level: u2,
    /// how deep it drives: 1 turf, 2 water, 3 black water
    stage: u2,
    at: [2]f64,
    /// where it runs, a unit vector on the field, any angle
    way: [2]f64,
    /// 0 flat to about 1: .64 it stands, 1.02 a big one stands on it
    hump: f64,
    /// 0 to .64, it swells before it springs: with it in `hump` it trembles
    swell: f64 = 0,
    /// strip frames, any count
    t: u32,
};

const wide = 30;
const high = 15;
const columns = 2 * wide + 1;
const rows = 2 * high + 1;
const flat = 1 / @as(f64, Turn.flat);

const Shape = struct {
    ahead: f64,
    behind: f64,
    half: f64,
    tall: f64,
    go: f64,
    // up the field it is flatter, it would hide what is before it
    up: f64,
};

fn shape_of(mound: Hump) Shape {
    const level = cyborg_ink.float(mound.level);
    const up = if (mound.stage > 1) @max(0, -mound.way[1]) else 0;
    const go = std.math.clamp((mound.hump - 0.6) * 3, 0, 1);
    const tall = ([3]f64{ 6.4, 4.6, 3.8 })[mound.stage - 1] + 0.8 * level;
    return .{
        .ahead = 11.5 + 1.2 * level,
        .behind = (13 + 12 * go) * (1 - 0.45 * up) + level,
        .half = 10.5 + 1.3 * level,
        .tall = tall * mound.hump * (1 - 0.4 * up),
        .go = go,
        .up = up,
    };
}

/// lit by the hour but for its foam. what of it is turf and earth: `.lime`, `.green`, `.orange`,
/// `.rust`, `.wine`
pub fn draw(pen: anytype, mound: Hump) void {
    if (mound.hump < 0.06) return;
    const shape = shape_of(mound);
    const light = cyborg_ink.in_light(pen, &.{.snow});
    const trembles: f64 = if (mound.swell > 0.2 and mound.t % 2 == 1) 1 else 0;
    const at: [2]f64 = .{ number.half_even(mound.at[0]), number.half_even(mound.at[1]) };
    const place: [2]f64 = .{ at[0] + trembles, at[1] + 2 };
    var weave: Weave = undefined;
    weave.begin(
        .{ place[0] - wide - 6, place[1] - high - 18 },
        .{ place[0] + wide + 6, place[1] + high + 2 },
    );
    var ground: Ground = undefined;
    ground.mound = mound;
    ground.shape = shape;
    ground.at = at;
    ground.lift();
    ground.lay(&weave, place);
    if (mound.stage > 1) foam(&weave, place, mound, shape);
    const cut: Cut(@TypeOf(light)) = .{
        .pen = light,
        .at = place,
        .way = mound.way,
        .open = mound.stage > 1,
    };
    // its own px go past the cut, that is for the ink round them
    weave.lay(cut, light, .ink, Weave.no_floor);
    if (mound.stage == 3) fluke.draw(light, &weave, place, .{
        .way = mound.way,
        .long = (11 + 3 * cyborg_ink.float(mound.level)) *
            (0.55 + 0.5 * @min(1.2, mound.hump)),
        .up = shape.tall * 0.55,
    });
}

// the ink round it, none where it runs out into its track
fn Cut(comptime Pen: type) type {
    return struct {
        pen: Pen,
        at: [2]f64,
        way: [2]f64,
        open: bool,

        pub fn put(cut: @This(), x: f64, y: f64, color: Color) void {
            const across = x - cut.at[0];
            const down = (y - cut.at[1]) * flat;
            if (cut.open and across * cut.way[0] + down * cut.way[1] < -5) return;
            cut.pen.put(x, y, color);
        }
    };
}

const Ground = struct {
    mound: Hump,
    shape: Shape,
    at: [2]f64,
    // how high it is lifted, two empty px beside
    lifted: [rows][columns + 4]f64,
    // how far out it is, 1 its rim; over 1: not lifted
    out: [rows][columns]f64,

    // steep before it, long behind it
    fn lift(ground: *Ground) void {
        const mound = ground.mound;
        const shape = ground.shape;
        const now = cyborg_ink.float(mound.t);
        const per_behind = 1 / shape.behind;
        const per_ahead = 1 / shape.ahead;
        const per_half = 1 / shape.half;
        for (&ground.out, &ground.lifted, 0..) |*line, *lifted, row| {
            for ([_]usize{ 0, 1, columns + 2, columns + 3 }) |edge| lifted[edge] = 0;
            const y = cyborg_ink.float(row) - high;
            const world_y = ground.at[1] + y;
            const field = y * flat;
            var rim: soft.Row = .init(world_y * 1.4, 6);
            var lumps: soft.Row = .init(world_y * @as(f64, if (mound.stage == 1) 1.2 else 1), 2);
            for (line, 0..) |*out, column| {
                const x = cyborg_ink.float(column) - wide;
                const world_x = ground.at[0] + x;
                const a = x * mound.way[0] + field * mound.way[1];
                const b = field * mound.way[0] - x * mound.way[1];
                out.* = 2;
                lifted[column + 2] = 0;
                const back = std.math.clamp(-a * per_behind, 0, 1);
                const narrow = if (mound.stage > 1) 1 / (1 - 0.4 * back) else 1;
                const along = a * (if (a > 0) per_ahead else per_behind);
                const across = b * per_half * narrow;
                const far = along * along + across * across;
                if (far > 1.17 * 1.17) continue;
                const d = @sqrt(far) + (rim.at(world_x * 0.9) - 0.5) * 0.34;
                if (d >= 1) continue;
                out.* = d;
                const dome = 1 - number.power(2.4, d);
                const lump = 0.7 + 0.6 * lumps.at(world_x * 0.7);
                lifted[column + 2] = if (mound.stage == 1)
                    shape.tall * dome * lump + clod(world_x, world_y, d)
                else rolls: {
                    const slope = if (a < shape.ahead * 0.3) 1.25 - 1.1 * back else 1.25;
                    break :rolls shape.tall * dome * slope *
                        (0.88 + 0.24 * lumps.at(world_x * 0.4 + now * 0.3));
                };
            }
        }
    }

    // here and there a clod stands up
    fn clod(x: f64, y: f64, d: f64) f64 {
        if (d <= 0.2 or d >= 0.85) return 0;
        const column: i32 = @intFromFloat(@floor(x * 0.25));
        const row: i32 = @intFromFloat(@floor(y * 0.5));
        return if (number.noise(column, row, 21) > 0.84) 2.4 else 0;
    }

    // from its near rows to the far ones: a px that is drawn stays
    fn lay(ground: *const Ground, weave: *Weave, place: [2]f64) void {
        const per_tall = 0.3 / ground.shape.tall;
        var row: usize = rows;
        while (row > 0) {
            row -= 1;
            const y = cyborg_ink.float(row) - high;
            for (&ground.out[row], 0..) |d, column| {
                if (d > 1) continue;
                const lifted = &ground.lifted[row];
                const x = column + 2;
                const z = lifted[x];
                const over = if (row == 0) 0 else ground.lifted[row - 1][x];
                const under = if (row == rows - 1) 0 else ground.lifted[row + 1][x];
                const lit = (lifted[x + 2] - lifted[x - 2]) * 0.5 + (under - over) * 0.5 +
                    per_tall * z;
                const across = cyborg_ink.float(column) - wide;
                const top = number.half_even(y - z);
                for (0..number.count_of(z) + 1) |j| {
                    const down = top + cyborg_ink.float(j);
                    const at_x: usize = @intFromFloat(across + wide + 7);
                    const at_y = Weave.px_of(place[1] + down) - weave.corner[1] + 1;
                    if (at_y < 0 or at_y >= weave.size[1] + 2) continue;
                    const px = &weave.px[@intCast(at_y)][at_x];
                    if (px.* != 0) continue;
                    const color = ground.tone(.{ across, down }, y, d, lit, cyborg_ink.float(j));
                    weave.put(place[0] + across, place[1] + down, color, true);
                }
            }
        }
    }

    // `lit`: how much its slope looks to the light, `under` px under its top
    fn tone(ground: *const Ground, px: [2]f64, y: f64, d: f64, lit: f64, under: f64) Color {
        const mound = ground.mound;
        const x = ground.at[0] + px[0];
        const down = ground.at[1] + px[1];
        const now = cyborg_ink.float(mound.t);
        const e = lit - under * 0.3;
        const a = px[0] * mound.way[0] + y * flat * mound.way[1];
        const dry = switch (mound.stage) {
            1 => true,
            2 => d > 0.8 and a > -3,
            else => d > 0.86 and a > -3,
        };
        if (dry) {
            const tight: f64 = if (mound.stage == 1) 0.6 else 0.34;
            if (under <= 2 and soft.at(x * 0.9, down * 1.6, 5) <= tight)
                return if (e > -0.1 and mound.stage == 1) .lime else .green;
            const lights = e > 0.3 and mound.stage == 1;
            const deep = @as(usize, @intFromBool(mound.level == 3)) +
                @intFromBool(!lights) + @intFromBool(e <= -0.9);
            return ([4]Color{ .orange, .rust, .wine, .navy })[deep];
        }
        const breaks = a > ground.shape.ahead * 0.35 and soft.at(x, down * 1.6 + now, 7) > 0.5;
        if (mound.stage == 2) {
            if (breaks or e > 1.3) return .snow;
            if (e > 0.35 or soft.at(x * 0.6, down * 2 - now * 0.5, 9) > 0.74) return .sky;
            return if (e > -1.2) .blue else .navy;
        }
        if (breaks) return .snow;
        if (a > ground.shape.ahead * 0.15 and e > 0) return .sky;
        if (e > 0.7 or soft.at(x * 0.6, down * 2 - now * 0.5, 9) > 0.74) return .blue;
        return if (e > -0.6) .navy else .ink;
    }
};

// before it the water breaks: torn tongues that never stand still
fn foam(weave: *Weave, place: [2]f64, mound: Hump, shape: Shape) void {
    const now = cyborg_ink.float(mound.t);
    const stage = cyborg_ink.float(mound.stage);
    for (0..@as(usize, 4) + mound.stage) |i| {
        const jumps = number.noise(@intCast(i), @intCast(mound.t / 5), 3) - 0.5;
        const w = (cyborg_ink.float(i) / (3 + stage) - 0.5) * 2.7 + 0.3 * jumps;
        const phase = cyborg_ink.wrap(now * 0.19 + number.noise(@intCast(i), 1, 13), 1);
        const c = trig.cos(w);
        const s = trig.sin(w);
        const from: [2]f64 = .{
            (c * mound.way[0] * shape.ahead - s * mound.way[1] * shape.half) * 0.84,
            (c * mound.way[1] * shape.ahead + s * mound.way[0] * shape.half) * 0.84,
        };
        const out: [2]f64 = .{
            c * mound.way[0] - s * mound.way[1], c * mound.way[1] + s * mound.way[0],
        };
        const swells = number.power(0.7, trig.sin((0.15 + 0.85 * phase) * std.math.pi));
        const tall = (1.6 + 2.6 * stage) * mound.hump * (0.45 + 0.55 * shape.go) * swells *
            (1 - 0.22 * @abs(w)) * (1 - 0.7 * shape.up);
        const per_step = 1 / @max(1, tall * 2);
        for (0..number.count_of(tall * 2) + 1) |j| {
            const k = @min(1, cyborg_ink.float(j) * per_step);
            const half = 2.6 * number.power(0.7, 1 - k) + 0.3;
            const bows = k * k * tall * 0.9;
            const x = from[0] + bows * out[0];
            const y = (from[1] + bows * out[1]) * Turn.flat - shape.tall * 0.4 -
                tall * (k - 0.45 * k * k);
            for (0..5) |column| {
                const q = cyborg_ink.float(column) - 2;
                if (@abs(q) > half) continue;
                const edge = k > 0.45 or q < half * 0.3 - 0.5;
                const body: Color = if (k > 0.15) .sky else .blue;
                const color = if (edge) .snow else body;
                const down = number.half_even(y);
                weave.put(place[0] + number.half_even(x + q), place[1] + down, color, true);
            }
        }
    }
}

test "mound: it keeps the px compared with the picked strips' own drawing, flat it is none" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    draw(pen, .{ .level = 1, .stage = 1, .at = .{ 0, 0 }, .way = .{ 1, 0 }, .hump = 0.05, .t = 0 });
    try t.expectEqual(@as(u64, 0), sum);
    for (1..4) |level| for (1..level + 1) |stage| for (0..16) |i| {
        const turned = cyborg_ink.float(i) * std.math.pi / 8;
        draw(pen, .{
            .level = @intCast(level),
            .stage = @intCast(stage),
            .at = .{ 40, 60 + cyborg_ink.float(i) },
            .way = .{ trig.cos(turned), trig.sin(turned) },
            .hump = 0.3 + cyborg_ink.float(i) * 0.05,
            .swell = if (i > 12) 0.4 else 0,
            .t = @intCast(i * 7),
        });
    };
    try t.expectEqual(@as(u64, 12362963214963386911), sum);
}
