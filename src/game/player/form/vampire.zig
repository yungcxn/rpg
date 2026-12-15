//! the vampire: its cells and the timed change, speeds and gauge; the human's sounds

const Form = @import("../Form.zig");
const pace = @import("../pace.zig");
const human = @import("human.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");

pub const row: Form = .{
    .weapon = null,
    .armed = false,
    .look = art_form_vampire.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = 1.1,
    .run = 2.0,
    .dash = 3.0,
    .dash_cost = 4,
    .idle_ticks = pace.idle_frame_ticks,
    .drain = 1,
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
