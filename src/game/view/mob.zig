//! a mob as a sprite: the grazer, the dispatch to the kinds, the poise bar

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const daylight = @import("engine:daylight.zig");
const game_overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const game_fx_particle = @import("../fx/particle.zig");
const Mobs = @import("../entity/Mobs.zig");
const audio_sfx = @import("../audio/sfx.zig");
const recipe = @import("recipe");
const palette = @import("palette");
const cue = @import("../entity/mob/cue.zig");
const entity_mob_crab = @import("../entity/mob/crab.zig");
const entity_mob_collie = @import("../entity/mob/collie.zig");
const timing = @import("timing.zig");
const view_mob_crab = @import("mob/crab.zig");
const view_mob_collie = @import("mob/collie.zig");
const view_mob_banger = @import("mob/banger.zig");
const lamp = @import("mob/lamp.zig");
const posed = @import("mob/posed.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const MobSeen = @import("mob/Seen.zig");
const art_mob_banger = @import("../art/mob/banger.zig");
const art_mob_collie = @import("../art/mob/collie.zig");
const art_mob_crab = @import("../art/mob/crab.zig");
const base_ink = @import("../art/base/ink.zig");
const art_mob = @import("../art/mob.zig");
const base_sheet = @import("../art/base/sheet.zig");
const audio_synth = @import("engine:audio/synth.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const entity_mob = @import("../entity/mob.zig");
const mob_kind = @import("../entity/mob/kind.zig");
const Herd = @import("../entity/mob/Herd.zig");
const test_util = @import("../system/test_util.zig");
const Status = @import("../entity/Status.zig");
const eye_radius = 18;
const eye_color = 0xff7040;

const snow_color = 0xd8ecff;

// the kinds' sprite files: each names its lamp's eye or its mouth (x, y, height), its size in
// tiles, the cells it stands on (its top ink row) and its sprite from Seen; a packed one the poses
// it stands in and its stance
const kind_files = std.EnumArray(entity_mob.Kind, type).init(.{
    .grazer = @import("mob/grazer.zig"),
    .crab = @import("mob/crab.zig"),
    .collie = @import("mob/collie.zig"),
    .banger = @import("mob/banger.zig"),
    .tripod = @import("mob/tripod.zig"),
    .kite = @import("mob/kite.zig"),
    .pigeonhole = @import("mob/pigeonhole.zig"),
    .ogre = @import("mob/ogre.zig"),
    .cobra = @import("mob/cobra.zig"),
    .suit = @import("mob/suit.zig"),
    .demon = @import("mob/demon.zig"),
    .berserker = @import("mob/berserker.zig"),
    .butcher = @import("mob/butcher.zig"),
    .sackman = @import("mob/sackman.zig"),
    .lumberjack = @import("mob/lumberjack.zig"),
    .headless = @import("mob/headless.zig"),
    .imp = @import("mob/imp.zig"),
    .hellhound = @import("mob/hellhound.zig"),
    .gunslinger = @import("mob/gunslinger.zig"),
    .wolves = @import("mob/wolves.zig"),
    .vultures = @import("mob/vultures.zig"),
    .beekeeper = @import("mob/beekeeper.zig"),
    .skeleton = @import("mob/skeleton.zig"),
    .hag = @import("mob/hag.zig"),
    .cursed = @import("mob/cursed.zig"),
    .mecha = @import("mob/mecha.zig"),
    .cowboy = @import("mob/cowboy.zig"),
    .gargoyle = @import("mob/gargoyle.zig"),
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
        out.set(kind, if (is_packed(kind))
            posed.top_of(kind, &file.on_feet)
        else
            top_of(kind, &file.on_feet, file.tiles[0], file.tiles[1]));
    }
    break :tops out;
};

/// every kind as it walks, by the way it looks, the middle of its feet on 0, 0: for one who is gone
pub const standing = standing: {
    @setEvalBranchQuota(2_000_000);
    var out: std.EnumArray(entity_mob.Kind, std.EnumArray(SheetStrip.Dir, layout.Sprite)) =
        .initUndefined();
    var mobs: Mobs = .{};
    mobs.n = 1;
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var ways: std.EnumArray(SheetStrip.Dir, layout.Sprite) = .initUndefined();
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            mobs.kind[0] = kind;
            mobs.face[0] = dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
            const seen: MobSeen = .{
                .mobs = &mobs,
                .statuses = &.{},
                .tick = 0,
                .player = &.{ .pos = @splat(0), .prev_pos = @splat(0) },
                .grip = null,
            };
            const file = kind_files.get(kind);
            var one = if (is_packed(kind))
                posed.sprite(kind, &mobs, 0, file.stance(seen, 0))
            else
                file.sprite(seen, 0);
            one.x -= fixed.float_of(mobs.middle(0)[0]);
            one.y -= cull.feet(one);
            ways.set(dir, one);
        }
        out.set(kind, ways);
    }
    break :standing out;
};

