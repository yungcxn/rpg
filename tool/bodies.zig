//! build step: the body store: every body kept as pngs, packed as colour runs, and its sets' tables

// usage: bodies --out_bodies=<bin> --out_pirate=<bin>, then --pirate=<png> --marks=<txt> for every
// hat and level, --swap_hats=<png> --marks=<txt> a level, --swap_pool=<png> --marks=<txt>
// (derive/pirate_pack.zig)
const std = @import("std");
const png = @import("png");
const BodyPacker = @import("derive/BodyPacker.zig");
const pirate_pack = @import("derive/pirate_pack.zig");
const pack = @import("pirate_pack");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const cwd = std.Io.Dir.cwd();
    var out_bodies: []const u8 = "";
    var out_pirate: []const u8 = "";
    var pirate: std.ArrayList(pirate_pack.Source) = .empty;
    var hats: std.ArrayList(pirate_pack.Loose) = .empty;
    var pool: ?pirate_pack.Loose = null;
    // the marks of the png named last
    var marks: ?*[]const u8 = null;
    for ((try init.minimal.args.toSlice(arena))[1..]) |arg| {
        if (value(arg, "--out_bodies=")) |path| {
            out_bodies = path;
        } else if (value(arg, "--out_pirate=")) |path| {
            out_pirate = path;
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
        } else if (value(arg, "--marks=")) |path| {
            const text = marks orelse return error.Usage;
            text.* = try cwd.readFileAlloc(io, path, arena, .unlimited);
        } else return error.Usage;
    }
    const outs = out_bodies.len > 0 and out_pirate.len > 0;
    if (!outs or pool == null or hats.items.len != pack.levels) return error.Usage;

    var bodies: BodyPacker = .{ .arena = arena };
    const table = try pirate_pack.lay(arena, &bodies, pirate.items, .{
        .hats = hats.items[0..pack.levels].*,
        .pool = pool.?,
    });
    try cwd.writeFile(io, .{ .sub_path = out_pirate, .data = table });
    try bodies.write(io, out_bodies);
}

fn picture(io: std.Io, arena: std.mem.Allocator, path: []const u8) !png.Rgba {
    return png.decode(arena, try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited));
}

fn value(arg: []const u8, name: []const u8) ?[]const u8 {
    return if (std.mem.startsWith(u8, arg, name)) arg[name.len..] else null;
}
