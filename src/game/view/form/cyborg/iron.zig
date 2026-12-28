//! the cyborg's iron as drawn on the world: the hot arm, its core on its way, the fuse, the fires

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const daylight = @import("engine:daylight.zig");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Iron = @import("../../../system/weapon/Iron.zig");
const fight_form_cyborg_iron = @import("../../../fight/form/cyborg/iron.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const art_form_cyborg_iron = @import("../../../art/form/cyborg/iron.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const metal = @import("../../../art/form/cyborg/iron/metal.zig");
const iron_fire = @import("../../../art/form/cyborg/iron/fire.zig");
const iron_breech = @import("../../../art/form/cyborg/iron/breech.zig");
const fuse_fire = @import("../../../art/form/cyborg/iron/fuse_fire.zig");
const traces = @import("../../../art/form/cyborg/iron/traces.zig");
const hands_iron = @import("../../../art/form/cyborg/hands/iron.zig");
const hand_grip = @import("hand_grip.zig");
const blink = @import("../../blink.zig");
const thin = @import("thin.zig");
const Purse = @import("Purse.zig");
const float = cyborg_ink.float;

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1300;

// what a fire may cost of them: the row that goes up beside the great one has five
const burst_most = 900;
const strike_most = 420;
const blown_most = 360;
// a layer before or behind what stands on its line
const over = 0.02;
const window = [2]usize{ 224, 176 };
// px of the window under the line drawn on
const below = 56;
// the drawings' own frame begins so far left of the thing (metal.zig a pane)
const frame_left = 120;
const smokes_frames = 44;
// px from the line's end to the spark he holds, clear of his body: under the arm, over his head
const spark_down = 20;
const spark_up = 28;

/// what the drawings ask of the game (art/form/cyborg/iron/metal.zig)
const Pane = struct {
    c: Layer.Pen,
    layer: *Scratch,
    t: usize,
    level: usize,
    ground: f64 = 0,
    left: f64 = 0,
    ahead: [2]f64 = .{ 1, 0 },

    // the light pass lights the grass (lights below)
    pub fn glow(_: Pane, _: f64, _: f64, _: palette.Color) void {}

    // at a point of the world, facing `dir`: left is drawn as right, turned over about it
    fn at(pane: Pane, spot: [2]f64, dir: SheetStrip.Dir) Pane {
        var out = pane;
        const ahead = dir.ahead();
        out.ahead = .{ @abs(ahead[0]), ahead[1] };
        out.c.mirror = if (dir == .left) spot[0] else null;
        out.ground = spot[1];
        out.left = spot[0] - frame_left;
        out.layer.begin(.{
            spot[0] - window[0] / 2,
            spot[1] + below - window[1],
        }, window);
        return out;
    }

    // what goes on so far down the screen as he faces down is not cut off by its own line
    fn reaching(pane: Pane, far: f64) Pane {
        var out = pane;
        out.ground += @max(0, pane.ahead[1]) * far;
        return out;
    }

    // a column of the world as this pane's pen takes it
    fn own(pane: Pane, x: f64) f64 {
        return if (pane.c.mirror) |middle| 2 * middle - x else x;
    }

    // 0 ahead as drawn, down or up the screen as he faces
    fn aim(pane: Pane) f64 {
        return 90 * pane.ahead[1];
    }
};

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const iron = &game.runs.iron;
    if (!iron.awake) return;
    var scratch: Scratch = undefined;
    const pane: Pane = .{
        .c = layer.pen(),
        .layer = &scratch,
        .t = game.tick / Iron.tick_frames,
        .level = @min(game.player.gain, 2) + 1,
    };
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    const side: f32 = if (game.player.dir == .up) -over else over;
    const hand = held(pane, game, body);
    const kept: thin.Kept = if (hand) |at| .{ .x = at[0], .y = at[1], .near = 16 } else .{};
    purse.pay(feet_key + side, max_sprites, kept);
    flown(pane, &purse, &iron.core, game.tick);
    lit(pane, &purse, &iron.fuse, game.tick);
    // the great fire first, then the newest: they pay before the old smoke does
    for (&iron.marks) |*mark| if (mark.kind == .burst) fires(pane, &purse, mark, game.tick);
    for (0..iron.marks.len) |back| {
        const index = (iron.next_mark + iron.marks.len - 1 - back) % iron.marks.len;
        const mark = &iron.marks[index];
        if (mark.kind != .burst) fires(pane, &purse, mark, game.tick);
    }
    for (&iron.marks) |*mark| on_grass(pane, mark, game.tick);
    under(pane, iron, game.tick);
    purse.pay(@floatFromInt(layer.corner[1]), max_sprites, .{});
}

