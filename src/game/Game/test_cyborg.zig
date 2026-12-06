//! tests: the cyborg's dash on the world (ground line, landing ring) and its morph key

const std = @import("std");
const world_mod = @import("../world.zig");
const input = @import("../input.zig");
const Player = @import("../Player.zig");
const Game = @import("../Game.zig");
const DashFx = @import("DashFx.zig");
const util = @import("test_util.zig");

test "the cyborg dash lays a line while it runs and rings the ground where it lands" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.player.form = .cyborg;
    g.step(util.press(.roll));
    try t.expect(g.player.mode == .roll);
    var line: usize = 0;
    while (g.player.mode == .roll) {
        g.step(.empty);
        line = @max(line, g.parts.count(.trail));
    }
    try t.expect(line >= 2);
    try t.expect(g.parts.count(.trail) >= DashFx.ring_count);
}

test "the human roll and the wolf dash leave no line and no ring" {
    const t = std.testing;
    for ([_]Player.FormId{ .human, .wolf }) |form| {
        var g = Game.init_plain(&world_mod.overworld);
        g.player.form = form;
        g.step(util.press(.roll));
        while (g.player.mode == .roll) g.step(.empty);
        try t.expectEqual(@as(usize, 0), g.parts.count(.trail));
    }
}

test "the morph key held with a push picks the cyborg, the gauge is shared" {
    const t = std.testing;
    var g = Game.init_plain(&world_mod.overworld);
    g.step(util.press(.morph));
    var held: input.Actions = .empty;
    held.insert(.morph);
    held.insert(.right);
    for (0..12) |_| g.step(held);
    try t.expectEqual(Player.FormId.cyborg, g.player.morph_to);
    while (g.player.mode == .morph) g.step(.empty);
    try t.expect(g.player.form == .cyborg and g.wolf_time < Game.wolf_max);
    try t.expect(g.sounds.contains(.morph_in) or g.player.mode == .idle);
}
