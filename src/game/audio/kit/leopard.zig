//! the leopard's sounds as a kit: the quietest pads, bound thumps, punches, kicks and a hiss

const std = @import("std");
const kits = @import("../kit.zig");
const sfx = @import("../sfx.zig");
const combat = @import("../../fight/combat.zig");

const Cue = kits.Cue;

// the human step 5 db down (0.56) a semitone lower, with the soft pad under it: the quietest
// steps of the forms; no claw clicks (kb/morph-detail.txt palette)
const step_gain = 143;
const semitone_down = -14;
const pad: Cue = .{ .pitch = semitone_down, .gain = step_gain, .layer = .leo_pad };
const jab: Cue = .{ .gain = 0, .layer = .leo_jab };
const kick: Cue = .{ .gain = 0, .layer = .leo_kick };

pub const kit: kits.Kit = .{
    .step = .init(.{
        .grass = pad,
        .path = pad,
        .sand = pad,
        .wood = .{ .gain = 0, .layer = .leo_pad },
        .wet = pad,
        .shallow = .{ .pitch = semitone_down, .gain = step_gain },
    }),
    .lands = true,
    .roll = .{ .gain = 0, .layer = .leo_bound },
    .hop = .{ .pitch = semitone_down, .gain = step_gain },
    .strike = blk: {
        var s: std.enums.EnumArray(combat.Move, Cue) = .initFill(kick);
        s.set(.light1, jab);
        s.set(.light2, jab);
        s.set(.sprint_attack, jab);
        s.set(.charge, .{ .gain = 0 });
        break :blk s;
    },
    .hurt = .{ .own = .leo_hiss },
    .tired = .{ .own = .leo_chuff },
    .growl = .leo_rasp,
};

test "the leopard's steps stay under the human's and every strike has its own sound" {
    for (kit.step.values) |c| try std.testing.expect(c.gain < sfx.full);
    for (combat.lights) |m| try std.testing.expect(kit.strike.get(m).layer != null);
    try std.testing.expect(kit.strike.get(.light3).layer.? == .leo_kick);
    try std.testing.expect(kit.strike.get(.light2).layer.? == .leo_jab);
}
