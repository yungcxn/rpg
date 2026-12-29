//! the bubble he bats off: it flies, bursts on whom it meets, takes one along, or grows by the next

const Ball = @This();

state: State = .none,
small: bool = false,
level: u2 = 1,
// the scene tick of the state's start, and of the strike (it sets as it flies)
tick: u32 = 0,
struck: u32 = 0,
dir: SheetStrip.Dir = .right,
from: [2]f32 = .{ 0, 0 },
at: [2]f32 = .{ 0, 0 },
r: f32 = 0,
// skins grown together, each may hold a foe
count: u8 = 0,
taken: [3]?u8 = @splat(null),
strays: [3]u8 = @splat(0),
more: bool = false,
// the line ran through it: the skins go one after the other
cracked: bool = false,
// the next one on its way into it
next: ?u32 = null,

const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Scene = @import("../../Scene.zig");
const Pipe = @import("../Pipe.zig");
const Bubble = @import("Bubble.zig");
const foe = @import("../foe.zig");
const arm_sound = @import("../arm_sound.zig");
const fight_hit = @import("../../fight/hit.zig");
const fixed = @import("engine:fixed.zig");

pub const State = enum { none, flies, rolls, lies };
const radii = [3]f32{ 12, 13, 9 };
const small_px = 6;
const grown = [3]f32{ 15, 19, 23 };
const speed_px = 4.5;
const flight_px = 150;
const roll_ticks = 48;
const roll_px = 44;
pub const joins_ticks = 10;
const waits_ticks = 60;
const cracks_ticks = 24;
const skin_ticks = 12;
const crack_lead = 10;
/// it stands under the weight, then rolls
const stands_ticks = 8;
/// cold and heavy, the ribbon's turning deeper; each ball that joins makes it deeper
const roll_pitch = Mixer.pitch_of(-3);
const join_pitches = [3]i8{ 0, Mixer.pitch_of(-3), Mixer.pitch_of(-5) };
const skin_damage = 22;
/// ticks one may take from beside the ball into its seat
const comes_most = 40;
/// the ball's middle over the ground as it flies
pub const flies_high = 13;

pub const Shot = struct { small: bool = false, nth: u8 = 0, of: u8 = 1 };

pub fn launch(self: *Ball, pipe: *Pipe, scene: Scene, shot: Shot) void {
    const level = Pipe.level_of(scene);
    // struck hot it only flies, a big one sets under the pipe
    if (!shot.small) arm_sound.play_tuned(scene.sounds, "cyborg_pipe_sets", level - 1);
    const from = Pipe.ahead_of(scene, Bubble.mouth_px + 10);
    pipe.show(scene, .{ .kind = .touch, .at = from, .high = flies_high });
    if (shot.nth > 0 and self.state == .lies) {
        self.next = scene.tick;
        self.from = from;
        self.more = shot.nth + 1 < shot.of;
        return;
    }
    self.* = .{ .state = .flies, .small = shot.small, .level = level, .tick = scene.tick };
    self.struck = scene.tick;
    self.dir = scene.player.dir;
    self.from = from;
    self.at = from;
    self.r = if (shot.small) small_px else radii[level - 1];
    self.more = shot.nth + 1 < shot.of;
}

pub fn step(self: *Ball, pipe: *Pipe, scene: Scene) void {
    switch (self.state) {
        .none => {},
        .flies => self.flies(pipe, scene),
        .rolls => self.rolls(pipe, scene),
        .lies => self.lies(pipe, scene),
    }
}

fn go(self: *Ball, px: f32) void {
    const ahead = self.dir.ahead();
    self.at = .{ self.at[0] + ahead[0] * px, self.at[1] + ahead[1] * px };
}

// the nearest foe its round meets on the ground, none it holds
fn meets(self: *const Ball, scene: Scene, wide: f32) ?usize {
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or self.holds(i)) continue;
        const ground = Pipe.ground_of(scene, i);
        const x = ground[0] - self.at[0];
        const y = ground[1] - self.at[1];
        if (@abs(x) <= wide and @abs(y) <= wide) return i;
    }
    return null;
}

fn shoves_things(self: *const Ball, scene: Scene, wide: f32) void {
    const size: i32 = @intFromFloat(2 * wide);
    fight_hit.hit_objects(scene, fixed.box_about(Pipe.subpixels(self.at), @splat(size)), .flown);
}

fn holds(self: *const Ball, i: usize) bool {
    for (self.taken) |held| if (held) |mob| if (mob == i) return true;
    return false;
}

fn flies(self: *Ball, pipe: *Pipe, scene: Scene) void {
    self.go(speed_px);
    self.shoves_things(scene, self.r + 4);
    const i = self.meets(scene, self.r + 4) orelse {
        const gone = @as(f32, @floatFromInt(scene.tick - self.tick)) * speed_px;
        if (gone >= flight_px) self.bursts(pipe, scene, 0);
        return;
    };
    if (self.small) {
        self.state = .none;
        pipe.hot(scene, i, 12, 2, 13, "splash1");
        return pipe.lay(scene, i, 1);
    }
    if (!Pipe.closes(scene.mobs, i)) {
        self.state = .none;
        const damage = scene_damage(self.level);
        if (pipe.breaks(scene, i, 2, "burst")) return pipe.hot(scene, i, damage, 6, 15, "burst");
        return pipe.hot(scene, i, damage, 6, 15, "hotburst");
    }
    if (self.level == 1 or !foe.takes(scene, i)) {
        return self.bursts(pipe, scene, scene_damage(self.level));
    }
    self.take(scene, i);
    self.tick = scene.tick;
    self.state = if (self.level == 2) .rolls else .lies;
}

