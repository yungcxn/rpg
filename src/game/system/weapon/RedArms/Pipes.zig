//! Red Arms heard: each limb a pipe, a deeper one for a bigger fire; what burns on holds its note

const Pipes = @This();

/// blows that met somebody, posts that lashed out: repeats take turns
blows: u8 = 0,
posts: u8 = 0,
/// the fire in his hand a tick ago
size: u2 = alien_arms.smallest,
/// ticks until a foe's fire is with him, 0: none runs
runs: u8 = 0,

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const alien_arms = @import("../../../fight/form/alien/arms.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "alien_redarms_";
/// a little under the cyborg's arms: at the third level a blow is three pipes at once (zig build
/// listen); the shares in the set are the user's pick
const set_gain = Mixer.gain_of(0.55);

/// the held voices: the ring or the fed fire, the one that flies
const his_voice = 0;
const flight_voice = 1;

const Word = enum {
    hand,
    wind,
    plant,
    up,
    second,
    home,
    leap,
    out,
    call,
    take,
    burst_great,
    land_great,
    skip,
};
const Sized = enum { lash, hit, grow };

pub fn say(scene: Scene, comptime word: Word) void {
    put(scene, arm_sound.id(set ++ @tagName(word), level_of(scene), 0), 0);
}

/// `word` where it happens, px
pub fn say_from(scene: Scene, comptime word: Word, at: [2]f32) void {
    const sound = arm_sound.id(set ++ @tagName(word), level_of(scene), 0);
    const gain = gain_at(scene, at);
    if (gain > 0) scene.play_pitched(sound, fixed.from_floats(at)[0], gain, 0);
}

fn put(scene: Scene, sound: recipe.Id, nth: usize) void {
    scene.put(sound, set_gain, 0, arm_sound.pitch(nth));
}

// fainter the farther off, px
fn gain_at(scene: Scene, at: [2]f32) u8 {
    const off = fixed.from_floats(at) - scene.player.feet_middle();
    const near = @as(u16, audio_sfx.gain_of(vecmath.len(fixed.to_float(off))));
    return @intCast(near * set_gain / Mixer.full);
}

pub fn lashes(scene: Scene, size: u2) void {
    put(scene, sized(scene, .lash, size, 0), 0);
}

/// what a struck foe is told: `lands` plays the same one, once for all it met
pub fn hit_id(self: *const Pipes, scene: Scene) recipe.Id {
    return sized(scene, .hit, scene.player.alien.coal.size, self.blows);
}

pub fn lands(self: *Pipes, scene: Scene) void {
    put(scene, self.hit_id(scene), self.blows);
    self.blows +%= 1;
}

pub fn post(self: *Pipes, scene: Scene) void {
    put(scene, arm_sound.id(set ++ "post", level_of(scene), self.posts), self.posts);
    self.posts +%= 1;
}

/// a foe's fire is off to him, it takes `ticks`
pub fn called(self: *Pipes, scene: Scene, at: [2]f32, ticks: u8) void {
    say_from(scene, .call, at);
    self.runs = ticks;
}

/// each tick the weapon is his
pub fn step(self: *Pipes, scene: Scene, feeds: bool) void {
    const player = scene.player;
    const size = player.alien.coal.size;
    if (size > self.size) put(scene, sized(scene, .grow, size, 0), 0);
    self.size = size;
    if (player.events.rolled) say(scene, .leap);
    // a blow taken puts his fire out
    if (player.reeled == 1) say(scene, .out);
    if (!feeds) self.runs = 0;
    if (self.runs == 0) return;
    self.runs -= 1;
    if (self.runs == 0) say(scene, .take);
}

/// how loud and how high a held voice comes and goes over `ticks`, as on its page
const Swell = struct { ticks: f32, share: [2]f32, bend: [2]f32 = .{ 0, 0 } };
const ring_swells: Swell = .{ .ticks = 84, .share = .{ 0.6, 1.2 } };
const feed_swells: Swell = .{ .ticks = 112, .share = .{ 0.45, 1.5 }, .bend = .{ -2, 1 } };

/// stated every tick of his move, a hit stop's too
pub fn holds(scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack) return;
    const level = level_of(scene);
    if (player.move == alien_arms.ring) {
        hold(scene, arm_sound.id(set ++ "ring_hold", level, 0), ring_swells);
    } else if (player.move == alien_arms.feeds) {
        hold(scene, arm_sound.id(set ++ "feed_hold", level, 0), feed_swells);
    }
}

fn hold(scene: Scene, sound: recipe.Id, swell: Swell) void {
    const ticks: f32 = @floatFromInt(scene.player.mode_ticks);
    const way = @min(1, ticks / swell.ticks);
    const share = swell.share[0] + (swell.share[1] - swell.share[0]) * way;
    scene.sounds.held[his_voice] = .{
        .loop = @backingInt(sound),
        .gain = @intFromFloat(@min(Mixer.full, share * set_gain)),
        .pitch = Mixer.pitch_of(swell.bend[0] + (swell.bend[1] - swell.bend[0]) * way),
    };
}

/// stated every tick a fire he threw is in the air, px
pub fn flies(scene: Scene, at: [2]f32) void {
    scene.sounds.held[flight_voice] = .{
        .loop = @backingInt(arm_sound.id(set ++ "fly_hold", level_of(scene), 0)),
        .gain = gain_at(scene, at),
        .pan = scene.pan_at(fixed.from_floats(at)[0]),
    };
}

// also with another weapon in his hands: what flies flies on
fn level_of(scene: Scene) usize {
    return scene.skilltree.blade_gain(.redarms);
}

fn sized(scene: Scene, comptime word: Sized, size: u2, nth: usize) recipe.Id {
    const level = level_of(scene);
    return switch (@max(size, if (word == .grow) 2 else 1)) {
        inline 1...3 => |n| if (word == .grow and n == 1)
            unreachable
        else
            arm_sound.id(set ++ @tagName(word) ++ .{'0' + @as(u8, n)}, level, nth),
        else => unreachable,
    };
}
