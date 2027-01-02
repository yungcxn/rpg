//! the flock a bell on a foe calls: rams out of the dust behind him, past him and over the struck

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../../fight/hit.zig");
const system_fx_particle = @import("../../fx/particle.zig");
const game_overworld = @import("../../../overworld.zig");
const Knocks = @import("../Knocks.zig");
const reach_din = @import("din.zig");

const Flock = @This();

/// two whole flocks; one more ram takes the oldest's place
pub const most = 44;
rams: [most]Ram = @splat(.{}),
next: u8 = 0,
/// ticks until the called ones break out of the ground
wait: u8 = 0,
waiting: Waiting = .{},
/// by the ram that threw it up
heaps: [most]Heap = @splat(.{}),
/// ticks until a shove is heard again
quiet: u8 = 0,
level: u2 = 0,
harm: u16 = 0,
/// whom this flock has hurt: the next heads only shove
hurt: Mobs.Set = .empty,
/// ticks until a foe is butted again
sore: [Mobs.Set.bit_length]u8 = @splat(0),

/// those who stand in the dust behind him after his first two thrusts: horns, a face, eyes
pub const Waiting = struct {
    at: [2]f32 = @splat(0),
    way: SheetStrip.Dir = .right,
    level: u2 = 0,
    count: u8 = 0,
    ticks: u8 = 0,

    pub const lasts = 52;

    const slow = 10;

    /// how much of them is out of the dust
    pub fn there(self: *const Waiting) f32 {
        const most_seen = 0.24;
        const old: f32 = @floatFromInt(@min(lasts - self.ticks, self.ticks));
        return most_seen * @min(1, old / slow);
    }

    pub fn spot(self: *const Waiting, i: u8) [2]f32 {
        const all = counts.get(.light)[self.level];
        return behind(self.at, self.way, placed(.light, self.level, i, all));
    }
};

/// the earth one of them came up through: it lies a while, then sinks back
pub const Heap = struct {
    at: [2]f32 = @splat(0),
    ticks: u8 = 0,

    pub const lasts = 150;
};
/// only the great flock is heavy enough to throw the ground up
const heaps_from = 2;

pub const Ram = struct {
    /// px on the land, between its feet
    at: [2]f32 = @splat(0),
    /// px beside the way the flock runs, off him
    lane: f32 = 0,
    speed: f32 = 0,
    /// px it has still to run
    left: f32 = 0,
    age: u16 = 0,
    phase: u8 = 0,
    way: SheetStrip.Dir = .right,
    /// ticks left of its leap over one who lies in its way
    air: u8 = 0,
    /// it has butted: whom it struck it does not leap
    met: bool = false,
    ewe: bool = false,
    gone: u8 = 0,
    state: enum { none, hidden, runs, breaks } = .none,
};

/// ticks it comes out of the dust over, and breaks back into it
pub const born = 14;
pub const breaks = 18;
/// ticks a leap takes
pub const leap = 18;
// ticks between the last blow's tone and the ground that gives
const breath = 20;

pub const Call = enum { light, heavy, held };
const counts = std.EnumArray(Call, [3]u8).init(.{
    .light = .{ 1, 3, 6 },
    .heavy = .{ 3, 7, 11 },
    .held = .{ 3, 7, 21 },
});
const speeds = std.EnumArray(Call, f32).init(.{ .light = 2.7, .heavy = 2.9, .held = 3.5 });
const far = [3]f32{ 110, 126, 150 };
// the nearest lane to him, px beside his feet, and how far behind him the first comes up
const lane_free = 12;
const behind_him = 34;
// how much farther across they stand where they run up or down, he is as wide as high
const upright_lane = 1.25;

