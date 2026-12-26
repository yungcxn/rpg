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
        if (!arm_band.fits(arm, poses)) @compileError(@tagName(arm) ++ ": poses past its band");
        const index = index_of(poses, name);
        var frames = poses[index].frames.len;
        for (index + 1..index + 1 + how.with) |next| {
            const first = arm_band.spot_of(arm, poses, index);
            if (arm_band.spot_of(arm, poses, next) != first + frames) {
                @compileError(name ++ ": the poses with it are not in its row");
            }
            frames += poses[next].frames.len;
        }
        for (how.beats) |beat| if (beat.frame >= frames) {
            @compileError(name ++ ": a beat past its frames");
        };
        const spot = arm_band.spot_of(arm, poses, index);
        const strip: SheetStrip = .{
            .tx = 0,
            .ty = 0,
            .frames = frames,
            .w = arm_band.cell,
            .h = arm_band.cell,
        };
        const strips = SheetStrip.facings(strip, .{
            tile_of(arm, .down, spot),
            tile_of(arm, .up, spot),
            tile_of(arm, .right, spot),
        });
        break :blk .{ .strips = strips, .beats = how.beats, .loops = how.loops };
    };
}

fn index_of(comptime poses: []const arm_band.Pose, comptime name: []const u8) usize {
    for (poses, 0..) |pose, i| if (std.mem.eql(u8, pose.name, name)) return i;
    @compileError("no pose " ++ name);
}

fn tile_of(arm: arm_band.Arm, facing: arm_band.Facing, spot_at: usize) [2]u8 {
    const band = arm_band.bands.get(arm);
    const at = band.at(facing, spot_at);
    return .{
        band.tx + @as(u8, @intCast(at[0])) * arm_band.cell,
        band.ty + @as(u8, @intCast(at[1])) * arm_band.cell,
    };
}
