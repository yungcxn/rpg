//! the saber heard: one blow a tick whomever it meets, what sounds beside it, the blade as it hums

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../../Player.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Saber = @import("../Saber.zig");

const LiveWire = @This();

const set = "cyborg_saber_";
/// the held voice
pub const voice = 0;

/// the blows of a tick by weight: only the last of these is heard. ball: a shell on a shell;
/// ends: the bite that lets go, the great one is a heavy's or a tear's own
const Blow = enum { ball, bites, ends, crown, ends_great, crown_great };
const Heavy = struct { blow: Blow, nth: usize = 0, at: ?[2]f32 = null };

/// what is heard a little after the blow that did it, the ticks as in the strips
const Late = enum { breaks, pin, rip, knees };
const late_ticks: std.EnumArray(Late, u8) = .init(.{ .breaks = 2, .pin = 2, .rip = 2, .knees = 6 });
const Due = struct { tick: u32, at: [2]f32 };

heavy: ?Heavy = null,
due: std.EnumArray(Late, ?Due) = .initFill(null),
// cuts begun: the takes of one bite go by turns from cut to cut
swung: u8 = 0,
// the last bite of the saw met a body
deep: bool = false,

/// the arm's level from 0, also with another arm in the hand: what flies flies on
fn level_of(player: *const Player) usize {
    return player.arms.levels.get(.saber) -| 1;
}

/// `nth`: how many of it came before, repeats take turns
pub fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, set ++ word, level_of(scene.player), nth);
}

/// from where it is, px: fainter the farther off, to its side
pub fn heard(scene: Scene, comptime word: []const u8, at: [2]f32, bend: i8) void {
    arm_sound.heard(scene, arm_sound.id(set ++ word, level_of(scene.player), 0), at, bend);
}

/// the blade begins its way
pub fn swings(self: *LiveWire, scene: Scene) void {
    const move = scene.player.move;
    if (scene.player.spec().windup == 0) return;
    self.swung +%= 1;
    if (move == fight_form_cyborg_saber.winds) return say(scene, "spin", 0);
    const third = move == .light3 or move == .riposte;
    say(scene, "swing", if (third) 2 else @intFromBool(move == .light2));
}

/// bite `nth` of a cut, from 0
pub fn bites(self: *LiveWire, nth: usize) void {
    self.adds(.{ .blow = .bites, .nth = nth });
}

/// the bite that lets go; `great`: nothing heavier comes out of this move
pub fn ends(self: *LiveWire, great: bool) void {
    self.adds(.{ .blow = if (great) .ends_great else .ends });
}

/// one more blow of this tick
pub fn adds(self: *LiveWire, own: Heavy) void {
    const loudest = self.heavy orelse {
        self.heavy = own;
        return;
    };
    if (@backingInt(own.blow) > @backingInt(loudest.blow)) self.heavy = own;
}

/// `at` px; of several in a few ticks the first
pub fn soon(self: *LiveWire, scene: Scene, late: Late, at: [2]f32) void {
    const slot = self.due.getPtr(late);
    if (slot.* == null) slot.* = .{ .tick = scene.tick + late_ticks.get(late), .at = at };
}

/// each tick, all blows of it have fallen
pub fn step(self: *LiveWire, scene: Scene) void {
    if (self.heavy) |own| strikes(scene, own, self.swung);
    self.heavy = null;
    for (std.enums.values(Late)) |late| {
        const one = self.due.get(late) orelse continue;
        if (scene.tick < one.tick) continue;
        self.due.set(late, null);
        switch (late) {
            .breaks => heard(scene, "break", one.at, 0),
            inline .pin, .rip, .knees => |word| heard(scene, @tagName(word), one.at, 0),
        }
    }
}

// a ball's stop is the higher the more of them came before
const stop_bend = 1.5;
const most_stops = 6;
const stops = blk: {
    var out: [most_stops]i8 = undefined;
    for (&out, 0..) |*bend, k| bend.* = Mixer.pitch_of(stop_bend * @as(f32, @floatFromInt(k)));
    break :blk out;
};

fn strikes(scene: Scene, own: Heavy, swung: u8) void {
    const at = own.at orelse fixed.px_float(scene.player.feet_middle());
    switch (own.blow) {
        .bites => switch (@min(own.nth, 3)) {
            inline 0...3 => |k| say(scene, "hit" ++ .{'1' + @as(u8, k)}, own.nth + swung -| 1),
        },
        .ends => say(scene, "last", 0),
        .ends_great => say(scene, "last_great", 0),
        .ball => heard(scene, "boot", at, stops[@min(own.nth, most_stops - 1)]),
        .crown => heard(scene, "crown", at, 0),
        .crown_great => heard(scene, "crown_great", at, 0),
    }
}

const catches = [bite_ticks.full_notch][bite_ticks.levels]recipe.Id{
    .{ .cyborg_saber_load1_1, .cyborg_saber_load1_2, .cyborg_saber_load1_3 },
    .{ .cyborg_saber_load2_1, .cyborg_saber_load2_2, .cyborg_saber_load2_3 },
    .{ .cyborg_saber_load3_1, .cyborg_saber_load3_2, .cyborg_saber_load3_3 },
};
const runs_on = [bite_ticks.full_notch]recipe.Id{
    .cyborg_saber_load1_hold, .cyborg_saber_load2_hold, .cyborg_saber_load3_hold,
};

/// each tick, one that slows him too: a held heavy's notches; under the saw and the wheel the live
/// blade, lower in a body. the cut, a blow on him, another arm, a menu: gone on that tick
pub fn hums(self: *const LiveWire, saber: *const Saber, scene: Scene) void {
    const player = scene.player;
    if (player.in_hand() != .saber or player.mode != .attack or player.flinching()) return;
    const notch = Saber.notch_now(player);
    if (notch > 0) {
        scene.sounds.held[voice] = .{
            .head = @backingInt(catches[notch - 1][level_of(player)]),
            .loop = @backingInt(runs_on[notch - 1]),
            .gain = arm_sound.set_gain,
            .take = notch,
        };
        return;
    }
    if (player.move == fight_form_cyborg_saber.saws)
        return runs(scene, runs_on[0], if (self.deep) loaded else 0);
    if (player.move != fight_form_cyborg_saber.rolls or saber.wheel.off_ticks > 0) return;
    runs(scene, runs_on[1], if (saber.wheel.prey == null) 0 else strains(saber));
}

// under its own bites and turns the blade is the softer part
const live_share = 0.5;
const loaded: i8 = Mixer.pitch_of(-4);
/// a big one holds it back, then it runs away
const strained = blk: {
    var out: [bite_ticks.grind_full.len]i8 = undefined;
    for (&out, 0..) |*bend, k| {
        const share = @as(f32, @floatFromInt(k)) / (out.len - 1);
        bend.* = Mixer.pitch_of(-6 + 11 * share);
    }
    break :blk out;
};

fn strains(saber: *const Saber) i8 {
    if (saber.wheel.ground_from == null) return loaded;
    return strained[@min(saber.wheel.bitten -| 1, strained.len - 1)];
}

fn runs(scene: Scene, sound: recipe.Id, bend: i8) void {
    scene.sounds.held[voice] = .{
        .loop = @backingInt(sound),
        .gain = @intFromFloat(@as(f32, arm_sound.set_gain) * live_share),
        .pitch = bend,
    };
}