pub fn call(
    self: *Flock,
    scene: Scene,
    kind: Call,
    level: u2,
    harm: u16,
) void {
    const player = scene.player;
    const dir = player.dir;
    const known = self.waiting.ticks > 0 and self.waiting.way == dir;
    self.waiting.ticks = 0;
    self.level = level;
    self.harm = harm;
    self.hurt = .empty;
    const way = whole(dir.way());
    const feet = fixed.px_float(player.feet_middle());
    const beside = [2]f32{ -way[1], way[0] };
    const count = counts.getPtrConst(kind)[level];
    const first = behind(feet, dir, .{ 0, 0 });
    switch (kind) {
        .light => reach_din.comes(scene, level),
        .heavy => reach_din.flock(scene, level, first),
        .held => {
            self.wait = breath;
            reach_din.sinks(scene, level, first);
        },
    }
    for (0..count) |i| {
        const place = placed(kind, level, @intCast(i), count);
        const back = behind_him + place[1];
        const ram = &self.rams[self.next];
        self.next = (self.next + 1) % most;
        ram.* = .{
            .at = behind(feet, dir, place),
            .way = dir,
            // who stood there already goes on from where it stood
            .age = if (known and kind == .light) born / 4 else 0,
            .lane = feet_along(feet, beside) + place[0],
            .speed = speeds.get(kind) + @as(f32, @floatFromInt(i * 7 % 5)) * 0.06,
            .left = far[level] + back,
            .phase = @intCast(i * 5 % 6),
            .ewe = kind == .held and i % 4 == 3,
            .state = .hidden,
        };
    }
}

/// the first two thrusts rang on somebody: they gather behind him and wait
pub fn gathers(self: *Flock, scene: Scene, level: u2, second: bool) void {
    const player = scene.player;
    const all = counts.get(.light)[level];
    self.waiting = .{
        .at = fixed.px_float(player.feet_middle()),
        .way = player.dir,
        .level = level,
        .count = if (second) all else (all + 1) / 2,
        // who stands there already does not come up again
        .ticks = if (self.waiting.ticks > 0) Waiting.lasts - Waiting.slow else Waiting.lasts,
    };
    reach_din.answers(scene, level, second, self.waiting.spot(0));
}

// the land `place` stands for: px beside him and behind the first
fn behind(feet: [2]f32, dir: SheetStrip.Dir, place: [2]f32) [2]f32 {
    const way = whole(dir.way());
    const back = behind_him + place[1];
    return .{
        feet[0] - way[0] * back - way[1] * place[0],
        feet[1] - way[1] * back + way[0] * place[0],
    };
}

// px beside him and behind the first: 1 a file past his hip, 2 a wedge, 3 ranks with his lane free
fn placed(kind: Call, level: u2, i: u8, count: u8) [2]f32 {
    const nth: f32 = @floatFromInt(i);
    const side: f32 = if (i % 2 == 0) 1 else -1;
    if (count <= 3 and level == 0) return .{ lane_free, nth * 26 };
    const rank: f32 = @floatFromInt(i / 2);
    if (level < 2 or kind == .light) {
        return .{ side * (lane_free + rank * 9), rank * 12 + (1 - side) * 3 };
    }
    // ranks of four, each half a ram off the one before, their rows jagged
    const row: f32 = @floatFromInt(i / 4);
    const column: f32 = @floatFromInt(i % 4 / 2);
    const jag: f32 = @floatFromInt(i * 5 % 7);
    const shift: f32 = if (i / 4 % 2 == 1) 6 else 0;
    return .{ side * (lane_free + 3 + column * 15 + shift), row * 25 + jag * 2 };
}

