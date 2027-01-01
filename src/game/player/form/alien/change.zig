//! the alien's change: how long it takes, and who is seen: the man in his coat, nobody, himself

const Player = @import("../../../Player.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_player = @import("../../../art/player.zig");
const form_pack = @import("form_pack");
const reached = @import("../../../art/form/alien/change/reached.zig");
const player_form_alien = @import("../alien.zig");

/// ticks a frame of the picked strip stands
pub const frame_ticks = 2;
pub const into_ticks: u32 = reached.into_frames * frame_ticks;
pub const back_ticks: u32 = reached.back_frames * frame_ticks;

/// a frame of the man's own strips
pub const Man = struct { strip: SheetStrip, at: u8 };

pub fn is_back(player: *const Player) bool {
    return player.morph_to == .human;
}

pub fn ticks(player: *const Player) u32 {
    return if (is_back(player)) back_ticks else into_ticks;
}

/// the frame of the strip now; null: he does not change
pub fn now(player: *const Player) ?reached.Frame {
    if (player.mode != .morph or player.drawn_id() != .alien) return null;
    const at = (player.mode_ticks -| 1) / frame_ticks;
    const level = player_form_alien.level(player);
    return if (is_back(player)) reached.back(at, level) else reached.into(at, level);
}

/// the man where he is seen as he is; null: he is not, or he is drawn px by px
pub fn man(player: *const Player) ?Man {
    const frame = now(player) orelse return null;
    if (frame.him.cut != null) return null;
    return switch (frame.him.who) {
        .man => |own| posed(own, player.dir),
        .nobody, .alien => null,
    };
}

/// true: neither his own sprite nor the man's is there
pub fn hidden(player: *const Player) bool {
    const frame = now(player) orelse return false;
    return frame.him.cut != null or frame.him.who != .alien;
}

pub fn posed(own: reached.Man, dir: SheetStrip.Dir) Man {
    return switch (own) {
        .stands => .{ .strip = art_player.idle.get(dir), .at = 0 },
        .turns => .{ .strip = art_player.arcs.get(.turn).get(dir), .at = 1 },
        .hurt => .{ .strip = art_player.hurt.get(dir), .at = 0 },
        .kneels => .{ .strip = art_player.arcs.get(.boulderhead_drop).get(dir), .at = 3 },
        .rises => .{ .strip = art_player.arcs.get(.boulderhead_drop).get(dir), .at = 2 },
    };
}

/// left is drawn as right, mirrored
pub fn facing(dir: SheetStrip.Dir) form_pack.Facing {
    return switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

/// px he stands aside of his feet while they pull at him
pub fn aside(player: *const Player) f32 {
    const frame = now(player) orelse return 0;
    if (frame.him.cut != null or frame.him.who != .man) return 0;
    const px: f32 = @floatCast(frame.him.gone);
    return if (player.dir == .left) -px else px;
}

test {
    _ = @import("test_change.zig");
}
