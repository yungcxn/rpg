//! build step: the body store: every body kept as pngs, packed as colour runs, and its sets' tables

// usage: bodies --out_bodies=<dir> --out_pirate=<bin> --out_crew=<bin> --out_player=<bin>, then
// --player=<png> for every level in order, --player_marks=<txt> (derive/player_pack.zig),
// --pirate=<png> --marks=<txt> for every hat and level, --swap_hats=<png> --marks=<txt> a level,
// --swap_pool=<png> --marks=<txt> (derive/pirate_pack.zig), --crew=<png> --marks=<txt> a level
// (derive/crew_pack.zig), --wolf=<png> --marks=<txt> for every sheet and level, and each of the
// werewolf's on the bodies of the higher levels, --alien=, --zombie= and --dragon=
// the same (derive/form_packer.zig); a form's tables go to --out_<form>_clips=<bin> and
// --out_<form>_frames=<bin>
const std = @import("std");
const png = @import("png");
const BodyPacker = @import("derive/BodyPacker.zig");
const pirate_pack = @import("derive/pirate_pack.zig");
const derive_crew_pack = @import("derive/crew_pack.zig");
const player_pack = @import("derive/player_pack.zig");
const cyborg_pack = @import("derive/cyborg_pack.zig");
const form_packer = @import("derive/form_packer.zig");
const pack = @import("pirate_pack");
const player_levels = @import("player_pack").levels;

// after the sets with numbers of 2 bytes, in this order: a new form goes last, so the bodies of
// those before it keep their numbers
const Forms = struct {
    FormSet(@import("wolf_pack")),
    FormSet(@import("alien_pack")),
    FormSet(@import("zombie_pack")),
    FormSet(@import("dragon_pack")),
};

