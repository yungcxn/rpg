//! tests: the cyborg's change: its length, each body drawn, the man in his own coat

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const player_pack = @import("../../../art/player/pack.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../look.zig");
const player_form_cyborg_change = @import("change.zig");
const game_overworld = @import("../../../overworld.zig");
const solid = &game_overworld.grids.solid;

fn begun(back: bool, dir: SheetStrip.Dir, level: u3) Player {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.dir = dir;
    player.level = level;
    player.form = if (back) .cyborg else .human;
    player.update(.{ .morph = true, .ring = .cyborg }, solid);
    return player;
}

test "cyborg change: as long as picked, nothing touches him, a push never turns him" {
    const t = std.testing;
    for ([_]bool{ false, true }) |back| {
        var player = begun(back, .left, 1);
        const stood = player.pos;
        var ticks: u32 = 1;
        while (player.mode == .morph) : (ticks += 1) {
            try t.expect(player.invulnerable());
            try t.expectEqual(.left, player.dir);
            player.update(.{ .x = 1, .morph = true }, solid);
        }
        const Change = player_form_cyborg_change;
        try t.expectEqual(if (back) Change.back_ticks else Change.into_ticks, ticks);
        try t.expectEqual(player.morph_to, player.form);
        try t.expect(@abs(player.pos[0] - stood[0]) <= player.shape().walk);
    }
}

test "cyborg change: each tick a drawn body, first or last the man in his own coat" {
    const t = std.testing;
    for ([_]bool{ false, true }) |back| for (std.enums.values(SheetStrip.Dir)) |dir| {
        for (1..player_pack.levels + 1) |level| {
            var player = begun(back, dir, @intCast(level));
            var men: usize = 0;
            var bare: usize = 0;
            while (player.mode == .morph) : (player.update(.{}, solid)) {
                const strip = player_look.strip(&player);
                try t.expect(player_look.frame(&player) < strip.frames);
                try t.expectEqual(dir == .left and strip.h == 3, strip.flip);
                const figure = player_look.sprite(&player);
                const sheet_cell = player_look.shown_cell(&player);
                const tick = player.mode_ticks;
                errdefer std.debug.print("{t} back {} tick {d}\n", .{ dir, back, tick });
                if (player_look.worn(&player, sheet_cell, figure)) |coat| {
                    men += 1;
                    try t.expectEqual(coat, player_look.drawn(&player, figure));
                    continue;
                }
                bare += 1;
                const tile: layout.Cell = @bitCast(sheet_cell);
                try t.expect(base_sheet.block_drawn(tile.tx, tile.ty, strip.w, strip.h));
            }
            const drawn_men: usize = if (back) 48 - 2 * 16 - 1 else 2 * 10;
            errdefer std.debug.print("{t} back {}: {d} men {d} bare\n", .{ dir, back, men, bare });
            try t.expectEqual(drawn_men, men);
            try t.expect(bare > men);
        }
    };
}
