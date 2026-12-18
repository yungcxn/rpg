//! short lived bits of the world in a fixed pool: dust, droplets, sparks, leaves, chips

const std = @import("std");
const palette = @import("palette");
const particle_kind = @import("particle/kind.zig");
const art_player = @import("../art/player.zig");
const art_fx = @import("../art/fx.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const engine_particle = @import("engine:particle.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const max = 160;

const first_row = 6;
// the origin pixel of every shape in its cell (2 px margins: the sheet bevels nothing there)
pub const origin = [2]f32{ 2, 13 };

// shapes 8.. sit right of the first eight, in the same four rows
pub fn shape_cell(shape: particle_kind.Shape, color: palette.Color, glow: bool) u32 {
    const index: u8 = @backingInt(shape);
    const column = index / 8 * 32 + index % 2 * 16 + @backingInt(color);
    const cell = engine_sheet_cell.at(@intCast(column), @intCast(first_row + index % 8 / 2));
    return if (glow) engine_sheet_cell.glowing(cell) else cell;
}

const streak_speed = 1.1;
const tumble_ticks = 4;
const sway_rate = 0.09;
// a pose is an eighth of a swing: 32 steps, rounded from 16 in
const pose_round = 16;
const pose_bits = 5;
// pick bits: the low one makes a leaf a tumbler, the next one mirrors it lying
const tumbler_bit = 1;
const flip_bit = 2;
// a shape runs along its motion when one axis beats the other by this factor
const streak_ratio = 2;

// a poison drop's cells (art_fx.poison_drop): per aim (up, up right, right, down right, down) a
// long and a short streak, then the round drop and its splash's droplet; on screen it streaks
// long over `drop_fast` px a tick, short over `drop_slow`, round below; a slope under 2/5
// (about 22 degrees) off an axis keeps to the axis
const drop_round = 10;
const drop_droplet = 11;
const drop_fast = 1.1;
const drop_slow = 0.55;
const aim_near = 2;
const aim_far = 5;

// how a leaf in the air shows through its swing, an eighth of it a pose: a rocking one
// tilts with the swing, edge on at the turns and mirrored on the way back; a tumbling one
// turns over twice a swing, its paler back catching the sun half the time
const Pose = struct { shape: particle_kind.Shape, flip: bool = false, back: bool = false };
const rocking = [8]Pose{
    .{ .shape = .leaf },               .{ .shape = .tilt },
    .{ .shape = .edge },               .{ .shape = .tilt, .flip = true },
    .{ .shape = .leaf, .flip = true }, .{ .shape = .tilt, .flip = true },
    .{ .shape = .edge, .flip = true }, .{ .shape = .tilt },
};
const tumbling = [8]Pose{
    .{ .shape = .leaf },
    .{ .shape = .tilt },
    .{ .shape = .edge },
    .{ .shape = .tilt, .flip = true, .back = true },
    .{ .shape = .leaf, .flip = true, .back = true },
    .{ .shape = .tilt, .flip = true, .back = true },
    .{ .shape = .edge, .flip = true },
    .{ .shape = .tilt },
};

fn pose(age: u8, vary: u8) Pose {
    const phase = engine_particle.swing(age, vary);
    if (vary & tumbler_bit == tumbler_bit) {
        return tumbling[(phase *% 2 +% pose_round) >> pose_bits];
    }
    return rocking[(phase +% pose_round) >> pose_bits];
}

pub const Pool = engine_particle.Pool(particle_kind.Id, particle_kind.specs, max);

// on whole art px, its key the ground y
// FIXME perf: `age * steps.len / life` below: a runtime integer divide per particle per frame (asm:
//   div rcx with a 32 bit bypass), also at the two other `/ pool.life[i]` sites in this file
//   fix: a comptime u32 reciprocal table over life (u8): (n * recip[life]) >> 20, exact for n <
//   4096 (assert the bound, test every life and age); or a step index advanced in the tick
//   gain: 0.3-0.5 us a frame at 160 particles
pub fn sprite(pool: *const Pool, i: usize) engine_shader_layout.Sprite {
    const spec = particle_kind.specs.get(pool.kind[i]);
    const age: f32 = @floatFromInt(pool.age[i]);
    const phase: f32 = @floatFromInt(pool.vary[i]);
    // FIXME perf: a sinf per swaying particle per frame, up to 160; engine/particle.zig has a 256
    //   step sine table
    //   fix: use that table (the phase rounds slightly: particle goldens may move)
    //   gain: under 0.5 us typical, ~2 us with a full pool
    const wobble = if (spec.sway > 0) @sin(age * sway_rate + phase) * spec.sway else 0;
    const ground_xy = pool.ground(i);
    const x = @floor(ground_xy[0] + wobble);
    const y = @floor(ground_xy[1] - pool.height(i));
    if (pool.kind[i] == .blade_hit) return hit_sprite_at(pool, i, .{ x, y });
    if (pool.kind[i] == .poison_spurt or pool.kind[i] == .poison_droplet) {
        return engine_sheet_cell.flat(engine_sheet_cell.sprite(
            x - engine_shader_layout.tile_px / 2,
            y - engine_shader_layout.tile_px / 2,
            drop_cell(pool, i),
            1,
            1,
        ));
    }
    if (spec.steps.len == 0) {
        var cell: engine_shader_layout.Cell = @bitCast(spec.cell);
        cell.flip = spec.tumble and (pool.age[i] / tumble_ticks +% pool.vary[i]) % 2 == 0;
        const half = engine_shader_layout.tile_px / 2;
        return engine_sheet_cell.flat(engine_sheet_cell.sprite(
            x - half,
            y - half,
            @bitCast(cell),
            1,
            1,
        ));
    }
    const at = @as(usize, pool.age[i]) * spec.steps.len / pool.life[i];
    var now = spec.steps[@min(at, spec.steps.len - 1)];
    // a leaf turns with its swing in the air and lies either way round
    var flip = pool.vary[i] & flip_bit != 0;
    if (spec.flutter > 0 and pool.z[i] > 0) {
        const swing_pose = pose(pool.age[i], pool.vary[i]);
        now.shape = swing_pose.shape;
        flip = swing_pose.flip;
        if (swing_pose.back) now.color = palette.ramps[@backingInt(now.color)].up;
    }
    const velocity = [3]i32{ pool.vx[i], pool.vy[i], pool.vz[i] };
    const shape = if (spec.streak) streak(velocity) orelse now.shape else now.shape;
    var cell: engine_shader_layout.Cell = @bitCast(shape_cell(shape, now.color, spec.glow));
    cell.flip = flip and spec.flutter > 0;
    // a mirrored cell puts the origin pixel at the far side
    const origin_x = if (cell.flip) engine_shader_layout.tile_px - 1 - origin[0] else origin[0];
    return engine_sheet_cell.flat(
        engine_sheet_cell.sprite(x - origin_x, y - origin[1], @bitCast(cell), 1, 1),
    );
}

// its motion on screen is its ground y plus its fall
fn drop_cell(pool: *const Pool, i: usize) u32 {
    if (pool.kind[i] == .poison_droplet) return art_fx.poison_drop.cell(drop_droplet);
    const across: i64 = pool.vx[i];
    const down: i64 = @as(i64, pool.vy[i]) - pool.vz[i];
    const run = @abs(across);
    const rise = @abs(down);
    const vel: f32 = engine_particle.vel_one;
    const fast: u64 = @intFromFloat(drop_fast * vel);
    const slow: u64 = @intFromFloat(drop_slow * vel);
    const speed_squared = run * run + rise * rise;
    if (speed_squared < slow * slow) return art_fx.poison_drop.cell(drop_round);
    const up = down < 0;
    const aim: u32 = aim: {
        if (rise * aim_far < run * aim_near) break :aim 2;
        if (run * aim_far < rise * aim_near) break :aim if (up) 0 else 4;
        break :aim if (up) 1 else 3;
    };
    const short: u32 = @intFromBool(speed_squared < fast * fast);
    var cell: engine_shader_layout.Cell = @bitCast(art_fx.poison_drop.cell(aim * 2 + short));
    cell.flip = across < 0;
    return @bitCast(cell);
}

/// a line kind drawn: whole px dots from the head back along its motion on screen, each with
/// its shade beside it on the side away from the light (`side`)
pub const Line = struct {
    head: [2]f32,
    back: [2]f32,
    side: [2]f32,
    len: u8,
    cell: u32,
    shade: u32,
};
// the dots every line on screen may draw a frame, shades counted (two full ray rings and change)
pub const line_dots_most = 768;
// a line draws over what stands round its spot (a ray over the body it bursts from)
pub const line_over = 32;
// a ray ring's every other line: this share of the long ones' speed
const ray_short = 0.6;

/// a big blow's gold rays round its contact, `z` up: `n` lines starting `start` px out (whole
/// through the blow's freeze), shot on across the screen (a blow in the air) or along the
/// ground (a slam), `speed` px a tick
pub fn rays(
    pool: *Pool,
    at: [2]f32,
    z: f32,
    n: usize,
    start: f32,
    speed: f32,
    plane: engine_particle.Plane,
) void {
    pool.ring(.ray, at, z, n, 0, start, speed, ray_short, plane);
}

/// particle i as a line, null for a kind that draws one shape
pub fn line(pool: *const Pool, i: usize) ?Line {
    const spec = particle_kind.specs.get(pool.kind[i]);
    if (spec.line == 0) return null;
    const ground_xy = pool.ground(i);
    const head = [2]f32{ @floor(ground_xy[0]), @floor(ground_xy[1] - pool.height(i)) };
    const one: f32 = engine_particle.vel_one;
    const across = @as(f32, @floatFromInt(pool.vx[i])) / one;
    const down = @as(f32, @floatFromInt(@as(i32, pool.vy[i]) - pool.vz[i])) / one;
    const speed = std.math.hypot(across, down);
    const at = @as(usize, pool.age[i]) * spec.steps.len / pool.life[i];
    const color = spec.steps[@min(at, spec.steps.len - 1)].color;
    const cell = shape_cell(.dot, color, spec.glow);
    const shade = shape_cell(.dot, palette.ramps[@backingInt(color)].down, spec.glow);
    const trail: f32 = @floatFromInt(spec.trail);
    const long = @min(@as(f32, @floatFromInt(spec.line)), @max(1, @round(speed * trail)));
    const back = if (speed == 0) [2]f32{ 0, 0 } else [2]f32{ -across / speed, -down / speed };
    // its shade's side: the perpendicular toward the screen's bottom (right when level), the light
    // comes from up left; straight down when it stands still
    const turned = [2]f32{ -back[1], back[0] };
    const toward_bottom = turned[1] > 0 or (turned[1] == 0 and turned[0] > 0);
    const beside = if (toward_bottom) turned else [2]f32{ -turned[0], -turned[1] };
    const side = if (speed == 0) [2]f32{ 0, 1 } else beside;
    return .{
        .head = head,
        .back = back,
        .side = side,
        .len = @intFromFloat(long),
        .cell = cell,
        .shade = shade,
    };
}

/// dot k of a line (0 the head), or its shade beside it, its origin pixel on the spot
pub fn line_dot(drawn: Line, k: usize, shaded: bool) engine_shader_layout.Sprite {
    const along: f32 = @floatFromInt(k);
    const off: f32 = if (shaded) 1 else 0;
    const x = @round(drawn.head[0] + drawn.back[0] * along + drawn.side[0] * off);
    const y = @round(drawn.head[1] + drawn.back[1] * along + drawn.side[1] * off);
    const cell = if (shaded) drawn.shade else drawn.cell;
    const dot = engine_sheet_cell.sprite(x - origin[0], y - origin[1], cell, 1, 1);
    return engine_sheet_cell.flat(dot);
}

const HitPick = packed struct(u8) { weapon: u4, level: u2, mirrored: bool, rest: u1 = 0 };

// the pick holds the weapon, its look and the facing
pub fn blade_hit(pool: *Pool, at: [2]f32, z: f32, weapon: u4, level: u2, mirrored: bool) void {
    if (pool.n == max) return;
    pool.emit(.blade_hit, at, z, .{ 0, 0, 0 });
    const hit: HitPick = .{ .weapon = weapon, .level = level, .mirrored = mirrored };
    pool.vary[pool.n - 1] = @bitCast(hit);
}

// its cell's middle on the particle
fn hit_sprite_at(pool: *const Pool, i: usize, at: [2]f32) engine_shader_layout.Sprite {
    const pick: HitPick = @bitCast(pool.vary[i]);
    const frame = @as(usize, pool.age[i]) * art_player.sword.hit_frames / pool.life[i];
    const shown = art_player.sword.hit(
        pick.weapon,
        pick.level,
        @min(frame, art_player.sword.hit_frames - 1),
    );
    var cell: engine_shader_layout.Cell = @bitCast(shown.cell);
    cell.flip = pick.mirrored;
    const half = art_player.sword.hit_cell_px / 2;
    const box_w = @as(u32, shown.w) * engine_shader_layout.tile_px;
    const cell_px = art_player.sword.hit_cell_px;
    const box_x = if (pick.mirrored) cell_px - shown.at[0] - box_w else shown.at[0];
    const x = at[0] - half + @as(f32, @floatFromInt(box_x));
    const y = at[1] - half + @as(f32, @floatFromInt(shown.at[1]));
    return engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, @bitCast(cell), shown.w, shown.h));
}