fn is_packed(comptime kind: entity_mob.Kind) bool {
    return @hasDecl(kind_files.get(kind), "stance");
}

fn top_of(
    comptime kind: entity_mob.Kind,
    comptime frames: []const u32,
    tiles_w: usize,
    tiles_h: usize,
) f32 {
    @setEvalBranchQuota(100_000);
    const size: usize = @intCast(mob_kind.table.getPtrConst(kind).size);
    var top: usize = tiles_h * layout.tile_px;
    for (frames) |frame| {
        const sheet_cell: layout.Cell = @bitCast(frame);
        const cell_left = @as(usize, sheet_cell.tx) * layout.tile_px;
        const left = cell_left + (tiles_w * layout.tile_px - size) / 2;
        top = @min(top, base_ink.top_of(left, left + size, sheet_cell.ty, tiles_h));
    }

    return @floatFromInt(top);
}

/// the poise bar over a chipped mob: its size, its lift and its fade
pub const bar_w = 10;
pub const bar_dy = 2;
pub const fade_ticks = 16;

fn seen_of(game: *const Game, i: usize) MobSeen {
    return .{
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .tick = game.statuses.shown_tick(.mob(i), game.tick),
        .player = &game.player,
        .grip = game.grip,
    };
}

pub fn sprite(game: *const Game, i: usize) layout.Sprite {
    const seen = seen_of(game, i);
    return switch (game.mobs.kind[i]) {
        inline else => |kind| if (comptime is_packed(kind))
            posed.sprite(kind, &game.mobs, i, kind_files.get(kind).stance(seen, i))
        else
            kind_files.get(kind).sprite(seen, i),
    };
}

/// px mob i is lower than it stands, in the ground or bent, less than 0 as it springs: its bar and
/// signs go with it
pub fn deep(game: *const Game, i: usize) f32 {
    return switch (game.mobs.kind[i]) {
        inline else => |kind| if (comptime is_packed(kind))
            lowered(kind_files.get(kind).stance(seen_of(game, i), i))
        else
            0,
    };
}

fn lowered(stance: anytype) f32 {
    return @floatFromInt(@as(i16, stance.deep) + stance.low - stance.high);
}

/// a flesh mob's own light by night
pub fn own_light(game: *const Game, i: usize) ?layout.Light {
    return switch (game.mobs.kind[i]) {
        inline else => |kind| {
            const file = kind_files.get(kind);
            return if (@hasDecl(file, "light")) file.light(seen_of(game, i), i) else null;
        },
    };
}

/// what a mob's file draws beside its body: the ground it broke, its sweep
pub fn add_beside(sorted: *Sorted, game: *const Game, i: usize) void {
    switch (game.mobs.kind[i]) {
        inline else => |kind| {
            const file = kind_files.get(kind);
            if (@hasDecl(file, "add")) file.add(sorted, seen_of(game, i), i);
        },
    }
}

/// a body has so many layers over it at most
pub const most_skins = posed.most_skins;

/// the layers of its own body over it: they move and are tinted with it
pub fn skins(game: *const Game, i: usize, out: *[most_skins]layout.Sprite) usize {
    return switch (game.mobs.kind[i]) {
        inline else => |kind| {
            const file = kind_files.get(kind);
            return if (@hasDecl(file, "skins")) file.skins(seen_of(game, i), i, out) else 0;
        },
    };
}

/// px a mob struck by what flew at it jumps aside, there and back: it takes the blow alone
pub fn jolt(mobs: *const Mobs, i: usize, tick: u32) f32 {
    const age = tick -% mobs.jolted[i];
    if (mobs.jolted[i] == 0 or age >= jolts.len * jolt_step) return 0;
    return jolts[age / jolt_step];
}

