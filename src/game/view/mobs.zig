//! a mob as a sprite: the grazer, the dispatch to the kinds, the poise bar

const std = @import("std");
const lighting = @import("../world/lighting.zig");
const overworld = @import("../world/overworld.zig");
const Game = @import("../Game.zig");
const particles = @import("../fx/particles.zig");
const Mobs = @import("../entities/Mobs.zig");
const sfx = @import("../audio/sfx.zig");
const recipes = @import("recipes");
const tripod = @import("mobs/tripod.zig");
const palette = @import("palette");
const mob_cues = @import("../entities/mobs/cues.zig");
const timings = @import("timings.zig");
const grazer = @import("mobs/grazer.zig");
const crab = @import("mobs/crab.zig");
const collie = @import("mobs/collie.zig");
const banger = @import("mobs/banger.zig");
const kite = @import("mobs/kite.zig");
const pigeonhole = @import("mobs/pigeonhole.zig");
const Sorted = @import("Sorted.zig");
const scene = @import("scene.zig");
const art_banger = @import("../art/mobs/banger.zig");
const art_collie = @import("../art/mobs/collie.zig");
const art_crab = @import("../art/mobs/crab.zig");
const art_ink = @import("../art/base/ink.zig");
const art_kite = @import("../art/mobs/kite.zig");
const art_mobs = @import("../art/mobs.zig");
const art_pigeonhole = @import("../art/mobs/pigeonhole.zig");
const art_sheet = @import("../art/base/sheet.zig");
const art_tripod = @import("../art/mobs/tripod.zig");
const engine = @import("engine");
const mob_types = @import("../entities/mobs/types.zig");
const mob_kinds = @import("../entities/mobs/kinds.zig");
const Herd = @import("../entities/mobs/Herd.zig");
const test_util = @import("../systems/test_util.zig");
pub const eye_radius = 18;
pub const eye_color = 0xff7040;

pub const snow_color = 0xd8ecff;

pub const eye = std.EnumArray(mob_types.Kind, [3]f32).init(.{
    .grazer = .{ 8, 15, 8 },
    .crab = .{ 16, 25, 15 },
    .collie = .{ 16, 25, 8 },
    .banger = .{ 16, 29, 22 },
    .tripod = .{ 24, 42, 33 },
    .kite = .{ 16, 16, 9 },
    .pigeonhole = .{ 16, 28, 33 },
});

pub const tops = std.EnumArray(mob_types.Kind, f32).init(.{
    .grazer = top_of(.grazer, &(art_mobs.walk ++ [_]u32{
        art_mobs.alert,   art_mobs.windup[0], art_mobs.windup[1],
        art_mobs.recover, art_mobs.stagger,
    }), art_mobs.w, 1),
    .crab = top_of(.crab, &crab.on_feet, art_crab.w, 2),
    .collie = top_of(.collie, &collie.on_feet, art_crab.w, 2),
    .banger = top_of(.banger, &banger.on_feet, art_crab.w, 2),
    .tripod = top_of(.tripod, &timings.feet_cells(&.{}, &.{art_tripod.head}), art_tripod.w, 3),
    .kite = top_of(.kite, &kite.on_feet, art_kite.w, 2),
    .pigeonhole = top_of(.pigeonhole, &pigeonhole.on_feet, art_pigeonhole.w, art_pigeonhole.h),
});

fn top_of(comptime k: mob_types.Kind, comptime frames: []const u32, w: usize, h: usize) f32 {
    @setEvalBranchQuota(100_000);
    const size: usize = @intFromFloat(mob_kinds.table.get(k).size);
    var top: usize = h * engine.layout.tile_px;
    for (frames) |f| {
        const c: engine.layout.Cell = @bitCast(f);
        const left = @as(
            usize,
            c.tx,
        ) * engine.layout.tile_px + (w * engine.layout.tile_px - size) / 2;
        top = @min(top, art_ink.top_of(left, left + size, c.ty, h));
    }

    return @floatFromInt(top);
}

/// the poise bar over a chipped mob: its size, its lift and its fade
pub const bar_w = 10;
pub const bar_dy = 2;
pub const fade_ticks = 16;