// z up is screen y up; null when slow
fn streak(velocity: [3]i32) ?particle_kind.Shape {
    const screen_x = velocity[0];
    const screen_y = velocity[1] - velocity[2];
    const fast: i32 = @round(streak_speed * engine_particle.vel_one);
    if (screen_x * screen_x + screen_y * screen_y < fast * fast) return null;
    if (@abs(screen_x) > streak_ratio * @abs(screen_y)) return .wide;
    if (@abs(screen_y) > streak_ratio * @abs(screen_x)) return .tall;
    return if ((screen_x > 0) == (screen_y > 0)) .slash else .lash;
}

test "a leaf swings side to side as it sinks, turning; it lands, lies a while, then fades" {
    const t = std.testing;
    const edge: engine_shader_layout.Cell = @bitCast(shape_cell(.edge, .sand, false));
    for ([_]u8{ 0, 1 }) |tumbler| {
        var pool: Pool = .{};
        // still air: only its own swing moves it
        pool.gusts = 0;
        pool.emit(.leaf_sand, .{ 100, 100 }, 30, .{ 0, 0, 0 });
        pool.vary[0] = tumbler;
        const life = pool.life[0];
        var leftmost: f32 = 100;
        var rightmost: f32 = 100;
        var landed: ?u8 = null;
        var flips = [2]bool{ false, false };
        var backs: usize = 0;
        var edges: usize = 0;
        var rose = false;
        while (pool.n == 1) {
            const z = pool.height(0);
            const shown = sprite(&pool, 0);
            const cell: engine_shader_layout.Cell = @bitCast(shown.cell);
            if (z > 0) {
                flips[@intFromBool(cell.flip)] = true;
                edges += @intFromBool(cell.tx == edge.tx and cell.ty == edge.ty);
                backs += @intFromBool(cell.tx % 16 == @backingInt(palette.Color.snow));
                leftmost = @min(leftmost, pool.ground(0)[0]);
                rightmost = @max(rightmost, pool.ground(0)[0]);
            } else if (landed == null) landed = pool.age[0];
            _ = pool.step();
            if (pool.n == 1 and pool.height(0) > z and z > 0) rose = true;
            if (landed != null and pool.n == 1) try t.expect(pool.height(0) == 0);
        }
        try t.expect(rightmost - leftmost > 5 and rightmost - leftmost < 9);
        try t.expect(landed.? > 90 and landed.? < 170);
        // it lies at least a second before it is gone
        try t.expect(life - landed.? > 50);
        try t.expect(flips[0]);
        try t.expect(flips[1]);
        try t.expect(edges > 0);
        try t.expect(rose);
        // only a tumbler shows its paler back in the air
        try t.expectEqual(tumbler == 1, backs > 0);
    }
    // lying, then darker and smaller at the end
    var lying: Pool = .{};
    lying.emit(.leaf_lime, .{ 50, 50 }, 0, .{ 0, 0, 0 });
    const first: engine_shader_layout.Cell = @bitCast(sprite(&lying, 0).cell);
    lying.age[0] = lying.life[0] - 1;
    const last: engine_shader_layout.Cell = @bitCast(sprite(&lying, 0).cell);
    try t.expectEqual(@as(u8, @backingInt(palette.Color.lime)), first.tx % 16);
    try t.expectEqual(@as(u8, @backingInt(palette.Color.green)), last.tx % 16);
}

