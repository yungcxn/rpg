//! the vampire: its cells and the timed change, speeds and gauge; the human's sounds

const fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const human = @import("human.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");

pub const row: Form = .{
    .weapon = null,
    .armed = false,
    .look = art_form_vampire.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.1),
    .run = fixed.sub(2.0),
    .dash = fixed.sub(3.0),
    .dash_cost = 4,
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = false,
    .kit = &human.kit,
};

const levels = [1]Form.Cells{.{
    .look = art_form_vampire.look,
    .morph = art_form_vampire.morph,
    .change_in = &art_form_vampire.change_in,
    .change_out = &art_form_vampire.change_out,
}};
