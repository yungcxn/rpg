//! the cyborg's loose wheel as drawn on the world: in his arm, out on its cable, before him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const daylight = @import("engine:daylight.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Wheel = @import("../../../system/weapon/Wheel.zig");
const fight_form_cyborg_wheel = @import("../../../fight/form/cyborg/wheel.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const wheel_rim = @import("../../../art/form/cyborg/wheel/rim.zig");
const tether = @import("../../../art/form/cyborg/wheel/tether.zig");
const track = @import("../../../art/form/cyborg/wheel/track.zig");
const hands_wheel = @import("../../../art/form/cyborg/hands/wheel.zig");
const at_rest = @import("at_rest.zig");
const hand_grip = @import("hand_grip.zig");
const health = @import("../../../player/health.zig");
const blink = @import("../../blink.zig");
const Purse = @import("Purse.zig");
const Pane = @import("wheel/Pane.zig");
const blows = @import("wheel/blows.zig");
const wheel_ground = @import("wheel/ground.zig");
const float = cyborg_ink.float;

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1300;

// a layer before or behind what stands on its line
const over = 0.02;
// what one half with its ribbon may cost
const wheel_most = 420;
// px the ribbon needs in a tick to show
const swift = 1.7;
// points of it between two ticks
const finer = 3;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const wheel = &game.runs.wheel;
    if (!wheel.awake) return;
    var scratch: Scratch = undefined;
    var pane: Pane = .{
        .c = layer.pen(),
        .layer = &scratch,
        .wheel = wheel,
        .tick = game.tick,
        .t = game.tick / Pane.tick_frames,
        .level = @min(game.player.gain, 2),
        .feet = Pane.px64(fixed.px_float(game.player.feet_middle())),
        .white = at_rest.flashes(body),
        .breath = float(game.vitals.stamina) / float(health.in_parts(game.skilltree.vessel)),
    };
    for (wheel.hooked, &pane.hung) |one, *at| at.* = stands(game, one orelse continue);
    for (wheel.stops[wheel.stop..@max(wheel.stop, wheel.stops_n)], 0..) |mob, i| {
        pane.stops[i] = stands(game, mob);
    }
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    const dir = game.player.dir;
    const hand = if (blink.off(game)) null else hand_of(body, dir);
    if (!wheel.out()) {
        if (hand) |at| in_arm(pane, &purse, game, at, feet_key);
    } else {
        rolls(pane, &purse, 0, hand);
        if (wheel.phase == .tows) ghosts(pane, &purse, &game.player, body, feet_key);
        if (wheel.half != null) rolls(pane, &purse, 1, hand);
        if (hand) |at| tied(pane, &purse, at, dir, feet_key);
    }
    blows.add(pane, &purse);
    if (wheel.phase == .drives) sweats(pane, &purse, dir);
    wheel_ground.burns(pane, &purse);
    wheel_ground.tail(pane, &purse);
    wheel_ground.add(pane);
    purse.pay(@floatFromInt(layer.corner[1]), max_sprites, .{});
}

// the feet of a foe still there
fn stands(game: *const Game, mob: u8) ?[2]f64 {
    if (mob >= game.mobs.n or !game.mobs.alive(mob)) return null;
    return Pane.px64(fixed.px_float(game.mobs.feet(mob)));
}

fn hand_of(body: layout.Sprite, dir: SheetStrip.Dir) ?[2]f64 {
    return hand_grip.at(.wheel, &hands_wheel.hands, .fist, body, dir) orelse
        at_rest.hand(body, dir);
}

// where he just was, drawn along behind it: he flies as it does
fn ghosts(
    pane: Pane,
    purse: *Purse,
    player: *const Player,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const wheel = pane.wheel;
    const way = &wheel.trail[0];
    const old = [2]usize{ Wheel.trail_ticks - 1, Wheel.trail_ticks / 2 };
    for (old, [2]palette.Color{ .navy, .blue }) |back, tone| {
        if (wheel.trail_n <= back) continue;
        const off = [2]f64{ way[back][0] - way[0][0], way[back][1] - way[0][1] };
        hand_grip.ghost(pane.c, player, body, off, tone, 0.4);
    }
    purse.pay(feet_key - 2 * over, wheel_most, .{});
}