test "a ray draws as a line back along its motion, shaded below; it shortens as it slows" {
    const t = std.testing;
    var pool: Pool = .{};
    rays(&pool, .{ 100, 100 }, 10, 4, 6, 4, .screen);
    // the first ray starts 6 px out, right
    try t.expectEqual(@as(f32, 106), line(&pool, 0).?.head[0]);
    var lengths: [10]u8 = undefined;
    for (&lengths) |*length| {
        const right = line(&pool, 0).?;
        // flying right: its line trails left, level, its shade a px below
        try t.expectEqual(@as(f32, -1), right.back[0]);
        try t.expectEqual(@as(f32, 0), right.back[1]);
        try t.expectEqual(@as(f32, 1), right.side[1]);
        length.* = right.len;
        _ = pool.step();
    }
    try t.expect(lengths[9] < lengths[0]);
    const most = particle_kind.specs.get(.ray).line;
    for (lengths) |length| try t.expect(length >= 1 and length <= most);
    var dust: Pool = .{};
    dust.emit(.dust, .{ 10, 10 }, 0, .{ 1, 0, 0 });
    try t.expectEqual(@as(?Line, null), line(&dust, 0));
}

test "a particle draws as its shape's cell, on whole px, origin pixel on its spot" {
    const t = std.testing;
    var pool: Pool = .{};
    pool.emit(.dust, .{ 10.7, 20.2 }, 3.5, .{ 0, 0, 0 });
    const shown = sprite(&pool, 0);
    try t.expectEqual(@as(f32, 10 - origin[0]), shown.x);
    try t.expectEqual(@as(f32, 16 - origin[1]), shown.y);
    try t.expectEqual(shape_cell(.blob, .snow, false), shown.cell);
    try t.expect(@as(engine_shader_layout.Size, @bitCast(shown.size)).flat);
    // every kind draws at every age and pick (cells tumble, lines sway); a blade hit's pick is
    // its look (Pool.blade_hit, tested in system/fx/test_particle.zig)
    for (std.enums.values(particle_kind.Id)) |kind| {
        if (kind == .blade_hit) continue;
        var each: Pool = .{};
        each.emit(kind, .{ 40, 40 }, 2, .{ 1, 1, 1 });
        for (0..256) |pick| {
            each.vary[0] = @intCast(pick);
            each.age[0] = @intCast(pick % each.life[0]);
            const drawn = sprite(&each, 0);
            try t.expect(@abs(drawn.x - 40) < 14 and @abs(drawn.y - 38) < 16);
        }
    }
    try t.expectEqual(particle_kind.Shape.wide, streak(.{ 512, 0, 0 }).?);
    try t.expectEqual(particle_kind.Shape.tall, streak(.{ 0, 0, 512 }).?);
    try t.expectEqual(particle_kind.Shape.lash, streak(.{ 384, 0, 384 }).?);
    try t.expectEqual(@as(?particle_kind.Shape, null), streak(.{ 50, 0, 50 }));
}

