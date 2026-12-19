//! fight effects on the world: shots, crescents and their mist, the nova ring

const std = @import("std");
const Game = @import("../../Game.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_hash = @import("engine:shader/hash.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const EntityShots = @import("../../entity/Shots.zig");
const SystemWeaponGlowy = @import("../../system/weapon/Glowy.zig");
const FxRing = @import("../../fx/Ring.zig");
const art_player = @import("../../art/player.zig");
const blade_room = @import("blade_room");
const Skilltree = @import("../../Skilltree.zig");
const engine_fixed = @import("engine:fixed.zig");

const nova_lift = 10;
const shot_frame_ticks = 4;
const mist_puffs = 7;
// the crescent's wake: a few specks, the small and middle puffs only, on the crescent's curve
// (its horns trail this many px a step out from the middle squared), scattered per wake
const wake_specks = 4;
const wake_curve = 2;
const mist_sink = 4;

pub fn add_shots(sorted: *EngineSorted, game: *const Game) void {
    const shots = &game.shots;
    for (0..shots.n) |i| {
        if (EntityShots.specs.getPtrConst(shots.kind[i]).cloud) {
            add_cloud(sorted, shots, i);
            continue;
        }
        if (shots.kind[i] == .moon) {
            add_crescent(sorted, shots, i);
            continue;
        }
        if (shots.kind[i] == .glowy) {
            add_thrown(sorted, shots, i, &game.runs.glowy, &game.skilltree);
            continue;
        }
        if (headed.get(shots.kind[i])) |headings| {
            add_headed(sorted, shots, i, headings);
            continue;
        }
        const frames = shot_frames.get(shots.kind[i]);
        const spec = EntityShots.specs.getPtrConst(shots.kind[i]);
        const age = shots.age[i];
        const life = spec.speeds.len;
        const arc: f32 = arc: {
            if (spec.blast) break :arc EntityShots.lob(age, life);
            if (spec.bounce) break :arc EntityShots.hop(age, life);
            break :arc 0;
        };
        const center = drawn(shots, i);
        const at = [2]f32{
            center[0] - engine_shader_layout.tile_px / 2,
            center[1] - engine_shader_layout.tile_px / 2 - arc,
        };
        const frame = frames[game.tick / shot_frame_ticks % frames.len];
        sorted.add_keyed(engine_sheet_cell.sprite(at[0], at[1], frame, 1, 1), ground_key(shots, i));
    }
}

// the whole px its middle lies in, where it is drawn
fn drawn(shots: *const EntityShots, i: usize) @Vector(2, f32) {
    return @floatFromInt(engine_fixed.px(shots.pos[i]));
}

// it sorts by the ground under it
fn ground_key(shots: *const EntityShots, i: usize) f32 {
    return @floatFromInt(engine_fixed.px(shots.ground(i))[1]);
}

// Kittygun's tracer, slug and pellet: the cell of the heading nearest its flight, up to down by
// `heading_degrees`, mirrored flying left
fn add_headed(
    sorted: *EngineSorted,
    shots: *const EntityShots,
    i: usize,
    headings: EngineSheetStrip,
) void {
    const dir = engine_fixed.to_float(shots.dir[i]);
    const degrees = std.math.radiansToDegrees(std.math.atan2(dir[1], @abs(dir[0])));
    const heading: u32 = @intFromFloat(@round((degrees + 90) / heading_degrees));
    var cell: engine_shader_layout.Cell = @bitCast(headings.cell(heading));
    cell.flip = dir[0] < 0;
    const at = drawn(shots, i);
    const half = engine_shader_layout.tile_px / 2;
    const sprite = engine_sheet_cell.sprite(at[0] - half, at[1] - half, @bitCast(cell), 1, 1);
    sorted.add_keyed(sprite, ground_key(shots, i));
}

const heading_degrees = 22.5;
// the shots drawn turned to their heading (add_headed)
const headed = std.EnumArray(EntityShots.Kind, ?EngineSheetStrip).init(.{
    .moon = null,
    .mist_thin = null,
    .mist = null,
    .wake = null,
    .inferno = null,
    .fire_ball = null,
    .glowy = null,
    .bullet = art_fx.bullet,
    .pellet = art_fx.pellet,
    .slug = art_fx.slug,
    // shortcut: Kittygun's slug and tracer stand in for the arrows, until ebur-art
    .arrow = art_fx.slug,
    .arrow_slow = art_fx.slug,
    .light_arrow = art_fx.bullet,
    .piercing = art_fx.slug,
    .piercing_slow = art_fx.slug,
    .light_piercing = art_fx.bullet,
});

// the moon slash: its crescent leading with the convex side, a cell turned per heading
fn add_crescent(sorted: *EngineSorted, shots: *const EntityShots, i: usize) void {
    const dir = shots.dir[i];
    const at = drawn(shots, i);
    const level = @abs(dir[0]) >= @abs(dir[1]);
    const crescent = art_fx.moon_crescent;
    const sprite = if (level) level: {
        var cell: engine_shader_layout.Cell = @bitCast(crescent.right);
        cell.flip = dir[0] < 0;
        const x = at[0] - engine_shader_layout.tile_px / 2;
        break :level engine_sheet_cell.sprite(
            x,
            at[1] - engine_shader_layout.tile_px,
            @bitCast(cell),
            1,
            2,
        );
    } else upright: {
        const cell = if (dir[1] > 0) crescent.down else crescent.up;
        const x = at[0] - engine_shader_layout.tile_px;
        break :upright engine_sheet_cell.sprite(
            x,
            at[1] - engine_shader_layout.tile_px / 2,
            cell,
            2,
            1,
        );
    };
    sorted.add_keyed(sprite, ground_key(shots, i));
}

// Glowy thrown: its turns about the middle drawn by the px it has flown
// (SystemWeaponGlowy.flown), so it spins with its speed, slowly at rest and not at all stuck
// in a body; flying fast its tip's path trails it
fn add_thrown(
    sorted: *EngineSorted,
    shots: *const EntityShots,
    i: usize,
    glowy: *const SystemWeaponGlowy,
    skilltree: *const Skilltree,
) void {
    const spec = EntityShots.specs.getPtrConst(.glowy);
    const turn_length = comptime engine_fixed.sub(SystemWeaponGlowy.turn_px) / thrown_turns;
    const turn = @as(u32, @intCast(@divFloor(glowy.flown, turn_length))) % thrown_turns;
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);

    const facings = [_]EngineSheetStrip.Dir{ .right, .down, .up };
    const per_facing: u32 = thrown_turns / facings.len;
    const look = skilltree.blade_gain(.glowy);
    const sword = art_player.sword;
    const facing = facings[turn / per_facing];
    const fast = !resting and EntityShots.speed_at(spec, shots.age[i]) >= thrown_fast;
    const turns = if (fast) sword.thrown_fast else sword.thrown;
    const frame = sword.frame(turns, null, look, facing, turn % per_facing) orelse return;
    const room = blade_room.room;
    const at = drawn(shots, i);
    const box = [2]f32{ @floatFromInt(frame.at[0]), @floatFromInt(frame.at[1]) };
    const x = at[0] - thrown_middle - @as(f32, @floatFromInt(room.left)) + box[0];
    const y = at[1] - thrown_middle - @as(f32, @floatFromInt(room.up)) + box[1];
    const sprite = engine_sheet_cell.sprite(x, y, frame.cell, frame.w, frame.h);
    sorted.add_keyed(sprite, ground_key(shots, i));
}

