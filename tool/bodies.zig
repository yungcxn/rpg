//! build step: the body store: every body kept as pngs, packed as colour runs, and its sets' tables

// usage: bodies --out_bodies=<bin> --out_pirate=<bin>, then --pirate=<png> --marks=<txt> for every
// hat and level (derive/pirate_pack.zig)
const std = @import("std");
const png = @import("png");
const BodyPacker = @import("derive/BodyPacker.zig");
const pirate_pack = @import("derive/pirate_pack.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const cwd = std.Io.Dir.cwd();
    var out_bodies: []const u8 = "";
    var out_pirate: []const u8 = "";
    var pirate: std.ArrayList(pirate_pack.Source) = .empty;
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
            const img = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
            try pirate.append(arena, .{ .hat = hat, .level = level, .img = img, .marks = "" });
        } else if (value(arg, "--marks=")) |path| {
            if (pirate.items.len == 0) return error.Usage;
            const text = try cwd.readFileAlloc(io, path, arena, .unlimited);
            pirate.items[pirate.items.len - 1].marks = text;
        } else return error.Usage;
    }
    if (out_bodies.len == 0 or out_pirate.len == 0) return error.Usage;

    var bodies: BodyPacker = .{ .arena = arena };
    const table = try pirate_pack.lay(arena, &bodies, pirate.items);
    try cwd.writeFile(io, .{ .sub_path = out_pirate, .data = table });
    try bodies.write(io, out_bodies);
}

fn value(arg: []const u8, name: []const u8) ?[]const u8 {
    return if (std.mem.startsWith(u8, arg, name)) arg[name.len..] else null;
}
