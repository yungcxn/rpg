//! fight effects on the world: shots, crescents and their mist, the nova ring, the fire circle

const std = @import("std");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const engine = @import("engine");
const palette = @import("palette");
const Shots = @import("../../Game/fight/Shots.zig");
const Ring = @import("../../Game/fight/Ring.zig");
const fire = @import("../../Game/scrolls/fire.zig");

const nova_lift = 10;
const shot_frame_ticks = 4;
const mist_puffs = 7;
const mist_sink = 4;
const circle_frame_ticks = 4;

pub fn add_shots(sorted: *Sorted, game: *const Game) void {
    const shots = &game.shots;
    for (0..shots.n) |i| {
        if (Shots.specs.get(shots.kind[i]).cloud) {
            add_cloud(sorted, game, i);
            continue;
        }
        if (shots.kind[i] == .moon) {
            add_crescent(sorted, game, i);
            continue;
        }
        const frames = shot_frames.get(shots.kind[i]);
        const spec = Shots.specs.get(shots.kind[i]);
        const age = shots.age[i];
        const life = spec.speeds.len;
        const arc = if (spec.blast)
            Shots.lob(age, life)
        else if (spec.bounce) Shots.hop(age, life) else 0;
        const lift = spec.up + arc;
        const b = shots.pos[i];
        const at = [2]f32{
            b[0] - engine.layout.tile_px / 2,
            b[1] - engine.layout.tile_px / 2 - lift,
        };
        const frame = frames[game.tick / shot_frame_ticks % frames.len];
        sorted.add_keyed(engine.cell.sprite(at[0], at[1], frame, 1, 1), b[1] + lift);
    }
}

// the moon slash: its crescent leading with the convex side, a cell turned per heading
pub fn add_crescent(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const lift = Shots.specs.get(.moon).up;
    const d = shots.dir[i];
    const at = shots.pos[i];
    const level = @abs(d[0]) >= @abs(d[1]);
    const crescent = art_fx.moon_crescent;
    const sprite = if (level) blk: {
        var c: engine.layout.Cell = @bitCast(crescent.right);
        c.flip = d[0] < 0;
        const x = at[0] - engine.layout.tile_px / 2;
        break :blk engine.cell.sprite(x, at[1] - engine.layout.tile_px - lift, @bitCast(c), 1, 2);
    } else engine.cell.sprite(
        at[0] - engine.layout.tile_px,
        at[1] - engine.layout.tile_px / 2 - lift,
        if (d[1] > 0) crescent.down else crescent.up,
        2,
        1,
    );
    sorted.add_keyed(sprite, at[1] + lift);
}

pub fn add_cloud(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const spec = Shots.specs.get(shots.kind[i]);
    const age = @as(f32, @floatFromInt(shots.age[i])) / @as(f32, @floatFromInt(spec.speeds.len));
    const b = shots.box(i);
    const wide = b[2] >= b[3];
    for (0..mist_puffs) |k| {
        const fk: f32 = @floatFromInt(k);
        const from_middle = @abs(fk - (mist_puffs - 1) / 2.0);
        if (age > 1 - from_middle * 0.08) continue;
        const t = (fk + 0.5) / mist_puffs;
        const off = @as(f32, @floatFromInt(k * 5 % 7)) - 3;
        const x = if (wide) b[0] + t * b[2] else b[0] + b[2] / 2 + off;
        const y = (if (wide) b[1] + b[3] / 2 + off else b[1] + t * b[3]) + age * mist_sink;
        const stage: usize = @intFromFloat(@min(2, age * 3 + from_middle * 0.1));
        const cell = art_fx.moon_mist[stage][k % 3];
        sorted.add_keyed(
            engine.cell.sprite(
                x - engine.layout.tile_px / 2,
                y - engine.layout.tile_px / 2,
                cell,
                1,
                1,
            ),
            y + spec.up,
        );
    }
}

pub fn add_nova(sorted: *Sorted, game: *const Game) void {
    if (game.ring.age >= Ring.ticks) return;

    const frame = @as(usize, game.ring.age) * art_fx.nova.len / Ring.ticks;
    const center = game.ring.at;
    const at = [2]f32{
        center[0] - 1.5 * engine.layout.tile_px,
        center[1] - 1.5 * engine.layout.tile_px - nova_lift,
    };
    const nova_frames = if (game.ring.kind == .howl) art_fx.howl else art_fx.nova;
    var cell: engine.layout.Cell = @bitCast(nova_frames[frame]);
    if (game.ring.kind == .fire) cell.tint = @backingInt(palette.Tint.burn);
    const ring = engine.cell.sprite(at[0], at[1], @bitCast(cell), 3, 3);
    sorted.add_keyed(engine.cell.flat(ring), center[1] + engine.layout.tile_px);
}

// Back To Ashes' fire circle: a ring of flames standing on the ground round the player, each
// flickering out of step, sorted with what stands near it
pub fn add_fire_circle(sorted: *Sorted, game: *const Game) void {
    if (!game.fire_circle.on) return;
    for (fire.flames(game), 0..) |f, k| {
        const frame = art_fx.flame[(game.tick / circle_frame_ticks + k) % art_fx.flame.len];
        const sp = engine.cell.sprite(
            @round(f[0] - engine.layout.tile_px / 2),
            @round(f[1] - 14),
            frame,
            1,
            1,
        );
        sorted.add_keyed(sp, f[1]);
    }
}

// a cloud shows as its puffs and the moon slash as its crescent (add_crescent): no frames
const shot_frames = std.EnumArray(Shots.Kind, []const u32).init(.{
    .moon = &.{},
    .mist_thin = &.{},
    .mist = &.{},
    .inferno = &art_fx.inferno,
    .fire_ball = &art_fx.fire_ball,
});
