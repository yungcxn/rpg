//! the cyborg's rockets as drawn on the world: the row on his back, what flies, where it ended

const std = @import("std");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const daylight = @import("engine:daylight.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const Loom = @import("../../../art/form/cyborg/rockets/Loom.zig");
const player_look = @import("../../../player/look.zig");
const input_control = @import("../../../input/control.zig");
const Rockets = @import("../../../system/weapon/Rockets.zig");
const blink = @import("../../blink.zig");
const Purse = @import("Purse.zig");
const ended = @import("rockets/ended.zig");
const in_air = @import("rockets/in_air.zig");
const on_back = @import("rockets/on_back.zig");

/// the most sprites a frame, beside what his arm draws; what is past it is not drawn
pub const max_sprites = 1100;

/// `body`: his as shown, null while he is no cyborg: what has left him flies on
pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: ?layout.Sprite,
    feet_key: f32,
) void {
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    paint(&purse, game, body, feet_key);
}

fn paint(purse: *Purse, game: *const Game, body: ?layout.Sprite, feet_key: f32) void {
    const state = &game.runs.rockets;
    const shown = !blink.off(game);
    if (body) |own| if (shown) on_back.add(purse, game, own, feet_key);
    on_back.fallen(purse, game);
    const his: ?f32 = if (body != null) feet_key else null;
    // what counts most is paid first, the smoke last
    const tick = game.tick;
    for (&state.list) |*rocket| in_air.body(purse, rocket, tick, his);
    var scratch: Scratch = undefined;
    for (&state.list) |*rocket| ended.star(purse, &scratch, rocket, tick);
    for (&state.list) |*rocket| ended.loose(purse, rocket, tick);
    if (body != null and shown) for (&state.list) |*rocket| {
        in_air.cough(purse, rocket, tick, feet_key);
    };
    for (&state.list) |*rocket| ended.scorch(purse, rocket, tick);
    for (&state.list) |*rocket| in_air.shade(purse, rocket);
    // under all who stand on it, one over the other in one layer
    purse.pay(@floatFromInt(purse.layer.corner[1]), ground_most, .{});
    var loom: Loom = undefined;
    const lasts = in_air.lasting(&state.list, tick);
    for (&state.list) |*rocket| {
        in_air.smoke(purse, &loom, rocket, tick, lasts, his);
    }
}

/// a small foe thrown over by one is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    sprite.* = cell.off_ground(sprite.*, game.runs.rockets.tosses.height(i, game.tick));
}

const ground_most = 230;
const burst_light = 0xffb060;
const flame_light = 0xffa050;
// round it near the grass, less from high up
const flame_px = 34;
const flame_less = 14;
// it glows up in so many ticks, and is this share of itself so high over the grass
const flame_wakes = 12;
const flame_high = .{ .px = 60, .share = 0.45 };
// before him, never behind his back: he stands in its light
const flame_ahead = 10;
const flame_height = 8;

/// a bang lifts the grass by day and night; by night it and a flame on its way light who is near
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    var n: usize = 0;
    const flame = daylight.by_night(flame_light, sun);
    const bang = daylight.by_night(burst_light, sun);
    for (&game.runs.rockets.list) |*rocket| {
        const at = rocket.ground();
        const share = ended.flash(rocket, game.tick);
        if (share > 0) {
            const lifts = ended.lifts_px(rocket) * share;
            shine(out, &n, .{ .x = at[0], .y = at[1], .radius = lifts, .color = layout.raises });
            shine(out, &n, .{
                .x = at[0],
                .y = at[1],
                .radius = ended.lights_px(rocket) * share,
                .color = bang,
                .height = 10,
            });
        } else if (rocket.phase == .flies) {
            const woken: f32 = @floatFromInt(@min(flame_wakes, game.tick -% rocket.lit));
            const high = std.math.clamp(rocket.at[2] / flame_high.px, 0, 1);
            const glow = woken / flame_wakes * (1 - high * (1 - flame_high.share));
            shine(out, &n, .{
                .x = rocket.at[0],
                .y = rocket.at[1] + flame_ahead,
                .radius = flame_px - flame_less * high,
                .color = dimmed(flame, glow),
                .height = flame_height,
            });
        }
    }
    return n;
}

