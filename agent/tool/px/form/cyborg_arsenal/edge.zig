//! the cyborg's weapons page: the saber's light: hits while the blade passes

const FormStrip = @import("../Strip.zig");
const Canvas = @import("../Canvas.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const bite_scene = @import("edge/bite_scene.zig");
const press = @import("edge/press.zig");
const grind = @import("edge/grind.zig");
const slices = @import("edge/slices.zig");

pub const poses: []const []const u8 = &.{ "sb_chop", "sb_back", "sb_lance", "sb_saw" };
pub const strips: []const FormStrip = &[_]FormStrip{
    strip("sb_a_1", 0, press.take, false),
    strip("sb_a_2", 1, press.take, false),
    strip("sb_a_3", 2, press.take, false),
    strip("sb_b_1", 0, grind.take, false),
    strip("sb_b_2", 1, grind.take, false),
    strip("sb_b_3", 2, grind.take, false),
    strip("sb_c_1", 0, slices.take, false),
    strip("sb_c_2", 1, slices.take, false),
    strip("sb_c_3", 2, slices.take, false),
} ++ lights();

// the press as it is, the blade smeared into its own moon
fn lights() [3]FormStrip {
    var out: [3]FormStrip = undefined;
    for (&out, "123", 0..) |*light, number, level| {
        light.* = strip("sb_a_light_" ++ .{number}, level, press.take, true);
    }
    return out;
}

fn strip(
    comptime name: []const u8,
    comptime level: usize,
    comptime take: bite_scene.Take,
    comptime smeared: bool,
) FormStrip {
    return cyborg_ideas.strip(name, struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) !void {
            try bite_scene.play(cast, out, level, take, smeared);
        }
    }.draw);
}
