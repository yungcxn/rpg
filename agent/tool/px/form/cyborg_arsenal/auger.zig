//! the cyborg's weapons page: the drill's sets

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const lance_chain = @import("auger/lance_chain.zig");
const burrower = @import("auger/burrower.zig");
const spun_foes = @import("auger/spun_foes.zig");
const skin_board = @import("auger/skin_board.zig");

const strip = cyborg_ideas.strip;

pub const poses: []const []const u8 = &.{ "dr_thrust", "dr_brace", "dr_lash", "dr_dive" };
pub const strips: []const FormStrip = &.{
    strip("dr_a_light_1", lance_chain.light(0, .shell)),
    strip("dr_a_light_2", lance_chain.light(1, .shell)),
    strip("dr_a_light_3", lance_chain.light(2, .shell)),
    strip("dr_b_light_1", lance_chain.light(0, .matter)),
    strip("dr_b_light_2", lance_chain.light(1, .matter)),
    strip("dr_b_light_3", lance_chain.light(2, .matter)),
    strip("dr_c_light_1", lance_chain.light(0, .heads)),
    strip("dr_c_light_2", lance_chain.light(1, .heads)),
    strip("dr_c_light_3", lance_chain.light(2, .heads)),
    strip("dr_bits", skin_board.draw),
    strip("dr_heavy_1", burrower.heavy(0)),
    strip("dr_heavy_2", burrower.heavy(1)),
    strip("dr_heavy_3", burrower.heavy(2)),
    strip("dr_spin", spun_foes.hand_on),
    strip("dr_big", spun_foes.turned),
};
