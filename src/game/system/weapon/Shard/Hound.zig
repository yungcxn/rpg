//! the collie's light: the metal leaves his hand as a hound, bites twice and runs home

const Hound = @This();

phase: Phase = .none,
at: [2]f32 = .{ 0, 0 },
/// it looks that way, 1 right
looks: f32 = 1,
ticks: u16 = 0,
foe: ?u8 = null,

const fixed = @import("engine:fixed.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../../fight/hit.zig");

pub const Phase = enum { none, out, bites, home };
/// ticks into his light it leaves his hand
pub const leaves_at = 12;
/// px ahead of his feet it runs at most, px a tick, px to each side of that line it sees
const far = 74;
const pace = 3.5;
const lane = 16;
const in_hand = 24;
const bites_apart = 8;

pub fn leaves(self: *Hound, scene: Scene) void {
    const way = ahead(scene);
    const feet = fixed.to_float(scene.player.feet_middle());
    self.* = .{
        .phase = .out,
        .at = .{ feet[0] + way[0] * in_hand, feet[1] + way[1] * in_hand + 1 },
        .foe = nearest(scene),
    };
    if (way[0] < 0) self.looks = -1;
    scene.sounds.insert(.swing);
}

fn ahead(scene: Scene) [2]f32 {
    const way = scene.player.dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

fn nearest(scene: Scene) ?u8 {
    const feet = scene.player.feet_middle();
    const way = ahead(scene);
    var best: f32 = far;
    var found: ?u8 = null;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = fixed.to_float(scene.mobs.feet(i) - feet);
        const along = off[0] * way[0] + off[1] * way[1];
        if (along < 0 or along > best or @abs(off[0] * way[1] + off[1] * way[0]) > lane) continue;
        best = along;
        found = @intCast(i);
    }
    return found;
}

pub fn step(self: *Hound, scene: Scene, harm: u16) void {
    const feet = fixed.to_float(scene.player.feet_middle());
    const way = ahead(scene);
    switch (self.phase) {
        .none => return,
        .out => {
            const foe = self.foe orelse {
                const goal = [2]f32{ feet[0] + way[0] * far, feet[1] + way[1] * far };
                if (self.runs(goal)) self.turns_to(.home);
                return;
            };
            if (!scene.mobs.alive(foe)) return self.turns_to(.home);
            const there = fixed.to_float(scene.mobs.feet(foe));
            const goal = [2]f32{ there[0] - way[0] * 12, there[1] - way[1] * 12 + 1 };
            if (self.runs(goal)) {
                self.turns_to(.bites);
                self.bites(scene, foe, harm);
            }
        },
        .bites => {
            self.ticks += 1;
            if (self.ticks < bites_apart) return;
            if (self.foe) |foe| self.bites(scene, foe, harm);
            self.turns_to(.home);
        },
        .home => {
            const goal = [2]f32{ feet[0] + way[0] * 14, feet[1] + way[1] * 14 + 1 };
            if (self.runs(goal)) self.phase = .none;
        },
    }
}

fn turns_to(self: *Hound, phase: Phase) void {
    self.phase = phase;
    self.ticks = 0;
}

fn bites(_: *Hound, scene: Scene, foe: u8, harm: u16) void {
    if (!scene.mobs.alive(foe)) return;
    const from = scene.player.feet_middle();
    _ = fight_hit.hit_mob(scene, foe, .light, harm, 1, from, .thud);
    scene.juice.shake = @max(scene.juice.shake, 2);
}

// true: it is there
fn runs(self: *Hound, goal: [2]f32) bool {
    const off = [2]f32{ goal[0] - self.at[0], goal[1] - self.at[1] };
    const long = @sqrt(off[0] * off[0] + off[1] * off[1]);
    self.ticks += 1;
    if (long <= pace) {
        self.at = goal;
        return true;
    }
    if (@abs(off[0]) > 1) self.looks = if (off[0] > 0) 1 else -1;
    for (&self.at, off) |*at, left| at.* += left / long * pace;
    return false;
}
