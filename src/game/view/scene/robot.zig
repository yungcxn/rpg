//! a robot as a sprite: the grazer, the dispatch to the kinds, the poise bar

const std = @import("std");
const art = @import("../../art/art.zig");
const lighting = @import("../../land/lighting.zig");
const world_mod = @import("../../land/world.zig");
const Game = @import("../../Game.zig");
const particles = @import("../../land/particles.zig");
const robots_mod = @import("../../machines/robots.zig");
const sfx = @import("../../audio/sfx.zig");
const tripod = @import("tripod.zig");
const palette = @import("palette");
const machine_sounds = @import("../../machines/robots/sounds.zig");
const common = @import("frames.zig");
const cull = @import("cull.zig");
const crab = @import("crab.zig");
const collie = @import("collie.zig");
const banger = @import("banger.zig");
const kite = @import("kite.zig");
const pigeonhole = @import("pigeonhole.zig");
const Dynamic = @import("dynamic.zig");
const poise = @import("poise.zig");
const scene = @import("../scene.zig");
const Dir = art.Dir;
const tile_px = art.tile_px;
pub const eye_radius = 18;
pub const eye_color = 0xff7040;

pub const snow_color = 0xd8ecff;

pub const eye = std.EnumArray(robots_mod.Kind, [3]f32).init(.{
    .grazer = .{ 8, 15, 8 },
    .crab = .{ 16, 25, 15 },
    .collie = .{ 16, 25, 8 },
    .banger = .{ 16, 29, 22 },
    .tripod = .{ 24, 42, 33 },
    .kite = .{ 16, 16, 9 },
    .pigeonhole = .{ 16, 28, 33 },
});

pub const tops = std.EnumArray(robots_mod.Kind, f32).init(.{
    .grazer = top_of(.grazer, &(art.robot.walk ++ [_]u32{
        art.robot.alert,   art.robot.windup[0], art.robot.windup[1],
        art.robot.recover, art.robot.stagger,
    }), art.robot.w, 1),
    .crab = top_of(.crab, &crab.on_feet, art.crab.w, 2),
    .collie = top_of(.collie, &collie.on_feet, art.collie.w, 2),
    .banger = top_of(.banger, &banger.on_feet, art.banger.w, 2),
    .tripod = top_of(.tripod, &common.feet_cells(&.{}, &.{art.tripod.head}), art.tripod.w, 3),
    .kite = top_of(.kite, &kite.on_feet, art.kite.w, 2),
    .pigeonhole = top_of(.pigeonhole, &pigeonhole.on_feet, art.pigeonhole.w, art.pigeonhole.h),
});

fn top_of(comptime k: robots_mod.Kind, comptime frames: []const u32, w: usize, h: usize) f32 {
    @setEvalBranchQuota(100_000);
    const size: usize = @intFromFloat(robots_mod.creatures.get(k).size);
    var top: usize = h * tile_px;
    for (frames) |f| {
        const c: art.Cell = @bitCast(f);
        const left = @as(usize, c.tx) * tile_px + (w * tile_px - size) / 2;
        top = @min(top, art.ink.top_of(left, left + size, c.ty, h));
    }

    return @floatFromInt(top);
}

// FIXME: the grazer is drawn inline in the kinds' dispatcher while every other kind has its file
// (crab, collie, banger, kite, pigeonhole, tripod): grazer.zig, and this file only dispatches
// and draws the shared poise bar and eyes
pub fn sprite(game: *const Game, i: usize) art.Sprite {
    const robots = &game.robots;
    if (robots.kind[i] == .crab) return crab.sprite(game, i);

    if (robots.kind[i] == .collie) return collie.sprite(game, i);

    if (robots.kind[i] == .banger) return banger.sprite(game, i);

    if (robots.kind[i] == .pigeonhole) return pigeonhole.sprite(game, i);

    if (robots.kind[i] == .tripod) return tripod.drawn(game, i).legs;
    if (robots.kind[i] == .kite) return kite.sprite(game, i);
    const pos = robots.pos[i];
    const me = game.player.feet();
    const lunge_left = robots.aim[i][0] < 0;
    const turning = game.tick / robots.row(i).lawn.?.turn_ticks % 2 == 0;
    const left = if (robots.state[i] == .lunge)
        lunge_left
    else if (robots.state[i] == .blind)
        turning
    else
        me[0] + me[2] / 2 < pos[0] + grazer_center;
    const step = game.tick / common.walk_ticks % art.robot.walk.len;
    const shiver = game.tick / common.shiver_ticks % art.robot.windup.len;
    var cell: art.Cell = @bitCast(switch (robots.state[i]) {
        .patrol, .chase => if (called_lit(robots, i))
            art.robot.windup[0]
        else if (robots.quiet and !robots.walked[i])
            art.robot.walk[0]
        else
            art.robot.walk[step],
        .alert => art.robot.alert,
        .blind => if (lamp_lost_dark(game.tick)) art.robot.alert_dark else art.robot.alert,
        .windup => art.robot.windup[shiver],
        .lunge => art.robot.lunge,
        .recover => art.robot.recover,
        .stagger, .open => art.robot.stagger,
        .down => art.robot.wreck,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .roll, .fetch, .file => unreachable,
    });

    cell.flip = left;
    const width = art.robot.w;
    return art.sprite(pos[0] - (width - 1) * tile_px / 2, pos[1], @bitCast(cell), width, 1);
}

