//! the cyborg's weapons page: the arm that fires a core and draws it back hotter

const FormStrip = @import("../Strip.zig");
const Canvas = @import("../Canvas.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const heat_breech = @import("heat/breech.zig");
const drop_hammer = @import("heat/drop_hammer.zig");
const iron_lights = @import("heat/iron_lights.zig");
const tongs = @import("heat/tongs.zig");

pub const poses: []const []const u8 = &.{
    "ht_aim",  "ht_kick", "ht_stride",
    "ht_back", "ht_ram",  "ht_fuse",
    "ht_sky",  "ht_drag", "ht_dud",
    "ht_hop",  "ht_snap",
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

fn alone(comptime name: []const u8, comptime draw: Draw) [1]FormStrip {
    return .{cyborg_ideas.strip(name, struct {
        fn at(cast: cyborg_ideas.Cast, frames: []Canvas) anyerror!void {
            try draw(cast, frames, 2);
        }
    }.at)};
}

pub const strips: []const FormStrip = &(leveled("ht_a_light_", iron_lights.long) ++
    leveled("ht_b_light_", iron_lights.claw) ++ leveled("ht_c_light_", iron_lights.head) ++
    leveled("ht_a_heavy_", heat_breech.ram) ++ leveled("ht_b_heavy_", tongs.fuse) ++
    leveled("ht_c_heavy_", drop_hammer.falls) ++ alone("ht_a_big", heat_breech.ram_big) ++
    alone("ht_b_big", tongs.fuse_big) ++ alone("ht_c_big", drop_hammer.falls_big));
