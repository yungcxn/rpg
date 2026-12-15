//! a mob as a sprite: the grazer, the dispatch to the kinds, the poise bar

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const world_lighting = @import("../world/lighting.zig");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const fx_particles = @import("../fx/particles.zig");
const EntitiesMobs = @import("../entities/Mobs.zig");
const audio_sfx = @import("../audio/sfx.zig");
const recipes = @import("recipes");
const palette = @import("palette");
const entities_mobs_cues = @import("../entities/mobs/cues.zig");
const entities_mobs_crab = @import("../entities/mobs/crab.zig");
const entities_mobs_collie = @import("../entities/mobs/collie.zig");
const timings = @import("timings.zig");
const mobs_crab = @import("mobs/crab.zig");
const mobs_collie = @import("mobs/collie.zig");
const mobs_banger = @import("mobs/banger.zig");
const mobs_lamp = @import("mobs/lamp.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const MobsSeen = @import("mobs/Seen.zig");
const art_mobs_banger = @import("../art/mobs/banger.zig");
const art_mobs_collie = @import("../art/mobs/collie.zig");
const art_mobs_crab = @import("../art/mobs/crab.zig");
const art_base_ink = @import("../art/base/ink.zig");
const art_mobs = @import("../art/mobs.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const entities_mobs_types = @import("../entities/mobs/types.zig");
const entities_mobs_kinds = @import("../entities/mobs/kinds.zig");
const EntitiesMobsHerd = @import("../entities/mobs/Herd.zig");
const systems_test_util = @import("../systems/test_util.zig");
const EntitiesStatus = @import("../entities/Status.zig");
pub const eye_radius = 18;
pub const eye_color = 0xff7040;

pub const snow_color = 0xd8ecff;

// the kinds' sprite files: each names its lamp's eye (x, y, height), its size in tiles, the
// cells it stands on (its top ink row) and its sprite from Seen
const kind_files = std.EnumArray(entities_mobs_types.Kind, type).init(.{
    .grazer = @import("mobs/grazer.zig"),
    .crab = @import("mobs/crab.zig"),
    .collie = @import("mobs/collie.zig"),
    .banger = @import("mobs/banger.zig"),
    .tripod = @import("mobs/tripod.zig"),
    .kite = @import("mobs/kite.zig"),
    .pigeonhole = @import("mobs/pigeonhole.zig"),
});

pub const eye = eye: {
    var out: std.enums.EnumArray(entities_mobs_types.Kind, [3]f32) = .initUndefined();
    for (std.enums.values(entities_mobs_types.Kind)) |kind| out.set(kind, kind_files.get(kind).eye);
    break :eye out;
};

pub const tops = tops: {
    var out: std.enums.EnumArray(entities_mobs_types.Kind, f32) = .initUndefined();
    for (std.enums.values(entities_mobs_types.Kind)) |kind| {
        const file = kind_files.get(kind);
        out.set(kind, top_of(kind, &file.on_feet, file.tiles[0], file.tiles[1]));
    }
    break :tops out;
};

fn top_of(
    comptime kind: entities_mobs_types.Kind,
    comptime frames: []const u32,
    tiles_w: usize,
    tiles_h: usize,
) f32 {
    @setEvalBranchQuota(100_000);
    const size: usize = @intFromFloat(entities_mobs_kinds.table.get(kind).size);
    var top: usize = tiles_h * engine_shaders_layout.tile_px;
    for (frames) |frame| {
        const cell: engine_shaders_layout.Cell = @bitCast(frame);
        const cell_left = @as(usize, cell.tx) * engine_shaders_layout.tile_px;
        const left = cell_left + (tiles_w * engine_shaders_layout.tile_px - size) / 2;
        top = @min(top, art_base_ink.top_of(left, left + size, cell.ty, tiles_h));
    }

    return @floatFromInt(top);
}

/// the poise bar over a chipped mob: its size, its lift and its fade
pub const bar_w = 10;
pub const bar_dy = 2;
pub const fade_ticks = 16;

pub fn sprite(game: *const Game, i: usize) engine_shaders_layout.Sprite {
    const seen: MobsSeen = .{
        .mobs = &game.mobs,
        .tick = game.tick,
        .player = &game.player,
        .grip = game.grip,
    };
    return switch (game.mobs.kind[i]) {
        inline else => |kind| kind_files.get(kind).sprite(seen, i),
    };
}

pub fn poise_bar(sorted: *EngineSorted, mobs: *const EntitiesMobs, i: usize, key: f32) void {
    const rest = mobs.poise_rest[i];
    if (rest == 0 or !mobs.alive(i)) return;
    const fill = bar_w * @as(u32, mobs.poise[i]) / mobs.row(i).poise;
    const half = fade_ticks / 2;
    const color: palette.Color = color: {
        if (rest > fade_ticks) break :color .sand;
        if (rest > half) break :color .orange;
        break :color .rust;
    };
    const pos = mobs.pos[i];
    const left = pos[0] + (mobs.row(i).size - bar_w) / 2 - fx_particles.origin[0];
    const top = pos[1] + tops.get(mobs.kind[i]) - bar_dy - fx_particles.origin[1];
    for (0..bar_w) |column| {
        const lit = column < fill;
        const cell = fx_particles.shape_cell(.dot, if (lit) color else .ink, lit);
        const at = left + @as(f32, @floatFromInt(column));
        const bar = engine_sheet_cell.flat(engine_sheet_cell.sprite(at, top, cell, 1, 1));
        sorted.add_keyed(bar, key + key_bias.poise_bar);
    }
}

fn bar_dots(list: []const engine_shaders_layout.Sprite, row: f32, color: palette.Color) usize {
    var count: usize = 0;
    for (list) |drawn| {
        const dot = drawn.cell == fx_particles.shape_cell(.dot, color, color != .ink);
        count += @intFromBool(dot and drawn.y + fx_particles.origin[1] == row);
    }
    return count;
}

test "a grazer out of its lawn blinks its lamp dark, lit only a short flicker of each blink" {
    const t = std.testing;
    var game = Game.init();
    systems_test_util.arena(&game, &.{overworld.baked.mob_homes[0]}, &.{.grazer});
    game.mobs.state[0] = .blind;
    var lit: u32 = 0;
    for (0..mobs_lamp.lost_blink_ticks) |tick| {
        game.tick = @intCast(tick);
        var cell: engine_shaders_layout.Cell = @bitCast(sprite(&game, 0).cell);
        cell.flip = false;
        const bits: u32 = @bitCast(cell);
        try t.expect(bits == art_mobs.alert or bits == art_mobs.alert_dark);
        if (bits == art_mobs.alert) lit += 1;
    }
    try t.expectEqual(@as(u32, mobs_lamp.lost_lit_ticks), lit);
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    var game = Game.init();
    systems_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    const mobs = &game.mobs;
    mobs.state[0] = .guard;
    mobs.face[0] = .{ -1, 0.5 };
    var drawn = sprite(&game, 0);
    try t.expectEqual(art_mobs_crab.spin.cell(3), drawn.cell);
    try t.expectEqual(mobs.pos[0][1] + 32 - art_mobs_crab.feet_up, engine_cull.feet(drawn));
    mobs.state[0] = .flipped;
    var want: engine_shaders_layout.Cell =
        @bitCast(art_mobs_crab.back.cell(game.tick / mobs_crab.kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.state[0] = .gap;
    mobs.face[0] = .{ 0.2, -1 };
    drawn = sprite(&game, 0);
    try t.expectEqual(
        art_mobs_crab.clamp.get(.up).cell(@backingInt(art_mobs_crab.Clamp.gap)),
        drawn.cell,
    );
    mobs.state[0] = .down;
    mobs.face[0] = .{ 0, 1 };
    mobs.timer[0] = mobs.row(0).death;
    try t.expectEqual(art_mobs_crab.death.cell(0), sprite(&game, 0).cell);
    mobs.timer[0] = 0;
    try t.expectEqual(
        art_mobs_crab.death.cell(art_mobs_crab.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a collie shows its move's frame on its feet; its whistle blinks with the called lamp" {
    const t = std.testing;
    var game = Game.init();
    const home = overworld.baked.mob_homes[0];
    systems_test_util.arena(&game, &.{ home, .{ home[0] + 40, home[1] } }, &.{ .collie, .grazer });
    const mobs = &game.mobs;
    try t.expectEqual(@as(?usize, 0), mobs.herd.leader(mobs, 1));
    mobs.state[0] = .windup;
    mobs.pick[0] = @backingInt(entities_mobs_collie.Move.drive);
    mobs.face[0] = .{ 1, 0.2 };
    const drawn = sprite(&game, 0);
    const wind = art_mobs_collie.drive.get(.right).cell(@backingInt(art_mobs_collie.Drive.wind));
    try t.expectEqual(wind, drawn.cell);
    try t.expectEqual(mobs.pos[0][1] + 32 - art_mobs_collie.feet_up, engine_cull.feet(drawn));
    mobs.face[0] = .{ -1, 0.2 };
    try t.expectEqual(art_mobs_collie.drive.get(.left).cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .alert;
    mobs.face[0] = .{ 0, 1 };
    mobs.herd.set_call(1, EntitiesMobsHerd.call_ticks + 1);
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, step| {
        const gone: u16 = @intCast(step * timings.call_blink_ticks);
        mobs.timer[0] = EntitiesMobsHerd.call_ticks - gone;
        mobs.herd.set_call(1, @intCast(EntitiesMobsHerd.call_ticks + 1 - gone));
        try t.expectEqual(art_mobs_collie.whistle.get(.down).cell(want), sprite(&game, 0).cell);
        var cell: engine_shaders_layout.Cell = @bitCast(sprite(&game, 1).cell);
        cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(cell)) == art_mobs.windup[0]);
    }
    mobs.state[0] = .down;
    mobs.timer[0] = 0;
    try t.expectEqual(
        art_mobs_collie.death.cell(art_mobs_collie.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a banger shows its state's frame on its feet: the snow lamp, asleep, the turn, the wreck" {
    const t = std.testing;
    var game = Game.init();
    systems_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.banger});
    const mobs = &game.mobs;
    mobs.state[0] = .hiss;
    mobs.timer[0] = mobs_banger.snow_ticks;
    const drawn = sprite(&game, 0);
    const snowing = art_mobs_banger.hiss.get(.down).cell(@backingInt(art_mobs_banger.Hiss.snow));
    try t.expectEqual(snowing, drawn.cell);
    try t.expectEqual(mobs.pos[0][1] + 32 - art_mobs_banger.feet_up, engine_cull.feet(drawn));
    mobs.state[0] = .brace;
    mobs.quiet = true;
    const asleep = art_mobs_banger.bang.get(.down).cell(@backingInt(art_mobs_banger.Bang.vent));
    try t.expectEqual(asleep, sprite(&game, 0).cell);
    mobs.state[0] = .turn;
    const turn = mobs.row(0).blast.?.turn;
    mobs.timer[0] = turn;
    const braced = art_mobs_banger.hiss.get(.down).cell(@backingInt(art_mobs_banger.Hiss.braced));
    try t.expectEqual(braced, sprite(&game, 0).cell);
    mobs.timer[0] = turn / 2;
    var want: engine_shaders_layout.Cell = @bitCast(art_mobs_banger.turn_down_right.cell(1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.face[0] = .{ 0, -1 };
    mobs.timer[0] = 1;
    try t.expectEqual(art_mobs_banger.turn_right_up.cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .down;
    mobs.timer[0] = 0;
    mobs.face[0] = .{ 0, 1 };
    try t.expectEqual(
        art_mobs_banger.death.cell(art_mobs_banger.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a chipped mob shows its poise bar over it, dimming at the end, gone when whole" {
    const scene = @import("scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.mobs.n = 1;
    const pos = game.mobs.pos[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ pos[0] - view[0] / 2, pos[1] - view[1] / 2 };
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const row = pos[1] + tops.get(game.mobs.kind[0]) - bar_dy;
    const unhit = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(0, bar_dots(unhit, row, .ink));
    _ = game.mobs.hit(0, .{ pos[0] - 20, pos[1] }, 0, 1);
    const whole: usize = game.mobs.row(0).poise;
    const fill = bar_w * (whole - 1) / whole;
    var list = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(bar_w - fill, bar_dots(list, row, .ink));
    game.mobs.poise_rest[0] = fade_ticks / 2;
    list = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    game.mobs.poise_rest[0] = 0;
    game.mobs.poise[0] = game.mobs.row(0).poise;
    list = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(0, bar_dots(list, row, .ink));
}

fn crab_heard(
    mobs: *EntitiesMobs,
    at: [2]f32,
    until: entities_mobs_types.State,
) [200]?recipes.Id {
    var out: [200]?recipes.Id = @splat(null);
    for (&out, 0..) |*slot, tick_index| {
        if (tick_index > 0 and mobs.state[0] == until) break;
        const tick: u32 = @intCast(tick_index);
        const event = mobs.update(0, at, tick, &overworld.baked.solid, &overworld.baked.cover);
        slot.* = if (entities_mobs_crab.sound(mobs, 0, event, tick)) |heard| heard.sound else null;
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = overworld.baked.mob_homes[0..1];
    var mobs: EntitiesMobs = .init(home, &.{.crab});
    const middle = mobs.middle(0);
    mobs.state[0] = .chase;
    var heard = crab_heard(&mobs, .{ middle[0] + 60, middle[1] }, .windup);
    for (heard[0..24], 0..) |sound, tick| try t.expectEqual(@as(?recipes.Id, switch (tick) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), sound);
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .chase;
    heard = crab_heard(&mobs, .{ middle[0] + 12, middle[1] }, .chase);
    const clamp = entities_mobs_kinds.table.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |sound, tick| {
        var want: ?recipes.Id = null;
        if (tick == 0) want = entities_mobs_cues.mob_sounds.get(.windup);
        if (tick == clamp.windup) want = .crab_clack;
        if (tick == second) want = .crab_clack_b;
        try t.expectEqual(want, sound);
    }
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .guard;
    mobs.timer[0] = 1;
    heard = crab_heard(&mobs, .{ middle[0] + 12, middle[1] }, .recover);
    try t.expectEqual(@as(?recipes.Id, .crab_whirr), heard[0]);
    for (heard[1..]) |sound| try t.expectEqual(@as(?recipes.Id, null), sound);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const tps: f32 = engine_shaders_layout.ticks_per_second;
    const row = entities_mobs_kinds.table.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, recipes.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, recipes.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(audio_sfx.bank.clip(.crab_whirr).len);
    try t.expect(whirr / engine_audio_synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(recipes.crab_cap_lands * tps));
    const last = art_mobs_crab.death.frames - 1;
    const death_frames = art_mobs_crab.death.frames;
    const landed = EngineSheetStrip.countdown_frame(row.death, row.death - lands, death_frames);
    const before = EngineSheetStrip.countdown_frame(row.death, row.death - lands + 1, death_frames);
    try t.expectEqual(last, landed);
    try t.expect(before < last);
}

pub fn eye_light(
    mobs: *const EntitiesMobs,
    statuses: *const EntitiesStatus,
    hour: f32,
    i: usize,
) ?engine_shaders_layout.Light {
    if (statuses.is_stunned(.mob(i))) return null;
    const winding = mobs.state[i] == .windup;
    const snow = mobs.state[i] == .hiss and mobs.timer[i] <= mobs_banger.snow_ticks;
    const flash = mobs.state[i] == .bang;
    const watching = mobs_collie.lamp_open(mobs, i);
    const lamp_on = winding or mobs_lamp.called_lit(mobs, i) or snow or flash or watching;
    if (!lamp_on) return null;

    const pos = mobs.pos[i];
    const at = eye.get(mobs.kind[i]);
    const lamp: u32 = if (flash) mobs_banger.flash_color else mobs_banger.snow_color;
    const color: u32 = color: {
        if (snow or flash) break :color world_lighting.by_night(lamp, hour);
        if (watching) break :color world_lighting.by_night(eye_color, hour);
        if (winding and !mobs.strike(i).parry) break :color snow_color;
        break :color eye_color;
    };
    if (color == 0) return null;

    return .{
        .x = pos[0] + at[0],
        .y = pos[1] + at[1],
        .radius = if (flash) mobs_banger.flash_radius else eye_radius,
        .color = color,
        .height = at[2],
    };
}

test "the mob tops from the ink blob match a scan of every frame's pixels" {
    const tile_px = engine_shaders_layout.tile_px;
    inline for (comptime std.enums.values(entities_mobs_types.Kind)) |kind| {
        const file = kind_files.get(kind);
        const w, const h = file.tiles;
        const size: usize = @intFromFloat(entities_mobs_kinds.table.get(kind).size);
        var top: usize = h * tile_px;
        for (file.on_feet) |frame| {
            const cell: engine_shaders_layout.Cell = @bitCast(frame);
            const left = @as(usize, cell.tx) * tile_px + (w * tile_px - size) / 2;
            const cell_top = @as(usize, cell.ty) * tile_px;
            for (0..h * tile_px) |y| for (0..size) |x| {
                if (art_base_sheet.pixel(left + x, cell_top + y) != 0) top = @min(top, y);
            };
        }
        try std.testing.expectEqual(@as(f32, @floatFromInt(top)), tops.get(kind));
    }
}
