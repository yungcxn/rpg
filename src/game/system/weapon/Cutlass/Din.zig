//! the cutlass, pistol and coin heard: a word of their set for each deed, on the tick it is seen

const Din = @This();

waits: [waits_most]Wait = @splat(.{}),
said: std.EnumArray(Word, Said) = .initFill(.{}),

const std = @import("std");
const flip = @import("../../../art/form/pirate/pistol/flip.zig");
const grave = @import("../../../art/form/pirate/pistol/grave.zig");
const mark = @import("../../../art/form/pirate/pistol/mark.zig");
const quarters = @import("../../../art/form/pirate/pistol/quarters.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

/// 2 db under where the arms' sets stand: his volley and the held light were over gun and anchor
const set_gain = Mixer.gain_of(0.52);

/// the set's own words, a line of its recipe each
pub const Word = enum {
    press,
    cut,
    cutfull,
    cutfull_great,
    hit,
    part1,
    part2,
    ready,
    in,
    up,
    tail,
    head,
    shot,
    shotfull,
    hitfull,
    opens,
    opens_great,
    breaks,
    burns,
    burns_great,
    turns,
    caught,
    out,
    plates,
    kept,
    knee,
    rises,
    grave,
    throws,
    whirl,
    draw,
    thrown,
    lost,
    struck,

    // ticks in which a second one is the same: of many foes one rings a blow. a shot is always its
    // own, but for the other hand's; who lives through a wild volley kneels and burns for the rest
    fn anew_after(word: Word) u32 {
        return switch (word) {
            .shot, .shotfull => 1,
            .kept => 14,
            .press, .cut, .cutfull, .cutfull_great, .hit, .part1, .part2, .ready, .in, .up => 6,
            .tail, .head, .hitfull, .opens, .opens_great, .breaks, .burns, .burns_great => 6,
            .turns, .caught, .out, .plates, .knee, .rises, .grave, .throws, .whirl => 6,
            .draw, .thrown, .lost, .struck => 6,
        };
    }
};

const Wait = struct {
    word: Word = .press,
    /// null: free
    at: ?u32 = null,
    level: u2 = 0,
    /// field px; null: at him
    from: ?[2]f32 = null,
};

const Said = struct { at: ?u32 = null, nth: u8 = 0 };

/// one more than these is not heard
const waits_most = 16;
/// repeats within so many ticks take turns
const row_ticks = 60;
const frame_ticks = 2;

const falls_after = mark.bites_after * frame_ticks;
const breaks_after = quarters.whole_for * frame_ticks;
const digs_after = quarters.sinks_after * frame_ticks;
const throws_after = digs_after + grave.throws_after * frame_ticks;
// from the ball he lived through, as his body is drawn: down on his knee, burning, up again
const knee_after = 6;
const burns_after = 14;
const rises_after = 26;

/// what waits is never heard, what was said is forgotten
pub fn hushes(din: *Din) void {
    for (&din.waits) |*one| one.at = null;
    for (&din.said.values) |*one| one.at = null;
}

/// at him, now
pub fn says(din: *Din, scene: Scene, word: Word) void {
    din.later(scene, word, 0, null);
}

/// where it happens, now
pub fn there(din: *Din, scene: Scene, word: Word, from: [2]f32) void {
    din.later(scene, word, 0, from);
}

/// `wait` ticks from now
pub fn later(din: *Din, scene: Scene, word: Word, wait: u32, from: ?[2]f32) void {
    const at = scene.tick +% wait;
    if (din.crowded(word, at)) return;
    const one: Wait = .{ .word = word, .at = at, .level = scene.player.gain, .from = from };
    if (wait == 0) return din.plays(scene, one);
    for (&din.waits) |*slot| if (slot.at == null) {
        slot.* = one;
        return;
    };
}

fn crowded(din: *const Din, word: Word, at: u32) bool {
    const near = word.anew_after();
    if (din.said.getPtrConst(word).at) |last| if (at -% last < near) return true;
    for (&din.waits) |*one| if (one.word == word) {
        if (one.at) |due| if (@max(due, at) - @min(due, at) < near) return true;
    };
    return false;
}

fn plays(din: *Din, scene: Scene, one: Wait) void {
    const last = din.said.getPtr(one.word);
    const in_row = if (last.at) |at| scene.tick -% at < row_ticks else false;
    last.* = .{ .at = scene.tick, .nth = if (in_row) last.nth +% 1 else 0 };
    // its flight ends on its landing: never bent
    const nth: u8 = if (one.word == .up) 0 else last.nth;
    const sound = switch (one.word) {
        inline else => |word| arm_sound.id("cutlass_" ++ @tagName(word), one.level, nth),
    };
    const off = arm_sound.pitch(nth);
    if (one.from) |at| return arm_sound.heard_at(scene, sound, at, off, set_gain);
    scene.sounds.put(sound, set_gain, 0, off);
}

/// what falls due on this tick
pub fn step(din: *Din, scene: Scene) void {
    for (&din.waits) |*slot| {
        const due = slot.at orelse continue;
        if (scene.tick < due) continue;
        const one = slot.*;
        slot.at = null;
        din.plays(scene, one);
    }
}

pub fn any_waits(din: *const Din) bool {
    for (&din.waits) |*one| if (one.at != null) return true;
    return false;
}

/// a part of an x falls on a foe; one blow closes the x of many: that is heard, not the first parts
pub fn part_falls(din: *Din, scene: Scene, closes: bool, from: [2]f32) void {
    const at = scene.tick +% falls_after;
    if (!closes) {
        if (!din.crowded(.part2, at)) din.later(scene, .part1, falls_after, from);
        return;
    }
    for (&din.waits) |*one| if (one.word == .part1) {
        if (one.at) |due| if (at - due < Word.part1.anew_after()) {
            one.at = null;
        };
    };
    din.later(scene, .part2, falls_after, from);
}

pub fn shows(din: *Din, scene: Scene, side: flip.Side) void {
    din.says(scene, switch (side) {
        .bones => .tail,
        .skull => .head,
    });
}

/// a shot of the volley, or one out of each hand
pub fn shoots(din: *Din, scene: Scene, side: flip.Side) void {
    din.says(scene, switch (side) {
        .bones => .shot,
        .skull => .shotfull,
    });
}

/// a small one falls to its ball: apart along the x, or into the grave that opens under it
pub fn breaks(din: *Din, scene: Scene, sinks: bool, from: [2]f32) void {
    if (!sinks) return din.later(scene, .breaks, breaks_after, from);
    din.later(scene, .grave, digs_after, from);
    din.later(scene, .throws, throws_after, from);
}

/// where the balls of this tick went in, by what came of it
pub const Landed = struct {
    opens: ?[2]f32 = null,
    /// he lives, or is still to be shot
    lives: ?[2]f32 = null,
    /// the skull's last ball for him, he burns from now on
    keeps: ?[2]f32 = null,
};

/// `last`: the skull has shot them all
pub fn balls_land(din: *Din, scene: Scene, landed: Landed, last: bool) void {
    if (landed.lives) |at| din.there(scene, .hitfull, at);
    if (landed.opens) |at| {
        din.there(scene, if (last and landed.keeps == null) .opens_great else .opens, at);
    }
    const at = landed.keeps orelse return;
    // the last one always
    if (!last and din.crowded(.kept, scene.tick)) return;
    din.plays(scene, .{ .word = .kept, .level = scene.player.gain, .from = at });
    din.later(scene, .knee, knee_after, at);
    din.later(scene, if (last) .burns_great else .burns, burns_after, at);
    din.later(scene, .rises, rises_after, at);
}

/// the coin is struck out of the air, or something else tore him off it
pub fn loses(din: *Din, scene: Scene) void {
    din.says(scene, .lost);
    if (scene.player.flinching()) din.says(scene, .struck);
}
