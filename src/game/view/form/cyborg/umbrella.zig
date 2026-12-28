//! the cyborg's umbrella as drawn on the world: in his hand, its drops on their way, its marks

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Umbrella = @import("../../../system/weapon/Umbrella.zig");
const UmbrellaFlight = @import("../../../system/weapon/Umbrella/Flight.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const cloth = @import("../../../art/form/cyborg/umbrella/cloth.zig");
const face = @import("../../../art/form/cyborg/umbrella/face.zig");
const great = @import("../../../art/form/cyborg/umbrella/great.zig");
const umbrella_glow = @import("../../../art/form/cyborg/umbrella/glow.zig");
const hands_umbrella = @import("../../../art/form/cyborg/hands/umbrella.zig");
const blink = @import("../../blink.zig");
const at_rest = @import("at_rest.zig");
const hand_grip = @import("hand_grip.zig");
const Purse = @import("Purse.zig");
const InHand = @import("umbrella/InHand.zig");
const leavings = @import("umbrella/leavings.zig");
const float = cyborg_ink.float;

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1000;

// what he holds, one drop, the great one, one mark may cost
const held_most = 420;
const drop_most = 90;
const great_most = 480;
const mark_most = 300;
const over = 0.02;
const window = [2]usize{ 224, 176 };
const frame_ticks = 2;
// an open cloth past this is seen from the front or from behind, below it is a point
const faces_from = 0.4;
// px the great one's handle is behind its point on the ground
const great_back = 22;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const state = &game.runs.umbrella;
    if (!state.awake) return;
    const player = &game.player;
    var scratch: Scratch = undefined;
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    if (player.in_hand() == .umbrella and player.mode == .attack and !blink.off(game)) {
        const fist = hand_grip.at(.umbrella, &hands_umbrella.hands, .fist, body, player.dir) orelse
            at_rest.hand(body, player.dir);
        const held = InHand.of(state, player, game.tick);
        if (fist) |at| {
            in_hand(layer, &scratch, held, at, hand_grip.feet_of(body), player.dir);
            const behind = player.dir == .up;
            purse.pay(if (behind) feet_key - over else feet_key + over, held_most, .{});
            shines(layer, &scratch, held, at, player.dir);
            purse.pay(feet_key + 2 * over, held_most, .{});
        }
    }
    flies(layer, &scratch, &state.flight, &purse);
    for (&state.marks) |*mark| {
        const age = leavings.frames_of(mark, game.tick) orelse continue;
        if (mark.kind == .blocked) {
            leavings.ploughs(layer.pen(), mark, age);
            // facing the viewer his heels are the far side of him
            const under = if (mark.dir == .down) feet_key - over else mark.ground;
            purse.pay(under, mark_most, .{});
        }
        leavings.draw(layer.pen(), &scratch, mark, age);
        // on the cloth it lies over it, behind him as he faces away
        const key: f32 = switch (mark.kind) {
            .kept, .full, .washed => if (mark.dir == .up) feet_key - 0.5 * over else mark.ground,
            .push, .flower => mark.ground - over,
            .blocked, .hit, .last, .splash, .spent, .saw, .burst => mark.ground + over,
        };
        purse.pay(key, mark_most, .{});
    }
}

fn round(layer: *Layer, scratch: *Scratch, at: [2]f64) Layer.Pen {
    scratch.begin(.{ at[0] - window[0] / 2, at[1] - window[1] / 2 }, window);
    return layer.pen();
}

// the px the cloth's middle is ahead of his hand
fn middle_of(fist: [2]f64, feet: [2]f64, dir: SheetStrip.Dir) [2]f64 {
    const down: f64 = if (dir == .down) 4 else -9;
    return .{ @round(fist[0] + (feet[0] - fist[0]) * 0.7), fist[1] + down };
}

fn in_hand(
    layer: *Layer,
    scratch: *Scratch,
    held: InHand,
    fist: [2]f64,
    feet: [2]f64,
    dir: SheetStrip.Dir,
) void {
    const pen = round(layer, scratch, fist);
    var look = held.look;
    look.at = fist;
    look.aim = hand_grip.turned(dir, look.aim);
    // the light it keeps burns, its steel and cloth are lit by the hour
    const glows = held.taut != null or look.drops > 0;
    const burning: []const palette.Color = if (glows) &.{ .snow, .sky, .blue } else &.{};
    const lit = pen.in_light(burning);
    const upright = dir == .down or dir == .up;
    if (upright) look.grown = if (dir == .down) 0.8 else 0.9;
    const faces = upright and look.open >= faces_from;
    if (faces) {
        look.at = middle_of(fist, feet, dir);
        const middle = look.at;
        if (dir == .up) cyborg_ink.line(scratch, fist[0], fist[1], middle[0], middle[1], &.{.sand});
        face.draw(scratch, look, if (dir == .down) .outside else .inside);
    } else cloth.draw(scratch, look);
    scratch.lay(lit, if (held.taut != null) .snow else .ink, feet[1] + 24);
    const age = held.taut orelse return;
    if (!faces) return cloth.glint(pen, look, age);
    cloth.star(pen, .{ look.at[0] + 8, look.at[1] - 8 }, 5 - @min(4, float(age)));
}

