//! the wall of light in the wood: it knows the cyborg's arm and lets him through, nobody else

/// ticks it has shone while he was near: what moves in it
clock: u32 = 0,
/// ticks it has known him, opened round him, held another
known: u8 = 0,
opened: u8 = 0,
pressed: u8 = 0,
/// the last wave over it
ripple: ?art_form_cyborg_holo.Ripple = null,
/// the side of it he is on
south: bool = true,
/// px off its foot, his soles
him: [2]f64 = .{ 0, 0 },
is_open: bool = false,

const Holo = @This();

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const burnt = @import("../../../overworld/things/burnt.zig");
const art_form_cyborg_holo = @import("../../../art/form/cyborg/holo.zig");
const mob_voice = @import("../../fight/mob/voice.zig");
const Scene = @import("../../Scene.zig");
const FormStood = @import("../Stood.zig");
const form_gate = @import("../gate.zig");

const box = burnt.way.box;

/// px: its light and its posts stand on this row
pub const foot: [2]i32 = .{ burnt.way.middle[0], burnt.way.middle[1] + 2 };

// px of ground between it and his feet: it knows him, it is open to him, its light parts
const knows_px = 44;
const open_px = 22;
const parts_px = 5;
// farther off nothing of it is seen or heard
const asleep_px = 420;

const know_ticks = 22;
const open_ticks = 7;
const press_ticks = 6;

const set_gain = Mixer.gain_of(0.4);

/// shut, as at the start
pub fn reset(self: *Holo, scene: Scene) void {
    self.* = .{ .clock = self.clock };
    burnt.way.close(scene.solid, true);
}

/// after the player and the mobs, every tick
pub fn step(self: *Holo, scene: Scene) void {
    const player = scene.player;
    const middle = fixed.px(player.feet_middle());
    const off = middle - @as(@Vector(2, i32), foot);
    const far = @reduce(.Max, @abs(off)) > asleep_px;
    if (far and !self.is_open) return;

    const gap = gap_to(player.feet());
    const inside = gap < 0;
    const is_his = player.form == .cyborg;
    const stays = self.is_open and form_gate.crowded(scene, box);
    // a card's way back may put anybody into it: it can not shut on him
    self.is_open = inside or stays or (is_his and gap <= open_px);
    burnt.way.close(scene.solid, !self.is_open);

    const at = FormStood.here(scene).at;
    self.him = .{
        @floatFromInt(at[0] - foot[0]),
        @floatFromInt(at[1] - foot[1]),
    };
    self.clock +%= 1;
    turn(&self.known, is_his and gap <= knows_px, know_ticks);
    turn(&self.opened, inside or (is_his and gap <= parts_px), open_ticks);
    const faces = if (off[1] > 0) player.dir == .up else player.dir == .down;
    const goes = player.mode == .walk or player.mode == .run;
    self.lean(scene, !is_his and gap == 0 and faces and goes);
    self.cross(scene, inside, off[1] >= 0);
    if (self.ripple) |*ripple| {
        ripple.age += 1;
        if (ripple.age >= art_form_cyborg_holo.ripple_ticks) self.ripple = null;
    }
    mob_voice.hold_at(scene, 0, fixed.from_px(foot), .{
        .head = .cyborg_holo_hum_hold,
        .loop = .cyborg_holo_hum_hold,
        .share = set_gain,
    });
}

/// as it is drawn
pub fn look(self: *const Holo) art_form_cyborg_holo.Look {
    return .{
        .clock = self.clock,
        .knows = share(self.known, know_ticks),
        .open = share(self.opened, open_ticks),
        .pressed = share(self.pressed, press_ticks),
        .him = self.him,
        .ripple = self.ripple,
    };
}

// another walks into it: it holds, rings once
fn lean(self: *Holo, scene: Scene, leans: bool) void {
    if (leans and self.pressed == 0) {
        self.ripple = .{ .at = self.him[0], .age = 0, .way = 0 };
        say(scene, .cyborg_holo_holds);
    }
    turn(&self.pressed, leans, press_ticks);
}

// his feet go over its row
fn cross(self: *Holo, scene: Scene, inside: bool, south: bool) void {
    defer self.south = south;
    if (!inside or south == self.south) return;
    self.ripple = .{ .at = self.him[0], .age = 0, .way = if (south) 1 else -1 };
    say(scene, .cyborg_holo_lets);
}

// px of ground between his feet and it, below 0 he stands in it
fn gap_to(feet: [4]i32) i32 {
    var gap: i32 = std.math.minInt(i32);
    for (0..2) |axis| {
        const before = box[axis] - feet[axis] - feet[axis + 2];
        const behind = feet[axis] - box[axis] - box[axis + 2];
        gap = @max(gap, before, behind);
    }
    return gap;
}

fn turn(count: *u8, on: bool, most: u8) void {
    count.* = if (on) @min(count.* + 1, most) else count.* -| 1;
}

fn share(count: u8, most: u8) f64 {
    const part = @as(f32, @floatFromInt(count)) / @as(f32, @floatFromInt(most));
    return ease.smoothstep(part);
}

fn say(scene: Scene, sound: recipe.Id) void {
    scene.play_pitched(sound, foot[0] * fixed.one, set_gain, 0);
}

test {
    _ = @import("test_holo.zig");
}
