//! the shots the turning staff met: knocked into the grass, thrown back, or kept till the last stab

const Caught = @This();

// a new one takes the oldest's place
shots: [most]Shot = @splat(.{}),
next: u8 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Shots = @import("../../../entity/Shots.zig");
const Scene = @import("../../Scene.zig");
const staff_rim = @import("../../../art/form/cyborg/staff/rim.zig");
const Voice = @import("Voice.zig");

const most = 4;
/// px ahead of his feet and over the ground: the wheel's hub, and its rim where shots meet it
pub const hub = [2]f32{ 9, 17 };
const edge = [2]f32{ 32, 19 };
/// once round before it goes back; from the rim to the staff's point before they all fly
const round_ticks = 24;
pub const gather_ticks = 8;
const lies_ticks = 66;
// as drawn: a frame is two ticks
const falls_ticks = 2 * staff_rim.falls;
const flight_ticks = 40;
const thrown_speed = 5;
const flung_speed = 7.5;
const flung_ahead = 22;
const flung_apart = 9;
const flung_up = 5;
/// how far off his facing the one who shot may stand, a cosine in 256ths
const sent_from = 205;

pub const Phase = enum { none, lies, rides, gathers, flies };
pub const Shot = struct {
    phase: Phase = .none,
    // ticks in its phase, and on the rim
    age: u16 = 0,
    rode: u16 = 0,
    level: u2 = 0,
    // px: the ground under it, how high it is, its way
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    way: [2]f32 = .{ 0, 0 },
    struck: Shots.Struck = .empty,

    fn enter(self: *Shot, phase: Phase) void {
        self.phase = phase;
        self.age = 0;
    }

    /// the px it strikes on, round the ground under it
    pub fn box(self: *const Shot) [4]i32 {
        const x: i32 = @intFromFloat(@round(self.at[0]));
        const y: i32 = @intFromFloat(@round(self.at[1]));
        return .{ x - 5, y - 8, 10, 12 };
    }
};

/// a shot met the rim
pub fn take(self: *Caught, scene: Scene) void {
    const player = scene.player;
    self.shots[self.next] = .{
        .phase = if (player.gain == 0) .lies else .rides,
        .level = player.gain,
        .at = ahead(scene, edge[0]),
        .up = edge[1],
        .way = player.dir.ahead(),
    };
    self.next = (self.next + 1) % most;
}

/// the last stab: what still rides runs to the staff's point, the first caught before the others
pub fn let_go(self: *Caught, scene: Scene) void {
    const way = scene.player.dir.ahead();
    var order: f32 = 0;
    for (0..most) |k| {
        const shot = &self.shots[(self.next + k) % most];
        if (shot.phase != .rides) continue;
        shot.enter(.gathers);
        shot.at = ahead(scene, flung_ahead - flung_apart * order);
        shot.up = flung_up;
        shot.way = way;
        order += 1;
    }
}

/// some run to the staff's point: its last stab flings them
pub fn gathers(self: *const Caught) bool {
    return for (&self.shots) |*shot| {
        if (shot.phase == .gathers) break true;
    } else false;
}

/// a tick of each; `stabs`: the wheel's move goes on; `turns`: the wheel still goes round
pub fn step(self: *Caught, scene: Scene, stabs: bool, turns: bool) void {
    for (&self.shots) |*shot| {
        if (shot.phase == .none) continue;
        shot.age += 1;
        switch (shot.phase) {
            .none => unreachable,
            .lies => {
                if (shot.age == falls_ticks) Voice.say(scene, "land", shot.level, 0);
                if (shot.age >= lies_ticks) shot.enter(.none);
            },
            .rides => {
                shot.rode += 1;
                // he left the wheel: what is on it falls where it was
                shot.at = ahead(scene, edge[0]);
                if (!turns) {
                    shot.enter(.lies);
                } else if (shot.level == 1 and shot.age >= round_ticks) {
                    shot.way = to_sender(scene, shot.at);
                    shot.enter(.flies);
                    Voice.say(scene, "back", shot.level, 0);
                }
            },
            // the stab that would fling them was cut
            .gathers => if (!stabs) shot.enter(.lies) else if (shot.age >= gather_ticks) {
                shot.enter(.flies);
            },
            .flies => {
                const speed: f32 = if (shot.level == 2) flung_speed else thrown_speed;
                for (&shot.at, shot.way) |*at, way| at.* += way * speed;
                if (shot.age >= flight_ticks) shot.enter(.none);
            },
        }
    }
}

fn ahead(scene: Scene, far: f32) [2]f32 {
    const feet = fixed.to_float(scene.player.feet_middle());
    const way = scene.player.dir.ahead();
    return .{ feet[0] + way[0] * far, feet[1] + way[1] * far };
}

// at the nearest foe before him, none there: straight ahead
fn to_sender(scene: Scene, at: [2]f32) [2]f32 {
    const from = fixed.from_floats(at);
    const faced = fixed.from_px(scene.player.dir.way());
    var near: i32 = std.math.maxInt(i32);
    var out = faced;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const to = scene.mobs.middle(i) - from;
        const far = fixed.len(to);
        const way = fixed.unit_or(to, faced);
        if (far >= near or fixed.dot(way, faced) < sent_from * fixed.one) continue;
        near = far;
        out = way;
    }
    return fixed.to_float(out);
}
