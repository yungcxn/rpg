//! the leopard: its cells, speeds and gauge, the bounding roll, and its sounds

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const pace = @import("../pace.zig");
const fight_combat = @import("../../fight/combat.zig");
const audio_kit = @import("../../audio/kit.zig");
const art_form_leopard = @import("../../art/form/leopard.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");

pub const row: Form = .{
    .weapon = .strikes,
    .look = art_form_leopard.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = engine_fixed.sub(1.15),
    .run = engine_fixed.sub(2.1),
    .dash = engine_fixed.sub(2.6),
    .dash_cost = 3,
    .bounds = true,
    .idle_ticks = pace.idle_frame_ticks,
    .drain = 0.75,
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
pub const kit: audio_kit.Kit = blk: {
    const step_gain = 143;
    const semitone_down = -14;
    const pad: audio_kit.Cue = .{ .pitch = semitone_down, .gain = step_gain, .layer = .leo_pad };
    const jab: audio_kit.Cue = .{ .gain = 0, .layer = .leo_jab };
    const kick: audio_kit.Cue = .{ .gain = 0, .layer = .leo_kick };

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
            var s: std.enums.EnumArray(fight_combat.Move, audio_kit.Cue) = .initFill(kick);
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
    for (kit.step.values) |cue| try std.testing.expect(cue.gain < EngineAudioMixer.full);
    for (fight_combat.lights) |move| try std.testing.expect(kit.strike.get(move).layer != null);
    try std.testing.expect(kit.strike.get(.light3).layer.? == .leo_kick);
    try std.testing.expect(kit.strike.get(.light2).layer.? == .leo_jab);
}
