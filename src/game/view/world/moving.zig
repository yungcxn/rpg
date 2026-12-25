//! what moves on the land by the clock: the cable car, the mast's lights, the koi

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const trig = @import("engine:trig.zig");
const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const game_overworld = @import("../../overworld.zig");
const CableCar = @import("../../overworld/things/CableCar.zig");
const Site = @import("../../overworld/things/Site.zig");
const wire = @import("../../overworld/things/wire.zig");
const Koi = @import("../../overworld/things/garden.zig").Koi;
const land_pack = @import("../../art/land/pack.zig");
const land_drawn = @import("../../art/land/drawn.zig");
const game_fx_particle = @import("../../fx/particle.zig");

const moving = game_overworld.built.moving;

/// the koi lie on the ground
pub const max_ground = blk: {
    var n: usize = 0;
    for (moving.koi) |round| n += round.count;
    break :blk n;
};
const rope_most = 2 * 4;
pub const max_sprites = 2 * (rope_most + 2) + 1 + 1 + rings.len * ring_steps * ring_rows;

pub fn add(sorted: *Sorted, tick: u32, cam: [2]f32, view: [2]f32) void {
    add_car(sorted, moving.car.away(tick), cam, view);
    add_mast(sorted, tick, cam, view);
    for (moving.koi) |round| add_koi(sorted, round, tick, cam, view);
}

// between the parts of an end that stand still, on rows 1 px apart (things/cable.zig weight)
const between_rows = 0.5;
const wheel_drawings = [CableCar.wheel_looks]land_pack.Piece{
    land_pack.of(land_drawn.weight.wheel0), land_pack.of(land_drawn.weight.wheel1),
    land_pack.of(land_drawn.weight.wheel2), land_pack.of(land_drawn.weight.wheel3),
};
const blocks = [2]land_pack.Piece{
    land_pack.of(land_drawn.weight.block), land_pack.of(land_drawn.weight.block_wet),
};

fn add_car(sorted: *Sorted, away: f32, cam: [2]f32, view: [2]f32) void {
    const turned = wheel_drawings[CableCar.wheel(away)];
    for (moving.car.ends, moving.car.drops(away), blocks) |end, drop, block| {
        const key = @as(f32, @floatFromInt(end.key)) + between_rows;
        const stone = Site.piece(block, end.x - 22, end.y - 63 + drop);
        add_seen(sorted, if (drop > 0) Site.sunk(stone, drop) else stone, key, cam, view);
        var rope: wire.Pieces = .{ .line = .{
            .from = .{ end.x, end.y - 82 },
            .to = .{ end.x, end.y - 60 + drop },
            .key = end.key,
        } };
        while (rope.next()) |piece| for (0..2) |beside| {
            var line = wire.sprite(piece);
            line.x += @floatFromInt(beside);
            add_seen(sorted, line, key, cam, view);
        };
        add_seen(sorted, Site.piece(turned, end.x - 1, end.y - 127), key, cam, view);
    }
    const cabin = moving.car.cabin(away);
    // its box begins 2 px right and 8 down in its tiles; it hangs 3 px over the cable
    const whole = Site.piece(land_pack.of(land_drawn.iron.cabin), cabin.x - 32, cabin.cable - 11);
    add_seen(sorted, whole, @as(f32, @floatFromInt(cabin.key)) + 2 * between_rows, cam, view);
}

fn add_seen(
    sorted: *Sorted,
    sprite: layout.Sprite,
    key: f32,
    cam: [2]f32,
    view: [2]f32,
) void {
    if (cull.casts_in(sprite, cam, view)) sorted.add_keyed(sprite, key);
}

// agent/workfiles/art/world/iron.txt mast hum and lamp, 6 ticks a frame of the picked picture
const Ring = struct { up: f32, wide: f32, high: f32 };
const rings = [_]Ring{
    .{ .up = 12, .wide = 40, .high = 15 },
    .{ .up = 42, .wide = 28, .high = 10 },
    .{ .up = 66, .wide = 17, .high = 6 },
};
const turn_ticks = 32 * 6;
const lamp_on_ticks = 14 * 6;
const ring_steps = 12;
const ring_rows = 2;
const run_colors = [3]palette.Color{ .snow, .sky, .blue };
// the lattice hides what runs behind it
const lattice = 14;
const crown_up = 6 * layout.tile_px;

pub const lamp_middle = [2]f32{ moving.mast[0], moving.mast[1] - crown_up + 5 };