pub fn sprite(game: *const Game, i: usize) engine.layout.Sprite {
    const mobs = &game.mobs;
    if (mobs.kind[i] == .crab) return crab.sprite(game, i);

    if (mobs.kind[i] == .collie) return collie.sprite(game, i);

    if (mobs.kind[i] == .banger) return banger.sprite(game, i);

    if (mobs.kind[i] == .pigeonhole) return pigeonhole.sprite(game, i);

    if (mobs.kind[i] == .tripod) return tripod.drawn(game, i).legs;
    if (mobs.kind[i] == .kite) return kite.sprite(game, i);
    return grazer.sprite(game, i);
}

// lost its wire's signal, the lamp only catches a short flicker of every blink
pub const lost_blink_ticks = 10;
pub const lost_lit_ticks = 3;

pub fn lamp_lost_dark(tick: u32) bool {
    return tick % lost_blink_ticks >= lost_lit_ticks;
}

pub fn called_lit(mobs: *const Mobs, i: usize) bool {
    const left = mobs.herd.call_of(i);
    return left > 1 and (Herd.call_ticks + 1 - left) / timings.call_blink_ticks % 2 == 0;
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
    const pos = mobs.pos[i];
    const left = pos[0] + (mobs.row(i).size - bar_w) / 2 - particles.origin[0];
    const top = pos[1] + tops.get(mobs.kind[i]) - bar_dy - particles.origin[1];
    for (0..bar_w) |x| {
        const lit = x < fill;
        const cell = particles.shape_cell(.dot, if (lit) color else .ink, lit);
        const at = left + @as(f32, @floatFromInt(x));
        const bar = engine.cell.flat(engine.cell.sprite(at, top, cell, 1, 1));
        sorted.add_keyed(bar, key + Sorted.key_bias.poise_bar);
    }
}

fn bar_dots(list: []const engine.layout.Sprite, row: f32, c: palette.Color) usize {
    var n: usize = 0;
    for (list) |s| {
        const dot = s.cell == particles.shape_cell(.dot, c, c != .ink);
        n += @intFromBool(dot and s.y + particles.origin[1] == row);
    }
    return n;
}

test "a grazer out of its lawn blinks its lamp dark, lit only a short flicker of each blink" {
    const t = std.testing;
    var g = Game.init();
    test_util.arena(&g, &.{overworld.baked.mob_homes[0]}, &.{.grazer});
    g.mobs.state[0] = .blind;
    var lit: u32 = 0;
    for (0..lost_blink_ticks) |k| {
        g.tick = @intCast(k);
        var cell: engine.layout.Cell = @bitCast(sprite(&g, 0).cell);
        cell.flip = false;
        const bits: u32 = @bitCast(cell);
        try t.expect(bits == art_mobs.alert or bits == art_mobs.alert_dark);
        if (bits == art_mobs.alert) lit += 1;
    }
    try t.expectEqual(@as(u32, lost_lit_ticks), lit);
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    const c = art_crab;
    var g = Game.init();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.crab});
    const r = &g.mobs;
    r.state[0] = .guard;
    r.face[0] = .{ -1, 0.5 };
    var sp = sprite(&g, 0);
    try t.expectEqual(c.spin.cell(3), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, engine.cull.feet(sp));
    r.state[0] = .flipped;
    var want: engine.layout.Cell = @bitCast(c.back.cell(g.tick / crab.kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&g, 0).cell);
    r.state[0] = .gap;
    r.face[0] = .{ 0.2, -1 };
    sp = sprite(&g, 0);
    try t.expectEqual(c.clamp.get(.up).cell(@backingInt(c.Clamp.gap)), sp.cell);
    r.state[0] = .down;
    r.face[0] = .{ 0, 1 };
    r.timer[0] = r.row(0).death;
    try t.expectEqual(c.death.cell(0), sprite(&g, 0).cell);
    r.timer[0] = 0;
    try t.expectEqual(c.death.cell(c.death.frames - 1), sprite(&g, 0).cell);
}

