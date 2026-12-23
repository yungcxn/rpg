//! the cyborg's staff: its bodies' cells in its band, its effects drawn through a pen

const SheetStrip = @import("engine:sheet/Strip.zig");
const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"staff"};
/// its bodies in the band, in this order (zig build px -- bodies staff)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "sf_rest", .frames = &.{ 0, 1 } },
    .{ .name = "sf_stab", .frames = &.{ 0, 1, 2, 3, 4 } },
    .{ .name = "sf_whirl", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "sf_vault", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
    .{ .name = "sf_hop", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
};

// a row of the band as one strip, a frame of the strips two ticks: rest 0, stab 2, whirl 7
pub const stab: Body = row("sf_rest", 11, &.{ on(2, 10), on(3, 4), on(4, 16) });
pub const bat: Body = row("sf_rest", 11, &.{ on(6, 10), on(5, 14) });
pub const long_stab: Body = row("sf_rest", 11, &.{ on(2, 12), on(3, 4), on(4, 16) });
pub const shot: Body = row("sf_rest", 11, &.{ on(2, 14), on(3, 4), on(4, 24) });
pub const wheel: Body = row("sf_rest", 11, &(whirls(6) ++ flung));
pub const wheel_short: Body = row("sf_rest", 11, &(whirls(5) ++ flung));
// the next row: vault 0, hop 8; the beats of fight/form/cyborg/staff.zig
pub const vault: Body = row("sf_vault", 16, &([_]SheetStrip.Beat{
    on(0, 6), on(11, 4), on(8, 2), on(9, 4), on(10, 8), on(11, 7), on(8, 5),
} ++ slam));
pub const bend: Body = row("sf_vault", 16, &.{ on(1, 10), on(2, 200) });
pub const spring: Body = row("sf_vault", 16, &([_]SheetStrip.Beat{ on(2, 2), on(11, 12) } ++ slam));
const slam = [_]SheetStrip.Beat{ on(12, 14), on(13, 8), on(14, 12), on(6, 12) };
const flung = [_]SheetStrip.Beat{ on(2, 8), on(3, 4), on(4, 12), on(0, 10) };

fn on(frame: u8, ticks: u16) SheetStrip.Beat {
    return .{ .frame = frame, .ticks = ticks };
}

fn whirls(comptime n: usize) [n]SheetStrip.Beat {
    var out: [n]SheetStrip.Beat = undefined;
    for (&out, 0..) |*beat, i| beat.* = on(7 + i % 4, 12);
    return out;
}

// from the pose `name` on `frames` cells side by side in the band, other poses too
fn row(
    comptime name: []const u8,
    comptime frames: u8,
    comptime beats: []const SheetStrip.Beat,
) Body {
    comptime {
        var body: Body = .of(.staff, poses, name, .{ .beats = &.{on(0, 1)} });
        for (&body.strips.values) |*strip| strip.frames = frames;
        body.beats = beats;
        return body;
    }
}