const jolt_step = 2;
const jolts = [_]f32{ 2, -1, 1, -1 };

/// a mob's bars, plate and piles: flat, in their drawn colours whatever the light or shade
pub fn hud(sprite_in: layout.Sprite) layout.Sprite {
    return cell.unlit(cell.flat(sprite_in));
}

pub fn poise_bar(sorted: *Sorted, mobs: *const Mobs, i: usize, key: f32) void {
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
    const left = pos[0] + (mobs.size_px(i) - bar_w) / 2 - game_fx_particle.origin[0];
    const top = pos[1] + tops.get(mobs.kind[i]) - bar_dy - game_fx_particle.origin[1];
    for (0..bar_w) |column| {
        const lit = column < fill;
        const sheet_cell = game_fx_particle.shape_cell(.dot, if (lit) color else .ink, lit);
        const at = left + @as(f32, @floatFromInt(column));
        const bar = hud(cell.sprite(at, top, sheet_cell, 1, 1));
        sorted.add_keyed(bar, key + key_bias.overhead);
    }
}

fn bar_dots(list: []const layout.Sprite, row: f32, color: palette.Color) usize {
    var count: usize = 0;
    for (list) |drawn| {
        const dot = drawn.cell == game_fx_particle.shape_cell(.dot, color, color != .ink);
        count += @intFromBool(dot and drawn.y + game_fx_particle.origin[1] == row);
    }
    return count;
}

test "a grazer out of its lawn blinks its lamp dark, lit only a short flicker of each blink" {
    const t = std.testing;
    var game = Game.init();
    test_util.arena(&game, &.{game_overworld.built.mob_homes[0]}, &.{.grazer});
    game.mobs.state[0] = .blind;
    var lit: u32 = 0;
    for (0..lamp.lost_blink_ticks) |tick| {
        game.tick = @intCast(tick);
        var sheet_cell: layout.Cell = @bitCast(sprite(&game, 0).cell);
        sheet_cell.flip = false;
        const bits: u32 = @bitCast(sheet_cell);
        try t.expect(bits == art_mob.alert or bits == art_mob.alert_dark);
        if (bits == art_mob.alert) lit += 1;
    }
    try t.expectEqual(@as(u32, lamp.lost_lit_ticks), lit);
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    var game = Game.init();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    const mobs = &game.mobs;
    mobs.state[0] = .guard;
    mobs.face[0] = fixed.from_floats(.{ -1, 0.5 });
    var drawn = sprite(&game, 0);
    try t.expectEqual(art_mob_crab.spin.cell(3), drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_crab.feet_up, cull.feet(drawn));
    mobs.state[0] = .flipped;
    var want: layout.Cell =
        @bitCast(art_mob_crab.back.cell(game.tick / view_mob_crab.kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.state[0] = .gap;
    mobs.face[0] = fixed.from_floats(.{ 0.2, -1 });
    drawn = sprite(&game, 0);
    try t.expectEqual(
        art_mob_crab.clamp.get(.up).cell(@backingInt(art_mob_crab.Clamp.gap)),
        drawn.cell,
    );
    mobs.state[0] = .down;
    mobs.face[0] = .{ 0, fixed.one };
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
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 40, home[1] } }, &.{ .collie, .grazer });
    const mobs = &game.mobs;
    try t.expectEqual(@as(?usize, 0), mobs.herd.leader(mobs, 1));
    mobs.state[0] = .windup;
    mobs.pick[0] = @backingInt(entity_mob_collie.Move.drive);
    mobs.face[0] = fixed.from_floats(.{ 1, 0.2 });
    const drawn = sprite(&game, 0);
    const wind = art_mob_collie.drive.get(.right).cell(@backingInt(art_mob_collie.Drive.wind));
    try t.expectEqual(wind, drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_collie.feet_up, cull.feet(drawn));
    mobs.face[0] = fixed.from_floats(.{ -1, 0.2 });
    try t.expectEqual(art_mob_collie.drive.get(.left).cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .alert;
    mobs.face[0] = .{ 0, fixed.one };
    mobs.herd.set_call(1, Herd.call_ticks + 1);
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, step| {
        const gone: u16 = @intCast(step * timing.call_blink_ticks);
        mobs.timer[0] = Herd.call_ticks - gone;
        mobs.herd.set_call(1, @intCast(Herd.call_ticks + 1 - gone));
        try t.expectEqual(art_mob_collie.whistle.get(.down).cell(want), sprite(&game, 0).cell);
        var sheet_cell: layout.Cell = @bitCast(sprite(&game, 1).cell);
        sheet_cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(sheet_cell)) == art_mob.windup[0]);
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
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.banger});
    const mobs = &game.mobs;
    mobs.state[0] = .hiss;
    mobs.timer[0] = view_mob_banger.snow_ticks;
    const drawn = sprite(&game, 0);
    const snowing = art_mob_banger.hiss.get(.down).cell(@backingInt(art_mob_banger.Hiss.snow));
    try t.expectEqual(snowing, drawn.cell);
    try t.expectEqual(mobs.drawn_at(0)[1] + 32 - art_mob_banger.feet_up, cull.feet(drawn));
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
    var want: layout.Cell = @bitCast(art_mob_banger.turn_down_right.cell(1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&game, 0).cell);
    mobs.face[0] = .{ 0, -fixed.one };
    mobs.timer[0] = 1;
    try t.expectEqual(art_mob_banger.turn_right_up.cell(0), sprite(&game, 0).cell);
    mobs.state[0] = .down;
    mobs.timer[0] = 0;
    mobs.face[0] = .{ 0, fixed.one };
    try t.expectEqual(
        art_mob_banger.death.cell(art_mob_banger.death.frames - 1),
        sprite(&game, 0).cell,
    );
}

