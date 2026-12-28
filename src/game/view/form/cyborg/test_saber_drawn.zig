//! the cyborg's saber drawn in play: every key, level and facing within its sprites

const std = @import("std");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const input_control = @import("../../../input/control.zig");
const player_look = @import("../../../player/look.zig");
const test_util = @import("../../../system/test_util.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");
const Layer = @import("../../fight/Layer.zig");
const Color = @import("palette").Color;
const WornPx = @import("../../../art/form/cyborg/WornPx.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const beam_blade = @import("../../../art/form/cyborg/saber/beam_blade.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const fixed = @import("engine:fixed.zig");
const Purse = @import("Purse.zig");
const at_rest = @import("at_rest.zig");
const blade_way = @import("saber/blade_way.zig");
const nail = @import("saber/nail.zig");
const SaberFist = @import("saber/Fist.zig");
const round_light = @import("saber/round_light.zig");
const saw_ring = @import("saber/saw_ring.zig");
const view_form_cyborg_saber = @import("saber.zig");

const key_ways = 11;
const near: [6][2]i32 = .{
    .{ 20, 0 }, .{ 24, 0 }, .{ 40, 0 }, .{ 56, 0 }, .{ 72, 0 }, .{ 88, 0 },
};

fn armed(level: usize, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.set_blade_level(.saber, @intCast(level));
    game.player.arms.held = .saber;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

// a tick of the keys: at one foe, a row, a big one
fn plays(game: *Game, keys_of: usize, dir: SheetStrip.Dir, tick: usize) void {
    const big = keys_of == 4 or keys_of == 7 or keys_of == 9;
    if (tick == 0) test_wheel.placed(game, if (big) test_util.big else .crab, 6, near);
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
        test_util.feet_at(game, test_wheel.open_ground(game));
        test_wheel.placed(game, if (big) test_util.big else .crab, 6, spots);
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
}

// every key and level, one foe, a row, a big one
fn within_its_sprites(dir: SheetStrip.Dir) !void {
    const t = std.testing;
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
    for (1..4) |level| for (0..key_ways) |keys_of| {
        var game = armed(level, dir);
        for (0..420) |tick| {
            plays(&game, keys_of, dir, tick);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            view_form_cyborg_saber.add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
            // what it costs with nothing thinned: what the caps take
            var all = buffers.sorted();
            view_form_cyborg_saber.draw(&all, &layer, &game, body, cull.bottom(body), 4000, false);
            if (all.n > view_form_cyborg_saber.max_sprites) std.debug.print(
                "M key {d} {t} level {d} {t} {d}: {d}\n",
                .{ keys_of, dir, level, game.player.move, game.player.mode_ticks, all.n },
            );
            wanted = @max(wanted, all.n);
            all = buffers.sorted();
            view_form_cyborg_saber.draw(&all, &layer, &game, body, cull.bottom(body), 4000, true);
            whole = @max(whole, all.n);
            thinned += @intFromBool(all.n > sorted.n);
            rolled += @intFromBool(saw_ring.shown(&game.player));
            turned += @intFromBool(round_light.turns(&game.player));
            shown += 1;
            var out: [16]layout.Light = undefined;
            glowed = @max(glowed, view_form_cyborg_saber.lights(&game, .{ 0.05, 0.05, 0.1 }, &out));
        }
    };
    errdefer std.debug.print("M rolled {d} turned {d}\n", .{ rolled, turned });
    errdefer std.debug.print("M most {d} wants {d} whole {d} thinned {d} of {d} lights {d}\n", .{
        most, wanted, whole, thinned, shown, glowed,
    });
    // no tick of play needs the cap: `whole` says what it would take
    try t.expect(most * 3 > view_form_cyborg_saber.max_sprites);
    try t.expect(wanted <= view_form_cyborg_saber.max_sprites);
    // a part past its own cap is smoothed: rarely
    try t.expect(thinned * 10 < shown);
    try t.expect(glowed > 1);
    try t.expect(rolled > 200 and turned > 100);
}

test "saber: every key and level within its sprites, right" {
    try within_its_sprites(.right);
}
test "saber: every key and level within its sprites, left" {
    try within_its_sprites(.left);
}
test "saber: every key and level within its sprites, up" {
    try within_its_sprites(.up);
}
test "saber: every key and level within its sprites, down" {
    try within_its_sprites(.down);
}

// the lowest row the blade and its edge take
const Lowest = struct {
    row: f64 = -std.math.inf(f64),

    pub fn put(self: *Lowest, _: f64, y: f64, color: Color) void {
        if (color != .clear) self.row = @max(self.row, @round(y) + 1);
    }
};

// the blade falls into place out of the cut before
fn falls_in(game: *const Game) bool {
    const player = &game.player;
    const saber = &game.runs.saber;
    const at = saber.moment(player);
    const slot = at.nth == 0 and at.ticks + bite_ticks.swings + 1 >= player.spec().windup;
    const last = if (saber.before) |before| before.move != at.move and at.ticks < 2 else false;
    return slot or last or round_light.turns(player);
}

/// how far its point goes in a tick at most, but for a stroke: a share of its length
const smooth_most = 0.7;

test "saber: whatever he does the blade is over his soles and turns without a jump" {
    const t = std.testing;
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var seen: usize = 0;
    var bent: usize = 0;
    var swept: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for (0..key_ways) |keys_of| {
        var game = armed(level, dir);
        var last: ?[2]f64 = null;
        var nth: u8 = 0;
        for (0..420) |tick| {
            const was = game.runs.saber.latest;
            plays(&game, keys_of, dir, tick);
            const player = &game.player;
            const body = player_look.framed(player, player_look.sprite_at(player, 0));
            var sorted = buffers.sorted();
            var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 1 };
            const feet = fixed.px_float(player.feet_middle());
            var px: WornPx = undefined;
            const fist: SaberFist = .{
                .game = &game,
                .saber = &game.runs.saber,
                .purse = &purse,
                .body = body,
                .px = &px,
                .feet = .{ feet[0], feet[1] },
                .feet_key = feet[1],
                .dir = player.dir,
                .level = level - 1,
            };
            const own = player.mode == .attack and player.dir == dir and
                !saw_ring.shown(player) and !nail.shown(player);
            const hand = if (own) fist.hand() else null;
            const blade: ?blade_way.Blade = if (hand) |at| blade_way.of(fist, at) else null;
            const stands: [2]f64 = if (blade) |one|
                .{ one.deg, one.reach }
            else
                .{ at_rest.saber_deg(dir), 18 };
            errdefer std.debug.print("M {t} level {d} keys {d} tick {d}: {t} {d} nth {d}\n", .{
                dir, level, keys_of, tick, player.move, player.mode_ticks, game.runs.saber.nth,
            });
            if (blade) |one| {
                var lowest: Lowest = .{};
                beam_blade.paint(&lowest, .{
                    .level = level - 1,
                    .hand = one.hand,
                    .angle = one.deg,
                    .long = one.reach - 1.5,
                    .grown = one.grown,
                    .struck = true,
                });
                errdefer std.debug.print("M low {d} floor {d} blade {any}\n", .{
                    lowest.row, SaberFist.floor(dir, feet[1]), one,
                });
                // two more where it stands steep: its point is broad there
                const free = if (one.nearer > 0) one.nearer + 2 else 0;
                try t.expect(lowest.row <= SaberFist.floor(dir, feet[1]) + free);
                swept += @intFromBool(one.nearer > 0);
                bent += @intFromBool(lowest.row == SaberFist.floor(dir, feet[1]));
                seen += 1;
            }
            const bites = game.runs.saber.nth != nth;
            nth = game.runs.saber.nth;
            // a blow on him or a dash breaks a cut off anywhere
            const left = if (was) |at| @as(i64, at.total) - at.ticks else 1;
            const broken = left != 1 and left != 2;
            const cut = player.mode == .attack;
            const free = player.dir != dir or (!own and (cut or broken));
            if (!free) if (last) |before| {
                const from = cyborg_ink.polar(.{ 0, 0 }, before[0], before[1]);
                const to = cyborg_ink.polar(.{ 0, 0 }, stands[0], stands[1]);
                const far = std.math.hypot(to[0] - from[0], to[1] - from[1]);
                errdefer std.debug.print("M {d} px {any} {any}\n", .{ far, before, stands });
                const long = @max(SaberFist.reaches[level - 1], before[1], stands[1]);
                const most = smooth_most * long;
                // he shook off a blow and goes on in the middle of a cut
                const again = own and was == null and player.mode_ticks > 2;
                const strikes = bites or (own and falls_in(&game));
                try t.expect(far <= most or strikes or again);
            };
            last = if (free) null else stands;
        }
    };
    // it sweeps past his legs for a few ticks a cut, no more
    try t.expect(seen > 10_000 and bent > 500 and swept * 20 < seen);
}