/// its fires light the ground by night and lift the grass by day, what only glows does by night
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const iron = &game.runs.iron;
    if (!iron.awake) return 0;
    var n: usize = 0;
    const core = &iron.core;
    const flying = core.state != .home and core.state != .spent;
    const fuse = &iron.fuse;
    const burns = fuse.state == .held or fuse.state == .runs;
    const spark = fuse.point(fuse.long * (1 - fuse.run(game.tick) * fuse.run(game.tick)));
    const feet = fixed.px_float(game.player.feet_middle());
    const worn = game.player.in_hand() == .iron and core.state == .home;
    const glows = [_]struct { bool, [2]f32, u2, f32 }{
        .{ flying, core.at, core.heat, 8 },
        .{ burns, fuse.at, fuse.heat, 6 },
        .{ burns, spark, fuse.heat, 12 },
        .{ worn, feet, core.heat, 2 },
    };
    for (glows) |glow| {
        const on, const at, const heat, const reach = glow;
        const color = daylight.by_night(light_colors[heat], sun);
        if (!on or heat == 0 or color == 0 or n == out.len) continue;
        const radius = reach + 7 * @as(f32, @floatFromInt(heat));
        out[n] = .{ .x = at[0], .y = at[1], .radius = radius, .color = color, .height = 8 };
        n += 1;
    }
    for (&iron.marks) |*mark| {
        const age = frames(mark, game.tick) orelse continue;
        const flash = flash_of(mark);
        if (age >= flash.frames or n == out.len) continue;
        const past = @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(flash.frames));
        out[n] = .{
            .x = mark.at[0],
            .y = mark.at[1],
            .radius = flash.radius * (1 - 0.7 * past * past),
            .color = daylight.by_night(light_colors[mark.heat], sun) | layout.raises,
            .height = 10,
        };
        n += 1;
    }
    return n;
}

// a core's light by its heat
const light_colors = [4]u32{ 0xa05830, 0xff6038, 0xffa040, 0xffe0a0 };

const Flash = struct { radius: f32 = 0, frames: usize = 0 };
fn flash_of(mark: *const Iron.Mark) Flash {
    const heat: f32 = @floatFromInt(mark.heat);
    return switch (mark.kind) {
        .flare => .{ .radius = 16 + 9 * heat, .frames = 5 },
        .fan => .{ .radius = 15 + 7 * heat, .frames = 5 },
        .strike, .blown => .{ .radius = mark.size * (1.3 + 0.48 * heat), .frames = 11 },
        .burst => .{ .radius = mark.size * 2, .frames = 20 },
        .thud, .gained, .skid, .dusts, .forged, .click => .{},
    };
}

/// a foe thrown by the core goes up and comes down
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const iron = &game.runs.iron;
    if (iron.awake) sprite.* = cell.off_ground(sprite.*, iron.height(i, game.tick));
}

// frames of the drawings since a mark was left
fn frames(mark: *const Iron.Mark, tick: u32) ?usize {
    const age = tick -| mark.tick;
    return if (mark.live and age < Iron.mark_ticks) age / Iron.tick_frames else null;
}

fn px64(p: [2]f32) [2]f64 {
    return .{ p[0], p[1] };
}