const thrown_turns = 12;
const thrown_fast = engine_fixed.sub(4);
// the blade's middle in its spec frames (assets/blades/glowy/thrown_<facing>.txt)
const thrown_middle = 24;

// the moon sword's mist: puffs spread across the cloud, sinking a little; they go from snow to
// sky to a dithered blue with a purple underside, the outer ones fading out first
fn add_cloud(sorted: *EngineSorted, shots: *const EntityShots, i: usize) void {
    const spec = EntityShots.specs.getPtrConst(shots.kind[i]);
    const age = @as(f32, @floatFromInt(shots.age[i])) / @as(f32, @floatFromInt(spec.speeds.len));
    const box = engine_fixed.box_to_float(shots.box(i));
    const wide = box[2] >= box[3];
    const wake = shots.kind[i] == .wake;
    const puffs: usize = if (wake) wake_specks else mist_puffs;
    const sizes: usize = if (wake) 2 else 3;
    const spot: u32 = @bitCast(shots.pos[i][0] +% shots.pos[i][1]);
    const seed: u32 = if (wake) engine_shader_hash.lowbias32(spot) else 0;
    const dir = engine_fixed.to_float(shots.dir[i]);
    const up: f32 = @floatFromInt(spec.up);
    const count: f32 = @floatFromInt(puffs);
    for (0..puffs) |puff| {
        const place: f32 = @floatFromInt(puff);
        const from_middle = @abs(place - (count - 1) / 2);
        if (age > 1 - from_middle * 0.08) continue;
        const share = (place + 0.5) / count;
        const scatter = @as(f32, @floatFromInt((puff * 5 + seed) % 7)) - 3;
        const trail: f32 = if (wake) wake_curve * from_middle * from_middle else 0;
        const x_on_box = if (wide) box[0] + share * box[2] else box[0] + box[2] / 2 + scatter;
        const y_on_box = if (wide) box[1] + box[3] / 2 + scatter else box[1] + share * box[3];
        const x = x_on_box - dir[0] * trail;
        const y = y_on_box - dir[1] * trail + age * mist_sink;
        const stage: usize = @intFromFloat(@min(2, age * 3 + from_middle * 0.1));
        const cell = art_fx.moon_mist[stage][(puff + seed) % sizes];
        const half = engine_shader_layout.tile_px / 2;
        sorted.add_keyed(engine_sheet_cell.sprite(x - half, y - half, cell, 1, 1), y + up);
    }
}