test "a poison drop streaks the way it flies on screen, round when slow, mirrored going left" {
    const t = std.testing;
    const Case = struct { vel: [3]f32, frame: u32, flip: bool };
    const cases = [_]Case{
        .{ .vel = .{ 2, 0, 0 }, .frame = 4, .flip = false },
        .{ .vel = .{ -2, 0, 0 }, .frame = 4, .flip = true },
        .{ .vel = .{ 0.8, 0, 0 }, .frame = 5, .flip = false },
        .{ .vel = .{ 0, 0, 2 }, .frame = 0, .flip = false },
        .{ .vel = .{ 1.5, 0, 1.5 }, .frame = 2, .flip = false },
        .{ .vel = .{ -1.5, 0, -1.5 }, .frame = 6, .flip = true },
        .{ .vel = .{ 0, 0.5, -2 }, .frame = 8, .flip = false },
        .{ .vel = .{ 0.2, 0, 0.3 }, .frame = drop_round, .flip = false },
    };
    for (cases) |case| {
        var pool: Pool = .{};
        pool.emit(.poison_spurt, .{ 100, 100 }, 10, case.vel);
        const shown: engine_shader_layout.Cell = @bitCast(sprite(&pool, 0).cell);
        const drawn: engine_shader_layout.Cell = @bitCast(art_fx.poison_drop.cell(case.frame));
        try t.expectEqual([3]u32{ drawn.tx, drawn.ty, @intFromBool(case.flip) }, [3]u32{
            shown.tx, shown.ty, @intFromBool(shown.flip),
        });
    }
    var pool: Pool = .{};
    pool.emit(.poison_droplet, .{ 100, 100 }, 0, .{ -2, 0, 1 });
    const droplet: engine_shader_layout.Cell = @bitCast(sprite(&pool, 0).cell);
    try t.expectEqual(art_fx.poison_drop.tx + drop_droplet, droplet.tx);
}