fn scene_damage(level: u2) u16 {
    return if (level == 1) 40 else 45;
}

fn take(self: *Ball, scene: Scene, i: usize) void {
    for (&self.taken, &self.strays) |*held, *strays| if (held.* == null) {
        held.* = @intCast(i);
        strays.* = 0;
        break;
    };
    self.count = @max(1, self.count);
    // it thuds into the glass
    Pipe.sound(scene, "kneel", self.at, 0);
}

/// where foe k hangs in the ball, off its middle on the ground and up: one a side, the third on top
pub fn seat(self: *const Ball, k: usize) [2]f32 {
    if (self.count < 2) return .{ 0, self.r * 0.4 };
    return ([3][2]f32{
        .{ -0.42 * self.r, 0.3 * self.r },
        .{ 0.42 * self.r, 0.3 * self.r },
        .{ 0, 0.95 * self.r },
    })[k];
}

fn carry(self: *Ball, scene: Scene) void {
    for (&self.taken, &self.strays, 0..) |*held, *strays, k| if (held.*) |i| {
        const at = .{ self.at[0] + self.seat(k)[0], self.at[1] };
        if (!Bubble.hold_at(scene, i, at, strays, comes_most)) held.* = null;
    };
}

// under the weight it stands a moment, then faster and faster into the next one
fn rolls(self: *Ball, pipe: *Pipe, scene: Scene) void {
    const age = scene.tick - self.tick;
    self.r = @min(16, self.r + 0.4);
    const now: f32 = @floatFromInt(age);
    if (age == stands_ticks) Pipe.sound_bent(scene, "whirl", self.at, 0, roll_pitch);
    if (age > stands_ticks) {
        const rest = roll_ticks - stands_ticks;
        self.go(roll_px * 2 * (now - stands_ticks) / (rest * (rest + 1)));
    }
    self.carry(scene);
    self.shoves_things(scene, self.r + 2);
    const met = age > stands_ticks and self.meets(scene, self.r + 2) != null;
    if (met or age >= roll_ticks) self.bursts(pipe, scene, scene_damage(2));
}

// it lies till the last one is struck into it; then a skin goes a burst, each lets one foe go
fn lies(self: *Ball, pipe: *Pipe, scene: Scene) void {
    if (self.next) |sent| if (scene.tick - sent >= joins_ticks) {
        self.next = null;
        self.tick = scene.tick;
        self.count = @min(3, self.count + 1);
        pipe.show(scene, .{ .kind = .clink, .at = self.at, .high = 14 });
        Pipe.sound_bent(scene, "crack", self.at, 0, join_pitches[self.count - 1]);
        if (self.meets(scene, self.r + 28)) |i| if (Pipe.closes(scene.mobs, i)) self.take(scene, i);
    };
    const age = scene.tick - self.tick;
    const goal = grown[self.count - 1];
    if (age < 26 and self.count > 1 and self.more_skins()) self.go(18 * eased(age));
    self.r += (goal - self.r) * 0.25;
    self.carry(scene);
    const first: u32 = if (self.more or self.next != null) waits_ticks else cracks_ticks;
    if (age == first - crack_lead and !self.cracked) {
        self.cracked = true;
        Pipe.sound(scene, "crack", self.at, 0);
    }
    if (age < first) return;
    self.more = false;
    self.count -= 1;
    const skin = self.count;
    self.taken[skin] = null;
    const r = self.r;
    pipe.show(scene, .{ .kind = .skin, .at = self.at, .high = r, .size = r, .seed = skin });
    if (skin > 0) {
        self.strikes(pipe, scene, skin_damage, "burst");
    } else self.strikes(pipe, scene, skin_damage, "burst_great");
    self.tick = scene.tick - cracks_ticks + skin_ticks;
    if (self.count == 0) {
        self.state = .none;
        pipe.home_tick = scene.tick + 16;
    }
}

// not yet bursting: a burst sets `more` false and turns the clock back
fn more_skins(self: *const Ball) bool {
    return self.taken[self.count - 1] != null or self.more;
}

// shares of a way that add up to one over 26 ticks, the first the longest
fn eased(age: u32) f32 {
    return @as(f32, @floatFromInt(26 - age)) / (26 * 27 / 2);
}

// one sound however many it meets, from its middle
fn strikes(
    self: *const Ball,
    pipe: *Pipe,
    scene: Scene,
    damage: u16,
    comptime name: []const u8,
) void {
    const wide = self.r + 8;
    self.shoves_things(scene, wide);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const ground = Pipe.ground_of(scene, i);
        if (@abs(ground[0] - self.at[0]) > wide or @abs(ground[1] - self.at[1]) > wide) continue;
        _ = pipe.breaks(scene, i, 1, name);
        if (scene.mobs.alive(i)) Pipe.strike(scene, i, damage, 6, name, 0);
    }
    Pipe.sound(scene, name, self.at, 0);
}

fn bursts(self: *Ball, pipe: *Pipe, scene: Scene, damage: u16) void {
    self.state = .none;
    pipe.show(scene, .{ .kind = .ball, .at = self.at, .high = flies_high, .size = self.r });
    if (damage == 0) return Pipe.sound(scene, "burst", self.at, 0);
    self.strikes(pipe, scene, damage, "burst_great");
}