// the light that leaves its tip
fn shines(
    layer: *Layer,
    scratch: *Scratch,
    held: InHand,
    fist: [2]f64,
    dir: SheetStrip.Dir,
) void {
    var look = held.look;
    look.at = fist;
    look.aim = hand_grip.turned(dir, 0);
    const ahead = dir.ahead();
    const along: [2]f64 = .{ ahead[0], ahead[1] };
    const end = cloth.tip(look);
    const pen = round(layer, scratch, end);
    if (held.melts) |age| great.melts(pen, scratch, end, age);
    const needle = held.needle orelse return;
    umbrella_glow.needle(pen, scratch, .{ fist[0] + 3 * along[0], fist[1] + 3 * along[1] }, .{
        .long = @abs(end[0] - fist[0]) + @abs(end[1] - fist[1]) - 3,
        .along = along,
        .age = needle.age,
        .size = needle.size,
        .level = look.level,
    });
}

fn flies(layer: *Layer, scratch: *Scratch, flight: *const UmbrellaFlight, purse: *Purse) void {
    for (&flight.drops) |*drop| {
        if (!drop.live) continue;
        const over_ground = UmbrellaFlight.seen(drop.at, drop.dir);
        const at: [2]f64 = .{ over_ground[0], over_ground[1] };
        umbrella_glow.bolt(round(layer, scratch, at), scratch, at, .{
            .aim = hand_grip.turned(drop.dir, 0),
            .age = drop.age / frame_ticks,
            .level = @as(usize, drop.level) + 1,
        });
        purse.pay(drop.at[1] + over, drop_most, .{});
    }
    const one = &flight.great;
    if (one.phase == .none) return;
    const ahead = one.dir.ahead();
    const along: [2]f64 = .{ ahead[0], ahead[1] };
    const ground: f64 = one.at[1];
    const middle = UmbrellaFlight.seen(one.at, one.dir);
    const way: great.Way = .{
        .at = .{
            @round(middle[0] - along[0] * great_back),
            @round(middle[1] - along[1] * great_back),
        },
        .along = along,
    };
    const pen = round(layer, scratch, way.at);
    const age = one.age / frame_ticks;
    switch (one.phase) {
        .none => unreachable,
        .flies => great.flies(pen, scratch, way, age),
        .saws => great.saws(pen, scratch, way, age, ground + 24),
    }
    purse.pay(one.at[1] + 2 * over, great_most, .{});
}

const dew_light = 0x70a0ff;
const rose_light = 0xffa0b0;

/// the drops it keeps and throws glow by night, a blow of light lifts the grass by day too
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const state = &game.runs.umbrella;
    if (!state.awake) return 0;
    var n: usize = 0;
    const by_night = daylight.by_night(dew_light, sun);
    if (by_night != 0) {
        const feet = fixed.px_float(game.player.feet_middle());
        const ahead = game.player.dir.ahead();
        if (state.drops > 0) shine(out, &n, .{
            .x = feet[0] + ahead[0] * Umbrella.cloth_px,
            .y = feet[1] + ahead[1] * Umbrella.cloth_px,
            .radius = 14 + 3 * @as(f32, @floatFromInt(state.drops)),
            .color = by_night,
            .height = 10,
        });
        for (&state.flight.drops) |*drop| if (drop.live) shine(out, &n, .{
            .x = drop.at[0],
            .y = drop.at[1],
            .radius = 18,
            .color = by_night,
            .height = 10,
        });
    }
    const one = &state.flight.great;
    if (one.phase != .none) shine(out, &n, .{
        .x = one.at[0],
        .y = one.at[1],
        .radius = if (one.phase == .saws) 46 else 30,
        .color = by_night | layout.raises,
        .height = 12,
    });
    for (&state.marks) |*mark| {
        const age = leavings.frames_of(mark, game.tick) orelse continue;
        const radius = leavings.flash(mark, age);
        if (radius == 0) continue;
        const warm = switch (mark.kind) {
            .hit, .last, .flower => true,
            .kept, .full, .blocked, .washed, .push, .splash, .spent, .saw, .burst => false,
        };
        shine(out, &n, .{
            .x = mark.at[0],
            .y = mark.at[1],
            .radius = radius,
            .color = daylight.by_night(if (warm) rose_light else dew_light, sun) | layout.raises,
            .height = 10,
        });
    }
    return n;
}

fn shine(out: []layout.Light, n: *usize, one: layout.Light) void {
    if (n.* == out.len) return;
    out[n.*] = one;
    n.* += 1;
}