test "a collie shows its move's frame on its feet; its whistle blinks with the called lamp" {
    const t = std.testing;
    const c = art_collie;
    var g = Game.init();
    const h = overworld.baked.mob_homes[0];
    test_util.arena(&g, &.{ h, .{ h[0] + 40, h[1] } }, &.{ .collie, .grazer });
    const r = &g.mobs;
    try t.expectEqual(@as(?usize, 0), r.herd.leader(r, 1));
    r.state[0] = .windup;
    r.pick[0] = @backingInt(mob_kinds.CollieMove.drive);
    r.face[0] = .{ 1, 0.2 };
    const sp = sprite(&g, 0);
    try t.expectEqual(c.drive.get(.right).cell(@backingInt(c.Drive.wind)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, engine.cull.feet(sp));
    r.face[0] = .{ -1, 0.2 };
    try t.expectEqual(c.drive.get(.left).cell(0), sprite(&g, 0).cell);
    r.state[0] = .alert;
    r.face[0] = .{ 0, 1 };
    r.herd.set_call(1, Herd.call_ticks + 1);
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, k| {
        const gone: u16 = @intCast(k * timings.call_blink_ticks);
        r.timer[0] = Herd.call_ticks - gone;
        r.herd.set_call(1, @intCast(Herd.call_ticks + 1 - gone));
        try t.expectEqual(c.whistle.get(.down).cell(want), sprite(&g, 0).cell);
        var cell: engine.layout.Cell = @bitCast(sprite(&g, 1).cell);
        cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(cell)) == art_mobs.windup[0]);
    }
    r.state[0] = .down;
    r.timer[0] = 0;
    try t.expectEqual(c.death.cell(c.death.frames - 1), sprite(&g, 0).cell);
}

test "a banger shows its state's frame on its feet: the snow lamp, asleep, the turn, the wreck" {
    const t = std.testing;
    const c = art_banger;
    var g = Game.init();
    test_util.arena(&g, overworld.baked.mob_homes[0..1], &.{.banger});
    const r = &g.mobs;
    r.state[0] = .hiss;
    r.timer[0] = banger.snow_ticks;
    const sp = sprite(&g, 0);
    try t.expectEqual(c.hiss.get(.down).cell(@backingInt(c.Hiss.snow)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, engine.cull.feet(sp));
    r.state[0] = .brace;
    r.quiet = true;
    const asleep = c.bang.get(.down).cell(@backingInt(c.Bang.vent));
    try t.expectEqual(asleep, sprite(&g, 0).cell);
    r.state[0] = .turn;
    const turn = r.row(0).blast.?.turn;
    r.timer[0] = turn;
    const braced = c.hiss.get(.down).cell(@backingInt(c.Hiss.braced));
    try t.expectEqual(braced, sprite(&g, 0).cell);
    r.timer[0] = turn / 2;
    var want: engine.layout.Cell = @bitCast(c.turn_down_right.cell(1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&g, 0).cell);
    r.face[0] = .{ 0, -1 };
    r.timer[0] = 1;
    try t.expectEqual(c.turn_right_up.cell(0), sprite(&g, 0).cell);
    r.state[0] = .down;
    r.timer[0] = 0;
    r.face[0] = .{ 0, 1 };
    try t.expectEqual(c.death.cell(c.death.frames - 1), sprite(&g, 0).cell);
}

test "a chipped mob shows its poise bar over it, dimming at the end, gone when whole" {
    const t = std.testing;
    var g = Game.init();
    g.mobs.n = 1;
    const p = g.mobs.pos[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ p[0] - view[0] / 2, p[1] - view[1] / 2 };
    var buf: [2048]engine.layout.Sprite = undefined;
    const row = p[1] + tops.get(g.mobs.kind[0]) - bar_dy;
    try t.expectEqual(0, bar_dots(scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{}), row, .ink));
    _ = g.mobs.hit(0, .{ p[0] - 20, p[1] }, 0, 1);
    const whole: usize = g.mobs.row(0).poise;
    const fill = bar_w * (whole - 1) / whole;
    var list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(bar_w - fill, bar_dots(list, row, .ink));
    g.mobs.poise_rest[0] = fade_ticks / 2;
    list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    g.mobs.poise_rest[0] = 0;
    g.mobs.poise[0] = g.mobs.row(0).poise;
    try t.expectEqual(0, bar_dots(scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{}), row, .ink));
}

