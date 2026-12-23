//! the cyborg's punch: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const stance = @import("punch/stance.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{ "fist", "breath" };
/// its bodies in the band, in this order (zig build px -- bodies punch); all without the machine
/// arm: that one is drawn over them (punch/sleeve.zig)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "bare_pl_ram", .frames = &.{ 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13 } },
    .{ .name = "bare_pl_ram_tap", .frames = &.{ 0, 1, 2, 3, 4 } },
    .{ .name = "bare_pl_walk", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
    .{ .name = "bare_br_blow", .frames = &.{ 2, 3, 4, 5, 6, 17 } },
};

// where each pose starts in the band's row (arm_band.spot_of)
const ram_spot = 0;
const tap_spot = 11;
pub const walk_spot = 16;
const gut_spot = 24;

const beats = struct {
    fn of(comptime move: stance.Move, comptime end: usize) []const SheetStrip.Beat {
        return comptime blk: {
            @setEvalBranchQuota(100_000);
            const from = switch (move) {
                .gut => gut_spot,
                .ram => |stage| if (stage == 0) tap_spot else ram_spot,
            };
            var out: []const SheetStrip.Beat = &.{};
            var f: usize = 0;
            while (f < end) {
                const spot = spot_of(move, stance.moment(move, f).beat);
                const first = f;
                while (f < end and spot_of(move, stance.moment(move, f).beat) == spot) f += 1;
                const ticks = (f - first) * stance.frame_ticks;
                out = out ++ [_]SheetStrip.Beat{.{ .frame = spot - from, .ticks = ticks }};
            }
            break :blk out;
        };
    }
};

/// the cell in the band's row a beat of the move stands in
pub fn spot_of(move: stance.Move, beat: stance.Beat) usize {
    const tapped = move == .ram and move.ram == 0;
    return switch (beat) {
        .tuck => tap_spot,
        .in => if (tapped) tap_spot + 1 else 2,
        .pull => if (tapped) tap_spot + 2 else 3,
        .last => if (tapped) tap_spot + 3 else 7,
        .settle => switch (move) {
            .gut => gut_spot + 5,
            .ram => |stage| if (stage == 0) tap_spot + 4 else 10,
        },
        .drive => if (tapped) tap_spot else 1,
        .recoil => if (tapped) tap_spot + 4 else 9,
        .fall, .in_deep, .pull_deep, .breath, .push => @backingInt(beat),
        .up => walk_spot,
        .cock, .dive, .sink, .bury, .wrench => gut_spot + @backingInt(beat) -
            @backingInt(stance.Beat.cock),
    };
}

/// the tap and the five stages
pub const rams = blk: {
    var out: [stance.rows.len]Body = undefined;
    for (&out, stance.rows, 0..) |*body, row, stage| {
        const name = if (stage == 0) "bare_pl_ram_tap" else "bare_pl_ram";
        const how: Body.How = .{ .beats = beats.of(.{ .ram = stage }, row.end) };
        body.* = .of(.punch, poses, name, how);
    }
    break :blk out;
};
pub const gut_blow: Body = .of(.punch, poses, "bare_br_blow", .{
    .beats = beats.of(.gut, stance.gut.end),
});
/// under the fist in the sky, a frame `ticks` long as he walks; standing its first
pub const loads: Body = .of(.punch, poses, "bare_pl_walk", .{
    .beats = &.{.{ .frame = 0, .ticks = 6 }},
});