/// what the arguments say of one form
fn FormSet(comptime form: type) type {
    return struct {
        const packer = form_packer.Packer(form);
        const Set = @This();

        sources: std.ArrayList(packer.Source) = .empty,
        out_clips: []const u8 = "",
        out_frames: []const u8 = "",

        // true: the argument is this form's
        fn take(
            set: *Set,
            io: std.Io,
            arena: std.mem.Allocator,
            arg: []const u8,
            marks: *?*[]const u8,
        ) !bool {
            if (value(arg, "--out_" ++ form.name ++ "_clips=")) |path| {
                set.out_clips = path;
            } else if (value(arg, "--out_" ++ form.name ++ "_frames=")) |path| {
                set.out_frames = path;
            } else if (value(arg, "--" ++ form.name ++ "=")) |path| {
                const of = packer.named(path) orelse {
                    std.log.err("bodies: {s}: no <sheet>_<level>[_<higher body>] of the {s}", .{
                        path, form.name,
                    });
                    return error.UnknownSet;
                };
                const img = try picture(io, arena, path);
                try set.sources.append(arena, .{ .of = of, .img = img, .marks = "" });
                marks.* = &set.sources.items[set.sources.items.len - 1].marks;
            } else return false;
            return true;
        }

        fn lay(set: *const Set, io: std.Io, arena: std.mem.Allocator, bodies: *BodyPacker) !void {
            if (set.out_clips.len == 0 or set.out_frames.len == 0) return error.Usage;
            const files = try packer.lay(arena, bodies, set.sources.items);
            const cwd = std.Io.Dir.cwd();
            try cwd.writeFile(io, .{ .sub_path = set.out_clips, .data = files.clips });
            try cwd.writeFile(io, .{ .sub_path = set.out_frames, .data = files.frames });
        }
    };
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const cwd = std.Io.Dir.cwd();
    var out_bodies: []const u8 = "";
    var out_pirate: []const u8 = "";
    var out_crew: []const u8 = "";
    var out_player: []const u8 = "";
    var out_cyborg: []const u8 = "";
    var cyborg: std.ArrayList(cyborg_pack.Source) = .empty;
    var player: std.ArrayList(png.Rgba) = .empty;
    var player_marks: []const u8 = "";
    var pirate: std.ArrayList(pirate_pack.Source) = .empty;
    var hats: std.ArrayList(pirate_pack.Loose) = .empty;
    var pool: ?pirate_pack.Loose = null;
    var crew: std.ArrayList(derive_crew_pack.Source) = .empty;
    var forms: Forms = .{ .{}, .{}, .{}, .{} };
    // the marks of the png named last
    var marks: ?*[]const u8 = null;
    args: for ((try init.minimal.args.toSlice(arena))[1..]) |arg| {
        inline for (&forms) |*set| if (try set.take(io, arena, arg, &marks)) continue :args;
        if (value(arg, "--out_bodies=")) |path| {
            out_bodies = path;
        } else if (value(arg, "--out_pirate=")) |path| {
            out_pirate = path;
        } else if (value(arg, "--out_crew=")) |path| {
            out_crew = path;
        } else if (value(arg, "--out_player=")) |path| {
            out_player = path;
        } else if (value(arg, "--player=")) |path| {
            try player.append(arena, try picture(io, arena, path));
        } else if (value(arg, "--player_marks=")) |path| {
            player_marks = try cwd.readFileAlloc(io, path, arena, .unlimited);
        } else if (value(arg, "--pirate=")) |path| {
            const hat, const level = pirate_pack.named(path) orelse {
                std.log.err("bodies: {s}: no <hat>_<level> of the pirate", .{path});
                return error.UnknownSet;
            };
            const img = try picture(io, arena, path);
            try pirate.append(arena, .{ .hat = hat, .level = level, .img = img, .marks = "" });
            marks = &pirate.items[pirate.items.len - 1].marks;
        } else if (value(arg, "--swap_hats=")) |path| {
            try hats.append(arena, .{ .img = try picture(io, arena, path), .marks = "" });
            marks = &hats.items[hats.items.len - 1].marks;
        } else if (value(arg, "--swap_pool=")) |path| {
            pool = .{ .img = try picture(io, arena, path), .marks = "" };
            marks = &pool.?.marks;
        } else if (value(arg, "--out_cyborg=")) |path| {
            out_cyborg = path;
        } else if (value(arg, "--cyborg=")) |path| {
            try cyborg.append(arena, try .named(path, try picture(io, arena, path)));
        } else if (value(arg, "--crew=")) |path| {
            try crew.append(arena, .{ .img = try picture(io, arena, path), .marks = "" });
            marks = &crew.items[crew.items.len - 1].marks;
        } else if (value(arg, "--marks=")) |path| {
            const text = marks orelse return error.Usage;
            text.* = try cwd.readFileAlloc(io, path, arena, .unlimited);
        } else return error.Usage;
    }
    const packs = out_pirate.len > 0 and out_crew.len > 0 and out_player.len > 0;
    const outs = out_bodies.len > 0 and packs and out_cyborg.len > 0;
    const levels = hats.items.len == pack.levels and crew.items.len == pack.levels;
    const his = player.items.len == player_levels and player_marks.len > 0;
    if (!outs or pool == null or !levels or !his) return error.Usage;

    var bodies: BodyPacker = .{ .arena = arena };
    const table = try pirate_pack.lay(arena, &bodies, pirate.items, .{
        .hats = hats.items[0..pack.levels].*,
        .pool = pool.?,
    });
    try cwd.writeFile(io, .{ .sub_path = out_pirate, .data = table });
    // after him: his bodies keep their numbers, and so on
    const crew_table = try derive_crew_pack.lay(arena, &bodies, crew.items[0..pack.levels].*);
    try cwd.writeFile(io, .{ .sub_path = out_crew, .data = crew_table });
    const coats = player.items[0..player_levels].*;
    const player_table = try player_pack.lay(arena, &bodies, coats, player_marks);
    try cwd.writeFile(io, .{ .sub_path = out_player, .data = player_table });
    inline for (&forms) |*set| try set.lay(io, arena, &bodies);
    const cyborg_table = try cyborg_pack.lay(arena, &bodies, cyborg.items);
    try cwd.writeFile(io, .{ .sub_path = out_cyborg, .data = cyborg_table });
    try bodies.write(io, out_bodies);
}

fn picture(io: std.Io, arena: std.mem.Allocator, path: []const u8) !png.Rgba {
    return png.decode(arena, try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited));
}

fn value(arg: []const u8, name: []const u8) ?[]const u8 {
    return if (std.mem.startsWith(u8, arg, name)) arg[name.len..] else null;
}
