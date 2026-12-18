//! a mob as a sprite: the grazer, the dispatch to the kinds, the poise bar

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const world_lighting = @import("../world/lighting.zig");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const fx_particle = @import("../fx/particle.zig");
const EntityMobs = @import("../entity/Mobs.zig");
const audio_sfx = @import("../audio/sfx.zig");
const recipe = @import("recipe");
const palette = @import("palette");
const entity_mob_cue = @import("../entity/mob/cue.zig");
const entity_mob_crab = @import("../entity/mob/crab.zig");
const entity_mob_collie = @import("../entity/mob/collie.zig");
const timing = @import("timing.zig");
const mob_crab = @import("mob/crab.zig");
const mob_collie = @import("mob/collie.zig");
const mob_banger = @import("mob/banger.zig");
const mob_lamp = @import("mob/lamp.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const MobSeen = @import("mob/Seen.zig");
const art_mob_banger = @import("../art/mob/banger.zig");
const art_mob_collie = @import("../art/mob/collie.zig");
const art_mob_crab = @import("../art/mob/crab.zig");
const art_base_ink = @import("../art/base/ink.zig");
const art_mob = @import("../art/mob.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const entity_mob = @import("../entity/mob.zig");
const entity_mob_kind = @import("../entity/mob/kind.zig");
const EntityMobHerd = @import("../entity/mob/Herd.zig");
const system_test_util = @import("../system/test_util.zig");
const EntityStatus = @import("../entity/Status.zig");
const eye_radius = 18;
pub const eye_color = 0xff7040;

const snow_color = 0xd8ecff;

// the kinds' sprite files: each names its lamp's eye (x, y, height), its size in tiles, the
// cells it stands on (its top ink row) and its sprite from Seen
const kind_files = std.EnumArray(entity_mob.Kind, type).init(.{
    .grazer = @import("mob/grazer.zig"),
    .crab = @import("mob/crab.zig"),
    .collie = @import("mob/collie.zig"),
    .banger = @import("mob/banger.zig"),
    .tripod = @import("mob/tripod.zig"),
    .kite = @import("mob/kite.zig"),
    .pigeonhole = @import("mob/pigeonhole.zig"),
});

pub const eye = eye: {
    var out: std.enums.EnumArray(entity_mob.Kind, [3]f32) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| out.set(kind, kind_files.get(kind).eye);
    break :eye out;
};

pub const tops = tops: {
    var out: std.enums.EnumArray(entity_mob.Kind, f32) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| {
        const file = kind_files.get(kind);
        out.set(kind, top_of(kind, &file.on_feet, file.tiles[0], file.tiles[1]));
    }
    break :tops out;
};

fn top_of(
    comptime kind: entity_mob.Kind,
    comptime frames: []const u32,
    tiles_w: usize,
    tiles_h: usize,
) f32 {
    @setEvalBranchQuota(100_000);
    const size: usize = @intCast(entity_mob_kind.table.getPtrConst(kind).size);
    var top: usize = tiles_h * engine_shader_layout.tile_px;
    for (frames) |frame| {
        const cell: engine_shader_layout.Cell = @bitCast(frame);
        const cell_left = @as(usize, cell.tx) * engine_shader_layout.tile_px;
        const left = cell_left + (tiles_w * engine_shader_layout.tile_px - size) / 2;
        top = @min(top, art_base_ink.top_of(left, left + size, cell.ty, tiles_h));
    }

    return @floatFromInt(top);
}

/// the poise bar over a chipped mob: its size, its lift and its fade
pub const bar_w = 10;
pub const bar_dy = 2;
pub const fade_ticks = 16;

pub fn sprite(game: *const Game, i: usize) engine_shader_layout.Sprite {
    const seen: MobSeen = .{
        .mobs = &game.mobs,
        .tick = game.tick,
        .player = &game.player,
        .grip = game.grip,
    };
    return switch (game.mobs.kind[i]) {
        inline else => |kind| kind_files.get(kind).sprite(seen, i),
    };
}

/// a mob's bars, plate and piles: flat, in their drawn colours whatever the light or shade
pub fn hud(sprite_in: engine_shader_layout.Sprite) engine_shader_layout.Sprite {
    return engine_sheet_cell.unlit(engine_sheet_cell.flat(sprite_in));
}

pub fn poise_bar(sorted: *EngineSorted, mobs: *const EntityMobs, i: usize, key: f32) void {
    const rest = mobs.poise_rest[i];
    if (rest == 0 or !mobs.alive(i)) return;
    const fill = bar_w * @as(u32, mobs.poise[i]) / mobs.row(i).poise;
    const half = fade_ticks / 2;
    const color: palette.Color = color: {
        if (rest > fade_ticks) break :color .sand;
        if (rest > half) break :color .orange;
        break :color .rust;
    };
    const pos = mobs.drawn_at(i);
    const left = pos[0] + (mobs.size_px(i) - bar_w) / 2 - fx_particle.origin[0];
    const top = pos[1] + tops.get(mobs.kind[i]) - bar_dy - fx_particle.origin[1];
    for (0..bar_w) |column| {
        const lit = column < fill;
        const cell = fx_particle.shape_cell(.dot, if (lit) color else .ink, lit);
        const at = left + @as(f32, @floatFromInt(column));
        const bar = hud(engine_sheet_cell.sprite(at, top, cell, 1, 1));
        sorted.add_keyed(bar, key + key_bias.overhead);
    }
}

fn bar_dots(list: []const engine_shader_layout.Sprite, row: f32, color: palette.Color) usize {
    var count: usize = 0;
    for (list) |drawn| {
        const dot = drawn.cell == fx_particle.shape_cell(.dot, color, color != .ink);
        count += @intFromBool(dot and drawn.y + fx_particle.origin[1] == row);
    }
    return count;
}

test "a grazer out of its lawn blinks its lamp dark, lit only a short flicker of each blink" {
    const t = std.testing;
    var game = Game.init();
    system_test_util.arena(&game, &.{overworld.baked.mob_homes[0]}, &.{.grazer});
    game.mobs.state[0] = .blind;
    var lit: u32 = 0;
    for (0..mob_lamp.lost_blink_ticks) |tick| {
        game.tick = @intCast(tick);
        var cell: engine_shader_layout.Cell = @bitCast(sprite(&game, 0).cell);
        cell.flip = false;
        const bits: u32 = @bitCast(cell);
        try t.expect(bits == art_mob.alert or bits == art_mob.alert_dark);
        if (bits == art_mob.alert) lit += 1;
    }
    try t.expectEqual(@as(u32, mob_lamp.lost_lit_ticks), lit);
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    var game = Game.init();
    system_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    const mobs = &game.mobs;
    mobs.state[0] = .guard;
    mobs.face[0] = engine_fixed.from_floats(.{ -1, 0.5 });
    var drawn = sprite(&game, 0);
    try t.expectEqual(art_mob_crab.spin.cell(3), drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_crab.feet_up, engine_cull.feet(drawn));
    mobs.state[0] = .flipped;
    var want: engine_shader_layout.Cell =
        @bitCast(art_mob_crab.back.cell(game.tick / mob_crab.kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.state[0] = .gap;
    mobs.face[0] = engine_fixed.from_floats(.{ 0.2, -1 });
    drawn = sprite(&game, 0);
    try t.expectEqual(
        art_mob_crab.clamp.get(.up).cell(@backingInt(art_mob_crab.Clamp.gap)),
        drawn.cell,
    );
    mobs.state[0] = .down;
    mobs.face[0] = .{ 0, engine_fixed.one };
    mobs.timer[0] = mobs.row(0).death;
    try t.expectEqual(art_mob_crab.death.cell(0), sprite(&game, 0).cell);
    mobs.timer[0] = 0;
    try t.expectEqual(
        art_mob_crab.death.cell(art_mob_crab.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a collie shows its move's frame on its feet; its whistle blinks with the called lamp" {
    const t = std.testing;
    var game = Game.init();
    const home = overworld.baked.mob_homes[0];
    system_test_util.arena(&game, &.{ home, .{ home[0] + 40, home[1] } }, &.{ .collie, .grazer });
    const mobs = &game.mobs;
    try t.expectEqual(@as(?usize, 0), mobs.herd.leader(mobs, 1));
    mobs.state[0] = .windup;
    mobs.pick[0] = @backingInt(entity_mob_collie.Move.drive);
    mobs.face[0] = engine_fixed.from_floats(.{ 1, 0.2 });
    const drawn = sprite(&game, 0);
    const wind = art_mob_collie.drive.get(.right).cell(@backingInt(art_mob_collie.Drive.wind));
    try t.expectEqual(wind, drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_collie.feet_up, engine_cull.feet(drawn));
    mobs.face[0] = engine_fixed.from_floats(.{ -1, 0.2 });
    try t.expectEqual(art_mob_collie.drive.get(.left).cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .alert;
    mobs.face[0] = .{ 0, engine_fixed.one };
    mobs.herd.set_call(1, EntityMobHerd.call_ticks + 1);
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, step| {
        const gone: u16 = @intCast(step * timing.call_blink_ticks);
        mobs.timer[0] = EntityMobHerd.call_ticks - gone;
        mobs.herd.set_call(1, @intCast(EntityMobHerd.call_ticks + 1 - gone));
        try t.expectEqual(art_mob_collie.whistle.get(.down).cell(want), sprite(&game, 0).cell);
        var cell: engine_shader_layout.Cell = @bitCast(sprite(&game, 1).cell);
        cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(cell)) == art_mob.windup[0]);
    }
    mobs.state[0] = .down;
    mobs.timer[0] = 0;
    try t.expectEqual(
        art_mob_collie.death.cell(art_mob_collie.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a banger shows its state's frame on its feet: the snow lamp, asleep, the turn, the wreck" {
    const t = std.testing;
    var game = Game.init();
    system_test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.banger});
    const mobs = &game.mobs;
    mobs.state[0] = .hiss;
    mobs.timer[0] = mob_banger.snow_ticks;
    const drawn = sprite(&game, 0);
    const snowing = art_mob_banger.hiss.get(.down).cell(@backingInt(art_mob_banger.Hiss.snow));
    try t.expectEqual(snowing, drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_banger.feet_up, engine_cull.feet(drawn));
    mobs.state[0] = .brace;
    mobs.quiet = true;
    const asleep = art_mob_banger.bang.get(.down).cell(@backingInt(art_mob_banger.Bang.vent));
    try t.expectEqual(asleep, sprite(&game, 0).cell);
    mobs.state[0] = .turn;
    const turn = mobs.row(0).blast.?.turn;
    mobs.timer[0] = turn;
    const braced = art_mob_banger.hiss.get(.down).cell(@backingInt(art_mob_banger.Hiss.braced));
    try t.expectEqual(braced, sprite(&game, 0).cell);
    mobs.timer[0] = turn / 2;
    var want: engine_shader_layout.Cell = @bitCast(art_mob_banger.turn_down_right.cell(1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.face[0] = .{ 0, -engine_fixed.one };
    mobs.timer[0] = 1;
    try t.expectEqual(art_mob_banger.turn_right_up.cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .down;
    mobs.timer[0] = 0;
    mobs.face[0] = .{ 0, engine_fixed.one };
    try t.expectEqual(
        art_mob_banger.death.cell(art_mob_banger.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a chipped mob shows its poise bar over it, dimming at the end, gone when whole" {
    const scene = @import("scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.mobs.n = 1;
    const pos = game.mobs.drawn_at(0);
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ pos[0] - view[0] / 2, pos[1] - view[1] / 2 };
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const row = pos[1] + tops.get(game.mobs.kind[0]) - bar_dy;
    const unhit = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(0, bar_dots(unhit, row, .ink));
    _ = game.mobs.hit(0, engine_fixed.from_floats(.{ pos[0] - 20, pos[1] }), 0, 1);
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
    mobs: *EntityMobs,
    at: [2]f32,
    until: entity_mob.State,
) [200]?recipe.Id {
    var out: [200]?recipe.Id = @splat(null);
    for (&out, 0..) |*slot, tick_index| {
        if (tick_index > 0 and mobs.state[0] == until) break;
        const tick: u32 = @intCast(tick_index);
        const target = engine_fixed.from_floats(at);
        const event = mobs.update(0, target, tick, &overworld.baked.solid, &overworld.baked.cover);
        slot.* = if (entity_mob_crab.sound(mobs, 0, event, tick)) |heard| heard.sound else null;
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = overworld.baked.mob_homes[0..1];
    var mobs: EntityMobs = .init(home, &.{.crab});
    const middle = engine_fixed.to_float(mobs.middle(0));
    mobs.state[0] = .chase;
    var heard = crab_heard(&mobs, .{ middle[0] + 60, middle[1] }, .windup);
    for (heard[0..24], 0..) |sound, tick| try t.expectEqual(@as(?recipe.Id, switch (tick) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), sound);
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .chase;
    heard = crab_heard(&mobs, .{ middle[0] + 12, middle[1] }, .chase);
    const clamp = entity_mob_kind.table.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |sound, tick| {
        var want: ?recipe.Id = null;
        if (tick == 0) want = entity_mob_cue.mob_sounds.get(.windup);
        if (tick == clamp.windup) want = .crab_clack;
        if (tick == second) want = .crab_clack_b;
        try t.expectEqual(want, sound);
    }
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .guard;
    mobs.timer[0] = 1;
    heard = crab_heard(&mobs, .{ middle[0] + 12, middle[1] }, .recover);
    try t.expectEqual(@as(?recipe.Id, .crab_whirr), heard[0]);
    for (heard[1..]) |sound| try t.expectEqual(@as(?recipe.Id, null), sound);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const tps: f32 = engine_shader_layout.ticks_per_second;
    const row = entity_mob_kind.table.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, recipe.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, recipe.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(audio_sfx.bank.clip(.crab_whirr).len);
    try t.expect(whirr / engine_audio_synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(recipe.crab_cap_lands * tps));
    const last = art_mob_crab.death.frames - 1;
    const death_frames = art_mob_crab.death.frames;
    const landed = EngineSheetStrip.countdown_frame(row.death, row.death - lands, death_frames);
    const before = EngineSheetStrip.countdown_frame(row.death, row.death - lands + 1, death_frames);
    try t.expectEqual(last, landed);
    try t.expect(before < last);
}

pub fn eye_light(
    mobs: *const EntityMobs,
    statuses: *const EntityStatus,
    hour: f32,
    i: usize,
) ?engine_shader_layout.Light {
    if (statuses.is_stunned(.mob(i))) return null;
    const winding = mobs.state[i] == .windup;
    const snow = mobs.state[i] == .hiss and mobs.timer[i] <= mob_banger.snow_ticks;
    const flash = mobs.state[i] == .bang;
    const watching = mob_collie.lamp_open(mobs, i);
    const lamp_on = winding or mob_lamp.called_lit(mobs, i) or snow or flash or watching;
    if (!lamp_on) return null;

    const pos = mobs.drawn_at(i);
    const at = eye.get(mobs.kind[i]);
    const lamp: u32 = if (flash) mob_banger.flash_color else mob_banger.snow_color;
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
        .radius = if (flash) mob_banger.flash_radius else eye_radius,
        .color = color,
        .height = at[2],
    };
}

test "the mob tops from the ink blob match a scan of every frame's pixels" {
    const tile_px = engine_shader_layout.tile_px;
    inline for (comptime std.enums.values(entity_mob.Kind)) |kind| {
        const file = kind_files.get(kind);
        const w, const h = file.tiles;
        const size: usize = @intCast(entity_mob_kind.table.get(kind).size);
        var top: usize = h * tile_px;
        for (file.on_feet) |frame| {
            const cell: engine_shader_layout.Cell = @bitCast(frame);
            const left = @as(usize, cell.tx) * tile_px + (w * tile_px - size) / 2;
            const cell_top = @as(usize, cell.ty) * tile_px;
            for (0..h * tile_px) |y| for (0..size) |x| {
                if (art_base_sheet.pixel(left + x, cell_top + y) != 0) top = @min(top, y);
            };
        }
        try std.testing.expectEqual(@as(f32, @floatFromInt(top)), tops.get(kind));
    }
}