pub fn add_nova(sorted: *EngineSorted, ring: *const FxRing) void {
    if (ring.age >= FxRing.ticks) return;

    const frame = @as(usize, ring.age) * art_fx.nova.len / FxRing.ticks;
    const center = ring.at;
    const at = [2]f32{
        center[0] - 1.5 * engine_shader_layout.tile_px,
        center[1] - 1.5 * engine_shader_layout.tile_px - nova_lift,
    };
    const nova_frames = if (ring.kind == .howl) art_fx.howl else art_fx.nova;
    var cell: engine_shader_layout.Cell = @bitCast(nova_frames[frame]);
    if (ring.kind == .fire) cell.tint = @backingInt(palette.Tint.burn);
    const sprite = engine_sheet_cell.sprite(at[0], at[1], @bitCast(cell), 3, 3);
    sorted.add_keyed(engine_sheet_cell.flat(sprite), center[1] + engine_shader_layout.tile_px);
}

// a cloud shows as its puffs, the moon slash as its crescent (add_crescent), Glowy thrown and
// the headed rounds their own way: no frames
const shot_frames = std.EnumArray(EntityShots.Kind, []const u32).init(.{
    .moon = &.{},
    .mist_thin = &.{},
    .mist = &.{},
    .wake = &.{},
    .inferno = &art_fx.inferno,
    .fire_ball = &art_fx.fire_ball,
    .glowy = &.{},
    .bullet = &.{},
    .pellet = &.{},
    .slug = &.{},
    .arrow = &.{},
    .arrow_slow = &.{},
    .light_arrow = &.{},
    .piercing = &.{},
    .piercing_slow = &.{},
    .light_piercing = &.{},
});

test "effects: a flying shot is drawn on its box, every heading (the crescent sat 8 px over it)" {
    var game = Game.init_plain();
    const headings = [_]engine_fixed.Vec{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for ([_]EntityShots.Kind{ .moon, .fire_ball, .inferno }) |kind| for (headings) |dir| {
        game.shots.n = 0;
        const at = engine_fixed.from_px(.{ 200, 200 });
        game.shots.spawn(kind, .player, at, engine_fixed.from_px(dir), 10);
        var buffers: EngineSorted.Buffers(64, 0) = .{};
        var sorted = buffers.sorted();
        add_shots(&sorted, &game);
        const sprite = sorted.items[0].s;
        const size: engine_shader_layout.Size = @bitCast(sprite.size);
        const tile: f32 = engine_shader_layout.tile_px;
        const width: f32 = @floatFromInt(size.w);
        const height: f32 = @floatFromInt(size.h);
        const middle = [2]f32{ sprite.x + tile * width / 2, sprite.y + tile * height / 2 };
        const box_middle: @Vector(2, f32) =
            @floatFromInt(engine_fixed.px(engine_fixed.middle(game.shots.box(0))));
        try std.testing.expectEqual(box_middle[0], middle[0]);
        try std.testing.expectEqual(box_middle[1], middle[1]);
    };
}

test "effects: a round shows the cell of its heading, mirrored flying left" {
    var game = Game.init_plain();
    const one = engine_fixed.one;
    const cases = [_]struct { dir: engine_fixed.Vec, heading: u32, flip: bool }{
        .{ .dir = .{ 0, -one }, .heading = 0, .flip = false },
        .{ .dir = .{ 181, -181 }, .heading = 2, .flip = false },
        .{ .dir = .{ -one, 0 }, .heading = 4, .flip = true },
        .{ .dir = .{ -237, 98 }, .heading = 5, .flip = true },
        .{ .dir = .{ 0, one }, .heading = 8, .flip = false },
    };
    const rounds = [_]EntityShots.Kind{ .bullet, .pellet };
    const strips = [_]EngineSheetStrip{ art_fx.bullet, art_fx.pellet };
    for (rounds, strips) |kind, strip| for (cases) |case| {
        game.shots.n = 0;
        game.shots.spawn(kind, .player, engine_fixed.from_px(.{ 200, 200 }), case.dir, 10);
        var buffers: EngineSorted.Buffers(8, 0) = .{};
        var sorted = buffers.sorted();
        add_shots(&sorted, &game);
        const cell: engine_shader_layout.Cell = @bitCast(sorted.items[0].s.cell);
        const want: engine_shader_layout.Cell = @bitCast(strip.cell(case.heading));
        try std.testing.expectEqual(want.tx, cell.tx);
        try std.testing.expectEqual(case.flip, cell.flip);
    };
}