fn whole(way: @Vector(2, i32)) [2]f32 {
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

fn feet_along(at: [2]f32, beside: [2]f32) f32 {
    return at[0] * beside[0] + at[1] * beside[1];
}

pub fn runs(self: *const Flock) bool {
    for (&self.rams) |*ram| if (ram.state != .none) return true;
    return false;
}

pub fn step(self: *Flock, scene: Scene, knocks: *Knocks) void {
    self.waiting.ticks -|= 1;
    for (&self.heaps) |*heap| heap.ticks -|= 1;
    if (!self.runs()) return;
    for (&self.sore) |*ticks| ticks.* -|= 1;
    self.quiet -|= 1;
    if (self.wait > 0) {
        self.wait -= 1;
        if (self.wait == 0) self.breaks_out(scene);
    }
    for (&self.rams, 0..) |*ram, i| {
        if (ram.state != .none) self.moves(scene, knocks, ram, i);
    }
}

// the ground gives where they come up
fn breaks_out(self: *Flock, scene: Scene) void {
    var heard = false;
    for (&self.rams) |*ram| if (ram.state == .hidden) {
        if (!heard) reach_din.thunder(scene, self.level, ram.at);
        heard = true;
        hooves(scene, fixed.from_floats(ram.at), 1 + @as(usize, self.level));
    };
}

fn moves(self: *Flock, scene: Scene, knocks: *Knocks, ram: *Ram, nth: usize) void {
    if (ram.state == .breaks) {
        ram.gone += 1;
        if (ram.gone >= breaks) ram.state = .none;
        return;
    }
    if (ram.state == .hidden and self.wait > 0) return;
    ram.air -|= 1;
    const way = whole(ram.way.way());
    const beside = [2]f32{ -way[1], way[0] };
    for (&ram.at, way) |*at, ahead| at.* += ahead * ram.speed;
    ram.left -= ram.speed;
    // they part for him wherever he has gone meanwhile
    const feet = fixed.px_float(scene.player.feet_middle());
    const off = [2]f32{ ram.at[0] - feet[0], ram.at[1] - feet[1] };
    const along = off[0] * way[0] + off[1] * way[1];
    const across = off[0] * beside[0] + off[1] * beside[1];
    const room: f32 = if (way[0] == 0) lane_free * upright_lane else lane_free;
    if (@abs(along) < 26 and @abs(across) < room) {
        const out: f32 = if (across >= 0) 1.5 else -1.5;
        for (&ram.at, beside) |*at, aside| at.* += aside * out;
    } else if (along > 20) {
        // past him they draw together on whom he rang
        const pull = @max(-0.5, @min(0.5, -across * 0.05));
        for (&ram.at, beside) |*at, aside| at.* += aside * pull;
    }
    const at = fixed.from_floats(ram.at);
    const walled = scene.solid.isSet(game_overworld.tile_index(fixed.px(at)));
    if (ram.state == .hidden) {
        // who would come out of a wall comes out before it
        if (walled) {
            if (ram.left <= 0) ram.state = .none;
            return;
        }
        ram.state = .runs;
        const dry = !scene.wetness.is_water(fixed.px(at));
        if (self.level >= heaps_from and dry) {
            self.heaps[nth] = .{ .at = ram.at, .ticks = Heap.lasts };
        }
    }
    ram.age += 1;
    if (walled) reach_din.falls(scene, self.level, ram.at);
    if (walled or ram.left <= 0) return falls_apart(scene, ram);
    if (ram.air == 0 and (ram.age + nth) % 10 == 0) hooves(scene, at, 1);
    if (ram.age >= born / 2) self.butts(scene, knocks, ram, at);
}

fn falls_apart(scene: Scene, ram: *Ram) void {
    ram.state = .breaks;
    hooves(scene, fixed.from_floats(ram.at), 3);
}

fn hooves(scene: Scene, at: @Vector(2, i32), count: usize) void {
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, count);
}

// px its head strikes ahead of its feet, half as wide as it is
const head = 12;
const half = 7;
const sore_for = 9;
// ticks: nearer together many butts are one noise
const between_shoves = 7;
const poise = 1;

fn butts(self: *Flock, scene: Scene, knocks: *Knocks, ram: *Ram, at: @Vector(2, i32)) void {
    const way = ram.way.way();
    const middle = fixed.px(at) + way * @as(@Vector(2, i32), @splat(head));
    const box = [4]i32{ middle[0] - half, middle[1] - half, 2 * half, 2 * half };
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i)) continue;
        if (!fixed.overlaps(box, mobs.body_of(i))) continue;
        const light = mobs.row(i).heft == .small;
        if (self.sore[i] > 0) {
            if (light and !ram.met and ram.air == 0) ram.air = leap;
            continue;
        }
        self.sore[i] = sore_for;
        ram.met = true;
        if (!self.hurt.isSet(i)) {
            self.hurt.set(i);
            const heard = reach_din.butt_id(scene, self.level);
            _ = fight_hit.hit_mob(scene, i, .flown, self.harm, poise, at, heard);
            system_fx_particle.blade_hit(scene, mobs.middle(i), mobs.foot_y(i), at);
            self.quiet = between_shoves;
        } else if (self.quiet == 0) {
            reach_din.shoves(scene, self.level, mobs.middle(i)[0]);
            self.quiet = between_shoves;
        }
        scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, self.level));
        if (!light) {
            reach_din.falls(scene, self.level, ram.at);
            return falls_apart(scene, ram);
        }
        if (!mobs.alive(i)) continue;
        knocks.hurl(scene, i, fixed.from_px(way), shove, Knocks.slam_harm(self.harm));
    }
}

const shove = fixed.sub(2.6);
