//! an arm's body for a move: its strip a facing and how long each frame stands

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const arm_band = @import("arm_band.zig");

strips: SheetStrip.Strips,
beats: []const SheetStrip.Beat,
// the last beats that go round while the move still runs, 0: the last one stands
loops: u8 = 0,

const Body = @This();

/// `with`: so many poses after it in the list are this body's too, in one row with it
pub const How = struct { beats: []const SheetStrip.Beat, loops: u8 = 0, with: usize = 0 };

/// a pose of the arm's list as a body; its beats count the frames the list names, from 0
pub fn of(
    comptime arm: arm_band.Arm,
    comptime poses: []const arm_band.Pose,
    comptime name: []const u8,
    comptime how: How,
) Body {
    return comptime blk: {
        const band = arm_band.bands.get(arm);
        if (!band.fits(poses)) @compileError(@tagName(arm) ++ ": poses past its band");
        const index = index_of(poses, name);
        var frames = poses[index].frames.len;
        for (index + 1..index + 1 + how.with) |next| {
            const first = band.spot_of(poses, index);
            if (band.spot_of(poses, next) != first + frames) {
                @compileError(name ++ ": the poses with it are not in its row");
            }
            frames += poses[next].frames.len;
        }
        for (how.beats) |beat| if (beat.frame >= frames) {
            @compileError(name ++ ": a beat past its frames");
        };
        const spot = band.spot_of(poses, index);
        const strip: SheetStrip = .{
            .tx = 0,
            .ty = 0,
            .frames = frames,
            .w = arm_band.cell,
            .h = arm_band.cell,
        };
        const strips = SheetStrip.facings(strip, .{
            band.tile_of(.down, spot),
            band.tile_of(.up, spot),
            band.tile_of(.right, spot),
        });
        break :blk .{ .strips = strips, .beats = how.beats, .loops = how.loops };
    };
}

fn index_of(comptime poses: []const arm_band.Pose, comptime name: []const u8) usize {
    for (poses, 0..) |pose, i| if (std.mem.eql(u8, pose.name, name)) return i;
    @compileError("no pose " ++ name);
}
