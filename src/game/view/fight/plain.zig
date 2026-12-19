//! the classes drawn by the blade alone: no world sprites, the hand left to the blade

const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");

pub fn add(_: *Sorted, _: FightSeen) void {}
pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}
