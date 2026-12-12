//! particles touching down as clips for zig build listen: each without its sound, then with it

const std = @import("std");
const sim = @import("sim");
const Clip = @import("Clip.zig");

const windy_forest = "clock 10\nweather windy\ntp 6 20\nstep 900";
const rain_crowns = "clock 12\nweather rain\ntp 6 20\nstep 900";
const shallows = Clip.times("hold right\nstep 50\nrelease\nhold left\nstep 50\nrelease\n", 2);
const hits = Clip.times("tap attack\nstep 30\n", 6);

fn pair(comptime name: []const u8, comptime base: Clip, comptime sound: sim.recipes.Id) [2]Clip {
    var off = base;
    off.name = name ++ "_off";
    off.mute = .initOne(sound);
    var on = base;
    on.name = name;
    return .{ off, on };
}

const clips = pair("leaves", .{ .name = "", .human = true, .script = windy_forest }, .leaf_land) ++
    pair("drips", .{ .name = "", .human = true, .script = rain_crowns }, .drop_land) ++
    pair("drops", .{
        .name = "",
        .human = true,
        .at = .{ .ground = .shallow },
        .script = shallows,
    }, .drop_land) ++
    pair("sparks", .{
        .name = "",
        .human = true,
        .at = .{ .mob = 20 },
        .script = hits,
    }, .spark_land);

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "touch", &clips);
}
