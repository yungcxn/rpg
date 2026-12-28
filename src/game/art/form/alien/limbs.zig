//! where the alien's arms and legs are in every frame he has, out of the build's blob

// assets/alien/<sheet>_<level>.num.txt is the source, written with the pictures of his body
// (agent/workfiles/art/alien/tight.py); limb.zig draws them
const std = @import("std");
const blob = @import("blob");
const form_pack = @import("form_pack");
const limb = @import("limb.zig");
const alien_pack = @import("pack.zig");
const limb_rows = @import("limb_rows.zig");

const Move = alien_pack.Tables.Of(.arms).Move;
const most_moves = std.enums.values(Move).len;

const file align(@alignOf(limb_rows.Header)) = @embedFile("alien_limbs").*;
const parts = blk: {
    const head: *const limb_rows.Header = @ptrCast(file[0..@sizeOf(limb_rows.Header)]);
    if (head.stamp != blob.stamp(limb_rows.Header)) {
        @compileError("alien_limbs.bin: another layout");
    }
    const frames_at = @sizeOf(limb_rows.Header) + head.clips * @sizeOf(limb_rows.Clip);
    const arms_at = frames_at + head.frames * @sizeOf(limb_rows.Frame);
    const legs_at = arms_at + head.arms * @sizeOf(limb_rows.Arm);
    std.debug.assert(file.len == legs_at + head.legs * @sizeOf(limb_rows.Leg));
    break :blk .{ frames_at, arms_at, legs_at };
};
// a copy, not a view: comptime reads a view a step at a time (kb/perf.txt, the texels trap)
const all_clips = blk: {
    const bytes = file[@sizeOf(limb_rows.Header)..parts[0]];
    const copy: [bytes.len]u8 align(@alignOf(limb_rows.Clip)) = bytes.*;
    break :blk @as(*const [bytes.len / @sizeOf(limb_rows.Clip)]limb_rows.Clip, @ptrCast(&copy)).*;
};
const all_frames: []const limb_rows.Frame = @ptrCast(@alignCast(file[parts[0]..parts[1]]));
const all_arms: []const limb_rows.Arm = @ptrCast(@alignCast(file[parts[1]..parts[2]]));
const all_legs: []const limb_rows.Leg = @ptrCast(@alignCast(file[parts[2]..]));

const Strip = struct { first: u32 = 0, count: u16 = 0 };
const Strips = [most_moves][alien_pack.levels][form_pack.facings]Strip;

const strips: Strips = blk: {
    @setEvalBranchQuota(2_000_000);
    var out: Strips = @splat(@splat(@splat(.{})));
    for (all_clips) |clip| {
        const name = std.mem.sliceTo(&clip.move, 0);
        if (!@hasField(Move, name))
            @compileError("alien_limbs.bin: his body has no move " ++ name);
        const move = @field(Move, name);
        out[@backingInt(move)][clip.level - 1][clip.facing] = .{
            .first = clip.first,
            .count = clip.count,
        };
    }
    break :blk out;
};

pub fn frame(move: Move, level: u2, facing: form_pack.Facing, at: usize) Frame {
    const strip = strips[@backingInt(move)][level - 1][@backingInt(facing)];
    std.debug.assert(at < strip.count);
    return .{ .row = &all_frames[strip.first + at] };
}

pub const Frame = struct {
    row: *const limb_rows.Frame,

    pub const Leg = struct { leg: limb.Leg, over: bool };

    pub fn arms(self: Frame) usize {
        return self.row.arms;
    }

    pub fn arm(self: Frame, j: usize) limb.Arm {
        const own = &all_arms[self.row.first_arm + j];
        return .{
            .root = tenths(own.root),
            .heading = tenth(own.heading),
            .bend = tenth(own.bend),
            .curl = tenth(own.curl),
            .length = tenth(own.length),
            .side = if (own.flags.left) -1 else 1,
            .wave = hundredth(own.wave),
            .drag = tenth(own.drag),
            .aimed = hundredth(own.aimed),
            .aim = tenths(own.aim),
            .bow = tenth(own.bow),
            .front = own.flags.front,
            .smears = own.flags.smears,
        };
    }

    pub fn legs(self: Frame) usize {
        return self.row.legs;
    }

    pub fn leg(self: Frame, j: usize) Leg {
        const own = &all_legs[self.row.first_leg + j];
        return .{ .over = own.flags.over, .leg = .{
            .hip = .{ hundredth(own.hip[0]), tenth(own.hip[1]) },
            .foot = tenths(own.foot),
            .up = tenth(own.up),
            .led = own.flags.led,
            .near = own.flags.near,
        } };
    }

    pub fn ground(self: Frame) limb.Ground {
        return .{ .y = tenth(self.row.ground), .ring = hundredth(self.row.ring) };
    }

    /// the middle of his face, null: he turns his back
    pub fn face(self: Frame) ?[2]f64 {
        return if (self.row.face[0] == limb_rows.no_face) null else tenths(self.row.face);
    }

    /// the arm that holds his fire
    pub fn fire(self: Frame) ?u8 {
        return if (self.row.fire == limb_rows.no_fire) null else self.row.fire;
    }
};

fn tenth(value: i16) f64 {
    return @as(f64, @floatFromInt(value)) / 10;
}

fn hundredth(value: i16) f64 {
    return @as(f64, @floatFromInt(value)) / 100;
}

fn tenths(value: [2]i16) [2]f64 {
    return .{ tenth(value[0]), tenth(value[1]) };
}

test "every frame of his body has its limbs" {
    const t = std.testing;
    const Arms = alien_pack.Tables.Of(.arms);
    for (std.enums.values(Move)) |move| for (1..alien_pack.levels + 1) |level| {
        for (std.enums.values(form_pack.Facing)) |facing| {
            const strip = Arms.strip(move, @intCast(level), facing);
            const own = strips[@backingInt(move)][level - 1][@backingInt(facing)];
            try t.expectEqual(@as(u16, strip.count), own.count);
            for (0..strip.count) |at| {
                const now = frame(move, @intCast(level), facing, at);
                try t.expectEqual(([_]usize{ 3, 4, 6 })[level - 1], now.arms());
                try t.expectEqual(([_]usize{ 4, 5, 6 })[level - 1], now.legs());
            }
        }
    };
}