// at home in the open fork, as long as a move of it or the catch shows
fn in_arm(pane: Pane, purse: *Purse, game: *const Game, hand: [2]f64, feet_key: f32) void {
    const player = &game.player;
    const shows = player.mode == .attack or player.arms.stance == .caught;
    if (!shows or player.in_hand() != .wheel) return;
    const ahead = player.dir.ahead();
    const lowest = pane.feet[1] - wheel_rim.hub_up(pane.level);
    const at = [2]f64{
        hand[0] + 5 * @as(f64, ahead[0]),
        @min(lowest + 3 * @max(0, ahead[1]), hand[1] + 1 + 3 * @as(f64, ahead[1])),
    };
    const spins = player.move != fight_form_cyborg_wheel.spent;
    held(pane, hand, at, player.dir, .{ .spins = spins, .heat = pane.wheel.heat });
    purse.pay(if (player.dir == .up) feet_key - over else feet_key + over, wheel_most, .{});
}

// what holding it costs him: drops off his brow, thicker as his breath goes
fn sweats(pane: Pane, purse: *Purse, dir: SheetStrip.Dir) void {
    if (pane.breath > 0.72) return;
    const every: usize = if (pane.breath > 0.45) 8 else 4;
    const back: f64 = if (dir == .left) 1 else -1;
    for (0..8) |age| {
        const born = pane.t -| age;
        if (born % every != 0) continue;
        const now = float(age);
        const side = 1 + cyborg_ink.noise(born, 3);
        const x = pane.feet[0] + back * (7 + side * now * 0.9);
        const y = pane.feet[1] - 16 - 1.5 * now + 0.2 * now * now;
        track.drop(pane.c, @round(x), @round(y));
    }
    purse.pay(@floatCast(pane.feet[1] + 3 * over), wheel_most, .{});
}

const Spun = struct { spins: bool = true, heat: f64 };

// the wheel between the prongs, the fork shut over its axle
fn held(pane: Pane, hand: [2]f64, hub: [2]f64, dir: SheetStrip.Dir, how: Spun) void {
    pane.over(hub);
    const steel = cyborg_ink.in_light(pane.c, &.{});
    tether.fork(pane.layer, hand, hub, false);
    pane.layer.lay(steel, .ink, pane.feet[1] + 24);
    spun(pane, hub, dir, how);
    tether.fork(pane.layer, hand, hub, true);
    lay(pane, how.heat);
}

fn spun(pane: Pane, hub: [2]f64, dir: SheetStrip.Dir, how: Spun) void {
    var look: wheel_rim.Look = .{ .level = pane.level, .heat = how.heat, .fast = how.spins };
    switch (dir) {
        .right => {},
        .left => {
            look.back = true;
            look.wall = .{ 2, 0 };
        },
        .down => return wheel_rim.on_tread(pane.layer, hub, pane.t, look, 1),
        .up => return wheel_rim.on_tread(pane.layer, hub, pane.t, look, -1),
    }
    wheel_rim.turning(pane.layer, hub, pane.t, look);
}

// hot it burns whatever the hour, cold it is steel
fn lay(pane: Pane, heat: f64) void {
    const burning: []const palette.Color = if (heat < 1) &.{} else std.enums.values(palette.Color);
    pane.layer.lay(cyborg_ink.in_light(pane.c, burning), .ink, pane.feet[1] + 300);
}

// one half of it on its way or where it saws, its ribbon behind it
fn rolls(pane: Pane, purse: *Purse, which: usize, hand: ?[2]f64) void {
    const wheel = pane.wheel;
    const at = if (which == 0) wheel.at else wheel.half.?;
    const up: f64 = if (which == 0) wheel.climbed(pane.tick) else 0;
    const hub = pane.hub(at, up);
    const heat: f64 = wheel.heat;
    if (up > 3) cyborg_ink.oval(pane.c, at[0], at[1] + 1, 6, 1.5, .navy, 0.5);
    ribbon(pane, which, heat);
    const go = pane.going(which);
    if (gripped(wheel.phase)) if (hand) |own| {
        held(pane, own, hub, wheel.dir, .{ .heat = heat });
        return purse.pay(at[1] + 2 * over, wheel_most, .{});
    };
    pane.over(hub);
    spun(pane, hub, go, .{ .heat = heat });
    lay(pane, heat);
    var key: f64 = at[1];
    // over those it is called to and their cuts, wherever they stand
    for (pane.stops) |stop| if (stop) |foot| if (called(wheel.phase)) {
        key = @max(key, foot[1] + blows.near);
    };
    purse.pay(@floatCast(key + 2 * over), wheel_most, .{});
}

