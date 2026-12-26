//! feet nailed to the ground by a splinter of the saber: where each stands, for how long

const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");

const Pins = @This();

feet: Mobs.Set = .empty,
left: [entity_mob.max]u16 = @splat(0),
at: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),

pub fn nail(self: *Pins, saber: *Saber, scene: Scene, i: usize, ticks: u16) void {
    if (!scene.mobs.alive(i)) return;
    self.feet.set(i);
    self.left[i] = ticks;
    self.at[i] = scene.mobs.pos[i];
    biting.stands_open(scene, i, ticks);
    marks(saber, scene, i, .pin);
    saber.wire.soon(scene, .pin, fixed.px_float(scene.mobs.feet(i)));
}

pub fn step(self: *Pins, saber: *Saber, scene: Scene) void {
    var each = self.feet.iterator(.{});
    while (each.next()) |i| {
        self.left[i] -= 1;
        const gone = i >= scene.mobs.n or !scene.mobs.alive(i);
        if (!gone and self.left[i] > 0) {
            foe.wind(scene, i, self.left[i]);
            scene.mobs.pin(i, self.left[i]);
            continue;
        }
        self.feet.unset(i);
        if (gone) continue;
        marks(saber, scene, i, .freed);
        saber.wire.soon(scene, .breaks, fixed.px_float(scene.mobs.feet(i)));
    }
}

pub fn holds(self: *const Pins, scene: Scene) void {
    var each = self.feet.iterator(.{});
    while (each.next()) |i| if (i < scene.mobs.n and scene.mobs.alive(i)) {
        scene.mobs.pos[i] = self.at[i];
    };
}

fn marks(saber: *Saber, scene: Scene, i: usize, kind: Saber.Kind) void {
    const feet = fixed.px_float(scene.mobs.feet(i));
    saber.leave(scene, .{ .kind = kind, .at = feet, .ground = feet[1], .mob = @intCast(i) });
}
