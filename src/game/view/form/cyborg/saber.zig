//! the cyborg's saber as drawn on the world: the blade, its smear, what its bites leave

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const impact = @import("../../../art/form/cyborg/saber/impact.zig");
const beam_blade = @import("../../../art/form/cyborg/saber/beam_blade.zig");
const WornPx = @import("../../../art/form/cyborg/WornPx.zig");
const player_look = @import("../../../player/look.zig");
const player_form_cyborg = @import("../../../player/form/cyborg.zig");
const blink = @import("../../blink.zig");
const key_bias = @import("../../key_bias.zig");
const furnace = @import("furnace.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const Purse = @import("Purse.zig");
const Saber = @import("../../../system/weapon/Saber.zig");
const SaberFist = @import("saber/Fist.zig");
const bitten = @import("saber/bitten.zig");
const grass = @import("saber/grass.zig");
const notch_sign = @import("saber/notch_sign.zig");
const smears = @import("saber/smears.zig");
const nail = @import("saber/nail.zig");
const swings = @import("saber/swings.zig");
const saw_ring = @import("saber/saw_ring.zig");
const round_light = @import("saber/round_light.zig");

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1000;
const blade_most = 260;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    draw(sorted, layer, game, body, feet_key, max_sprites, false);
}

// `whole`: every part as large as it wants to be, to tell what the caps take
fn draw(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
    cap: usize,
    whole: bool,
) void {
    const saber = &game.runs.saber;
    if (!saber.awake) return;
    const player = &game.player;
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = cap };
    const at = fixed.px_float(player.feet_middle());
    var px: WornPx = undefined;
    px.read(player_form_cyborg.body_level(player), body);
    const fist: SaberFist = .{
        .game = game,
        .saber = saber,
        .purse = &purse,
        .body = body,
        .px = &px,
        .feet = .{ at[0], at[1] },
        .feet_key = feet_key,
        .dir = player.dir,
        .level = @min(player.gain, 2),
        .whole = whole,
    };
    var scratch: Scratch = undefined;
    if (player.in_hand() == .saber and !blink.off(game)) blade(fist, &scratch);
    smears.add(fist, &scratch);
    bitten.add(fist, &scratch);
    grass.dash(fist);
    grass.wake(fist);
}

fn blade(fist: SaberFist, scratch: *Scratch) void {
    const player = &fist.game.player;
    if (player.mode != .attack) return;
    if (saw_ring.shown(player)) return saw_ring.add(fist, scratch);
    const hand = fist.hand() orelse return;
    if (nail.shown(player)) return nail.add(fist, scratch, hand);
    var stand = swings.of(fist.saber, player);
    var plain = SaberFist.turned(fist.dir, stand.deg);
    var reach = SaberFist.reaches[fist.level] * stand.grown;
    round_light.add(fist, scratch);
    round_light.torn(fist, scratch, hand);
    if (round_light.boots_down(fist)) {
        const him = player_form_cyborg.sprite(player, fist.body.cell, fist.body) orelse fist.body;
        fist.purse.sorted.add_keyed(him, fist.feet_key + SaberFist.before_him);
        fist.purse.left -= 1;
        const over = fist.feet_key + SaberFist.before_him + key_bias.lit;
        furnace.add(fist.purse.sorted, fist.game, fist.body.cell, fist.body, over);
    }
    if (round_light.tip(fist)) |tip| {
        const to = SaberFist.own(fist.dir, fist.feet[0], tip);
        const off = [2]f64{ to[0] - hand[0], to[1] - hand[1] };
        plain = std.math.radiansToDegrees(trig.atan2(off[1], off[0]));
        reach = @max(8, trig.hypot(off[0], off[1]));
        stand.grown = 1.35;
    }
    const foe = round_light.stuck_in(fist);
    if (foe) |in| plain = round_light.knee_up(fist, hand, in) orelse plain;
    const up: f64 = @round(fist.saber.lift);
    const ground = fist.feet[1] - 1;
    const dug = fist.dir == .right or fist.dir == .left;
    const floor = if (dug) ground else SaberFist.floor(fist.dir, fist.feet[1]);
    // held back it lies along the grass, all of it: each notch is seen longer
    const lies = stand.grown == 1 or Saber.held_for(player) != null;
    const round = if (plain < -180) plain + 360 else plain;
    const deg = if (lies and dug) floored(hand, round, reach, ground - 1) else plain;
    scratch.begin(.{ hand[0] - 80, hand[1] - 80 }, .{ 160, 160 });
    beam_blade.paint(scratch, .{
        .level = fist.level,
        .hand = hand,
        .angle = deg,
        .long = reach - 1.5,
        .struck = struck(fist) or notch_sign.flashes(player),
        .ahead = stand.ahead * (4 + 4 * @as(f64, @floatFromInt(fist.level))),
        .grown = @max(1, stand.grown),
    });
    const pen = fist.pen();
    scratch.lay(pen, impact.ramps[fist.level][3], floor);
    if (stand.load) |load| impact.glint(pen, hand, deg, reach, load, fist.level);
    notch_sign.add(fist, hand, deg, reach);
    const over: f64 = if (fist.dir == .up and up == 0) -SaberFist.over else 2 * SaberFist.over;
    // before him it lies over the foe it is in as well
    const front: f64 = switch (fist.dir) {
        .right, .left => SaberFist.mob_key + 2,
        .down => SaberFist.before_him,
        .up => 0,
    };
    if (foe) |in| {
        // the shell lies over what is in it
        const shell = in[1] + SaberFist.mob_key - SaberFist.over;
        fist.pay(@min(fist.feet_key + front, shell), blade_most);
        return round_light.seam(fist, hand, deg, in);
    }
    const looks = player.arms.looks orelse fist.dir;
    const behind_him = looks == .up or round_light.kicks(fist);
    const layer_of = if (behind_him) -SaberFist.over else front + over;
    fist.pay(fist.feet_key + layer_of, blade_most);
}