// the arm holds it by the axle
fn gripped(phase: Wheel.Phase) bool {
    return switch (phase) {
        .drives, .winds => true,
        .home, .rolls, .sleeps, .comes, .saws, .claps, .returns, .tows => false,
        .shoved, .loose, .grinds, .climbs => false,
    };
}

// on its way home through who stands between
fn called(phase: Wheel.Phase) bool {
    return switch (phase) {
        .comes, .saws, .claps => true,
        .home, .rolls, .sleeps, .returns, .tows => false,
        .drives, .shoved, .winds, .loose, .grinds, .climbs => false,
    };
}

fn ribbon(pane: Pane, which: usize, heat: f64) void {
    const wheel = pane.wheel;
    const n = wheel.trail_n;
    if (n < 3 or wheel.phase == .drives or wheel.phase == .winds) return;
    const way = &wheel.trail[which];
    const gone = [2]f64{ way[1][0] - way[0][0], way[1][1] - way[0][1] };
    if (@abs(gone[0]) + @abs(gone[1]) < swift) return;
    var path: [Wheel.trail_ticks * finer][2]f64 = undefined;
    var count: usize = 0;
    for (0..n - 1) |i| for (0..finer) |k| {
        path[count] = pane.hub_at(cyborg_ink.mix(
            Pane.px64(way[i]),
            Pane.px64(way[i + 1]),
            float(k) / finer,
        ));
        count += 1;
    };
    pane.over(path[count / 2]);
    // on its tread it leaves a narrower one
    const wide: f64 = if (@abs(gone[0]) >= @abs(gone[1])) 7 else 5;
    tether.ribbon(pane.layer, path[0..count], wide, tether.ribbon_of(heat, pane.level));
    const cold = heat < 1;
    const pen = if (cold) cyborg_ink.in_light(pane.c, &.{}) else pane.c;
    pane.layer.lay(pen, if (cold) .navy else wheel_rim.accents[pane.level][3], @max(
        pane.feet[1],
        wheel.at[1],
    ) + 2);
}

// the open fork at his hand and the cable of each half
fn tied(pane: Pane, purse: *Purse, hand: [2]f64, dir: SheetStrip.Dir, feet_key: f32) void {
    const wheel = pane.wheel;
    if (gripped(wheel.phase)) return;
    const steel = cyborg_ink.in_light(pane.c, &.{});
    const main = pane.hub(wheel.at, wheel.climbed(pane.tick));
    const floor = @max(pane.feet[1], wheel.at[1]);
    tether.hung(steel, hand, main, 0, pane.t, floor);
    if (wheel.half) |half| tether.hung(steel, hand, pane.hub(half, 0), 0, pane.t + 1, floor);
    const low: f32 = @floatCast(@max(pane.feet[1], wheel.at[1]));
    const high: f32 = @floatCast(@min(pane.feet[1], wheel.at[1]));
    // it lies behind the foe it was thrown past, before one it is called through
    const key = switch (wheel.phase) {
        .rolls, .sleeps, .tows => if (dir == .down) feet_key + over else high - over,
        .home, .drives, .winds => return,
        .comes, .saws, .claps, .returns, .shoved, .loose, .grinds, .climbs => low + over,
    };
    purse.pay(key, wheel_most, .{});
    pane.over(hand);
    tether.fork(pane.layer, hand, main, false);
    var fork = steel;
    if (pane.white) fork.remap = &at_rest.white;
    pane.layer.lay(fork, .ink, pane.feet[1] + 24);
    purse.pay(if (dir == .up) feet_key - over else feet_key + over, wheel_most, .{});
}

