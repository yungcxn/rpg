//! fight effects on the world: shots, crescents and their mist, the nova ring, the fire circle

const std = @import("std");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const engine = @import("engine");
const palette = @import("palette");
const Shots = @import("../../systems/fight/Shots.zig");
const Glowy = @import("../../systems/weapons/Glowy.zig");
const Ring = @import("../../systems/fight/Ring.zig");
const fire = @import("../../systems/scrolls/fire.zig");
const art_player = @import("../../art/player.zig");
const blade_room = @import("blade_room");

const nova_lift = 10;
const shot_frame_ticks = 4;
const mist_puffs = 7;
// the crescent's wake: a few specks, the small and middle puffs only, on the crescent's curve
// (its horns trail this many px a step out from the middle squared), scattered per wake
const wake_specks = 4;
const wake_curve = 2;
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
        if (shots.kind[i] == .glowy) {
            add_thrown(sorted, game, i);
            continue;
        }
        const frames = shot_frames.get(shots.kind[i]);
        const spec = Shots.specs.get(shots.kind[i]);
        const age = shots.age[i];
        const life = spec.speeds.len;
        const arc: f32 = arc: {
            if (spec.blast) break :arc Shots.lob(age, life);
            if (spec.bounce) break :arc Shots.hop(age, life);
            break :arc 0;
        };
        const b = shots.pos[i];
        const at = [2]f32{
            b[0] - engine.layout.tile_px / 2,
            b[1] - engine.layout.tile_px / 2 - arc,
        };
        const frame = frames[game.tick / shot_frame_ticks % frames.len];
        sorted.add_keyed(engine.cell.sprite(at[0], at[1], frame, 1, 1), b[1] + spec.up);
    }
}

// the moon slash: its crescent leading with the convex side, a cell turned per heading
pub fn add_crescent(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const up = Shots.specs.get(.moon).up;
    const d = shots.dir[i];
    const at = shots.pos[i];
    const level = @abs(d[0]) >= @abs(d[1]);
    const crescent = art_fx.moon_crescent;
    const sprite = if (level) blk: {
        var c: engine.layout.Cell = @bitCast(crescent.right);
        c.flip = d[0] < 0;
        const x = at[0] - engine.layout.tile_px / 2;
        break :blk engine.cell.sprite(x, at[1] - engine.layout.tile_px, @bitCast(c), 1, 2);
    } else engine.cell.sprite(
        at[0] - engine.layout.tile_px,
        at[1] - engine.layout.tile_px / 2,
        if (d[1] > 0) crescent.down else crescent.up,
        2,
        1,
    );
    sorted.add_keyed(sprite, at[1] + up);
}

// Glowy thrown: its turns about the middle drawn by the px it has flown (Glowy.flown), so it
// spins with its speed, slowly at rest and not at all stuck in a body; flying fast its tip's
// path trails it
fn add_thrown(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const spec = Shots.specs.get(.glowy);
    const turn_px = Glowy.turn_px / @as(f32, thrown_turns);
    const turn = @as(u32, @intFromFloat(game.glowy.flown / turn_px)) % thrown_turns;
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);

    const facings = [_]engine.Strip.Dir{ .right, .down, .up };
    const per_facing: u32 = thrown_turns / facings.len;
    const look = game.blade_gain(.glowy);
    const sword = art_player.sword;
    const facing = facings[turn / per_facing];
    const fast = !resting and Shots.speed_at(spec, shots.age[i]) >= thrown_fast_px;
    const turns = if (fast) sword.thrown_fast else sword.thrown;
    const frame = sword.frame(turns, null, look, facing, turn % per_facing) orelse return;
    const room = blade_room.room;
    const at = shots.pos[i];
    const box = [2]f32{ @floatFromInt(frame.at[0]), @floatFromInt(frame.at[1]) };
    const x = at[0] - thrown_middle - @as(f32, @floatFromInt(room.left)) + box[0];
    const y = at[1] - thrown_middle - @as(f32, @floatFromInt(room.up)) + box[1];
    const sprite = engine.cell.sprite(@round(x), @round(y), frame.cell, frame.w, frame.h);
    sorted.add_keyed(sprite, at[1] + spec.up);
}

const thrown_turns = 12;
const thrown_fast_px = 4;
// the blade's middle in its spec frames (assets/blades/glowy/thrown_<facing>.txt)
const thrown_middle = 24;

pub fn add_cloud(sorted: *Sorted, game: *const Game, i: usize) void {
    const shots = &game.shots;
    const spec = Shots.specs.get(shots.kind[i]);
    const age = @as(f32, @floatFromInt(shots.age[i])) / @as(f32, @floatFromInt(spec.speeds.len));
    const b = shots.box(i);
    const wide = b[2] >= b[3];
    const wake = shots.kind[i] == .wake;
    const puffs: usize = if (wake) wake_specks else mist_puffs;
    const sizes: usize = if (wake) 2 else 3;
    const spot: u32 = @bitCast(shots.pos[i][0] + shots.pos[i][1]);
    const seed: u32 = if (wake) engine.hash.lowbias32(spot) else 0;
    const d = shots.dir[i];
    const count: f32 = @floatFromInt(puffs);
    for (0..puffs) |k| {
        const fk: f32 = @floatFromInt(k);
        const from_middle = @abs(fk - (count - 1) / 2);
        if (age > 1 - from_middle * 0.08) continue;
        const t = (fk + 0.5) / count;
        const off = @as(f32, @floatFromInt((k * 5 + seed) % 7)) - 3;
        const trail: f32 = if (wake) wake_curve * from_middle * from_middle else 0;
        const x = (if (wide) b[0] + t * b[2] else b[0] + b[2] / 2 + off) - d[0] * trail;
        const y = (if (wide) b[1] + b[3] / 2 + off else b[1] + t * b[3]) - d[1] * trail +
            age * mist_sink;
        const stage: usize = @intFromFloat(@min(2, age * 3 + from_middle * 0.1));
        const cell = art_fx.moon_mist[stage][(k + seed) % sizes];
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
    .wake = &.{},
    .inferno = &art_fx.inferno,
    .fire_ball = &art_fx.fire_ball,
    .glowy = &.{},
});

test "effects: a flying shot is drawn on its box, every heading (the crescent sat 8 px over it)" {
    var g = Game.init_plain();
    const headings = [_]@Vector(2, f32){ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for ([_]Shots.Kind{ .moon, .fire_ball, .inferno }) |kind| for (headings) |dir| {
        g.shots.n = 0;
        g.shots.spawn(kind, .player, .{ 200, 200 }, dir, 10);
        var sorted: Sorted = .{};
        add_shots(&sorted, &g);
        const s = sorted.items[0].s;
        const size: engine.layout.Size = @bitCast(s.size);
        const tile: f32 = engine.layout.tile_px;
        const drawn = [2]f32{ s.x + tile * @as(f32, @floatFromInt(size.w)) / 2, s.y + tile *
            @as(f32, @floatFromInt(size.h)) / 2 };
        const b = g.shots.box(0);
        try std.testing.expectEqual(b[0] + b[2] / 2, drawn[0]);
        try std.testing.expectEqual(b[1] + b[3] / 2, drawn[1]);
    };
}
