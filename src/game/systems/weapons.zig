//! the weapon systems in their step order: each tick, on a landed blow, at a respawn
// a new weapon is its file plus a line in systems; a file may declare lead(game) (steps before
// the blade is read), blade(game, box) (shapes the blade), step(game, blade), cut(game, i, from,
// back) with its weapon (after a blow of it landed) and reset(game) (at a respawn)

const Game = @import("../Game.zig");
const combat = @import("../fight/combat.zig");
const hits = @import("fight/hits.zig");

const systems = .{
    @import("weapons/shears.zig"),
    @import("weapons/Wellchain.zig"),
    @import("weapons/Glowy.zig"),
    @import("weapons/Boulderhead.zig"),
    @import("weapons/Reach.zig"),
    @import("weapons/moon.zig"),
    @import("weapons/fallow.zig"),
    @import("weapons/dreck.zig"),
    @import("scrolls/fire.zig"),
    @import("scrolls/Thunder.zig"),
};

/// the blade the player's swing holds out this tick, struck before the systems step
pub fn step(game: *Game) ?[4]f32 {
    inline for (systems) |System| if (@hasDecl(System, "lead")) System.lead(game);
    var blade = game.player.sword_box();
    inline for (systems) |System| if (@hasDecl(System, "blade")) {
        blade = System.blade(game, blade);
    };
    if (blade) |box| hits.strike(game, box);
    inline for (systems) |System| if (@hasDecl(System, "step")) System.step(game, blade);
    return blade;
}

/// mob i took a landed blow of weapon w: that weapon's own cut
pub fn cut(game: *Game, weapon: combat.Weapon, i: usize, from: @Vector(2, f32), back: bool) void {
    inline for (systems) |System| if (@hasDecl(System, "cut")) {
        if (System.weapon == weapon) System.cut(game, i, from, back);
    };
}

pub fn reset(game: *Game) void {
    inline for (systems) |System| if (@hasDecl(System, "reset")) System.reset(game);
}
