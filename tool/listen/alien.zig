//! the alien for zig build listen: Red Arms' fire, ring and burst at foes that stay, his change

const std = @import("std");
const Clip = @import("Clip.zig");

// grazers: they strike back at nobody, no shell to curl up in
const foes = "tp 510 589\nspawn grazer 511 590 0\nmob 0 recover 60000\n" ++
    "spawn grazer 512 588 1\nmob 1 recover 60000\nstep 2\n";
const moves = [_][2][]const u8{
    // the coal, the flame, the blaze, then all of it thrown
    .{ "light", foes ++ Clip.times("tap attack\nstep 56\n", 3) },
    .{ "throw", foes ++ Clip.times("tap attack\nstep 56\n", 2) ++ "tap heavy\nstep 110\n" },
    .{ "ring", foes ++ "hold attack\nstep 110\nrelease attack\nstep 60\n" },
    .{ "burst", foes ++ Clip.times("tap attack\nstep 56\n", 2) ++
        "hold heavy\nstep 110\nrelease heavy\nstep 110\n" },
};

const clips = blk: {
    var out: [moves.len * 3]Clip = undefined;
    for (moves, 0..) |move, i| for (0..3) |k| {
        const level: [1]u8 = .{'1' + k};
        out[3 * i + k] = .{
            .name = move[0] ++ "_" ++ level,
            .form = .alien,
            .mute = Clip.not_the_weapon,
            .script = "level redarms " ++ level ++ "\ntp 510 589\nstep 30\ntap right\nstep 10\n" ++
                Clip.times(move[1], 3),
        };
    };
    break :blk out;
};

const changes = blk: {
    var out: [3]Clip = undefined;
    for (&out, 0..) |*clip, k| {
        const level: [1]u8 = .{'1' + k};
        clip.* = .{
            .name = "change_" ++ level,
            .human = true,
            .script = "fresh\ngive star_ring 1\nlevel redarms " ++ level ++
                "\nstep 30\ntap morph\nstep 130\ntap morph\nstep 80",
        };
    }
    break :blk out;
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "alien", &clips ++ changes);
}
