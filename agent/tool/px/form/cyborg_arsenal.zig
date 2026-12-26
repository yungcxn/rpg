//! the cyborg's arsenal page: its idea groups, a drawing file and a pose file each

const std = @import("std");
const FormStrip = @import("Strip.zig");

// zig build px -Darsenal=<group> compiles one group alone
const only = @import("arsenal_options").arsenal;

pub const Group = struct {
    // cyborg_arsenal/<name>.zig draws, agent/workfiles/blender/cyborg/arsenal/<name>.py poses
    name: []const u8,
    // its own pose strips: r_cy_<pose>.txt; an arm_ pose has no head to paste
    poses: []const []const u8,
    strips: []const FormStrip,
};

const none = struct {
    pub const poses: []const []const u8 = &.{};
    pub const strips: []const FormStrip = &.{};
};

pub const groups = [_]Group{
    group("fins", if (on("fins")) @import("cyborg_arsenal/fins.zig") else none),
    group("edge", if (on("edge")) @import("cyborg_arsenal/edge.zig") else none),
    group("strike", if (on("strike")) @import("cyborg_arsenal/strike.zig") else none),
    group("staff", if (on("staff")) @import("cyborg_arsenal/staff.zig") else none),
    group("fangs", if (on("fangs")) @import("cyborg_arsenal/fangs.zig") else none),
    group("buster", if (on("buster")) @import("cyborg_arsenal/buster.zig") else none),
    group("fist", if (on("fist")) @import("cyborg_arsenal/fist.zig") else none),
    group("heat", if (on("heat")) @import("cyborg_arsenal/heat.zig") else none),
    group("breath", if (on("breath")) @import("cyborg_arsenal/breath.zig") else none),
    group("grasp", if (on("grasp")) @import("cyborg_arsenal/grasp.zig") else none),
    group("blower", if (on("blower")) @import("cyborg_arsenal/blower.zig") else none),
    group("spool", if (on("spool")) @import("cyborg_arsenal/spool.zig") else none),
    group("canopy", if (on("canopy")) @import("cyborg_arsenal/canopy.zig") else none),
    group("auger", if (on("auger")) @import("cyborg_arsenal/auger.zig") else none),
    group("pitch", if (on("pitch")) @import("cyborg_arsenal/pitch.zig") else none),
    group("change", if (on("change")) @import("cyborg_arsenal/change.zig") else none),
};

pub const strips = blk: {
    var all: []const FormStrip = &.{};
    for (groups) |g| all = all ++ g.strips;
    break :blk all[0..all.len].*;
};

fn on(comptime name: []const u8) bool {
    return only.len == 0 or std.mem.eql(u8, only, name);
}

fn group(name: []const u8, comptime source: type) Group {
    return .{ .name = name, .poses = source.poses, .strips = source.strips };
}