// the arm on his fist as the body shown holds it, and what goes off at its lips
fn held(pane: Pane, game: *const Game, body: layout.Sprite) ?[2]f64 {
    const player = &game.player;
    const iron = &game.runs.iron;
    if (player.in_hand() != .iron or blink.off(game)) return null;
    const own = pane.at(hand_grip.feet_of(body), player.dir).reaching(below / 2);
    const shown: layout.Cell = @bitCast(body.cell);
    const spot = arm_band.bands.get(.iron).spot_at(shown.tx, shown.ty) orelse return null;
    const fist = hand_grip.at(.iron, &hands_iron.hands, .fist, body, player.dir) orelse
        return null;
    const hand: iron_breech.Hand = .{
        .at = .{ own.own(fist[0]), fist[1] },
        .deg = art_form_cyborg_iron.angles[spot],
    };
    const dead = iron.dead();
    const since = shot_since(player);
    var steel = own;
    if (dead) steel.c.remap = &metal.spent;
    iron_breech.arm(steel, hand, .{
        .heat = if (iron.loaded()) |heat| heat else null,
        .shot = since,
        .load = opened(player),
        .dead = dead,
    });
    const lips = iron_breech.lips(own, hand);
    const spent = (game.tick -| iron.spent) / Iron.tick_frames;
    if (dead and spent < smokes_frames) {
        metal.smoke(own.c, lips, own.t, 1.2 - float(spent) / 60);
    }
    if (player.dir != .up) {
        var hands = own.c;
        hands.mirror = null;
        hand_grip.close(hands, player, body, fist);
    }
    for (&iron.marks) |*mark| if (frames(mark, game.tick)) |age| {
        const heat: usize = mark.heat;
        const fx: metal.Fx = .{
            .at = lips,
            .age = age,
            .heat = heat,
            .seed = mark.seed,
            .aim = own.aim(),
        };
        switch (mark.kind) {
            .gained => traces.gained(own, fx),
            .forged => {
                iron_fire.star(own.c, lips, age, 8, 22, .orange);
                spits(own, lips, age, mark.seed, 5);
                cyborg_ink.click(own.c, lips, age, .snow);
            },
            .click => spits(own, lips, age, mark.seed, 2),
            .flare, .fan, .strike, .blown, .thud, .skid, .dusts, .burst => {},
        }
    };
    return fist;
}

fn spits(pane: Pane, at: [2]f64, age: usize, seed: usize, n: usize) void {
    cyborg_ink.sparks(pane.c, at, age, seed, .{
        .ground = pane.ground,
        .n = n,
        .aim = -80,
        .fan = 70,
        .speed = 3,
    });
}

// frames since the barrel slammed back
fn shot_since(player: *const Player) usize {
    const now = player.mode_ticks / Iron.tick_frames;
    const move = player.move;
    if (move == fight_form_cyborg_iron.kicked or move == fight_form_cyborg_iron.thrown) return now;
    const set = fight_form_cyborg_iron.set_tick / Iron.tick_frames;
    return if (player.move == fight_form_cyborg_iron.sets and now >= set) now - set else 99;
}

// how far a heavy has the breech open before it goes off
fn opened(player: *const Player) f64 {
    if (player.move != fight_form_cyborg_iron.sets) return 0;
    if (player.mode_ticks >= fight_form_cyborg_iron.set_tick) return 0;
    return @min(1, float(player.mode_ticks / Iron.tick_frames + 1) / 6);
}

