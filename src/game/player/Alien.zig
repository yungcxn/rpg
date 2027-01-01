//! what the alien carries from move to move: his weapon and what it keeps between two moves

const Alien = @This();

const combat = @import("../fight/combat.zig");
const fight_form_alien = @import("../fight/form/alien.zig");
const alien_arms = @import("../fight/form/alien/arms.zig");
const fight_form_alien_mantis = @import("../fight/form/alien/mantis.zig");
const fight_form_alien_lure = @import("../fight/form/alien/lure.zig");
const fight_form_alien_colony = @import("../fight/form/alien/colony.zig");

held: fight_form_alien.Held = .{},
coal: alien_arms.Coal = .{},
mantis: fight_form_alien_mantis.Carried = .{},
lure: fight_form_alien_lure.Carried = .{},
/// a swap and the change back leave it as it is
colony: fight_form_alien_colony.Carried = .{},

/// the level of the weapon in his hand
pub fn held_level(self: *const Alien) u2 {
    return @max(1, self.held.levels.get(self.held.set));
}

/// once a tick, whatever he does
pub fn step(self: *Alien, doing: fight_form_alien_mantis.Carried.Doing, ticks: u32) void {
    switch (self.held.set) {
        .arms => {},
        .mantis => self.mantis.step(doing, ticks),
        .lure => self.lure.step(doing == .strikes),
        .colony => self.colony.step(),
    }
}

/// the next weapon he has found is in his hands, his body goes with it
pub fn swaps(self: *Alien) bool {
    const next = self.held.next();
    if (next == self.held.set) return false;
    self.held.set = next;
    self.mantis = .{};
    self.lure = .{};
    return true;
}

/// a press has to wait: his blades are still on their way home
pub fn waits(self: *const Alien, move: combat.Move, light: bool, ticks: u32, gain: usize) bool {
    return switch (self.held.set) {
        .arms, .lure, .colony => false,
        .mantis => fight_form_alien_mantis.waits(move, light, self.mantis, ticks, gain),
    };
}

/// a held move that goes in rounds is at the end of one
pub fn round_over(self: *const Alien, move: combat.Move, ticks: u32) bool {
    return switch (self.held.set) {
        .arms, .lure, .colony => true,
        .mantis => fight_form_alien_mantis.round_over(move, ticks),
    };
}

/// the move a key starts as he stands
pub fn pressed(self: *const Alien, move: combat.Move, gain: usize) combat.Move {
    return switch (self.held.set) {
        .arms => alien_arms.pressed(move, self.coal, gain),
        .mantis => fight_form_alien_mantis.pressed(move, self.mantis, gain),
        .lure => fight_form_alien_lure.pressed(move, self.lure, gain),
        .colony => fight_form_alien_colony.pressed(move, self.colony, gain),
    };
}

pub fn moves_on(self: *Alien, move: combat.Move, landed: bool, ticks: u32, gain: usize) void {
    switch (self.held.set) {
        .arms => self.coal = alien_arms.moves_on(move, self.coal, landed, ticks, gain),
        .mantis => self.mantis = fight_form_alien_mantis.moves_on(move, self.mantis, ticks, gain),
        .lure => self.lure = fight_form_alien_lure.moves_on(move, self.lure, ticks, gain),
        .colony => {},
    }
}
