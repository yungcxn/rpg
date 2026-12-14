//! the menu windows over the world: which is on top, the pause menu under another, each state

const Bag = @import("Bag.zig");
const SkilltreeMenu = @import("SkilltreeMenu.zig");
const CardsMenu = @import("CardsMenu.zig");

const Windows = @This();

pub const Id = enum { bag, menu, skilltree, cards };

/// the window on top, null in the world (kb/design/dev.txt Game windows)
top: ?Id = null,
/// the pause menu waits under the skill tree or the binder opened from it
menu_under: bool = false,
bag: Bag = .{},
skilltree: SkilltreeMenu = .{},
cards: CardsMenu = .{},
quit: bool = false,

/// the window is up, or for the menu also waiting under the skill tree or the binder
pub fn open(self: *const Windows, window: Id) bool {
    return self.top == window or (window == .menu and self.menu_under);
}
