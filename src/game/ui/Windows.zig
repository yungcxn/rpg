//! the menu windows over the world: which is on top, the pause menu under another, each state

const Bag = @import("Bag.zig");
const SkilltreeMenu = @import("SkilltreeMenu.zig");
const CardsMenu = @import("CardsMenu.zig");

const Windows = @This();

pub const Id = enum { bag, menu, skilltree, cards, map };

/// the window on top, null in the world (kb/design/code.txt the hub)
top: ?Id = null,
/// the pause menu waits under the skill tree, the binder or the map opened from it
menu_under: bool = false,
bag: Bag = .{},
skilltree: SkilltreeMenu = .{},
cards: CardsMenu = .{},
/// ticks the map is up, for its blinking dot
map_t: u8 = 0,
quit: bool = false,

/// the window is up, or for the menu also waiting under what was opened from it
pub fn open(self: *const Windows, window: Id) bool {
    return self.top == window or (window == .menu and self.menu_under);
}
