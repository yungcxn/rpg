//! the wolf's howl: the ring, a hush, the shake, its cost in wolf time and a stagger near it
const Game = @import("../../Game.zig");
const hits = @import("../fight/hits.zig");

pub const cost = 5.0 * 60.0;
const radius = 56.0;

pub fn cast(game: *Game) void {
    const spec = game.player.spec();
    const mid = game.player.feet_middle();
    game.ring.start(mid, .howl);
    game.sounds.insert(.howl);
    game.hush.start(mid);
    game.juice.shake = hits.shake_ticks;
    game.vitals.wolf_time = @max(0, game.vitals.wolf_time - cost);
    const radius_sq = radius * radius;
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i)) continue;
        const off = game.mobs.middle(i) - mid;
        if (@reduce(.Add, off * off) >= radius_sq) continue;
        _ = game.mobs.hit(i, mid, 0, spec.poise);
    }
}
