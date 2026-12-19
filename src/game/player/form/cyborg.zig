//! the cyborg: its cells, speeds and gauge, its own arms, and its sounds

const fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const Kit = @import("../../audio/Kit.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");

pub const row: Form = .{
    .weapon = null,
    .arms = true,
    .look = art_form_cyborg.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.1),
    .run = fixed.sub(2.0),
    .dash = fixed.sub(3.0),
    .dash_cost = 4,
    .trail = .{ .images = 3 },
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.part,
    .can_parry = false,
    .lantern = true,
    .digs = false,
    .kit = &kit,
};

const levels = [1]Form.Cells{.{ .look = art_form_cyborg.look, .morph = art_form_cyborg.morph }};

// the cyborg (plans/forms.txt sound signature): the dash a relay clack and a thruster jet
// with the servo spinning up on it, the boots coming down small; the rest the human's for now
pub const kit: Kit = .{
    .roll = .{ .own = .cyborg_dash, .gain = Kit.under_layer, .layer = .cyborg_servo },
    .dash_land = .{ .own = .cyborg_land },
};
