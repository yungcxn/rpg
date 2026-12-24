//! the vampire: its cells and the timed change, its talons, speeds and gauge, and its sounds

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Kit = @import("../../audio/Kit.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");

pub const row: Form = .{
    .weapon = .talons,
    .sets = .vampire,
    .look = art_form_vampire.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.1),
    .run = fixed.sub(2.0),
    .dash = fixed.sub(3.0),
    .dash_cost = 4,
    .misty = true,
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = false,
    .kit = &kit,
};

// one set of strips: the level worn picks the png they are drawn from (player/look.zig)
const levels = [1]Form.Cells{.{
    .look = art_form_vampire.look,
    .morph = art_form_vampire.morph(),
    .change_in = &art_form_vampire.change_in,
    .change_out = &art_form_vampire.change_out,
}};

// the human's steps and voice; the rakes from alternate hands, the third with both hands a
// step down and full
pub const kit: Kit = .{
    .roll = .{ .gain = 0, .layer = .vamp_mist },
    .strike = blk: {
        var s: std.enums.EnumArray(combat.Move, Kit.Cue) = .initFill(.{});
        s.set(.light1, .{ .pan = hand_side });
        s.set(.light2, .{ .pitch = Mixer.pitch_of(1.5), .pan = -hand_side });
        s.set(.light3, .{ .pitch = Mixer.pitch_of(-3) });
        s.set(.roll_attack, .{ .pan = hand_side });
        s.set(.sprint_attack, .{ .pitch = Mixer.pitch_of(1.5), .pan = -hand_side });
        break :blk s;
    },
};
const hand_side = 20;