fn flown(plain: Pane, purse: *Purse, core: *const Iron.Core, tick: u32) void {
    if (core.state == .home or core.state == .spent) return;
    const pane = plain.at(px64(core.at), core.dir);
    const heat: usize = core.heat;
    const at = [2]f64{ @round(core.at[0]), @round(core.at[1] - core.up - 2) };
    switch (core.state) {
        .home, .spent => return,
        .flies => {
            const long = 9 + 7 * float(heat);
            const from = metal.along(pane, .{ at[0], at[1] + 1 }, -3);
            const ramp = metal.heats[heat];
            metal.comb(pane.reaching(-long), from, pane.aim(), long, 2, ramp);
            iron_breech.lump(pane, at, pane.aim(), heat);
        },
        .springs => {
            const age = tick -| core.tick;
            var way: [8][2]f64 = undefined;
            for (&way, 0..) |*one, k| {
                const was = core.sprung(age -| @as(u32, @intCast(k)) * Iron.tick_frames);
                one.* = .{ pane.own(was.at[0]), was.at[1] - was.up - 2 };
            }
            iron_fire.tail(pane.c, &way, 3 + 0.5 * float(heat), heat);
            iron_breech.lump(pane, at, float(age / 4) * -45, heat);
        },
        .lies => {
            iron_breech.lump(pane, at, 0, heat);
            if (heat > 0) metal.smoke(pane.c, .{ at[0], at[1] - 2 }, pane.t, 0.6);
        },
    }
    purse.pay(core.at[1] + 2 * over, max_sprites, .{});
}

// the core in the ground beats; the spark waits under his hand, then runs to it
fn lit(plain: Pane, purse: *Purse, fuse: *const Iron.Fuse, tick: u32) void {
    if (fuse.state != .held and fuse.state != .runs) return;
    const fx: metal.Fx = .{
        .at = px64(fuse.at),
        .age = (tick -| fuse.set) / Iron.tick_frames,
        .heat = fuse.heat,
    };
    fuse_fire.lies(plain.at(fx.at, fuse.dir), fx);
    purse.pay(fuse.at[1] + 2 * over, max_sprites, .{});
    if (tick -| fuse.set < fight_form_cyborg_iron.flight_ticks) return;
    const u: f64 = fuse.run(tick);
    const starts: f32 = switch (fuse.dir) {
        .right, .left => 4,
        .down => spark_down,
        .up => spark_up,
    };
    const far = @max(0, fuse.long - starts) * @as(f32, @floatCast(1 - u * u));
    const spot = fuse.point(far);
    const pane = plain.at(px64(spot), fuse.dir);
    var spark = fx;
    spark.at = px64(spot);
    spark.aim = pane.aim();
    fuse_fire.runs(pane, spark, u);
    purse.pay(spot[1] + 2 * over, max_sprites, .{});
}

// a fire on its own ground: behind the foe it strikes, the great one before all
fn fires(plain: Pane, purse: *Purse, mark: *const Iron.Mark, tick: u32) void {
    const age = frames(mark, tick) orelse return;
    const pane = plain.at(px64(mark.at), mark.dir);
    const heat = float(mark.heat);
    const fx: metal.Fx = .{
        .at = .{ mark.at[0], mark.at[1] - mark.up },
        .age = age,
        .heat = mark.heat,
        .seed = mark.seed,
        .aim = pane.aim(),
        .size = mark.size,
    };
    switch (mark.kind) {
        .flare => iron_breech.flare(pane.reaching(20 + 8 * heat), fx),
        .fan => {
            var down = fx;
            if (pane.ahead[1] == 0) down.aim = 38;
            fuse_fire.fan(pane.reaching(20 + 6 * heat), down);
        },
        .strike => {
            iron_breech.strike(pane.reaching(mark.size), fx);
            purse.pay(mark.at[1] - over, strike_most, .{});
            traces.glint(pane, fx);
        },
        .blown => fuse_fire.blown(pane, fx),
        .burst => fuse_fire.goes_up(pane, fx),
        .thud, .gained, .skid, .dusts, .forged, .click => return,
    }
    const nudge: f32 = if (mark.kind == .blown) -over else 3 * over;
    const most: usize = switch (mark.kind) {
        .burst => burst_most,
        .blown => blown_most,
        .flare, .fan, .strike => strike_most,
        .thud, .gained, .skid, .dusts, .forged, .click => unreachable,
    };
    purse.pay(mark.at[1] + nudge, most, .{});
}

