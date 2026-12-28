//! the dead man of his crew at the hedge: up to his shins out of the turf, a hand at his brow, gone

/// frames of the picked strip since the turf burst over him; null: he is under it
age: ?u16 = null,
/// frames until he goes down again; null: he hails on
left: ?u16 = null,
/// frames he has been going down
sunk: u16 = 0,

const Hail = @This();

const fixed = @import("engine:fixed.zig");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const isle = @import("../../../../overworld/things/isle.zig");
const Scene = @import("../../../Scene.zig");
const Hedge = @import("../Hedge.zig");

/// px he stands on, beside the way: he looks left at who comes up it
pub const at: [2]i32 = .{ isle.way.middle[0] + 34, isle.way.box[1] + isle.way.box[3] + 11 };

const climb_frames = 6;
const hails_from = climb_frames + 1;
/// how far out of the turf he comes
const top = 0.72;
/// his hand is up for as long at least
const hail_frames = 34;
const sink_frames = 7;
const hole_frames = 4;

pub fn climb(hail: *Hail) void {
    if (hail.age == null) hail.* = .{ .age = 0 };
}

/// he goes in so many frames, once he has hailed
pub fn leave(hail: *Hail, frames: u16) void {
    const age = hail.age orelse return;
    if (hail.left == null) hail.left = @max(frames, (hails_from + hail_frames) -| age);
}

pub fn step(hail: *Hail, scene: Scene) void {
    const age = if (hail.age) |*frames| frames else return;
    const spot = fixed.from_px(at);
    switch (age.*) {
        0 => {
            Hedge.say(scene, .hedge_climbs);
            scene.parts.burst(.clod, spot, 1, 8, 1.0, 1.4);
        },
        hails_from => {
            Hedge.say(scene, .hedge_salute);
            const brow = spot + fixed.from_px(.{ -5, 1 });
            scene.parts.burst(.bone_chip, brow, 9, 4, 0.8, 1);
        },
        else => {},
    }
    age.* +|= 1;
    const left = if (hail.left) |*frames| frames else return;
    if (left.* > 0) {
        left.* -= 1;
        return;
    }
    if (hail.sunk == 0) Hedge.say(scene, .hedge_sinks);
    hail.sunk += 1;
    if (hail.sunk > sink_frames + hole_frames) hail.* = .{};
}

pub const Shown = struct {
    /// of his strip; null: he is under the turf, its hole still shows
    frame: ?u8,
    climbed: f64,
    /// how wide the hole stands, 0 to 1
    hole: f64,
};

pub fn shown(hail: *const Hail) ?Shown {
    const age = hail.age orelse return null;
    if (hail.sunk > 0) return sinking(hail.sunk - 1);
    const frame = age -| 1;
    if (frame >= hails_from) return .{ .frame = climb_frames, .climbed = top, .hole = 1 };
    if (frame >= climb_frames) return .{ .frame = climb_frames - 1, .climbed = top, .hole = 1 };
    const share = part(frame + 1, climb_frames);
    const risen = 1 - quick.pow_wide(1 - share, 1.7);
    return .{
        .frame = @intCast(frame),
        .climbed = top * risen + 0.06 * trig.sin(share * 3.1),
        .hole = @min(1, share * 2.5),
    };
}

fn sinking(frame: u16) Shown {
    if (frame >= sink_frames) {
        const hole = 0.3 - 0.1 * @as(f64, @floatFromInt(frame - sink_frames));
        return .{ .frame = null, .climbed = 0, .hole = hole };
    }
    const share = part(frame + 1, sink_frames);
    const climbed = top * (1 - quick.pow_wide(share, 1.8));
    return .{
        .frame = if (climbed < 0.1) null else @intCast(climb_frames + 1 + frame),
        .climbed = climbed,
        .hole = if (share < 0.7) 1 else 1 - (share - 0.7) / 0.3,
    };
}

fn part(frames: u16, whole: u16) f64 {
    return @as(f64, @floatFromInt(frames)) / @as(f64, @floatFromInt(whole));
}
