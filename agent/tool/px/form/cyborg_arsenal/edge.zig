//! the cyborg's weapons page: the saber's light: hits while the blade passes

const FormStrip = @import("../Strip.zig");
const Canvas = @import("../Canvas.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const bite_scene = @import("edge/bite_scene.zig");
const press = @import("edge/press.zig");
const grind = @import("edge/grind.zig");
const slices = @import("edge/slices.zig");

pub const poses: []const []const u8 = &.{ "sb_chop", "sb_back", "sb_lance", "sb_saw" };
pub const strips: []const FormStrip = &.{
    strip("sb_a_1", 0, press.take),
    strip("sb_a_2", 1, press.take),
    strip("sb_a_3", 2, press.take),
    strip("sb_b_1", 0, grind.take),
    strip("sb_b_2", 1, grind.take),
    strip("sb_b_3", 2, grind.take),
    strip("sb_c_1", 0, slices.take),
    strip("sb_c_2", 1, slices.take),
    strip("sb_c_3", 2, slices.take),
};

fn strip(
    comptime name: []const u8,
    comptime level: usize,
    comptime take: bite_scene.Take,
) FormStrip {
    return cyborg_ideas.strip(name, struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) !void {
            try bite_scene.play(cast, out, level, take);
        }
    }.draw);
}
