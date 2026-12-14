//! tests: the morph key: a ring in the left hand changes forms, a tap changes back

const std = @import("std");
const Player = @import("../Player.zig");
const Form = @import("Form.zig");
const cyborg = @import("../fight/forms/cyborg.zig");
const overworld = &@import("../world/overworld.zig").baked;

test "no ring in the left hand: the morph key changes nothing and says so" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .morph = true }, &overworld.solid);
    try std.testing.expect(player.events.no_ring and player.mode == .idle);
    try std.testing.expect(player.form == .human);
    try std.testing.expect(!player.events.morphing);
}

test "a tap with a ring changes into its form, a tap changes back, ring or not" {
    for ([_]Form.FormId{ .wolf, .cyborg }) |id| {
        var player = Player.init(overworld.spawn);
        player.update(.{ .morph = true, .ring = id }, &overworld.solid);
        try std.testing.expectEqual(id, player.morph_to);
        try std.testing.expect(player.invulnerable());
        while (player.mode == .morph) player.update(.{}, &overworld.solid);
        try std.testing.expectEqual(id, player.form);
        player.update(.{ .morph = true }, &overworld.solid);
        try std.testing.expect(!player.events.no_ring);
        try std.testing.expectEqual(Form.FormId.human, player.morph_to);
        while (player.mode == .morph) player.update(.{}, &overworld.solid);
        try std.testing.expectEqual(Form.FormId.human, player.form);
    }
}

test "a ring changed mid change, or a push, never turns the change" {
    var player = Player.init(overworld.spawn);
    player.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    for (0..5) |_| player.update(.{ .ring = .cyborg, .x = 1, .morph = true }, &overworld.solid);
    try std.testing.expectEqual(Form.FormId.wolf, player.morph_to);
    while (player.mode == .morph) player.update(.{ .ring = .cyborg }, &overworld.solid);
    try std.testing.expectEqual(Form.FormId.wolf, player.form);
}
