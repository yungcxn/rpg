//! the cyborg's thrower as drawn on the world: the foe he swings, the tower, what his blows leave

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const fight_form_cyborg_thrower = @import("../../../fight/form/cyborg/thrower.zig");
const player_look = @import("../../../player/look.zig");
const blink = @import("../../blink.zig");
const Purse = @import("Purse.zig");
const Grasp = @import("thrower/Grasp.zig");
const aftermath = @import("thrower/aftermath.zig");
const stacked = @import("thrower/stacked.zig");
const swung = @import("thrower/swung.zig");

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1000;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const state = &game.runs.thrower;
    if (!state.awake) return;
    const player = &game.player;
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    const grasp: Grasp = .{
        .game = game,
        .thrower = state,
        .purse = &purse,
        .body = body,
        .feet = feet: {
            const at = fixed.px_float(player.feet_middle());
            break :feet .{ at[0], at[1] };
        },
        .feet_key = feet_key,
        .dir = player.dir,
        .shows = player_look.shown_dir(player),
        .ticks = player.mode_ticks,
        .level = @as(usize, @min(player.gain, 2)) + 1,
    };
    if (player.in_hand() == .thrower and !blink.off(game)) {
        if (player.mode == .attack and !stacks(game)) {
            swung.add(grasp, player.move);
        } else if (player.mode == .attack or player.arms.stance != .none) stacked.add(grasp);
    }
    for (&state.marks) |*mark| {
        const age = aftermath.frames_of(mark, game.tick) orelse continue;
        aftermath.draw(grasp, mark, age);
    }
    aftermath.trail(grasp);
}

// a move of the tower's
fn stacks(game: *const Game) bool {
    return switch (game.player.move) {
        fight_form_cyborg_thrower.picks,
        fight_form_cyborg_thrower.sways,
        fight_form_cyborg_thrower.fells,
        fight_form_cyborg_thrower.drops,
        => true,
        else => false,
    };
}

/// a foe in his hand, on his palm or thrown is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const thrower = &game.runs.thrower;
    if (thrower.awake) sprite.* = cell.off_ground(sprite.*, thrower.height(i, game.tick));
}

const blow_colors = [3]u32{ 0xffb060, 0xff90b0, 0xff8040 };
const ember_light = 0xff8040;
const grip_light = 0xa05030;
const grip_radius = 34;

/// a blow lifts the grass by day too, a shell dragged hot and a burning seam shine by night
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const thrower = &game.runs.thrower;
    if (!thrower.awake) return 0;
    var n: usize = 0;
    const by_night = daylight.by_night(ember_light, sun);
    if (thrower.weapon) |mob| if (thrower.heat > 0.3 and by_night != 0) {
        const at = fixed.px_float(game.mobs.feet(mob));
        shine(out, &n, .{
            .x = at[0],
            .y = at[1],
            .radius = 26 * thrower.heat,
            .color = by_night,
            .height = 8,
        });
    };
    if (grip_shines(game, sun)) |light| shine(out, &n, light);
    for (&thrower.marks) |*mark| {
        const age = aftermath.frames_of(mark, game.tick) orelse continue;
        const radius = aftermath.flash(mark, age);
        if (radius == 0) continue;
        const at = aftermath.shines_at(mark);
        // the fire burns on: by day it lifts nothing
        const burns = mark.kind == .felled and mark.level == 2;
        const own = daylight.by_night(blow_colors[mark.level], sun);
        const color = if (burns) own else own | layout.raises;
        if (color == 0) continue;
        shine(out, &n, .{ .x = at[0], .y = at[1], .radius = radius, .color = color, .height = 10 });
    }
    return n;
}

// the shut ratchet glows a little by night, he and what he holds are seen
fn grip_shines(game: *const Game, sun: [3]f32) ?layout.Light {
    const thrower = &game.runs.thrower;
    const held = thrower.weapon orelse thrower.falling;
    if (held == null and !thrower.bears_any()) return null;
    const color = daylight.by_night(grip_light, sun);
    if (color == 0) return null;
    const his = fixed.px_float(game.player.feet_middle());
    const its = if (held) |mob| fixed.px_float(game.mobs.feet(mob)) else his;
    return .{
        .x = (his[0] + its[0]) / 2,
        .y = (his[1] + its[1]) / 2,
        .radius = grip_radius + 4 * @as(f32, @floatFromInt(thrower.tower.n)),
        .color = color,
        .height = 14,
    };
}

fn shine(out: []layout.Light, n: *usize, one: layout.Light) void {
    if (n.* == out.len) return;
    out[n.*] = one;
    n.* += 1;
}

test "thrower: every key, level and facing within its sprites, foes held, felled and struck" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const input_control = @import("../../../input/control.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    var glowed: usize = 0;
    const dirs = std.enums.values(SheetStrip.Dir);
    for (dirs) |dir| for (1..4) |level| for (0..3) |keys_of| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.thrower, @intCast(level));
        game.player.arms.held = .thrower;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        game.step(.empty);
        const near: [6][2]i32 = .{
            .{ 22, 0 }, .{ 26, 0 }, .{ 30, 0 }, .{ 48, 0 }, .{ 62, 0 }, .{ 80, 0 },
        };
        test_wheel.placed(&game, .crab, 6, near);
        for (0..420) |tick| {
            for (0..6) |i| game.mobs.hp[i] = 10_000;
            game.vitals.stamina = 200;
            var keys: input_control.Actions = .empty;
            switch (keys_of) {
                // the chain, the drag and its throw, the tower
                0 => if (tick % 20 < 3) keys.insert(.attack),
                1 => if (tick % 150 < 110) keys.insert(.attack),
                else => if (tick < 160) {
                    if (tick % 36 < 3) keys.insert(.heavy);
                } else {
                    if (!game.runs.thrower.tower.ripe(game.tick)) keys.insert(.heavy);
                },
            }
            game.step(keys);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
            var out: [16]layout.Light = undefined;
            glowed = @max(glowed, lights(&game, .{ 0.05, 0.05, 0.1 }, &out));
        }
    };
    errdefer std.debug.print("M most {d} lights {d}\n", .{ most, glowed });
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
    try t.expect(glowed > 1);
}

test "thrower: at noon a blow lifts the grass and lays no colour on it, a burning seam nothing" {
    const t = std.testing;
    const noon = [3]f32{ 1, 1, 1 };
    var game: Game = Game.init();
    var out: [16]layout.Light = undefined;
    const thrower = &game.runs.thrower;
    thrower.awake = true;
    thrower.marks[0] = .{ .live = true, .kind = .broke, .level = 1, .tick = game.tick };
    try t.expectEqual(1, lights(&game, noon, &out));
    try t.expectEqual(layout.raises, out[0].color);
    try t.expectEqual(1, lights(&game, .{ 0, 0, 0 }, &out));
    try t.expectEqual(blow_colors[1] | layout.raises, out[0].color);
    thrower.marks[0] = .{ .live = true, .kind = .felled, .level = 2, .tick = game.tick };
    try t.expectEqual(0, lights(&game, noon, &out));
}
