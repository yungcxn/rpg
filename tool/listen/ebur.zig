//! Ebur's sounds for zig build listen: fight, draw, rock, lantern a concept a level; each alone

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const Id = sim.recipe.Id;

const still = "mob 0 recover 60000\n";
const crab: std.EnumSet(Id) = .initMany(&.{ .crab_clink, .crab_whirr, .wheel_roll });
const target = "kind 0 crab 250\n" ++ still;
// the lights (the third the fan), the volley, the back step shot
const fight = "tap attack\nstep 12\n" ++ still ++ "tap attack\nstep 12\n" ++ still ++
    "tap attack\nstep 40\n" ++ still ++ "tap heavy\nstep 30\ntap heavy\nstep 50\n";
// the draw held long (the creak rising, the ring at full) and let go late, then let go in the
// flash at full draw: the perfect release
const draw = "hold heavy\nstep 120\nrelease\nstep 50\n" ++ still ++
    "hold heavy\nstep 47\nrelease\nstep 60\n";
// three arrows into a rock beside the player
const wall = "tap attack\nstep 24\ntap attack\nstep 24\ntap attack\nstep 40\n";
// the lantern in hand, set down at a shot, taken up once the bow rests
const lantern = "give lantern\nstep 10\ntap attack\nstep 80\n";

const concepts = "abc";

// every sound of concept a heard as the same of `letter`'s
fn swaps(comptime letter: u8) []const [2]Id {
    @setEvalBranchQuota(100_000);
    var out: []const [2]Id = &.{};
    if (letter == 'a') return out;
    for (std.meta.fieldNames(Id)) |name| {
        if (!ours(name) or !std.mem.endsWith(u8, name, "_a")) continue;
        const other = name[0 .. name.len - 1] ++ [1]u8{letter};
        out = out ++ [_][2]Id{.{ @field(Id, name), @field(Id, other) }};
    }
    return out;
}

fn ours(comptime name: []const u8) bool {
    return std.mem.startsWith(u8, name, "ebur_") or std.mem.startsWith(u8, name, "lantern_");
}

fn clip(
    comptime name: []const u8,
    comptime letter: u8,
    comptime level: u8,
    comptime at: Clip.Place,
    comptime script: []const u8,
) Clip {
    const ready = std.fmt.comptimePrint("weapon ebur\nstep 2\nlevel ebur {d}\n", .{level});
    return .{
        .name = std.fmt.comptimePrint("{s}_{c}_{d}", .{ name, letter, level }),
        .human = true,
        .at = at,
        .script = ready ++ (if (at == .mob) target else "") ++ script,
        .mute = Clip.not_the_weapon.unionWith(crab),
        .swap = swaps(letter),
    };
}

const mob: Clip.Place = .{ .mob = 40 };
const rock: Clip.Place = .{ .thing = .rock };

const all = blk: {
    var out: []const Clip = &.{};
    for (concepts) |letter| for (1..4) |level| {
        out = out ++ [_]Clip{
            clip("fight", letter, level, mob, fight),
            clip("draw", letter, level, mob, draw),
            clip("wall", letter, level, rock, wall),
        };
    };
    for (concepts) |letter| out = out ++ [_]Clip{clip("lantern", letter, 1, mob, lantern)};
    break :blk out[0..].*;
};

// every sound of the three concepts alone
const solos = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const Id = &.{};
    for (std.meta.fieldNames(Id)) |name| {
        if (ours(name)) out = out ++ [_]Id{@field(Id, name)};
    }
    break :blk out[0..].*;
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "ebur", &all);
    try Clip.write_solos(gpa, io, out, lines, "ebur", &solos);
}
