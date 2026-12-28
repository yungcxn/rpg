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
const round_light = @import("saber/round_light.zig");
const saw_ring = @import("saber/saw_ring.zig");
const view_form_cyborg_saber = @import("saber.zig");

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
    for (1..4) |level| for (0..11) |keys_of| {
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
