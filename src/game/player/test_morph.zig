//! tests: the morph key: a ring in the left hand changes forms, a tap changes back

const std = @import("std");
const Player = @import("../Player.zig");
const Form = @import("Form.zig");
const cyborg = @import("../fight/forms/cyborg.zig");
const overworld = &@import("../world/overworld.zig").baked;

test "no ring in the left hand: the morph key changes nothing and says so" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true }, &overworld.solid);
    try std.testing.expect(p.events.no_ring and p.mode == .idle and p.form == .human);
    try std.testing.expect(!p.events.morphing);
}

test "a tap with a ring changes into its form, a tap changes back, ring or not" {
    for ([_]Form.FormId{ .wolf, .cyborg }) |id| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .morph = true, .ring = id }, &overworld.solid);
        try std.testing.expectEqual(id, p.morph_to);
        try std.testing.expect(p.invulnerable());
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(id, p.form);
        p.update(.{ .morph = true }, &overworld.solid);
        try std.testing.expect(!p.events.no_ring);
        try std.testing.expectEqual(Form.FormId.human, p.morph_to);
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(Form.FormId.human, p.form);
    }
}

test "a ring changed mid change, or a push, never turns the change" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    for (0..5) |_| p.update(.{ .ring = .cyborg, .x = 1, .morph = true }, &overworld.solid);
    try std.testing.expectEqual(Form.FormId.wolf, p.morph_to);
    while (p.mode == .morph) p.update(.{ .ring = .cyborg }, &overworld.solid);
    try std.testing.expectEqual(Form.FormId.wolf, p.form);
}