// lost its wire's signal, the lamp only catches a short flicker of every blink
pub const lost_blink_ticks = 10;
pub const lost_lit_ticks = 3;

pub fn lamp_lost_dark(tick: u32) bool {
    return tick % lost_blink_ticks >= lost_lit_ticks;
}

pub fn called_lit(robots: *const robots_mod.Robots, i: usize) bool {
    const left = robots.herd.call_of(i);
    return left > 1 and (robots_mod.call_ticks + 1 - left) / common.call_blink_ticks % 2 == 0;
}

pub fn poise_bar(dyn: *Dynamic, robots: *const robots_mod.Robots, i: usize, key: f32) void {
    const rest = robots.poise_rest[i];
    if (rest == 0 or !robots.alive(i)) return;
    const fill = poise.bar_w * @as(u32, robots.poise[i]) / robots.row(i).poise;
    const half = poise.fade_ticks / 2;
    const color: palette.Color = if (rest > poise.fade_ticks)
        .sand
    else if (rest > half) .orange else .rust;
    const pos = robots.pos[i];
    const left = pos[0] + (robots.row(i).size - poise.bar_w) / 2 - particles.origin[0];
    const top = pos[1] + tops.get(robots.kind[i]) - poise.bar_dy - particles.origin[1];
    for (0..poise.bar_w) |x| {
        const lit = x < fill;
        const cell = particles.shape_cell(.dot, if (lit) color else .ink, lit);
        const at = left + @as(f32, @floatFromInt(x));
        dyn.add_keyed(art.flat(art.sprite(at, top, cell, 1, 1)), key + Dynamic.key_bias.poise_bar);
    }
}

fn bar_dots(list: []const art.Sprite, row: f32, c: palette.Color) usize {
    var n: usize = 0;
    for (list) |s| {
        const dot = s.cell == particles.shape_cell(.dot, c, c != .ink);
        n += @intFromBool(dot and s.y + particles.origin[1] == row);
    }
    return n;
}

test "a grazer out of its lawn blinks its lamp dark, lit only a short flicker of each blink" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(&.{g.world.robot_homes[0]}, &.{.grazer});
    g.robots.state[0] = .blind;
    var lit: u32 = 0;
    for (0..lost_blink_ticks) |k| {
        g.tick = @intCast(k);
        var cell: art.Cell = @bitCast(sprite(&g, 0).cell);
        cell.flip = false;
        const bits: u32 = @bitCast(cell);
        try t.expect(bits == art.robot.alert or bits == art.robot.alert_dark);
        if (bits == art.robot.alert) lit += 1;
    }
    try t.expectEqual(@as(u32, lost_lit_ticks), lit);
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    const c = art.crab;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    const r = &g.robots;
    r.state[0] = .guard;
    r.face[0] = .{ -1, 0.5 };
    var sp = sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.spin, 3), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, cull.feet(sp));
    r.state[0] = .flipped;
    var want: art.Cell = @bitCast(art.strip_cell(c.back, g.tick / crab.kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&g, 0).cell);
    r.state[0] = .gap;
    r.face[0] = .{ 0.2, -1 };
    sp = sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.clamp.get(.up), @backingInt(c.Clamp.gap)), sp.cell);
    r.state[0] = .down;
    r.face[0] = .{ 0, 1 };
    r.timer[0] = r.row(0).death;
    try t.expectEqual(art.strip_cell(c.death, 0), sprite(&g, 0).cell);
    r.timer[0] = 0;
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), sprite(&g, 0).cell);
}

