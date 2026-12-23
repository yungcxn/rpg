//! the cyborg's weapons page: the saber's light: hits while the blade passes

const FormStrip = @import("../Strip.zig");
const Canvas = @import("../Canvas.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const bite_scene = @import("edge/bite_scene.zig");
const press = @import("edge/press.zig");
const grind = @import("edge/grind.zig");
const slices = @import("edge/slices.zig");
const moon_cleave = @import("edge/moon_cleave.zig");
const crescent_light = @import("edge/crescent_light.zig");

pub const poses: []const []const u8 = &.{ "sb_chop", "sb_back", "sb_lance", "sb_saw" };
pub const strips: []const FormStrip = &[_]FormStrip{
    strip("sb_a_1", 0, press.take, null),
    strip("sb_a_2", 1, press.take, null),
    strip("sb_a_3", 2, press.take, null),
    strip("sb_b_1", 0, grind.take, null),
    strip("sb_b_2", 1, grind.take, null),
    strip("sb_b_3", 2, grind.take, null),
    strip("sb_c_1", 0, slices.take, null),
    strip("sb_c_2", 1, slices.take, null),
    strip("sb_c_3", 2, slices.take, null),
} ++ lights("a", .full) ++ lights("b", .fang) ++ lights("c", .eclipse) ++ .{
    cyborg_ideas.strip("sb_a_heavy_2", moon_cleave.draw(.full)),
    cyborg_ideas.strip("sb_b_heavy_2", moon_cleave.draw(.fang)),
    cyborg_ideas.strip("sb_c_heavy_2", moon_cleave.draw(.eclipse)),
};

// round 4: the press as it is, another blade and its moon
fn lights(comptime letter: []const u8, comptime look: crescent_light.Look) [3]FormStrip {
    var out: [3]FormStrip = undefined;
    for (&out, "123", 0..) |*light, number, level| {
        light.* = strip("sb_" ++ letter ++ "_light_" ++ .{number}, level, press.take, look);
    }
    return out;
}

fn strip(
    comptime name: []const u8,
    comptime level: usize,
    comptime take: bite_scene.Take,
    comptime look: ?crescent_light.Look,
) FormStrip {
    return cyborg_ideas.strip(name, struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) !void {
            try bite_scene.play(cast, out, level, take, look);
        }
    }.draw);
}