test "umbrella: every key, level and facing within its sprites, blows on the cloth, foes hit" {
    const t = std.testing;
    const player_look = @import("../../../player/look.zig");
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const hurt = @import("../../../system/fight/hurt.zig");
    const input_control = @import("../../../input/control.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    var glowed: usize = 0;
    const dirs = std.enums.values(SheetStrip.Dir);
    for (dirs) |dir| for (1..4) |level| for ([_]bool{ true, false }) |opens| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.umbrella, @intCast(level));
        game.player.arms.held = .umbrella;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        game.step(.empty);
        test_wheel.placed(&game, .crab, 3, .{ .{ 34, 0 }, .{ 58, 0 }, .{ 82, 0 } });
        for (0..300) |tick| {
            for (0..3) |i| {
                game.mobs.hp[i] = 10_000;
                game.mobs.timer[i] = 600;
            }
            const holds = tick < 200;
            const twirls = holds and tick % 32 < 2 and tick > 8;
            const strikes = if (opens) twirls else tick % 14 < 3;
            var keys: input_control.Actions = .empty;
            if (opens and holds) keys = test_util.press(.heavy);
            if (strikes) keys.insert(.attack);
            game.step(keys);
            if (opens and holds and (tick % 32 == 4 or tick % 96 == 90)) {
                game.vitals.hurt_cool = 0;
                game.vitals.stamina = 200;
                const way = dir.way() * @as(@Vector(2, i32), @splat(12 * fixed.one));
                _ = hurt.by_mob(game.make_scene(), 5, game.player.feet_middle() + way, .blast);
            }
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            // never a second one, closed, in the hand of his own body
            at_rest.add(&sorted, &layer, &game, body, cull.bottom(body));
            if (game.player.mode == .attack) try t.expectEqual(0, sorted.n);
            sorted.n = 0;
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

test "umbrella: facing the viewer, the earth his heels throw lies behind him" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var game: Game = Game.init();
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    const feet = fixed.px_float(game.player.feet_middle());
    game.player.dir = .down;
    game.runs.umbrella.awake = true;
    // late enough that its splinters and his sweat are gone
    game.runs.umbrella.marks[0] = .{
        .live = true,
        .kind = .blocked,
        .tick = 0,
        .at = .{ feet[0], feet[1] + Umbrella.cloth_spots.get(.down)[1] },
        .ground = feet[1] + Umbrella.cloth_px,
        .dir = .down,
    };
    game.tick = 26;
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(1024, 0) = .{};
    var sorted = buffers.sorted();
    const player_look = @import("../../../player/look.zig");
    const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
    layer.begin(.{ feet[0] - 200, feet[1] - 120 });
    add(&sorted, &layer, &game, body, feet[1]);
    try t.expect(sorted.n > 0);
    for (sorted.items[0..sorted.n]) |one| try t.expect(one.key < feet[1]);
}

test "umbrella: a drop leaves at the tip of the umbrella as drawn, a kept blow is on its cloth" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const hurt = @import("../../../system/fight/hurt.zig");
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.umbrella, 3);
        game.player.arms.held = .umbrella;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        game.step(.empty);
        game.step(test_util.press(.heavy));
        const way = dir.way() * @as(@Vector(2, i32), @splat(12 * fixed.one));
        _ = hurt.by_mob(game.make_scene(), 5, game.player.feet_middle() + way, .claw);
        game.step(test_util.press(.heavy));
        const state = &game.runs.umbrella;
        const upright = dir == .down or dir == .up;
        var end = tip_of(&game);
        const kept = state.marks[0].at;
        // it meets the cloth, not the point
        const far: f64 = if (upright) 14 else 10;
        for (kept, end) |mark, tip| try t.expectApproxEqAbs(tip, mark, far);
        if (!upright) try t.expectApproxEqAbs(end[1], kept[1], 3);
        for (0..60) |_| {
            game.step(.empty);
            if (state.flight.drops[0].live) break;
        }
        end = tip_of(&game);
        const drop = &state.flight.drops[0];
        for (UmbrellaFlight.seen(drop.at, dir), end) |at, tip| try t.expectApproxEqAbs(tip, at, 1);
    }
}

fn tip_of(game: *const Game) [2]f64 {
    const player_look = @import("../../../player/look.zig");
    const player = &game.player;
    const body = player_look.framed(player, player_look.sprite_at(player, 0));
    var look = InHand.of(&game.runs.umbrella, player, game.tick).look;
    look.at = hand_grip.at(.umbrella, &hands_umbrella.hands, .fist, body, player.dir).?;
    look.aim = hand_grip.turned(player.dir, look.aim);
    return cloth.tip(look);
}

test "umbrella: at noon a blow and the great one lift the grass and lay no colour on it" {
    const t = std.testing;
    const noon = [3]f32{ 1, 1, 1 };
    const midnight = [3]f32{ 0, 0, 0 };
    var game: Game = Game.init();
    var out: [16]layout.Light = undefined;
    const umbrella = &game.runs.umbrella;
    umbrella.awake = true;
    umbrella.marks[0] = .{ .live = true, .kind = .hit, .tick = game.tick };
    umbrella.flight.great.phase = .saws;
    try t.expectEqual(2, lights(&game, noon, &out));
    for (out[0..2]) |light| try t.expectEqual(layout.raises, light.color);
    try t.expectEqual(2, lights(&game, midnight, &out));
    for (out[0..2], [_]u32{ dew_light, rose_light }) |light, own| {
        try t.expectEqual(own | layout.raises, light.color);
    }
}