test "a collie shows its move's frame on its feet; its whistle blinks with the called lamp" {
    const t = std.testing;
    const c = art.collie;
    var g = Game.init(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    g.robots = .init(&.{ h, .{ h[0] + 40, h[1] } }, &.{ .collie, .grazer });
    const r = &g.robots;
    try t.expectEqual(@as(?usize, 0), r.herd.leader(r, 1));
    r.state[0] = .windup;
    r.pick[0] = @backingInt(collie.Move.drive);
    r.face[0] = .{ 1, 0.2 };
    const sp = sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.drive.get(.right), @backingInt(c.Drive.wind)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, cull.feet(sp));
    r.face[0] = .{ -1, 0.2 };
    try t.expectEqual(art.strip_cell(c.drive.get(.left), 0), sprite(&g, 0).cell);
    r.state[0] = .alert;
    r.face[0] = .{ 0, 1 };
    r.herd.set_call(1, robots_mod.call_ticks + 1);
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, k| {
        const gone: u16 = @intCast(k * common.call_blink_ticks);
        r.timer[0] = robots_mod.call_ticks - gone;
        r.herd.set_call(1, @intCast(robots_mod.call_ticks + 1 - gone));
        try t.expectEqual(art.strip_cell(c.whistle.get(.down), want), sprite(&g, 0).cell);
        var cell: art.Cell = @bitCast(sprite(&g, 1).cell);
        cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(cell)) == art.robot.windup[0]);
    }
    r.state[0] = .down;
    r.timer[0] = 0;
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), sprite(&g, 0).cell);
}

test "a banger shows its state's frame on its feet: the snow lamp, asleep, the turn, the wreck" {
    const t = std.testing;
    const c = art.banger;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.banger});
    const r = &g.robots;
    r.state[0] = .hiss;
    r.timer[0] = banger.snow_ticks;
    const sp = sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.hiss.get(.down), @backingInt(c.Hiss.snow)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, cull.feet(sp));
    r.state[0] = .brace;
    r.quiet = true;
    const asleep = art.strip_cell(c.bang.get(.down), @backingInt(c.Bang.vent));
    try t.expectEqual(asleep, sprite(&g, 0).cell);
    r.state[0] = .turn;
    const turn = r.row(0).blast.?.turn;
    r.timer[0] = turn;
    const braced = art.strip_cell(c.hiss.get(.down), @backingInt(c.Hiss.braced));
    try t.expectEqual(braced, sprite(&g, 0).cell);
    r.timer[0] = turn / 2;
    var want: art.Cell = @bitCast(art.strip_cell(c.turn_down_right, 1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), sprite(&g, 0).cell);
    r.face[0] = .{ 0, -1 };
    r.timer[0] = 1;
    try t.expectEqual(art.strip_cell(c.turn_right_up, 0), sprite(&g, 0).cell);
    r.state[0] = .down;
    r.timer[0] = 0;
    r.face[0] = .{ 0, 1 };
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), sprite(&g, 0).cell);
}

test "a chipped robot shows its poise bar over it, dimming at the end, gone when whole" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots.n = 1;
    const p = g.robots.pos[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ p[0] - view[0] / 2, p[1] - view[1] / 2 };
    var buf: [2048]art.Sprite = undefined;
    const row = p[1] + tops.get(g.robots.kind[0]) - poise.bar_dy;
    try t.expectEqual(0, bar_dots(scene.sprites(&buf, &g, .{}, cam, view, &.{}, .{}), row, .ink));
    _ = g.robots.hit(0, .{ p[0] - 20, p[1] }, 0, 1);
    const whole: usize = g.robots.row(0).poise;
    const fill = poise.bar_w * (whole - 1) / whole;
    var list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(poise.bar_w - fill, bar_dots(list, row, .ink));
    g.robots.poise_rest[0] = poise.fade_ticks / 2;
    list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    g.robots.poise_rest[0] = 0;
    g.robots.poise[0] = g.robots.row(0).poise;
    try t.expectEqual(0, bar_dots(scene.sprites(&buf, &g, .{}, cam, view, &.{}, .{}), row, .ink));
}

