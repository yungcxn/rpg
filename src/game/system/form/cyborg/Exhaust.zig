//! his exhausts at body 2 and 3 breathe, seldom: in, held, one long breath of soot on the world

/// ticks since this breath began, 0: between two
age: u16 = 0,
/// the tick he draws the next one at: at once as he comes, then seldom
next: u32 = 0,
/// the frame it goes out at, set as it begins; a dash lets it go at once
out: u16 = 0,
quick: bool = false,
/// how many he drew: no two are alike
breath: u16 = 0,
/// the breath let go last, it hangs on when he is gone
plume: Plume = .{},
was_dashing: bool = false,
/// px across his feet stood at a frame ago
was_x: f32 = 0,
/// where the mouths lay last from his feet, as he looks now: a blow may hide them
known: [worn_pack.pipes_most]?[2]f32 = @splat(null),
known_dir: SheetStrip.Dir = .down,

const Exhaust = @This();

const std = @import("std");
const Held = @import("engine:audio/Held.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const stored = @import("../../../art/base/stored.zig");
const worn_pack = @import("../../../art/form/cyborg/worn_pack.zig");
const player_form_cyborg = @import("../../../player/form/cyborg.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../../player/look.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const art_form_cyborg_exhaust = @import("../../../art/form/cyborg/exhaust.zig");

/// the picked strip's frame
pub const frame_ticks = 2;

// from one breath to the next, about half a minute (the user 2026-12-27)
pub const gap_least = 25 * layout.ticks_per_second;
pub const gap_wander = 10 * layout.ticks_per_second;

/// frames of a breath: drawn in, held, let go (a slice of the plume a frame)
const Pace = struct { in: u16, held: u16, slices: u16 };
pub const slices_most = 11;
const at_rest: Pace = .{ .in = 17, .held = 4, .slices = slices_most };
const walking: Pace = .{ .in = 9, .held = 2, .slices = 7 };

pub const Slice = struct {
    from: [2]f32 = .{ 0, 0 },
    /// px a frame he takes it along
    drift: f32 = 0,
};

pub const Plume = struct {
    /// ticks since it began to go out
    age: u16 = std.math.maxInt(u16),
    slices: [slices_most][worn_pack.pipes_most]?Slice = @splat(@splat(null)),
    /// slices of the whole breath, those still to come too
    count: u16 = 0,
    big: f32 = 1,
    seed: u16 = 0,
    /// his back is turned: it rises before him
    before: bool = false,

    pub fn frame(plume: *const Plume) usize {
        return plume.age / frame_ticks;
    }

    pub fn gone(plume: *const Plume) bool {
        return plume.frame() >= plume.count + art_form_cyborg_exhaust.slice_life;
    }
};

pub fn pace(self: *const Exhaust) Pace {
    return if (self.quick) walking else at_rest;
}

pub fn frame(self: *const Exhaust) usize {
    return self.age / frame_ticks;
}

/// nothing under way, the next breath as he comes
pub fn reset(self: *Exhaust) void {
    self.age = 0;
    self.next = 0;
    self.plume.age = std.math.maxInt(u16);
}

/// after the player's update, every tick
pub fn step(self: *Exhaust, scene: Scene) void {
    self.plume.age +|= 1;
    const player = scene.player;
    const dashes = player.mode == .roll;
    defer self.was_dashing = dashes;
    if (!has_exhausts(player)) self.next = 0;
    if (!breathes(scene)) {
        self.age = 0;
        return;
    }
    if (self.age == 0) {
        if (scene.tick < self.next) return;
        self.begin(scene.tick, player.mode == .walk or player.mode == .run);
    }
    // a blow swings the pipes about: he holds his breath until it is over
    const strikes = player.mode == .attack;
    const full = self.age + 1 == self.out * frame_ticks;
    defer if (!(strikes and full)) {
        self.age +%= 1;
    };
    defer self.sounds(scene, dashes);
    const starts_dash = dashes and !self.was_dashing;
    if (starts_dash and self.frame() < self.out) self.out = @intCast(self.frame() + 1);
    // one under way comes out harder
    const last = self.out + self.pace().slices;
    if (starts_dash and self.frame() < last) self.plume.big = bigs.dash;
    if (self.age % frame_ticks != 0) return;
    const now = self.frame();
    const stands = stored.stand(player_look.sprite(player));
    const drift = std.math.clamp(stands[0] - self.was_x, -fastest, fastest) * taken_along;
    self.was_x = stands[0];
    self.look(player);
    const slices = self.pace().slices;
    if (now < self.out) return;
    const nth = now - self.out;
    if (nth == 0) self.let_go(player.dir == .up, dashes);
    if (nth < slices) {
        if (strikes) return;
        const at = [2]f32{ stands[0], stands[1] - player.hop_lift() };
        for (self.known, &self.plume.slices[nth]) |known, *slice| {
            const off = known orelse continue;
            slice.* = .{ .from = .{ at[0] + off[0], at[1] + off[1] }, .drift = drift };
        }
    } else {
        // the count of this tick makes it 0
        self.age = std.math.maxInt(u16);
    }
}

// the rockets hum there; they are heard before his breath
const voice = 3;
const draws_gain = .{ 0.15, 1.3 };
const draws_bend = .{ -2, 1 };
const quick_bend = Mixer.pitch_of(1);

fn sounds(self: *const Exhaust, scene: Scene, dashes: bool) void {
    const level = player_form_cyborg.body_level(scene.player) - 1;
    const lit = self.out - @min(self.out, self.pace().held + 2);
    const now = self.frame();
    if (now < lit) {
        const whole: f32 = @floatFromInt(lit * frame_ticks);
        const share = @as(f32, @floatFromInt(self.age)) / whole;
        const want = &scene.sounds.held[voice];
        if (want.loop == Held.none) want.* = .{
            .loop = @backingInt(arm_sound.id("cyborg_body_draw_hold", level, 0)),
            .gain = Mixer.gain_of(std.math.lerp(draws_gain[0], draws_gain[1], share) * own_gain),
            .pitch = Mixer.pitch_of(std.math.lerp(draws_bend[0], draws_bend[1], share)),
        };
        return;
    }
    if (self.age % frame_ticks != 0) return;
    const bend: i8 = if (self.quick) quick_bend else 0;
    if (now == lit) scene.put(arm_sound.id("cyborg_body_full", level, 0), set_gain, 0, bend);
    if (self.plume.age != 0) return;
    const great = arm_sound.id("cyborg_body_out_great", level, 0);
    const calm = arm_sound.id("cyborg_body_out", level, 0);
    scene.put(if (dashes) great else calm, set_gain, 0, if (dashes) 0 else bend);
}

// beside his arms' blows, as judged on its page
const own_gain = 0.65;
const set_gain = Mixer.gain_of(own_gain);

fn look(self: *Exhaust, player: *const Player) void {
    const dir = player_look.shown_dir(player);
    if (dir != self.known_dir) self.known = @splat(null);
    self.known_dir = dir;
    const seen = player_form_cyborg.mouths(player, player_look.shown_cell(player), .{ 0, 0 });
    for (seen, &self.known) |mouth, *known| known.* = mouth orelse known.*;
}

// px a frame no step of his is faster than, a way between two maps is
const fastest = 8;
const taken_along = 0.22;

/// what a dash, a walk and standing still make of it
const bigs = struct {
    const dash = 1.35;
    const walk = 0.72;
};

fn has_exhausts(player: *const Player) bool {
    return player.drawn_id() == .cyborg and player_form_cyborg.is_worn(player);
}

fn breathes(scene: Scene) bool {
    const player = scene.player;
    if (!has_exhausts(player)) return false;
    return player.mode != .morph and player.arms.deep == 0 and !scene.statuses.is_stiff(.player);
}

fn begin(self: *Exhaust, tick: u32, quick: bool) void {
    self.quick = quick;
    self.breath +%= 1;
    self.next = tick + gap_least + Rng.hash(tick, self.breath) % gap_wander;
    self.out = self.pace().in + self.pace().held;
}

fn let_go(self: *Exhaust, before: bool, dashes: bool) void {
    const calm: f32 = if (self.quick) bigs.walk else 1;
    self.plume = .{
        .age = 0,
        .count = self.pace().slices,
        .seed = self.breath,
        .before = before,
        .big = if (dashes) bigs.dash else calm,
    };
}

test {
    _ = @import("test_exhaust.zig");
}
