//! tests: the alien's change: its length, who is seen, the man in his own coat, his weapon's level

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const player_pack = @import("../../../art/player/pack.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../look.zig");
const player_form_alien = @import("../alien.zig");
const player_form_alien_change = @import("change.zig");
const game_overworld = @import("../../../overworld.zig");
const solid = &game_overworld.grids.solid;

fn begun(back: bool, dir: SheetStrip.Dir, coat: u3) Player {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.dir = dir;
    player.level = coat;
    player.form = if (back) .alien else .human;
    player.update(.{ .morph = true, .ring = .alien }, solid);
    return player;
}

test "alien change: as long as picked, nothing touches him, a push never turns him" {
    const t = std.testing;
    const Change = player_form_alien_change;
    for ([_]bool{ false, true }) |back| {
        var player = begun(back, .left, 1);
        var ticks: u32 = 1;
        while (player.mode == .morph) : (ticks += 1) {
            try t.expect(player.invulnerable());
            try t.expectEqual(.left, player.dir);
            player.update(.{ .x = 1, .morph = true }, solid);
        }
        try t.expectEqual(if (back) Change.back_ticks else Change.into_ticks, ticks);
        try t.expectEqual(player.morph_to, player.form);
    }
}

test "alien change: the man in his coat, the alien, or neither while the seam has him" {
    const t = std.testing;
    for ([_]bool{ false, true }) |back| for (std.enums.values(SheetStrip.Dir)) |dir| {
        for (1..player_pack.levels + 1) |coat| {
            var player = begun(back, dir, @intCast(coat));
            var men: usize = 0;
            var gone: usize = 0;
            while (player.mode == .morph) : (player.update(.{}, solid)) {
                const figure = player_look.sprite(&player);
                const seen = player_look.drawn(&player, figure);
                if (player_form_alien_change.man(&player)) |man| {
                    men += 1;
                    const coated = player_look.worn(&player, man.strip.cell(man.at), figure).?;
                    try t.expectEqual(coated, seen);
                } else if (player_form_alien_change.hidden(&player)) {
                    gone += 1;
                    try t.expectEqual(cell.empty, seen.cell);
                } else try t.expect(seen.cell != cell.empty);
            }
            const whole: usize = if (back) 2 * 8 - 1 else 2 * 20;
            try t.expectEqual(whole, men);
            try t.expect(gone > men / 2);
        }
    };
}

test "alien change: the body his own weapon's level has, whatever the man's is, to the last tick" {
    const t = std.testing;
    for (1..4) |worn| for ([_]u2{ 0, 2 }) |mans| {
        var player = begun(false, .right, 1);
        player.alien.held.levels = .initFill(@intCast(worn));
        player.gain = mans;
        while (player.mode == .morph) : (player.update(.{}, solid)) {
            try t.expectEqual(worn, player_form_alien.level(&player));
        }
        try t.expectEqual(worn, player_form_alien.level(&player));
        // the change ends as his idle begins
        try t.expectEqual(0, player_form_alien.shown(&player).at);
    };
}
