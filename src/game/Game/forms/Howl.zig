//! the wolf's howl: the ring, a hush, the shake, its cost in wolf time and a stagger near it
const vec = @import("engine").vec;
const Game = @import("../../Game.zig");
const Hits = @import("../fight/Hits.zig");

pub const cost = 5.0 * 60.0;
const radius = 56.0;

pub fn cast(self: *Game) void {
    const s = self.player.spec();
    const mid = self.player.feet_middle();
    self.ring.start(mid, .howl);
    self.sounds.insert(.howl);
    self.hush.start(mid);
    self.shake = Hits.shake_ticks;
    self.vitals.wolf_time = @max(0, self.vitals.wolf_time - cost);
    const r2 = radius * radius;
    for (0..self.mobs.n) |i| {
        if (!self.mobs.alive(i) or vec.dist2(self.mobs.middle(i), mid) >= r2) continue;
        _ = self.mobs.hit(i, mid, 0, s.poise);
    }
}