/// a foe thrown or hung on the teeth is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const wheel = &game.runs.wheel;
    if (wheel.awake) sprite.* = cell.off_ground(sprite.*, wheel.height(i, game.tick));
}

// its light by its warmth; a level's blow
const light_colors = [4]u32{ 0, 0xa05830, 0xffa040, 0xffe0a0 };
const blow_colors = [3]u32{ 0xffb060, 0xff5070, 0x90b8ff };

/// a hot wheel and its fire light the ground by night, a last blow lifts the grass by day too
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const wheel = &game.runs.wheel;
    if (!wheel.awake) return 0;
    var n: usize = 0;
    const color = daylight.by_night(light_colors[wheel.warm()], sun);
    const reach = 12 + 8 * wheel.heat;
    const places = [2]?[2]f32{ if (wheel.out()) wheel.at else null, wheel.half };
    for (places) |place| if (place) |at| {
        if (color == 0 or n == out.len) continue;
        out[n] = .{ .x = at[0], .y = at[1], .radius = reach, .color = color, .height = 8 };
        n += 1;
    };
    const level = @min(game.player.gain, 2);
    for (&wheel.marks) |*mark| {
        const age = Pane.frames_of(mark, game.tick) orelse continue;
        const radius = blows.flash(mark, age);
        if (radius == 0 or n == out.len) continue;
        out[n] = .{
            .x = mark.at[0],
            .y = mark.at[1],
            .radius = radius,
            .color = daylight.by_night(blow_colors[level], sun) | layout.raises,
            .height = 10,
        };
        n += 1;
    }
    return n;
}

test "wheel: every key, level and facing within its sprites, foes in the way" {
    const t = std.testing;
    const player_look = @import("../../../player/look.zig");
    const test_util = @import("../../../system/test_util.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    // the light tapped twice and held, the heavy held
    const Keys = struct { heavy: bool, first: usize, second: usize };
    const plays = [_]Keys{
        .{ .heavy = false, .first = 1, .second = 90 },
        .{ .heavy = false, .first = 80, .second = 999 },
        .{ .heavy = true, .first = 130, .second = 999 },
    };
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for (plays) |keys| {
        var game: Game = Game.init();
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.wheel, @intCast(level));
        game.player.arms.held = .wheel;
        const px = fixed.px(test_util.mob_target(&game, 60));
        const way = dir.way();
        var homes: [3][2]i32 = undefined;
        for (&homes, 1..) |*home, k| {
            home.* = px + way * @as(@Vector(2, i32), @splat(@intCast(8 + k * 24)));
        }
        test_util.arena(&game, &homes, &@as([3]@TypeOf(game.mobs.kind[0]), @splat(.crab)));
        test_util.feet_at(&game, fixed.from_px(px));
        game.player.dir = dir;
        game.step(.empty);
        const key = test_util.press(if (keys.heavy) .heavy else .attack);
        for (0..260) |tick| {
            for (0..3) |i| {
                game.mobs.hp[i] = 10_000;
                game.mobs.timer[i] = 600;
            }
            const holds = tick < keys.first or tick == keys.second;
            game.step(if (holds) key else .empty);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
        }
    };
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}

test "wheel: hot it glows by night alone, a last blow lifts the grass at noon too" {
    const t = std.testing;
    const noon = [3]f32{ 1, 1, 1 };
    const midnight = [3]f32{ 0.05, 0.05, 0.1 };
    var game: Game = Game.init();
    var out: [16]layout.Light = undefined;
    const wheel = &game.runs.wheel;
    wheel.awake = true;
    wheel.phase = .sleeps;
    try t.expectEqual(0, lights(&game, midnight, &out));
    wheel.heat = 3;
    try t.expectEqual(1, lights(&game, midnight, &out));
    try t.expectEqual(0, lights(&game, noon, &out));
    wheel.marks[0] = .{ .live = true, .kind = .last, .tick = game.tick };
    try t.expectEqual(1, lights(&game, noon, &out));
    try t.expectEqual(layout.raises, out[0].color);
    game.tick += 20;
    try t.expectEqual(0, lights(&game, noon, &out));
}
