//! the leopard: its cells, speeds and gauge, the bounding roll, and its sounds

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const combat = @import("../../fight/combat.zig");
const Kit = @import("../../audio/Kit.zig");
const art_form_leopard = @import("../../art/form/leopard.zig");
const Mixer = @import("engine:audio/Mixer.zig");

pub const row: Form = .{
    .weapon = .strikes,
    .look = art_form_leopard.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.15),
    .run = fixed.sub(2.1),
    .dash = fixed.sub(2.6),
    .dash_cost = 3,
    .bounds = true,
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.parts(0.75),
    .can_parry = false,
    .lantern = false,
    .digs = false,
    .kit = &kit,
};

fn leopard_level() Form.Cells {
    var level: Form.Cells = .{ .look = art_form_leopard.look, .morph = art_form_leopard.morph };
    level.bodies.set(.thrust, art_form_leopard.jab);
    level.bodies.set(.sweep, art_form_leopard.kick);
    return level;
}
const levels = [1]Form.Cells{leopard_level()};

// the human step 5 db down (0.56) a semitone lower, with the soft pad under it: the quietest
// steps of the forms; no claw clicks (plans/forms.txt palette)
pub const kit: Kit = blk: {
    const step_gain = 143;
    const semitone_down = -14;
    const pad: Kit.Cue = .{ .pitch = semitone_down, .gain = step_gain, .layer = .leo_pad };
    const jab: Kit.Cue = .{ .gain = 0, .layer = .leo_jab };
    const kick: Kit.Cue = .{ .gain = 0, .layer = .leo_kick };

    break :blk .{
        .step = .init(.{
            .grass = pad,
            .path = pad,
            .sand = pad,
            .wood = .{ .gain = 0, .layer = .leo_pad },
            .wet = pad,
            .shallow = .{ .pitch = semitone_down, .gain = step_gain },
        }),
        .step_on_land = true,
        .roll = .{ .gain = 0, .layer = .leo_bound },
        .hop = .{ .pitch = semitone_down, .gain = step_gain },
        .strike = strikes: {
            var s: std.enums.EnumArray(combat.Move, Kit.Cue) = .initFill(kick);
            s.set(.light1, jab);
            s.set(.light2, jab);
            s.set(.sprint_attack, jab);
            s.set(.charge, .{ .gain = 0 });
            break :strikes s;
        },
        .hurt = .{ .own = .leo_hiss },
        .tired = .{ .own = .leo_chuff },
        .growl = .leo_rasp,
    };
};

test "the leopard's steps stay under the human's and every strike has its own sound" {
    for (kit.step.values) |cue| try std.testing.expect(cue.gain < Mixer.full);
    for (combat.lights) |move| try std.testing.expect(kit.strike.get(move).layer != null);
    try std.testing.expect(kit.strike.get(.light3).layer.? == .leo_kick);
    try std.testing.expect(kit.strike.get(.light2).layer.? == .leo_jab);
}
