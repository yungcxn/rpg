//! what the alien carries from move to move: his weapon, and the fire Red Arms hands on

const Alien = @This();

const combat = @import("../fight/combat.zig");
const fight_form_alien = @import("../fight/form/alien.zig");
const alien_arms = @import("../fight/form/alien/arms.zig");

held: fight_form_alien.Held = .{},
coal: alien_arms.Coal = .{},

/// the move a key starts as he stands
pub fn pressed(self: *const Alien, move: combat.Move, gain: usize) combat.Move {
    return switch (self.held.set) {
        .arms => alien_arms.pressed(move, self.coal, gain),
    };
}

pub fn moves_on(self: *Alien, move: combat.Move, landed: bool, ticks: u32, gain: usize) void {
    switch (self.held.set) {
        .arms => self.coal = alien_arms.moves_on(move, self.coal, landed, ticks, gain),
    }
}