test "a chipped mob shows its poise bar over it, dimming at the end, gone when whole" {
    const view_scene = @import("scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.mobs.n = 1;
    const pos = game.mobs.drawn_at(0);
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ pos[0] - view[0] / 2, pos[1] - view[1] / 2 };
    var buf: [2048]layout.Sprite = undefined;
    const row = pos[1] + tops.get(game.mobs.kind[0]) - bar_dy;
    const unhit = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(0, bar_dots(unhit, row, .ink));
    const blow_from = fixed.from_px(fixed.px(game.mobs.pos[0]) - @Vector(2, i32){ 20, 0 });
    _ = game.mobs.hit(0, blow_from, 0, 1);
    const whole: usize = game.mobs.row(0).poise;
    const fill = bar_w * (whole - 1) / whole;
    var list = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(bar_w - fill, bar_dots(list, row, .ink));
    game.mobs.poise_rest[0] = fade_ticks / 2;
    list = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    game.mobs.poise_rest[0] = 0;
    game.mobs.poise[0] = game.mobs.row(0).poise;
    list = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(0, bar_dots(list, row, .ink));
}

fn crab_heard(
    mobs: *Mobs,
    target: @Vector(2, i32),
    until: entity_mob.State,
) [200]?recipe.Id {
    var out: [200]?recipe.Id = @splat(null);
    for (&out, 0..) |*slot, tick_index| {
        if (tick_index > 0 and mobs.state[0] == until) break;
        const tick: u32 = @intCast(tick_index);
        const event = mobs.update(
            0,
            target,
            tick,
            &game_overworld.grids.solid,
            &game_overworld.grids.cover,
        );
        slot.* = if (entity_mob_crab.sound(mobs, 0, event, tick)) |heard| heard.sound else null;
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = game_overworld.built.mob_homes[0..1];
    var mobs: Mobs = .init(home, &.{.crab});
    const middle = mobs.middle(0);
    mobs.state[0] = .chase;
    var heard = crab_heard(&mobs, middle + fixed.from_px(.{ 60, 0 }), .windup);
    for (heard[0..24], 0..) |sound, tick| try t.expectEqual(@as(?recipe.Id, switch (tick) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), sound);
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .chase;
    heard = crab_heard(&mobs, middle + fixed.from_px(.{ 12, 0 }), .chase);
    const clamp = mob_kind.table.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |sound, tick| {
        var want: ?recipe.Id = null;
        if (tick == 0) want = cue.mob_sounds.get(.windup);
        if (tick == clamp.windup) want = .crab_clack;
        if (tick == second) want = .crab_clack_b;
        try t.expectEqual(want, sound);
    }
    mobs = .init(home, &.{.crab});
    mobs.state[0] = .guard;
    mobs.timer[0] = 1;
    heard = crab_heard(&mobs, middle + fixed.from_px(.{ 12, 0 }), .recover);
    try t.expectEqual(@as(?recipe.Id, .crab_whirr), heard[0]);
    for (heard[1..]) |sound| try t.expectEqual(@as(?recipe.Id, null), sound);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const tps: f32 = layout.ticks_per_second;
    const row = mob_kind.table.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, recipe.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, recipe.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(audio_sfx.bank.clip(.crab_whirr).len);
    try t.expect(whirr / audio_synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(recipe.crab_cap_lands * tps));
    const last = art_mob_crab.death.frames - 1;
    const death_frames = art_mob_crab.death.frames;
    const landed = SheetStrip.countdown_frame(row.death, row.death - lands, death_frames);
    const before = SheetStrip.countdown_frame(row.death, row.death - lands + 1, death_frames);
    try t.expectEqual(last, landed);
    try t.expect(before < last);
}

pub fn eye_light(
    mobs: *const Mobs,
    statuses: *const Status,
    sun: [3]f32,
    i: usize,
) ?layout.Light {
    // flesh has no lamp to tell by
    if (mobs.row(i).bleeds != .oil or statuses.is_stunned(.mob(i))) return null;
    const winding = mobs.state[i] == .windup;
    const snow = mobs.state[i] == .hiss and mobs.timer[i] <= view_mob_banger.snow_ticks;
    const flash = mobs.state[i] == .bang;
    const watching = view_mob_collie.lamp_open(mobs, i);
    const lamp_on = winding or lamp.called_lit(mobs, i) or snow or flash or watching;
    if (!lamp_on) return null;

    const pos = mobs.drawn_at(i);
    const at = eye.get(mobs.kind[i]);
    const lamp_color: u32 = if (flash) view_mob_banger.flash_color else view_mob_banger.snow_color;
    const color: u32 = color: {
        if (snow or flash) break :color daylight.by_night(lamp_color, sun);
        if (watching) break :color daylight.by_night(eye_color, sun);
        if (winding and !mobs.strike(i).parry) break :color snow_color;
        // by day a warm light is a mesh of red dots: the grass goes a step brighter instead
        const warm = daylight.by_night(eye_color, sun);
        break :color if (warm == 0) layout.raises else warm;
    };
    if (color == 0) return null;

    return .{
        .x = pos[0] + at[0],
        .y = pos[1] + at[1],
        .radius = if (flash) view_mob_banger.flash_radius else eye_radius,
        .color = color,
        .height = at[2],
    };
}

test "a wind up he can parry: by day it lifts the grass, by night its red eye lights it" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 40);
    game.mobs.state[0] = .windup;
    try t.expect(game.mobs.strike(0).parry);
    for ([_][3]f32{ .{ 1, 1, 1 }, .{ 0, 0, 0 } }, [_]u32{ layout.raises, eye_color }) |sun, color| {
        try t.expectEqual(color, eye_light(&game.mobs, &game.statuses, sun, 0).?.color);
    }
}

test "the mob tops from the ink blob match a scan of every frame's pixels" {
    const tile_px = layout.tile_px;
    inline for (comptime std.enums.values(entity_mob.Kind)) |kind| {
        if (comptime is_packed(kind)) continue;
        const file = kind_files.get(kind);
        const w, const h = file.tiles;
        const size: usize = @intCast(mob_kind.table.get(kind).size);
        var top: usize = h * tile_px;
        for (file.on_feet) |frame| {
            const sheet_cell: layout.Cell = @bitCast(frame);
            const left = @as(usize, sheet_cell.tx) * tile_px + (w * tile_px - size) / 2;
            const cell_top = @as(usize, sheet_cell.ty) * tile_px;
            for (0..h * tile_px) |y| for (0..size) |x| {
                if (base_sheet.pixel(left + x, cell_top + y) != 0) top = @min(top, y);
            };
        }
        try std.testing.expectEqual(@as(f32, @floatFromInt(top)), tops.get(kind));
    }
}
