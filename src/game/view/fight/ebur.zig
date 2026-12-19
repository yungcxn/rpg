//! Ebur as drawn: the bow is in the body's frames (art/player.zig ebur), the hand holds no blade

const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");

pub fn add(_: *Sorted, _: FightSeen) void {}
pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return true;
}