// the point stays over the grass
fn floored(hand: [2]f64, deg: f64, reach: f64, low: f64) f64 {
    const down = cyborg_ink.polar(.{ 0, 0 }, deg, reach)[1];
    const room = low - hand[1];
    if (down <= room or deg < 0) return deg;
    const most = std.math.radiansToDegrees(std.math.asin(std.math.clamp(room / reach, 0, 1)));
    return if (deg > 90) 180 - most else most;
}

// a bite fell in this frame of his: all of the blade is white
fn struck(fist: SaberFist) bool {
    for (&fist.saber.smears) |*smear| {
        if (!smear.live or smear.move != fist.game.player.move or smear.fed == 0) continue;
        if (fist.frames_since(smear.bitten, smear.stop) == 0) return true;
    }
    return false;
}

/// a foe on the blade or thrown is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const saber = &game.runs.saber;
    if (saber.awake) sprite.* = cell.off_ground(sprite.*, saber.height(i, game.tick));
}

const colors = [3]u32{ 0x60a8ff, 0xff5070, 0x80ff70 };

/// by night the blade lights what is round it, also at rest in his hand; whatever the hour the
/// grass under a notch or a great last bite stands a step brighter, in its own green
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const player = &game.player;
    const saber = &game.runs.saber;
    var shines: Shines = .{ .out = out, .sun = sun };
    const feet = fixed.px_float(player.feet_middle());
    const way = player.dir.ahead();
    if (player.form == .cyborg and player.in_hand() == .saber and !blink.off(game)) {
        const far: f32 = if (player.mode == .attack) 14 else 4;
        const radius = 34 + 6 * @as(f32, @floatFromInt(player.gain));
        // high up it lights him too, and the grass under him still
        const up = saber.lift / 2;
        const at = [2]f32{ feet[0] + way[0] * far, feet[1] + way[1] * far - up };
        shines.add(at, @min(player.gain, 2), 12, radius + up, 0);
    }
    if (notch_sign.light(player)) |radius| {
        const at = [2]f32{ feet[0] - way[0] * 14, feet[1] - way[1] * 14 };
        shines.add(at, @min(player.gain, 2), 8, radius, radius * 0.4);
    }
    if (!saber.awake) return shines.n;
    for (&saber.marks) |*mark| {
        if (!mark.live) continue;
        const age = (game.tick - mark.tick) / SaberFist.frame_ticks;
        const radius = bitten.flash(mark, age);
        const raised = if (bitten.is_great(mark)) radius * 0.45 else 0;
        shines.add(.{ mark.at[0], mark.ground }, mark.level, 10, radius, raised);
    }
    return shines.n;
}