fn crab_heard(r: *Mobs, at: [2]f32, until: mob_types.State) [200]?recipes.Id {
    var out: [200]?recipes.Id = @splat(null);
    for (&out, 0..) |*o, n| {
        if (n > 0 and r.state[0] == until) break;
        const tick: u32 = @intCast(n);
        const event = r.update(0, at, tick, &overworld.baked.solid);
        o.* = mob_cues.crab_sound(r, 0, event, tick);
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = overworld.baked.mob_homes[0..1];
    var r: Mobs = .init(home, &.{.crab});
    const m = r.middle(0);
    r.state[0] = .chase;
    var heard = crab_heard(&r, .{ m[0] + 60, m[1] }, .windup);
    for (heard[0..24], 0..) |h, n| try t.expectEqual(@as(?recipes.Id, switch (n) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), h);
    r = .init(home, &.{.crab});
    r.state[0] = .chase;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .chase);
    const clamp = mob_kinds.table.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |h, n| {
        var want: ?recipes.Id = null;
        if (n == 0) want = mob_cues.mob_sounds.get(.windup);
        if (n == clamp.windup) want = .crab_clack;
        if (n == second) want = .crab_clack_b;
        try t.expectEqual(want, h);
    }
    r = .init(home, &.{.crab});
    r.state[0] = .guard;
    r.timer[0] = 1;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .recover);
    try t.expectEqual(@as(?recipes.Id, .crab_whirr), heard[0]);
    for (heard[1..]) |h| try t.expectEqual(@as(?recipes.Id, null), h);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const tps: f32 = engine.layout.ticks_per_second;
    const row = mob_kinds.table.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, recipes.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, recipes.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(sfx.clip(.crab_whirr).len);
    try t.expect(whirr / @import("engine").synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(recipes.crab_cap_lands * tps));
    const last = art_crab.death.frames - 1;
    const death_frames = art_crab.death.frames;
    try t.expectEqual(last, timings.death_frame(row.death, row.death - lands, death_frames));
    try t.expect(timings.death_frame(row.death, row.death - lands + 1, death_frames) < last);
}

pub fn eye_light(game: *const Game, i: usize) ?engine.layout.Light {
    if (game.statuses.is_stunned(.mob(i))) return null;
    const mobs = &game.mobs;
    const winding = mobs.state[i] == .windup;
    const snow = mobs.state[i] == .hiss and mobs.timer[i] <= banger.snow_ticks;
    const flash = mobs.state[i] == .bang;
    const watching = collie.lamp_open(mobs, i);
    if (!winding and !called_lit(mobs, i) and !snow and !flash and !watching) return null;

    const pos = mobs.pos[i];
    const at = eye.get(mobs.kind[i]);
    const lamp: u32 = if (flash) banger.flash_color else banger.snow_color;
    const color: u32 = color: {
        if (snow or flash) break :color lighting.by_night(lamp, game.hour());
        if (watching) break :color lighting.by_night(eye_color, game.hour());
        if (winding and !mobs.strike(i).parry) break :color snow_color;
        break :color eye_color;
    };
    if (color == 0) return null;

    return .{
        .x = pos[0] + at[0],
        .y = pos[1] + at[1],
        .radius = if (flash) banger.flash_radius else eye_radius,
        .color = color,
        .height = at[2],
    };
}

test "the mob tops from the ink blob match a scan of every frame's pixels" {
    const Row = struct { k: mob_types.Kind, frames: []const u32, w: usize, h: usize };
    const rows = comptime [_]Row{
        .{ .k = .grazer, .frames = &(art_mobs.walk ++ [_]u32{
            art_mobs.alert,   art_mobs.windup[0], art_mobs.windup[1],
            art_mobs.recover, art_mobs.stagger,
        }), .w = art_mobs.w, .h = 1 },
        .{ .k = .crab, .frames = &crab.on_feet, .w = art_crab.w, .h = 2 },
        .{ .k = .collie, .frames = &collie.on_feet, .w = art_crab.w, .h = 2 },
        .{ .k = .banger, .frames = &banger.on_feet, .w = art_crab.w, .h = 2 },
        .{
            .k = .tripod,
            .frames = &timings.feet_cells(&.{}, &.{art_tripod.head}),
            .w = art_tripod.w,
            .h = 3,
        },
    };
    for (rows) |r| {
        const size: usize = @intFromFloat(mob_kinds.table.get(r.k).size);
        var top: usize = r.h * engine.layout.tile_px;
        for (r.frames) |f| {
            const c: engine.layout.Cell = @bitCast(f);
            const left = @as(
                usize,
                c.tx,
            ) * engine.layout.tile_px + (r.w * engine.layout.tile_px - size) / 2;
            for (0..r.h * engine.layout.tile_px) |y| for (0..size) |x| {
                if (art_sheet.pixel(
                    left + x,
                    @as(usize, c.ty) * engine.layout.tile_px + y,
                ) != 0) top = @min(
                    top,
                    y,
                );
            };
        }
        try std.testing.expectEqual(@as(f32, @floatFromInt(top)), tops.get(r.k));
    }
}
