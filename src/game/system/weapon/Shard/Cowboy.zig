//! the cowboy's heavy: the wheel spins on the spot, throws earth behind him, then he shoots ahead

const Cowboy = @This();

clods: [most_clods]Clod = @splat(.{}),
next: u8 = 0,

const fixed = @import("engine:fixed.zig");
const Shard = @import("../Shard.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_alien_shard = @import("../../../fight/form/alien/shard.zig");
const fight_hit = @import("../../fight/hit.zig");

/// torn turf with earth under it, low over the ground
pub const Clod = struct {
    pub const lasts = 28;

    live: bool = false,
    at: [2]f32 = .{ 0, 0 },
    /// px over the ground, px a tick it rises
    up: f32 = 3,
    rises: f32 = 0,
    /// px a tick
    goes: [2]f32 = .{ 0, 0 },
    age: u8 = 0,
    seed: u8 = 0,
};
pub const most_clods = 8;

/// its strips, in their order in the row
const Strip = enum { sets_down, spins, shoots };
/// it spins so long at most, then it gets away from him
const spins_most = 152;
const clod_each = 4;
const clod_pace = 1.7;
const falls = 0.06;
const behind = 12;
const clod_harm = 4;

pub fn acts(
    self: *Cowboy,
    shard: *Shard,
    context: Context,
    now: fight_form_alien_shard.Now,
) void {
    const scene = context.scene;
    const part = &scene.player.alien.shard.part;
    const facing = Shard.facing_of(scene.player);
    const ends = now.tick + 1 >= now.part.strip.long(facing);
    switch (@as(Strip, @fromBackingInt(@intCast(part.nth)))) {
        .sets_down => {
            if (now.since == 0) scene.sounds.insert(.swing);
            if (!ends) return;
            part.asks = true;
            Shard.goes_on(scene, @backingInt(Strip.spins));
        },
        .spins => {
            if (now.since % clod_each == 0) self.throws(scene);
            if (now.since % 16 == 0) scene.sounds.insert(.boulder_hoop_clang);
            scene.juice.shake = @max(scene.juice.shake, 1);
            if (Shard.is_pressed(scene) or now.since >= spins_most) {
                part.asks = false;
                scene.juice.shake = @max(scene.juice.shake, 4);
                scene.sounds.insert(.wall_slam);
                Shard.goes_on(scene, @backingInt(Strip.shoots));
            } else if (ends) Shard.goes_on(scene, @backingInt(Strip.spins));
        },
        .shoots => if (ends) shard.closes(scene, now),
    }
}

fn throws(self: *Cowboy, scene: Scene) void {
    const feet = fixed.to_float(scene.player.feet_middle());
    const way = scene.player.dir.way();
    const back = [2]f32{ -@as(f32, @floatFromInt(way[0])), -@as(f32, @floatFromInt(way[1])) };
    const aside = scene.parts.range(-0.35, 0.35);
    self.clods[self.next] = .{
        .live = true,
        .at = .{ feet[0] + back[0] * behind, feet[1] + back[1] * behind + 1 },
        .rises = scene.parts.range(0.5, 0.9),
        .goes = .{
            back[0] * clod_pace + @abs(back[1]) * aside,
            back[1] * clod_pace + @abs(back[0]) * aside,
        },
        .seed = @truncate(scene.parts.rand() >> 8),
    };
    self.next = (self.next + 1) % most_clods;
}

pub fn lives(self: *Cowboy, context: Context) void {
    const scene = context.scene;
    for (&self.clods) |*clod| {
        if (!clod.live) continue;
        clod.age += 1;
        clod.rises -= falls;
        clod.up = @max(0, clod.up + clod.rises);
        for (&clod.at, clod.goes) |*at, goes| at.* += goes;
        if (clod.age >= Clod.lasts or strikes(scene, clod)) clod.live = false;
    }
}

fn strikes(scene: Scene, clod: *const Clod) bool {
    const at = fixed.from_floats(clod.at);
    const px = fixed.px(at);
    var none: Mobs.Set = .empty;
    const box = [4]i32{ px[0] - 5, px[1] - 6, 10, 10 };
    var each = scene.mobs.meet(box, .body, &none);
    const i = each.next() orelse return false;
    const from = scene.player.feet_middle();
    const harm = clod_harm + 2 * @as(u16, scene.player.gain);
    return fight_hit.hit_mob(scene, i, .flown, harm, 1, from, .thud);
}