pub fn lamp_is_on(tick: u32) bool {
    return tick % turn_ticks < lamp_on_ticks;
}

fn add_mast(sorted: *Sorted, tick: u32, cam: [2]f32, view: [2]f32) void {
    const x: f32 = moving.mast[0];
    const top: f32 = moving.mast[1];
    const key = @as(f32, moving.mast[2]) + between_rows;
    if (!cull.near(x, top - crown_up / 2, crown_up, cam, view)) return;
    if (lamp_is_on(tick)) {
        const lit = comptime land_pack.of(land_drawn.iron.lamp_lit);
        const at = Site.piece(lit, moving.mast[0] - layout.tile_px, moving.mast[1] - crown_up);
        sorted.add_keyed(at, key);
    }
    for (rings, 0..) |ring, i| {
        const begin = tick + i * turn_ticks / rings.len;
        const turned = @as(f32, @floatFromInt(begin % turn_ticks)) / turn_ticks * std.math.tau;
        for (0..ring_steps) |step| {
            const angle = turned - @as(f32, @floatFromInt(step)) / ring.wide;
            const across = ring.wide * @as(f32, @floatCast(trig.cos(angle)));
            const down: f32 = @floatCast(trig.sin(angle));
            if (down < 0 and @abs(across) < lattice) continue;
            const color = run_colors[step * run_colors.len / ring_steps];
            const dot = game_fx_particle.shape_cell(.dot, color, true);
            for (0..ring_rows) |row| sorted.add_keyed(cell.sprite(
                @round(x + across) - game_fx_particle.origin[0],
                @round(top - ring.up + ring.high * down) +
                    @as(f32, @floatFromInt(row)) - game_fx_particle.origin[1],
                dot,
                1,
                1,
            ), key);
        }
    }
}

const round_ticks = 384;
const flick_ticks = 20;
// ticks one swims behind the next, by how many there are
const apart = blk: {
    var most: usize = 0;
    for (moving.koi) |round| most = @max(most, round.count);
    var out: [most + 1]usize = undefined;
    for (&out, 0..) |*ticks, count| {
        const swimmers: usize = @max(count, 1);
        ticks.* = round_ticks / swimmers;
    }
    break :blk out;
};
const koi_looks = [2]land_pack.Piece{
    land_pack.of(land_drawn.bridge.koi_a), land_pack.of(land_drawn.bridge.koi_b),
};

fn add_koi(sorted: *Sorted, round: Koi, tick: u32, cam: [2]f32, view: [2]f32) void {
    const x: f32 = @floatFromInt(round.x);
    const y: f32 = @floatFromInt(round.y);
    const wide: f32 = @floatFromInt(round.wide);
    if (!cull.near(x, y, wide + layout.tile_px, cam, view)) return;
    for (0..round.count) |i| {
        const begin = tick + i * apart[round.count];
        const angle = @as(f32, @floatFromInt(begin % round_ticks)) / round_ticks * std.math.tau;
        const across: f32 = @floatCast(wide * trig.cos(angle));
        const down: f32 = @floatCast(trig.sin(angle));
        const at = Site.piece(
            koi_looks[(tick / flick_ticks + i) % koi_looks.len],
            round.x + @as(i32, @round(across)) - layout.tile_px / 2,
            round.y + @as(i32, @round(wide * Koi.flat * down)) - layout.tile_px / 2,
        );
        // its head is drawn left: down the near side it swims left
        sorted.add_ground(cell.flat(Site.flipped_if(at, down < 0)));
    }
}

test "every part shows where it is, none where nobody looks" {
    var buffers: Sorted.Buffers(max_sprites, max_ground) = .{};
    const view = [2]f32{ 320, 180 };
    const beach = moving.car.ends[1];
    const cam = [2]f32{ @floatFromInt(beach.x - 100), @floatFromInt(beach.y - 120) };
    var sorted = buffers.sorted();
    add(&sorted, 0, cam, view);
    // the block, its rope, the wheel and the cabin
    try std.testing.expect(sorted.n >= 5);
    var far = buffers.sorted();
    add(&far, 0, .{ 0, 0 }, .{ 16, 16 });
    try std.testing.expectEqual(0, far.n + far.n_ground);
    var pond = buffers.sorted();
    const round = moving.koi[0];
    add(&pond, 0, .{ @floatFromInt(round.x - 160), @floatFromInt(round.y - 90) }, view);
    try std.testing.expectEqual(round.count, pond.n_ground);
}
