//! the cyborg's body in his change: the man in his coat, then him without the arm

const Player = @import("../../../Player.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_player = @import("../../../art/player.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const cyborg_change_called = @import("../../../art/form/cyborg/change/called.zig");

/// ticks a frame of the picked strip stands
pub const frame_ticks = 2;
pub const into_ticks: u32 = cyborg_change_called.into_frames * frame_ticks;
pub const back_ticks: u32 = cyborg_change_called.back_frames * frame_ticks;

pub const Shown = struct { strip: SheetStrip, at: u8 };

pub fn is_back(player: *const Player) bool {
    return player.morph_to == .human;
}

pub fn ticks(player: *const Player) u32 {
    return if (is_back(player)) back_ticks else into_ticks;
}

/// the frame of the strip shown now
pub fn frame(player: *const Player) usize {
    return (player.mode_ticks -| 1) / frame_ticks;
}

pub fn shown(player: *const Player) Shown {
    const now = frame(player);
    const body = if (is_back(player))
        cyborg_change_called.back_shown(now)
    else
        cyborg_change_called.into_shown(now);
    return switch (body) {
        .man => |man| posed(man, player.dir),
        .bare => |spot| .{ .strip = bare(spot, player.dir), .at = 0 },
    };
}

fn posed(man: cyborg_change_called.Man, dir: SheetStrip.Dir) Shown {
    return switch (man) {
        .looks_up => .{ .strip = art_player.lift.get(dir), .at = 1 },
        .braces => .{ .strip = art_player.arcs.get(.cleave).get(dir), .at = 3 },
        .sets_feet => .{ .strip = art_player.lift.get(dir), .at = 0 },
        .stands => .{ .strip = art_player.idle.get(dir), .at = 0 },
    };
}

fn bare(spot: u8, dir: SheetStrip.Dir) SheetStrip {
    const tx, const ty = arm_band.change.tile_of(facing(dir), spot);
    return .{
        .tx = tx,
        .ty = ty,
        .frames = 1,
        .flip = dir == .left,
        .w = arm_band.cell,
        .h = arm_band.cell,
    };
}

/// left is drawn as right, mirrored
pub fn facing(dir: SheetStrip.Dir) arm_band.Facing {
    return switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

/// px his body stands aside of his feet: struck, straining, shaken by the engine
pub fn aside(player: *const Player) f32 {
    if (player.mode != .morph or player.drawn_id() != .cyborg) return 0;
    const now = frame(player);
    const px = if (is_back(player))
        cyborg_change_called.back_aside(now)
    else
        cyborg_change_called.into_aside(now);
    return @floatCast(if (player.dir == .left) -px else px);
}
