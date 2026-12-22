//! the light: two swords duelling before him, three slashes, then the storm while he keeps tapping

live: bool = false,
// the level they were called at
level: u2 = 1,
// called with no blood to pay them: pale, they cut half as deep
dry: bool = false,
dir: SheetStrip.Dir = .right,
act: Act = .{ .swing = .first },
// ticks into the act; let go, the ticks they have faded
k: u16 = 0,
fading: u8 = 0,
// where they were as the act began, and whether they came out of nothing then
from: [2]duel.Pose = .{ .{}, .{} },
born: bool = true,
// the storm: its stroke, the tick it began, ticks left until a tap is missed
stroke: u16 = 0,
began: u16 = 0,
left: u8 = 0,
struck: Shots.Struck = .empty,

const Duel = @This();

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const class = @import("../../../fight/class.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const Player = @import("../../../Player.zig");
const Shots = @import("../../../entity/Shots.zig");
const duel = @import("../../../art/form/vampire/duel.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Bloodslash = @import("../Bloodslash.zig");

const float = vampire_ink.float;

pub const Act = union(enum) { swing: duel.Swing, storm };
pub const fade_ticks = 10;

pub fn side(self: *const Duel) duel.Side {
    return switch (self.dir) {
        .right, .left => .side,
        .down => .down,
        .up => .up,
    };
}

pub fn storm(self: *const Duel) duel.Storm {
    return .{
        .level = self.level,
        .n = self.stroke,
        .k = float(self.k - self.began),
        .from = self.from,
    };
}

/// the wind up and the cut of the swing under way
pub fn time(self: *const Duel) duel.Time {
    const spec = class.spec(.bloodslash, switch (self.act) {
        .storm => .flurry,
        .swing => |swing| switch (swing) {
            .first => .light1,
            .second => .light2,
            .third => .light3,
            .last => .finisher,
        },
    });
    return .{ .windup = float(spec.windup), .active = float(spec.active) };
}

/// sword `i`, `back` ticks ago in the same act
pub fn pose(self: *const Duel, i: usize, back: u16) duel.Pose {
    const k = float(self.k -| back);
    return switch (self.act) {
        .storm => self.storm().pose(i),
        .swing => |swing| duel.swung(swing, i, self.level, self.time(), k, self.from[i]),
    };
}

const acts = [_]struct { combat.Motion, Act }{
    .{ .blood_sword, .{ .swing = .first } },
    .{ .blood_sword_back, .{ .swing = .second } },
    .{ .blood_thrust, .{ .swing = .third } },
    .{ .blood_last, .{ .swing = .last } },
    .{ .blood_storm, .storm },
};

fn act_of(motion: ?combat.Motion) ?Act {
    for (acts) |row| if (row[0] == motion) return row[1];
    return null;
}

/// his taps call them and they cut before him, aimed at nobody; no move of theirs under way they
/// come apart where they are
pub fn duelling(run: *Bloodslash, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const self = &run.duel;
    const act = act_of(motion) orelse {
        if (run.forge.open) self.live = false;
        if (!self.live) return;
        self.fading += 1;
        if (self.fading >= fade_ticks) self.live = false;
        return;
    };
    const ticks = player.mode_ticks;
    // the storm goes on into its last cut by itself, a tick in (Player.follow)
    const turns = !std.meta.eql(self.act, act);
    if (ticks == 0 or turns or run.forge.open or !self.live) {
        self.call(player, act);
        if (ticks == 0) self.price(run, scene);
    }
    self.k = @intCast(ticks);
    if (player.move == .riposte) return;
    switch (act) {
        .storm => self.storming(run, scene),
        .swing => |swing| self.swing_on(run, scene, swing),
    }
}

// a stack a string, the storm a stack a second on; with none left they are dry
fn price(self: *Duel, run: *Bloodslash, scene: Scene) void {
    if (scene.player.move == .riposte) {
        self.dry = false;
        return;
    }
    switch (self.act) {
        .storm => return,
        .swing => |swing| if (swing != .first) return,
    }
    run.paid = 0;
    self.dry = !run.pay(scene, fight_form_vampire_bloodslash.swing_stacks);
}

// called to an act: from where they fly, or new out of the air before him
fn call(self: *Duel, player: *const Player, act: Act) void {
    const flies = self.live and self.dir == player.dir;
    const from: [2]duel.Pose = if (flies)
        .{ self.pose(0, 0), self.pose(1, 0) }
    else
        .{ duel.drawn(0), duel.drawn(1) };
    self.* = .{
        .live = true,
        .level = Bloodslash.level_of(player),
        .dry = self.dry,
        .dir = player.dir,
        .act = act,
        .from = from,
        .born = !flies,
        .left = fight_form_vampire_bloodslash.storm_window,
    };
}

fn swing_on(self: *Duel, run: *Bloodslash, scene: Scene, swing: duel.Swing) void {
    const player = scene.player;
    const spec = player.spec();
    const x = player.feet_middle()[0];
    if (self.k == spec.windup -| swish_lead) switch (swing) {
        .third => scene.play_at(.vamp_blade_thrust, x),
        .first => scene.play_at(.vamp_blade_over, x),
        .second => scene.play_pitched(.vamp_blade_over, x, Mixer.full, second_pitch),
        .last => scene.play_pitched(.vamp_blade_over, x, Mixer.full, last_pitch),
    };
    if (!spec.out(self.k)) return;
    if (self.k == spec.windup) Bloodslash.cut_things(scene, self.reach_box(player));
    const kind: Bloodslash.Mark.Kind = switch (swing) {
        .first, .second => .cut,
        .third, .last => .thrust,
    };
    self.sweep(run, scene, spec.damage, spec.poise, kind);
}

// ticks before the cut its swish starts; the second sings lower, the storm's last higher
const swish_lead = 4;
const second_pitch = -24;
const last_pitch = 36;

// a tap keeps it going; missed for a while, or out of breath, it ends in its last cut
fn storming(self: *Duel, run: *Bloodslash, scene: Scene) void {
    const player = scene.player;
    const rules = fight_form_vampire_bloodslash;
    if (player.buffered == .light) {
        player.buffered = .none;
        self.left = rules.storm_window;
    } else self.left -= 1;
    const spec = player.spec();
    if (self.left == 0 or scene.vitals.stamina == 0 or self.k + 1 >= spec.total()) {
        return player.follow(.finisher);
    }
    if (self.k > 0 and self.k % rules.storm_paid_every == 0) {
        self.dry = !run.pay(scene, rules.swing_stacks);
    }
    const long = duel.gap(self.level, self.stroke);
    if (self.k - self.began >= long) {
        self.began = self.k;
        self.stroke += 1;
        self.struck = .empty;
        if (self.stroke % rules.storm_strokes_a_point == 0) scene.vitals.spend(1);
    }
    const into = self.k - self.began;
    const n = self.stroke;
    const x = player.feet_middle()[0];
    if (into == 0) {
        const pitch = storm_notes[n % storm_notes.len];
        scene.play_pitched(.vamp_blade_over, x, storm_gain, pitch);
    }
    // stroke n cuts as it crosses his way, half its two gaps in: as the next one starts
    if (into != 0 or n == 0) return;
    if (n % 4 == 1) Bloodslash.cut_things(scene, self.reach_box(player));
    // a third of its cuts jar: enough to keep a small foe from striking back, no more
    const jars = n % rules.storm_cuts_a_jar == 0;
    self.sweep(run, scene, spec.damage, if (jars) spec.poise else 0, .storm);
}

// the storm's cuts climb and fall over one chord
const storm_notes = blk: {
    var out: [8]i8 = undefined;
    for (&out, [_]f32{ 0, 3, 7, 10, 12, 10, 7, 3 }) |*note, semis| {
        note.* = Mixer.pitch_of(semis - 5);
    }
    break :blk out;
};
const storm_gain = 150;

/// the ground before him their level's blades pass over (px)
pub fn reach_box(self: *const Duel, player: *const Player) [4]i32 {
    const at = fixed.px(player.feet_middle());
    const seen = self.side();
    const reach = duel.reaches[self.level - 1].get(seen);
    const wide = duel.widths[self.level - 1].get(seen);
    const half = wide >> 1;
    return switch (self.dir) {
        .right => .{ at[0], at[1] - half, reach, wide },
        .left => .{ at[0] - reach, at[1] - half, reach, wide },
        .down => .{ at[0] - half, at[1], wide, reach },
        .up => .{ at[0] - half, at[1] - reach, wide, reach },
    };
}

fn sweep(
    self: *Duel,
    run: *Bloodslash,
    scene: Scene,
    damage: u16,
    poise: u8,
    kind: Bloodslash.Mark.Kind,
) void {
    const player = scene.player;
    const whole = combat.leveled(damage, player.gain);
    const dry_damage = @max(1, whole / fight_form_vampire_bloodslash.dry_share);
    run.strike(scene, self.reach_box(player), &self.struck, .{
        .kind = kind,
        .damage = if (self.dry) dry_damage else whole,
        .poise = poise,
        .from = player.feet_middle(),
        .sound = .vamp_blade_cut,
    });
}