// what lies on the grass under all who stand on it
fn on_grass(plain: Pane, mark: *const Iron.Mark, tick: u32) void {
    const age = frames(mark, tick) orelse return;
    const pane = plain.at(px64(mark.at), mark.dir);
    const fx: metal.Fx = .{
        .at = px64(mark.at),
        .age = age,
        .heat = mark.heat,
        .seed = mark.seed,
        .size = mark.size,
    };
    switch (mark.kind) {
        .skid => traces.skid(pane, fx),
        .thud => traces.thud(pane, fx),
        .dusts => iron_fire.ring(pane.c, fx.at, age, fx.size, fx.seed),
        .flare, .fan, .strike, .blown, .gained, .burst, .forged, .click => {},
    }
}

fn under(plain: Pane, iron: *const Iron, tick: u32) void {
    const core = &iron.core;
    if (core.state == .springs) {
        const u = float(tick -| core.tick) / Iron.over_ticks;
        iron_fire.shadow(plain.c, px64(core.to), u, 6, core.heat);
    }
    const fuse = &iron.fuse;
    if (fuse.state == .none) return;
    const at = px64(fuse.at);
    const u: f64 = fuse.run(tick);
    const gone = if (fuse.state == .burst) (tick -| fuse.tick) / Iron.tick_frames else 0;
    fuse_fire.furrow(plain.at(at, fuse.dir), .{
        .core = at,
        .heel = at[0] - fuse.long,
        .from = at[0] - fuse.long,
        .burnt = u * u,
        .gone = float(gone),
        .age = plain.t,
    });
}

test "iron: every move, heat, level and facing within its sprites, foes in the way" {
    const t = std.testing;
    const player_look = @import("../../../player/look.zig");
    const test_util = @import("../../../system/test_util.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    const dirs = std.enums.values(SheetStrip.Dir);
    // the light, the heavy tapped and held
    for (dirs) |dir| for (0..4) |heat| for ([_]usize{ 0, 1, 90 }) |held_ticks| {
        var game: Game = Game.init();
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.iron, @intCast(@max(1, heat)));
        game.player.arms.held = .iron;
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
        game.runs.iron.core.heat = @intCast(heat);
        for (0..220) |tick| {
            for (0..3) |i| {
                game.mobs.hp[i] = 10_000;
                game.mobs.timer[i] = 600;
            }
            const heavy = held_ticks > 0;
            const holds = tick < @max(1, held_ticks);
            const key = test_util.press(if (heavy) .heavy else .attack);
            game.step(if (holds) key else .empty);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
        }
    };
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}

test "iron: a hot arm glows by night alone, the great burst lifts the grass at noon too" {
    const t = std.testing;
    const noon = [3]f32{ 1, 1, 1 };
    const midnight = [3]f32{ 0.05, 0.05, 0.1 };
    var game: Game = Game.init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.iron, 3);
    game.player.arms.held = .iron;
    var out: [16]layout.Light = undefined;
    const iron = &game.runs.iron;
    iron.awake = true;
    iron.core.heat = 0;
    try t.expectEqual(0, lights(&game, midnight, &out));
    iron.core.heat = 3;
    try t.expectEqual(1, lights(&game, midnight, &out));
    try t.expectEqual(0, lights(&game, noon, &out));
    iron.marks[0] = .{ .live = true, .kind = .burst, .heat = 3, .tick = game.tick, .size = 24 };
    try t.expectEqual(1, lights(&game, noon, &out));
    try t.expectEqual(layout.raises, out[0].color);
    const first = out[0].radius;
    game.tick += 30;
    try t.expectEqual(1, lights(&game, noon, &out));
    try t.expect(out[0].radius < first);
    game.tick += 20;
    try t.expectEqual(0, lights(&game, noon, &out));
}
