//! the cyborg's weapons page: the arm that fires a core and draws it back hotter

const FormStrip = @import("../Strip.zig");
const Canvas = @import("../Canvas.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const spent_heat = @import("heat/spent_heat.zig");
const heat_lights = @import("heat/heat_lights.zig");

pub const poses: []const []const u8 = &.{
    "ht_aim",  "ht_kick",  "ht_stride",
    "ht_pour", "ht_lance", "ht_quench",
    "ht_drag", "ht_dud",   "ht_hop",
    "ht_snap",
};

const Draw = fn (cyborg_ideas.Cast, []Canvas, usize) anyerror!void;

fn leveled(comptime name: []const u8, comptime draw: Draw) [3]FormStrip {
    var out: [3]FormStrip = undefined;
    for (&out, 1..) |*one, level| one.* = cyborg_ideas.strip(
        name ++ [1]u8{'0' + level},
        struct {
            fn at(cast: cyborg_ideas.Cast, frames: []Canvas) anyerror!void {
                try draw(cast, frames, level);
            }
        }.at,
    );
    return out;
}

pub const strips: []const FormStrip = &(leveled("ht_a_light_", heat_lights.pot) ++
    leveled("ht_b_light_", heat_lights.rail) ++ leveled("ht_c_light_", heat_lights.block) ++
    leveled("ht_a_heavy_", spent_heat.pour) ++ leveled("ht_b_heavy_", spent_heat.skewer) ++
    leveled("ht_c_heavy_", spent_heat.quench));
