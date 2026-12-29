//! the cyborg's pipe in the run: hot glass laid on foes, the bubbles, what breaks them

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
coats: [coat_most]Coat = @splat(.{}),
bursts: [burst_most]Burst = @splat(.{}),
next_burst: u8 = 0,
whip: Whip = .{},
bubble: Bubble = .{},
ball: Ball = .{},
// the splinters came home into the pipe: the next lash lays a layer more (level 3)
loaded: bool = false,
// the tick they are nearly home: their tinkle ends as the last is in
home_tick: ?u32 = null,
splinters: Due = .{},
kneels: Due = .{},

const Pipe = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_pipe = @import("../../fight/form/cyborg/pipe.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const arm_sound = @import("arm_sound.zig");
const foe = @import("foe.zig");
const Bubble = @import("Pipe/Bubble.zig");
const Ball = @import("Pipe/Ball.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Staff = @import("Staff.zig");

/// ticks a frame of the page's strips lasts
pub const tick_frames = 2;
const coat_most = 8;
const burst_most = 12;
/// a coat falls off after six seconds; so many ticks after the last lash it is set
const coat_ticks = 360;
const set_ticks = 24;
/// a layer more on the foe is so much more harm as it breaks
const layer_damage = 14;
const kneel_ticks = 48;
/// from a break of level 3 till its splinters are in the pipe
pub const home_ticks = 28;
/// a sound some ticks after its cause: splinters fly on to who stands behind, a big foe's knees go
const Due = struct { tick: ?u32 = null, at: [2]f32 = .{ 0, 0 } };
const splinters_fly = 14;
const falls_to_knees = 4;
/// what sounds again sounds a little apart, as arm_sound does
const apart: u8 = Mixer.pitch_of(0.4);
/// a thrust of cold glass, under the hot whip
const thrust_pitch = Mixer.pitch_of(-4);

/// glass on a foe: full, the oldest coat makes room
pub const Coat = struct {
    live: bool = false,
    mob: u8 = 0,
    layers: u8 = 0,
    // where it was hit from
    dir: SheetStrip.Dir = .right,
    // the first and the last lash that laid it
    from: u32 = 0,
    laid: u32 = 0,

    pub fn set(coat: Coat, tick: u32) bool {
        return tick -| coat.laid >= set_ticks;
    }
};

pub const Kind = enum { splash, coat, ball, hot, skin, touch, clink };
/// what flies off a blow, the oldest one's place taken: its ground, how high over it (px)
pub const Burst = struct {
    live: bool = false,
    kind: Kind = .splash,
    level: u2 = 1,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    high: f32 = 0,
    size: f32 = 0,
    seed: u8 = 0,
    dir: SheetStrip.Dir = .right,
    // whose coat sprang, and how thick it was
    mob: ?u8 = null,
    layers: u8 = 0,
};
pub const burst_ticks = 92;

/// the lash in the air: where its end lands
const Whip = struct {
    live: bool = false,
    move: combat.Move = .light1,
    level: u2 = 1,
    tick: u32 = 0,
    from: [2]f32 = .{ 0, 0 },
    far: f32 = 0,
    dir: SheetStrip.Dir = .right,
    met: bool = false,
};
/// thrown so many ticks ago it is blue
const whip_sets = 14;
const reach = [3]f32{ 62, 78, 100 };
const long_reach = 112;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Pipe, _: Context) void {
    if (!self.awake) return;
    for (&self.coats) |*coat| coat.live = false;
    for (&self.bursts) |*burst| burst.live = false;
    self.whip.live = false;
    self.bubble.live = false;
    self.ball.state = .none;
    self.loaded = false;
    self.awake = false;
}

pub fn step(self: *Pipe, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const fights = context.held == .pipe and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    for (&self.coats) |*coat| {
        const gone = scene.tick -| coat.laid >= coat_ticks or
            coat.mob >= scene.mobs.n or !scene.mobs.alive(coat.mob);
        if (gone) coat.live = false;
        if (coat.live and scene.tick == coat.laid + set_ticks and !self.trails(coat)) {
            rings(scene, ground_of(scene, coat.mob));
        }
    }
    const whip = &self.whip;
    if (whip.live and !whip.met and scene.tick == whip.tick + whip_sets) rings(scene, whip.from);
    self.ball.step(self, scene);
    if (scene.tick == self.home_tick) {
        arm_sound.play_tuned(scene.sounds, "cyborg_pipe_home", level_of(scene) - 1);
    }
    if (scene.tick == self.splinters.tick) sound(scene, "hit2", self.splinters.at, 0);
    if (scene.tick == self.kneels.tick) sound(scene, "kneel", self.kneels.at, 0);
    if (!fights) {
        self.bubble.live = false;
        return;
    }
    const tick = player.mode_ticks;
    const move = player.move;
    // hurt as he blew, the next press on its way: his breath is gone
    const lights = combat.is_light(move) or move == fight_form_cyborg_pipe.whirls or
        move == fight_form_cyborg_pipe.throws;
    if (lights) self.bubble.live = false;
    if (move == .light1 or move == .light2 or move == fight_form_cyborg_pipe.throws) {
        self.lashes(scene, tick, 10);
    } else if (move == .light3) {
        self.stabs(scene, tick);
    } else if (move == fight_form_cyborg_pipe.whirls) {
        if (tick % 28 == 1) own_sound(scene, "whirl", tick / 28);
    } else self.bubble.step(self, scene, tick);
}

pub fn level_of(scene: Scene) u2 {
    return @min(scene.player.gain + 1, 3);
}

/// a sound from him: the pipe, his breath
pub fn own_sound(scene: Scene, comptime name: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_pipe_" ++ name, level_of(scene) - 1, nth);
}

/// a sound of glass from where it is
pub fn sound(scene: Scene, comptime name: []const u8, at: [2]f32, nth: usize) void {
    sound_bent(scene, name, at, nth, scene.wander(apart));
}

pub fn sound_bent(
    scene: Scene,
    comptime name: []const u8,
    at: [2]f32,
    nth: usize,
    pitch: i8,
) void {
    arm_sound.heard(scene, id_of(scene, name, nth), at, pitch);
}

fn id_of(scene: Scene, comptime name: []const u8, nth: usize) recipe.Id {
    return arm_sound.id("cyborg_pipe_" ++ name, level_of(scene) - 1, nth);
}

// the tick of glass gone cold: a note, never bent
fn rings(scene: Scene, at: [2]f32) void {
    sound_bent(scene, "sets", at, 0, 0);
}

// of the coats one lash laid, two ticks apart, only the first rings as it sets
fn trails(self: *const Pipe, coat: *const Coat) bool {
    for (&self.coats) |*other| if (other.live and other.laid + 2 == coat.laid) return true;
    return false;
}

pub fn subpixels(at: [2]f32) @Vector(2, i32) {
    return fixed.from_px(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
}

/// whom it stays round: hot glass bursts on what no hand holds
pub fn closes(mobs: anytype, i: usize) bool {
    return foe.light(mobs, i) and !foe.slips(mobs, i);
}

/// how far beside his line a foe is still met, px: foes are wider than deep
fn lane(scene: Scene) f32 {
    return if (scene.player.dir.ahead()[1] == 0) 13 else 18;
}

// the ground of his line as far as `far` px
fn line_to(scene: Scene, far: f32) [4]i32 {
    return Staff.ahead_of(scene.player, 0, @intFromFloat(far), @intFromFloat(lane(scene)));
}

/// foe i's ground on his line: ahead of his feet and beside it, px
pub fn on_line(scene: Scene, i: usize) [2]f32 {
    return on_line_at(scene, ground_of(scene, i));
}

/// a point of the ground the same way
pub fn on_line_at(scene: Scene, at: [2]f32) [2]f32 {
    const feet = fixed.px_float(scene.player.feet_middle());
    const way = [2]f32{ at[0] - feet[0], at[1] - feet[1] };
    const ahead = scene.player.dir.ahead();
    return .{ way[0] * ahead[0] + way[1] * ahead[1], @abs(way[0] * ahead[1] - way[1] * ahead[0]) };
}

/// the nearest foe on his line past `from` and up to `to`
pub fn next_on(scene: Scene, from: f32, to: f32) ?usize {
    var best: ?usize = null;
    var near = to;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const at = on_line(scene, i);
        if (at[0] <= from or at[0] > near or at[1] > lane(scene)) continue;
        near = at[0];
        best = i;
    }
    return best;
}

/// a point `far` px ahead of his feet, on the ground
pub fn ahead_of(scene: Scene, far: f32) [2]f32 {
    const feet = fixed.px_float(scene.player.feet_middle());
    const ahead = scene.player.dir.ahead();
    return .{ feet[0] + ahead[0] * far, feet[1] + ahead[1] * far };
}

pub fn ground_of(scene: Scene, i: usize) [2]f32 {
    return fixed.px_float(scene.mobs.feet(i));
}

pub fn show(self: *Pipe, scene: Scene, burst: Burst) void {
    var out = burst;
    out.live = true;
    out.level = level_of(scene);
    out.tick = scene.tick;
    out.dir = scene.player.dir;
    self.bursts[self.next_burst] = out;
    self.next_burst = (self.next_burst + 1) % burst_most;
}

/// foe i struck, heard from where it stands; felled by anything but a break it goes to pieces
pub fn strike(
    scene: Scene,
    i: usize,
    damage: u16,
    poise: u8,
    comptime name: []const u8,
    nth: usize,
) void {
    const from = scene.player.feet_middle();
    const at = ground_of(scene, i);
    const own = id_of(scene, name, nth);
    _ = fight_hit.hit_mob(scene, i, .flown, damage, poise, from, own);
    const shatters = comptime std.mem.startsWith(u8, name, "burst");
    if (shatters or scene.mobs.alive(i)) return sound(scene, name, at, nth);
    sound(scene, "out", at, 0);
}

pub fn coat_on(self: *Pipe, i: usize) ?*Coat {
    for (&self.coats) |*coat| if (coat.live and coat.mob == i) return coat;
    return null;
}

/// hot glass on foe i: `more` layers, never past the level; on a set coat it runs again
pub fn lay(self: *Pipe, scene: Scene, i: usize, more: u8) void {
    const most: u8 = level_of(scene);
    const coat = self.coat_on(i) orelse fresh: {
        var oldest = &self.coats[0];
        for (&self.coats) |*coat| {
            if (!coat.live) break :fresh coat;
            if (coat.laid < oldest.laid) oldest = coat;
        }
        break :fresh oldest;
    };
    if (!coat.live or coat.mob != i) {
        coat.* = .{ .live = true, .mob = @intCast(i), .from = scene.tick };
    }
    coat.layers = @min(most, coat.layers + more);
    coat.laid = scene.tick;
    coat.dir = scene.player.dir;
}

// the lash flies as the wind up ends, two frames later it lands: a foe further along two more
fn lashes(self: *Pipe, scene: Scene, tick: u32, thrown: u32) void {
    const spec = scene.player.spec();
    const level = level_of(scene);
    const move = scene.player.move;
    const long = move == fight_form_cyborg_pipe.throws;
    if (tick == thrown) {
        self.whip = .{ .live = true, .move = move, .level = level, .tick = scene.tick };
        self.whip.from = ahead_of(scene, 0);
        self.whip.dir = scene.player.dir;
        self.whip.far = if (long) long_reach else reach[level - 1];
        var last: f32 = 0;
        for (0..most_met(move, level)) |_| {
            const i = next_on(scene, last, self.whip.far) orelse break;
            last = on_line(scene, i)[0];
        }
        if (last > 0 and !long) self.whip.far = last;
        own_sound(scene, "lash", @intFromBool(move == .light2));
    }
    if (tick <= thrown + 4) self.whip.from = ahead_of(scene, 0);
    if (tick < thrown + 4 or (tick - thrown) % 2 != 0) return;
    const nth = (tick - thrown - 4) / 2;
    if (nth >= most_met(move, level)) return;
    fight_hit.hit_objects(scene, line_to(scene, self.whip.far), .flown);
    var last: f32 = 0;
    var found: usize = 0;
    for (0..nth + 1) |_| {
        found = next_on(scene, last, self.whip.far + 4) orelse return;
        last = on_line(scene, found)[0];
    }
    const whole: u8 = if (long) level else 1;
    self.lay(scene, found, whole + @intFromBool(self.loaded));
    if (nth + 1 == most_met(move, level)) self.loaded = false;
    self.whip.met = true;
    strike(scene, found, spec.damage, spec.poise, "splash1", nth);
    self.show(scene, .{ .at = ground_of(scene, found), .high = 11, .seed = @intCast(5 + nth * 3) });
}

/// how many foes on the line a lash reaches
fn most_met(move: combat.Move, level: u2) usize {
    if (move == .light1) return 1;
    return if (move == .light2) level else 5;
}

// the stab: the first foe it meets; a set coat breaks, from level 2 on every other set one along
// the line after it, level 1 throws the splinters into who stands behind
fn stabs(self: *Pipe, scene: Scene, tick: u32) void {
    const spec = scene.player.spec();
    if (tick < spec.windup or (tick - spec.windup) % 2 != 0) return;
    const level = level_of(scene);
    const past = tick - spec.windup;
    if (past == 0) {
        fight_hit.hit_objects(scene, line_to(scene, 50), .flown);
        const i = next_on(scene, 0, 50) orelse {
            const mouth = ahead_of(scene, Bubble.mouth_px);
            return sound_bent(scene, "lash", mouth, 0, thrust_pitch);
        };
        const at = ground_of(scene, i);
        const behind = next_on(scene, on_line(scene, i)[0], on_line(scene, i)[0] + 60);
        const broke = self.breaks(scene, i, 0, "burst_great");
        if (!broke) return strike(scene, i, spec.damage, spec.poise, "crack", 0);
        if (scene.mobs.alive(i)) strike(scene, i, spec.damage, spec.poise, "burst_great", 0);
        if (level == 1) if (behind) |k| {
            self.splinters = .{ .tick = scene.tick + splinters_fly, .at = ground_of(scene, k) };
            strike(scene, k, 10, 2, "burst_great", 0);
        };
        scene.player.landed = true;
        // one break, heard from where the coat sprang
        return sound(scene, "burst_great", at, 0);
    }
    if (level == 1 or !scene.player.landed) return;
    if (past != 2 and past % 4 != 0) return;
    const i = self.next_set(scene) orelse return;
    if (past == 2) return sound(scene, "crack", ground_of(scene, i), 0);
    _ = self.breaks(scene, i, @intCast(i % 3), "burst");
}

// a foe on his line whose coat is set: the break runs on to it
fn next_set(self: *Pipe, scene: Scene) ?usize {
    for (0..scene.mobs.n) |i| {
        const at = on_line(scene, i);
        const coat = self.coat_on(i) orelse continue;
        if (at[0] < 0 or at[0] > long_reach + 12 or at[1] > lane(scene)) continue;
        if (coat.set(scene.tick)) return i;
    }
    return null;
}

/// a set coat goes to pieces: harm a layer; a big foe's guard goes with it
pub fn breaks(self: *Pipe, scene: Scene, i: usize, seed: u8, comptime name: []const u8) bool {
    const coat = self.coat_on(i) orelse return false;
    if (!coat.set(scene.tick)) return false;
    coat.live = false;
    const layers: u16 = coat.layers;
    const big = !foe.light(scene.mobs, i);
    self.show(scene, .{
        .kind = .coat,
        .at = ground_of(scene, i),
        .high = 11,
        .seed = seed + 4,
        .mob = coat.mob,
        .layers = coat.layers,
    });
    strike(scene, i, layer_damage * layers, if (big) 10 else 6, name, 0);
    if (level_of(scene) == 3) {
        self.loaded = true;
        self.home_tick = scene.tick + home_ticks;
    }
    return true;
}

/// hot glass in the face: it burns, a big foe goes down on its knees
pub fn hot(
    self: *Pipe,
    scene: Scene,
    i: usize,
    damage: u16,
    poise: u8,
    size: f32,
    comptime name: []const u8,
) void {
    const big = !foe.light(scene.mobs, i);
    self.show(scene, .{ .kind = .hot, .at = ground_of(scene, i), .high = 12, .size = size });
    strike(scene, i, damage, if (big) poise * 3 else poise, name, 0);
    if (big and scene.mobs.alive(i)) {
        scene.mobs.grab(i, scene.player.feet_middle(), kneel_ticks);
        foe.wind(scene, i, kneel_ticks);
        self.kneels = .{ .tick = scene.tick + falls_to_knees, .at = ground_of(scene, i) };
    }
}

test {
    _ = @import("test_pipe.zig");
}
