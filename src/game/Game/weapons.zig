//! the weapon systems in their step order: each tick, on a landed blow, at a respawn
// a new weapon is its file plus a line in systems; a file may declare lead(game) (steps before
// the blade is read), blade(game, box) (shapes the blade), step(game, blade), cut(game, i, from,
// back) with its weapon (after a blow of it landed) and reset(game) (at a respawn)

const Game = @import("../Game.zig");
const combat = @import("../fight/combat.zig");
const Hits = @import("fight/Hits.zig");
const Vec2 = @import("engine").vec.Vec2;

const systems = .{
    @import("weapons/Shears.zig"),
    @import("weapons/Wellchain.zig"),
    @import("weapons/Boulderhead.zig"),
    @import("weapons/Reach.zig"),
    @import("weapons/Moon.zig"),
    @import("weapons/Fallow.zig"),
    @import("weapons/Dreck.zig"),
    @import("scrolls/Fire.zig"),
    @import("scrolls/Thunder.zig"),
};

/// the blade the player's swing holds out this tick, struck before the systems step
pub fn step(game: *Game) ?[4]f32 {
    inline for (systems) |S| if (@hasDecl(S, "lead")) S.lead(game);
    var blade = game.player.sword_box();
    inline for (systems) |S| if (@hasDecl(S, "blade")) {
        blade = S.blade(game, blade);
    };
    if (blade) |box| Hits.strike(game, box);
    inline for (systems) |S| if (@hasDecl(S, "step")) S.step(game, blade);
    return blade;
}

/// mob i took a landed blow of weapon w: that weapon's own cut
pub fn cut(game: *Game, w: combat.Weapon, i: usize, from: Vec2, back: bool) void {
    inline for (systems) |S| if (@hasDecl(S, "cut")) {
        if (S.weapon == w) S.cut(game, i, from, back);
    };
}

pub fn reset(game: *Game) void {
    inline for (systems) |S| if (@hasDecl(S, "reset")) S.reset(game);
}
