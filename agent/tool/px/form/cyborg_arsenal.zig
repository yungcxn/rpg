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
    group("rockets", if (on("rockets")) @import("cyborg_arsenal/rockets.zig") else none),
    group("heavies", if (on("heavies")) @import("cyborg_arsenal/heavies.zig") else none),
    group("sets", if (on("sets")) @import("cyborg_arsenal/sabers.zig") else none),
    group("cannon", if (on("cannon")) @import("cyborg_arsenal/blasts.zig") else none),
    group("punch", if (on("punch")) @import("cyborg_arsenal/blows.zig") else none),
    group("tools", if (on("tools")) @import("cyborg_arsenal/tools.zig") else none),
    group("odd", if (on("odd")) @import("cyborg_arsenal/odd.zig") else none),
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
