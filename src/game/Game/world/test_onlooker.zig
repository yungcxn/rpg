//! tests: the princess takes the player by form: the table's line, the leopard's apple, her stance

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const reactions = @import("../../ui/dialogue/reactions.zig");
const Game = @import("../../Game.zig");
const Interact = @import("Interact.zig");
const Player = @import("../../Player.zig");
const test_util = @import("../test_util.zig");
const Form = @import("../../player/Form.zig");

fn beside_princess(g: *Game) void {
    const pr = g.overworld.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
}

test "talk: the princess says the table's line for the form, the apple comes once" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    beside_princess(&g);
    const apples = g.inventory.count_of(.apple);
    for (std.enums.values(Form.FormId)) |form| {
        g.player.form = form;
        try t.expect(Interact.can_talk(&g));
        g.step(test_util.press(.interact));
        try t.expectEqual(&reactions.reaction(.princess, form).says, g.talk.?.speech);
        g.talk = null;
        g.step(.empty);
    }
    try t.expectEqual(apples + 1, g.inventory.count_of(.apple));
    g.player.form = .leopard;
    g.step(test_util.press(.interact));
    try t.expectEqual(apples + 1, g.inventory.count_of(.apple));
}

test "stance: near in the form she steps back, startles and turns as the table says" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    for ([_]Form.FormId{ .human, .wolf, .vampire, .leopard }) |form| {
        g.player.form = form;
        g.player.pos = .{ g.overworld.princess[0] + 6 * 16, g.overworld.princess[1] };
        for (0..30) |_| g.step(.empty);
        try t.expect(!Interact.near_princess(&g));
        try t.expectEqual(@as(u8, 0), g.princess.back);
        beside_princess(&g);
        g.step(.empty);
        const s = reactions.stance(.princess, form);
        try t.expectEqual(s.flinch, g.princess.flinch > 0);
        for (0..20) |_| g.step(.empty);
        try t.expectEqual(s.back_px, g.princess.back);
        try t.expectEqual(s.turns, g.princess.turned(.princess));
        try t.expectEqual(@as(u8, 0), g.princess.flinch);
    }
}