fn crab_heard(r: *robots_mod.Robots, at: [2]f32, until: robots_mod.State) [200]?sfx.Sfx {
    var out: [200]?sfx.Sfx = @splat(null);
    for (&out, 0..) |*o, n| {
        if (n > 0 and r.state[0] == until) break;
        const tick: u32 = @intCast(n);
        const event = r.update(0, at, tick, &world_mod.overworld.solid);
        o.* = machine_sounds.crab_sound(r, 0, event, tick);
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = world_mod.overworld.robot_homes[0..1];
    var r: robots_mod.Robots = .init(home, &.{.crab});
    const m = r.middle(0);
    r.state[0] = .chase;
    var heard = crab_heard(&r, .{ m[0] + 60, m[1] }, .windup);
    for (heard[0..24], 0..) |h, n| try t.expectEqual(@as(?sfx.Sfx, switch (n) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), h);
    r = .init(home, &.{.crab});
    r.state[0] = .chase;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .chase);
    const clamp = robots_mod.creatures.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |h, n| {
        var want: ?sfx.Sfx = null;
        if (n == 0) want = machine_sounds.robot_sounds.get(.windup);
        if (n == clamp.windup) want = .crab_clack;
        if (n == second) want = .crab_clack_b;
        try t.expectEqual(want, h);
    }
    r = .init(home, &.{.crab});
    r.state[0] = .guard;
    r.timer[0] = 1;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .recover);
    try t.expectEqual(@as(?sfx.Sfx, .crab_whirr), heard[0]);
    for (heard[1..]) |h| try t.expectEqual(@as(?sfx.Sfx, null), h);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const sounds = @import("sounds");
    const tps: f32 = Game.ticks_per_second;
    const row = robots_mod.creatures.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, sounds.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, sounds.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(sfx.clip(.crab_whirr).len);
    try t.expect(whirr / @import("engine").synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(sounds.crab_cap_lands * tps));
    const last = art.crab.death.frames - 1;
    const death_frames = art.crab.death.frames;
    try t.expectEqual(last, common.death_frame(row.death, row.death - lands, death_frames));
    try t.expect(common.death_frame(row.death, row.death - lands + 1, death_frames) < last);
}

const grazer_center = 8;

pub fn eye_light(game: *const Game, i: usize) ?art.Light {
    if (game.statuses.is_stunned(.robot(i))) return null;
    const robots = &game.robots;
    const winding = robots.state[i] == .windup;
    const snow = robots.state[i] == .hiss and robots.timer[i] <= banger.snow_ticks;
    const flash = robots.state[i] == .bang;
    const watching = collie.lamp_open(robots, i);
    if (!winding and !called_lit(robots, i) and !snow and !flash and !watching) return null;

    const pos = robots.pos[i];
    const at = eye.get(robots.kind[i]);
    const lamp: u32 = if (flash) banger.flash_color else banger.snow_color;
    const color: u32 = if (snow or flash)
        lighting.by_night(lamp, game.hour())
    else if (watching)
        lighting.by_night(eye_color, game.hour())
    else if (winding and !robots.strike(i).parry) snow_color else eye_color;
    if (color == 0) return null;

    return .{
        .x = pos[0] + at[0],
        .y = pos[1] + at[1],
        .radius = if (flash) banger.flash_radius else eye_radius,
        .color = color,
        .height = at[2],
    };
}

test "the robot tops from the ink blob match a scan of every frame's pixels" {
    const Row = struct { k: robots_mod.Kind, frames: []const u32, w: usize, h: usize };
    const rows = comptime [_]Row{
        .{ .k = .grazer, .frames = &(art.robot.walk ++ [_]u32{
            art.robot.alert,   art.robot.windup[0], art.robot.windup[1],
            art.robot.recover, art.robot.stagger,
        }), .w = art.robot.w, .h = 1 },
        .{ .k = .crab, .frames = &crab.on_feet, .w = art.crab.w, .h = 2 },
        .{ .k = .collie, .frames = &collie.on_feet, .w = art.collie.w, .h = 2 },
        .{ .k = .banger, .frames = &banger.on_feet, .w = art.banger.w, .h = 2 },
        .{
            .k = .tripod,
            .frames = &common.feet_cells(&.{}, &.{art.tripod.head}),
            .w = art.tripod.w,
            .h = 3,
        },
    };
    for (rows) |r| {
        const size: usize = @intFromFloat(robots_mod.creatures.get(r.k).size);
        var top: usize = r.h * tile_px;
        for (r.frames) |f| {
            const c: art.Cell = @bitCast(f);
            const left = @as(usize, c.tx) * tile_px + (r.w * tile_px - size) / 2;
            for (0..r.h * tile_px) |y| for (0..size) |x| {
                if (art.pixel(left + x, @as(usize, c.ty) * tile_px + y) != 0) top = @min(top, y);
            };
        }
        try std.testing.expectEqual(@as(f32, @floatFromInt(top)), tops.get(r.k));
    }
}