const Shines = struct {
    out: []layout.Light,
    sun: [3]f32,
    n: usize = 0,

    // px the grass is raised, 0: not
    fn add(shines: *Shines, at: [2]f32, level: usize, high: f32, wide: f32, raised: f32) void {
        shines.one(at, high, wide, daylight.by_night(colors[level], shines.sun));
        if (raised >= 4) shines.one(at, high, raised, layout.raises);
    }

    fn one(shines: *Shines, at: [2]f32, high: f32, radius: f32, color: u32) void {
        if (color == 0 or radius <= 0 or shines.n == shines.out.len) return;
        shines.out[shines.n] = .{
            .x = at[0],
            .y = at[1],
            .radius = radius,
            .color = color,
            .height = high,
        };
        shines.n += 1;
    }
};

test "saber: by day no light but one that raises the grass, by night the blade's own" {
    const t = std.testing;
    const test_saber = @import("../../../system/weapon/test_saber.zig");
    const day = [3]f32{ 1, 1, 1 };
    const night = [3]f32{ 0.05, 0.05, 0.1 };
    const move = test_saber.heavies[0];
    var game = test_saber.faced(3, .right, move, .crab, 22);
    try test_saber.calls(&game, move, test_saber.long_hold);
    var raised: usize = 0;
    var coloured: usize = 0;
    var out: [16]layout.Light = undefined;
    for (0..80) |_| {
        game.step(.empty);
        for (out[0..lights(&game, day, &out)]) |light| {
            try t.expectEqual(layout.raises, light.color);
            raised += 1;
        }
        for (out[0..lights(&game, night, &out)]) |light| {
            coloured += @intFromBool(light.color & ~@as(u32, layout.raises) != 0);
        }
    }
    try t.expect(raised > 5 and coloured > 80);
}

test "saber: thrown high off a big one by night his own light goes up with him" {
    const t = std.testing;
    const test_saber = @import("../../../system/weapon/test_saber.zig");
    const test_util = @import("../../../system/test_util.zig");
    const move = test_saber.heavies[2];
    var game = test_saber.faced(3, .down, move, test_util.big, 24);
    try test_saber.calls(&game, move, test_saber.long_hold);
    var out: [16]layout.Light = undefined;
    var high: usize = 0;
    while (game.player.mode == .attack) {
        game.step(.empty);
        const up = game.runs.saber.lift;
        const feet = fixed.px_float(game.player.feet_middle());
        try t.expect(lights(&game, .{ 0.05, 0.05, 0.1 }, &out) > 0);
        // his head and the grass under him are both in it
        const own = out[0];
        try t.expect(own.y - own.radius < feet[1] - up - 24);
        try t.expect(own.y + own.radius > feet[1] + 8);
        high += @intFromBool(up > 30);
    }
    try t.expect(high > 5);
}