test "every shape cell holds its shape, every color in the palette's place" {
    @setEvalBranchQuota(100_000);
    const pixels = std.enums.EnumArray(particle_kind.Shape, u8).init(.{
        .dot = 1,
        .wide = 2,
        .tall = 2,
        .blob = 4,
        .slash = 2,
        .lash = 2,
        .plus = 5,
        .seed = 3,
        .leaf = 5,
        .tilt = 4,
        .edge = 3,
        .star = 9,
    });
    for (std.enums.values(particle_kind.Shape)) |shape| for (1..16) |color_index| {
        const color: palette.Color = @fromBackingInt(@intCast(color_index));
        const cell: engine_shader_layout.Cell = @bitCast(shape_cell(shape, color, false));
        const left = @as(usize, cell.tx) * engine_shader_layout.tile_px;
        const top = @as(usize, cell.ty) * engine_shader_layout.tile_px;
        // a seed's side pixel is the color's warm neighbor, a leaf's shade its step down
        const second: u8 = switch (shape) {
            .seed => @backingInt(palette.warm[color_index]),
            .leaf, .tilt, .edge => @backingInt(palette.ramps[color_index].down),
            .dot, .wide, .tall, .blob, .slash, .lash, .plus, .star => @intCast(color_index),
        };
        var count: u8 = 0;
        for (0..engine_shader_layout.tile_px) |y| for (0..engine_shader_layout.tile_px) |x| {
            const pixel = art_base_sheet.pixel(left + x, top + y);
            if (pixel == 0) continue;
            if (pixel != color_index) try std.testing.expectEqual(second, pixel);
            count += 1;
        };
        try std.testing.expectEqual(pixels.get(shape), count);
        const ox: usize = @intFromFloat(origin[0]);
        const oy: usize = @intFromFloat(origin[1]);
        const origin_pixel = art_base_sheet.pixel(left + ox, top + oy);
        if (shape != .slash) try std.testing.expectEqual(color_index, origin_pixel);
    };
}
