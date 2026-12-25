//! the cyborg's arms at one still foe for zig build listen: each alone, its light and its heavy

const std = @import("std");
const Clip = @import("Clip.zig");

const Arm = struct { name: []const u8, light: []const u8 = taps, heavy: []const u8 = held };
const arms = [_]Arm{
    .{ .name = "staff" },
    .{ .name = "pipe" },
    .{ .name = "fangs" },
    .{ .name = "fork" },
    .{ .name = "iron" },
    .{ .name = "wheel", .light = "tap attack\nstep 50\ntap attack\nstep 90\n" },
    .{ .name = "umbrella", .heavy = shield },
    .{ .name = "thrower", .light = "tap attack\nstep 26\n" ++ taps, .heavy = tower },
};
const taps = Clip.times("tap attack\nstep 28\n", 5);
// three shots kept, then let go
const shield = "shoot bullet 60 0\nstep 1\nshoot bullet 60 0\nstep 1\nshoot bullet 60 0\n" ++
    "hold heavy\nstep 40\nrelease heavy\nstep 100\n";
// the one before him on the palm, felled as it leans ahead
const tower = "spawn crab 511 589 1\nmob 1 recover 60000\nstep 2\n" ++
    "hold heavy\nstep 90\nrelease heavy\nstep 90\n";
const held = "hold heavy\nstep 80\nrelease heavy\nstep 60\n";
// a foe two tiles ahead on open grass, a new one each round
const foe = "tp 510 589\nspawn crab 512 589 0\nmob 0 recover 60000\nstep 2\n";

const clips = blk: {
    var out: [arms.len * 2]Clip = undefined;
    for (arms, 0..) |arm, i| {
        const start = "form cyborg\nweapon " ++ arm.name ++ "\nlevel " ++ arm.name ++ " 2\n" ++
            "tp 510 589\nstep 30\ntap right\nstep 10\n";
        for ([_][2][]const u8{ .{ "light", arm.light }, .{ "heavy", arm.heavy } }, 0..) |key, k| {
            out[2 * i + k] = .{
                .name = arm.name ++ "_" ++ key[0],
                .form = .cyborg,
                .mute = Clip.not_the_weapon,
                .script = start ++ Clip.times(foe ++ key[1], 3),
            };
        }
    }
    break :blk out;
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "cyborg", &clips);
}