fn dimmed(color: u32, share: f32) u32 {
    var out: u32 = 0;
    inline for (.{ 16, 8, 0 }) |shift| {
        const channel: f32 = @floatFromInt(color >> shift & 255);
        out |= @as(u32, @intFromFloat(@round(channel * share))) << shift;
    }
    return out;
}

fn shine(out: []layout.Light, n: *usize, one: layout.Light) void {
    if (one.color == 0 or n.* == out.len) return;
    out[n.*] = one;
    n.* += 1;
}

fn paid(game: *const Game, layer: *Layer, sorted: *Sorted) usize {
    const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 1));
    sorted.n = 0;
    layer.begin(.{ body.x - 136, body.y - 70 });
    add(sorted, layer, game, body, cull.bottom(body));
    return sorted.n;
}

test "rockets drawn: row after row at every level and facing, never short of sprites" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    var most: usize = 0;
    var glowed: usize = 0;
    for ([_]u2{ 1, 2, 3 }) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        for ([_]i32{ 30, 70, 130 }) |far| {
            var game = test_rockets.armed(.staff, level, dir);
            test_wheel.placed(&game, .crab, 3, .{ .{ far, 0 }, .{ far - 12, 30 }, .{ far, -34 } });
            for (0..360) |tick| {
                for (0..3) |i| game.mobs.hp[i] = 10_000;
                if (tick % 100 == 0 and game.runs.rockets.full == null) {
                    test_rockets.fill(&game, level);
                }
                game.step(.empty);
                if (tick % 2 == 0) most = @max(most, paid(&game, &layer, &sorted));
                var out: [16]layout.Light = undefined;
                glowed = @max(glowed, lights(&game, .{ 0.05, 0.05, 0.1 }, &out));
            }
        }
    };
    errdefer std.debug.print("M most {d} lights {d}\n", .{ most, glowed });
    // what is paid last, the smoke, would flicker as soon as what is paid before it ate its share
    try t.expect(most < max_sprites and most * 5 > max_sprites * 4);
    try t.expect(glowed > 2);
}

test "rockets drawn: neither the row nor what flies takes of what his arm draws, nor of the frame" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const view_scene = @import("../../scene.zig");
    const system_form_cyborg = @import("../../../system/form/cyborg.zig");
    const room = layout.max_sprites - view_scene.max_ui - 512;
    var out: [layout.max_sprites]layout.Sprite = undefined;
    var most: usize = 0;
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| for ([_]SheetStrip.Dir{ .right, .up }) |dir| {
        var game = test_rockets.armed(arm, 3, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 26, 0 }, .{ 40, 14 }, .{ 60, -14 } });
        for (0..200) |tick| {
            for (0..3) |i| game.mobs.hp[i] = 10_000;
            game.vitals.stamina = 200;
            if (tick == 0) test_rockets.fill(&game, 3);
            const key: input_control.Action = if (tick % 80 < 40) .attack else .heavy;
            game.step(if (tick % 20 < 8) .initOne(key) else .empty);
            if (tick % 4 != 0) continue;
            const feet = fixed.px_float(game.player.feet_middle());
            const cam = [2]f32{ @floor(feet[0]) - 160, @floor(feet[1]) - 90 };
            const look: GameView = .{ .draw_t = 1 };
            const view = [2]f32{ 320, 180 };
            const seen = view_scene.sprites(&out, &game, look, cam, view, &.{}, &.{});
            most = @max(most, seen.len);
        }
    };
    errdefer std.debug.print("M frame {d} of {d}\n", .{ most, room });
    try t.expect(most < room);
}

test "rockets drawn: he blinks and the row with him, what flies does not; a swap moves no fin" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = test_rockets.armed(.staff, 3, dir);
        test_rockets.fill(&game, 3);
        game.runs.rockets.full = null;
        game.runs.rockets.fins = 4;
        for (0..30) |_| game.step(.empty);
        const row = paid(&game, &layer, &sorted);
        try t.expect(row > 60);
        const first = sorted.items[0];
        game.skilltree.put_arm_level(.umbrella, 1);
        game.player.arms = .{ .held = .umbrella, .levels = game.player.arms.levels };
        game.player.gain = 0;
        try t.expectEqual(row, paid(&game, &layer, &sorted));
        try t.expectEqual(first, sorted.items[0]);
        game.vitals.hurt_cool = 4;
        try t.expectEqual(0, paid(&game, &layer, &sorted));
        game.runs.rockets.list[0] = .{ .phase = .hangs, .born = game.tick - 20, .at = .{
            @floatFromInt(fixed.px(game.player.feet_middle())[0]),
            @floatFromInt(fixed.px(game.player.feet_middle())[1]),
            40,
        } };
        try t.expect(paid(&game, &layer, &sorted) > 10);
    }
}