test "saber: every key, level and facing within its sprites, one foe, a row, a big one" {
    const t = std.testing;
    const SheetStrip = @import("engine:sheet/Strip.zig");
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const input_control = @import("../../../input/control.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    var glowed: usize = 0;
    var wanted: usize = 0;
    var whole: usize = 0;
    var thinned: usize = 0;
    var shown: usize = 0;
    var rolled: usize = 0;
    var turned: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for (0..11) |keys_of| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.set_blade_level(.saber, @intCast(level));
        game.player.arms.held = .saber;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        game.step(.empty);
        const near: [6][2]i32 = .{
            .{ 20, 0 }, .{ 24, 0 }, .{ 40, 0 }, .{ 56, 0 }, .{ 72, 0 }, .{ 88, 0 },
        };
        const big = keys_of == 4 or keys_of == 7 or keys_of == 9;
        test_wheel.placed(&game, if (big) test_util.big else .crab, 6, near);
        for (0..420) |tick| {
            for (0..6) |i| game.mobs.hp[i] = 10_000;
            // alone his foe gets every star and splinter whole
            if (keys_of == 10) game.mobs.n = 1;
            game.vitals.stamina = 200;
            const anew = keys_of > 5 and tick % 210 == 0;
            if (anew) {
                // he dashes to them first, or one stands at his back
                const from: i32 = if (keys_of < 8) 60 else 0;
                var spots = near;
                for (&spots, 0..) |*spot, i| spot.* = .{ from + near[i][0], 0 };
                if (keys_of >= 8) spots[5] = .{ -20, 0 };
                game.player.mode = .idle;
                game.player.dir = dir;
                test_util.feet_at(&game, test_wheel.open_ground(&game));
                test_wheel.placed(&game, if (big) test_util.big else .crab, 6, spots);
            }
            var keys: input_control.Actions = .empty;
            switch (keys_of) {
                // the chain, the saw, the cleave pressed and held, the chain and the rise: at a big
                // one, at small ones
                0 => if (tick % 20 < 3) keys.insert(.attack),
                1 => if (tick % 100 < 70) keys.insert(.attack),
                2 => if (tick % 90 < 3) keys.insert(.heavy),
                3 => if (tick % 120 < 50) keys.insert(.heavy),
                // out of a dash and with the stick ahead, held and pressed
                6, 7 => {
                    if (anew) keys.insert(.roll);
                    const held: usize = if (tick < 210) 70 else 34;
                    if (tick % 210 > 26 and tick % 210 < held) keys.insert(.heavy);
                },
                8, 9 => {
                    const held: usize = if (tick < 210) 44 else 3;
                    if (tick % 210 < held) keys.insert(.heavy);
                    if (tick % 210 < 3) keys.insert(switch (dir) {
                        .right => .right,
                        .left => .left,
                        .down => .down,
                        .up => .up,
                    });
                },
                else => if (tick % 210 < 112) {
                    if (tick % 36 < 3) keys.insert(.attack);
                } else if (tick % 210 < 172) keys.insert(.heavy),
            }
            game.step(keys);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
            // what it costs with nothing thinned: what the caps take
            var all = buffers.sorted();
            draw(&all, &layer, &game, body, cull.bottom(body), 4000, false);
            if (all.n > max_sprites) std.debug.print("M key {d} {t} level {d} {t} {d}: {d}\n", .{
                keys_of, dir, level, game.player.move, game.player.mode_ticks, all.n,
            });
            wanted = @max(wanted, all.n);
            all = buffers.sorted();
            draw(&all, &layer, &game, body, cull.bottom(body), 4000, true);
            whole = @max(whole, all.n);
            thinned += @intFromBool(all.n > sorted.n);
            rolled += @intFromBool(saw_ring.shown(&game.player));
            turned += @intFromBool(round_light.turns(&game.player));
            shown += 1;
            var out: [16]layout.Light = undefined;
            glowed = @max(glowed, lights(&game, .{ 0.05, 0.05, 0.1 }, &out));
        }
    };
    errdefer std.debug.print("M rolled {d} turned {d}\n", .{ rolled, turned });
    errdefer std.debug.print("M most {d} wants {d} whole {d} thinned {d} of {d} lights {d}\n", .{
        most, wanted, whole, thinned, shown, glowed,
    });
    // no tick of play needs the cap: `whole` says what it would take
    try t.expect(most * 3 > max_sprites);
    try t.expect(wanted <= max_sprites);
    // a part past its own cap is smoothed: rarely
    try t.expect(thinned * 10 < shown);
    try t.expect(glowed > 1);
    try t.expect(rolled > 200 and turned > 100);
}

test "saber: a print stands one frame of the strips, however long the world stood for the bite" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.saber, 1);
    game.player.arms.held = .saber;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    test_wheel.placed(&game, .crab, 1, @as([1][2]i32, .{.{ 20, 0 }}));
    var printed: usize = 0;
    for (0..60) |tick| {
        game.mobs.hp[0] = 10_000;
        game.step(if (tick == 0) test_util.press(.attack) else .empty);
        for (&game.runs.saber.marks) |*mark| {
            if (!mark.live or mark.kind != .last) continue;
            const ticks = game.tick - mark.tick;
            const left = if (ticks <= 1) game.juice.hit_stop else 0;
            printed += @intFromBool((ticks + mark.stop - left) / SaberFist.frame_ticks == 0);
            try t.expect(mark.mob == 0 and mark.stop > 1);
        }
    }
    try t.expect(printed >= 1 and printed <= SaberFist.frame_ticks);
}