test "rockets drawn: changed back the row falls into the grass, seen for a while, then nothing is" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    var game = test_rockets.armed(.staff, 3, .right);
    game.mobs.n = 0;
    test_rockets.fill(&game, 3);
    game.runs.rockets.full = null;
    game.step(.initOne(.morph));
    layer.begin(.{ 0, 0 });
    var seen: usize = 0;
    for (0..Rockets.shed_ticks + 4) |_| {
        const feet = fixed.px_float(game.player.feet_middle());
        layer.begin(.{ feet[0] - 160, feet[1] - 90 });
        sorted.n = 0;
        add(&sorted, &layer, &game, null, 0);
        seen += @intFromBool(sorted.n > 0);
        game.step(.empty);
    }
    try t.expect(seen > 60 and seen < Rockets.shed_ticks);
    try t.expectEqual(0, sorted.n);
}

test "rockets drawn: a bang and a flame light the night, by day the grass alone; a foe is raised" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var game = test_rockets.armed(.staff, 1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    test_rockets.fill(&game, 1);
    var night: usize = 0;
    var raised: f32 = 0;
    var lifted: usize = 0;
    for (0..150) |_| {
        game.step(.empty);
        var out: [16]layout.Light = undefined;
        night += lights(&game, .{ 0.05, 0.05, 0.1 }, &out);
        const day = lights(&game, .{ 1, 1, 1 }, &out);
        for (out[0..day]) |one| try t.expectEqual(layout.raises, one.color);
        lifted += day;
        var sprite: layout.Sprite = std.mem.zeroes(layout.Sprite);
        lift(&game, 0, &sprite);
        raised = @min(raised, sprite.y);
    }
    try t.expect(night > 20 and raised < -6);
    try t.expect(lifted > 4 and lifted < 20);
}

test "rockets drawn: a flame's light glows up, before him, never as bright as a bang" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var game = test_rockets.armed(.staff, 1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    test_rockets.fill(&game, 1);
    var was: f32 = 0;
    var glowed: usize = 0;
    for (0..150) |_| {
        game.step(.empty);
        const rocket = &game.runs.rockets.list[0];
        if (rocket.phase != .flies) continue;
        var out: [16]layout.Light = undefined;
        if (lights(&game, .{ 0.05, 0.05, 0.1 }, &out) == 0) continue;
        const now = layout.luma_of(out[0].color);
        try t.expect(now - was < 0.12 and now < 0.8);
        try t.expect(out[0].y > rocket.at[1]);
        was = now;
        glowed += 1;
    }
    try t.expect(glowed > 20 and was > 0.3);
}

test "rockets drawn: in a dash the row is before the shadows he leaves" {
    const t = std.testing;
    const test_rockets = @import("../../../system/weapon/test_rockets.zig");
    const view_form_cyborg = @import("../cyborg.zig");
    var layer: Layer = undefined;
    var buffers: [2]Sorted.Buffers(max_sprites, 0) = @splat(.{});
    for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        var game = test_rockets.armed(.staff, 3, dir);
        test_rockets.fill(&game, 3);
        game.runs.rockets.full = null;
        game.runs.rockets.fins = 4;
        const way: input_control.Action = if (dir == .right) .right else .left;
        var left: usize = 0;
        for (0..30) |tick| {
            game.step(if (tick < 2) .initMany(&.{ way, .roll }) else .initOne(way));
            var row = buffers[0].sorted();
            _ = paid(&game, &layer, &row);
            var ghosts = buffers[1].sorted();
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 1));
            view_form_cyborg.add(&ghosts, &game, 1, body, cull.bottom(body));
            for (ghosts.items[0..ghosts.n]) |ghost| for (row.items[0..row.n]) |fin| {
                try t.expect(ghost.key < fin.key);
            };
            left += ghosts.n;
        }
        try t.expect(left > 10);
    }
}
