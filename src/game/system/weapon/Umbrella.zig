//! the cyborg's umbrella in the run: how taut its cloth is, the blows it keeps, its stabs

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// the blows it keeps, as drops of light on the cloth
drops: u8 = 0,
// ticks it still keeps what strikes it, ticks it has only stopped it since
taut: u8 = 0,
slack: u8 = 0,
// a twirl asked for; how the cloth came to be taut, and when
twirls: bool = false,
twirled: bool = false,
snapped: u32 = 0,
// let go, the cloth has clapped shut
shut: bool = false,
// ticks he still leans back from a blow the slack cloth stopped
heels: u8 = 0,
// whom the stab went through, the move's tick it struck the first
struck: Shots.Struck = .empty,
first: u32 = 0,
// the drops sent off since it clapped shut
sent: u8 = 0,
flight: UmbrellaFlight = .{},
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the move's tick acted on last: a ledge or a grip holds his tick, not the systems'
seen: ?Seen = null,

const Umbrella = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const Shots = @import("../../entity/Shots.zig");
const Guard = @import("../../fight/Guard.zig");
const input_control = @import("../../input/control.zig");
const fight_form_cyborg_umbrella = @import("../../fight/form/cyborg/umbrella.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Staff = @import("Staff.zig");
const arm_sound = @import("arm_sound.zig");
const point = @import("point.zig");
const UmbrellaFlight = @import("Umbrella/Flight.zig");
const fight_hit = @import("../fight/hit.zig");
const Volley = fight_form_cyborg_umbrella.Volley;

/// the drops a cloth holds, by level
pub const holds = [3]u8{ 1, 3, 5 };
pub const taut_ticks = 10;
/// slack for so long before a twirl makes it taut again
pub const slack_ticks = 20;
const heels_ticks = 18;
const block_stamina = 12;
const turn_ticks = 6;
// the cloth before him, px
pub const cloth_px = 16;
const lane_px = 6;
/// from his feet to where a blow meets the open cloth, as seen
pub const cloth_spots: std.EnumArray(SheetStrip.Dir, [2]f32) = .init(.{
    .right = .{ 22, -7 },
    .left = .{ -23, -7 },
    .down = .{ -1, 5 },
    .up = .{ 1, -27 },
});
/// the foes each light goes through, by level, and how far the next one may stand
const through = [3][4]u8{ .{ 1, 1, 1, 1 }, .{ 1, 2, 1, 2 }, .{ 1, 2, 1, 3 } };
const reach = [3]i32{ 36, 62, 100 };
const marks_most = 8;
// the held voice the open cloth hums on, how far a full one bends it up
const hum_voice = 1;
const hum_bend = 2;
pub const mark_ticks = 40;

const Seen = struct { move: combat.Move, ticks: u32 };

/// kept: a drop more, or the cloth was full; blocked: only stopped; washed: the drops fall off;
/// push: his feet as a stab leaves
pub const Kind = enum {
    kept,
    full,
    blocked,
    washed,
    push,
    hit,
    last,
    flower,
    splash,
    spent,
    saw,
    burst,
};

/// what went off lately, the oldest one's place taken: px where it is and its ground under it;
/// `n` the drops then
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .kept,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    ground: f32 = 0,
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    seed: u8 = 0,
    n: u8 = 0,
};

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Umbrella, context: Context) void {
    if (!self.awake) return;
    self.awake = false;
    stands_free(context.scene.player);
    self.drops = 0;
    self.taut = 0;
    self.heels = 0;
    self.shut = false;
    self.twirls = false;
    self.seen = null;
    self.flight.stops();
    for (&self.marks) |*one| one.live = false;
}

/// light as he holds it open: a twirl once the cloth has been slack for a while, never a stab
pub fn press(self: *Umbrella, context: Context, pressed: Player.Pressed) bool {
    if (context.scene.player.move != fight_form_cyborg_umbrella.opens) return false;
    if (pressed.press != .light) return false;
    if (self.taut == 0 and self.slack >= slack_ticks) self.twirls = true;
    return true;
}

pub fn step(self: *Umbrella, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const fights = context.held == .umbrella and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    self.flight.step(self, context);
    if (!fights or combat.is_light(player.move)) {
        self.washes_off(scene);
        stands_free(player);
    }
    if (!fights) {
        self.seen = null;
        return;
    }
    if (player.arms.guard.taken()) |blow| self.takes(scene, blow);
    const now: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
    if (!std.meta.eql(self.seen, now)) self.acts(context, player.mode_ticks);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    if (combat.is_light(player.move)) return;
    self.stands(scene);
    self.hums(scene);
}

fn acts(self: *Umbrella, context: Context, ticks: u32) void {
    const player = context.scene.player;
    if (stab_of(player.move)) |which| {
        self.stabs(context, ticks, which);
    } else if (player.move == fight_form_cyborg_umbrella.opens) {
        if (ticks == 0) self.opens(context.scene) else {
            const was_taut = self.taut > 0;
            self.passes(context.scene);
            if (was_taut and self.taut == 0) say(context.scene, "slack", 0);
        }
        // braced under the taut cloth, the stick takes no step of him
        if (self.taut > 0) player.pos = player.prev_pos;
    } else if (player.move == fight_form_cyborg_umbrella.shoots) {
        self.shoots(context, ticks);
    } else if (player.move == fight_form_cyborg_umbrella.great) {
        if (ticks > 0 and ticks <= turn_ticks) turns(context.scene);
        if (ticks == 1) say(context.scene, "melt", 0);
        if (ticks != fight_form_cyborg_umbrella.great_out) return;
        self.drops = 0;
        say(context.scene, "shot_great", 0);
        self.flight.sends_great(self, context);
    }
}

fn opens(self: *Umbrella, scene: Scene) void {
    self.drops = 0;
    self.slack = 0;
    self.heels = 0;
    self.shut = false;
    self.twirls = false;
    self.grows_taut(scene.tick, false);
    say(scene, "open", 0);
}

fn grows_taut(self: *Umbrella, tick: u32, twirled: bool) void {
    self.taut = taut_ticks;
    self.twirled = twirled;
    self.snapped = tick;
}

// a tick of the open cloth
fn passes(self: *Umbrella, scene: Scene) void {
    self.heels -|= 1;
    if (self.twirls) {
        self.twirls = false;
        self.grows_taut(scene.tick, true);
        say(scene, "twirl", 0);
    } else if (self.taut > 0) {
        self.taut -= 1;
        self.slack = 0;
    } else self.slack +|= 1;
}

// a blow the cloth met since the last step
fn takes(self: *Umbrella, scene: Scene, blow: Guard.Blow) void {
    if (blow.how == .blocks) {
        self.heels = heels_ticks;
        scene.vitals.spend(block_stamina);
        say(scene, "blocked", 0);
        return self.leaves_on_cloth(scene, .blocked);
    }
    const most = holds[scene.player.gain];
    const full = self.drops == most;
    const worth: u8 = switch (blow.kind) {
        .claw, .shot => 1,
        .blast => 2,
    };
    self.drops = @min(most, self.drops + worth);
    // the last one it has room for is the great one, a cloth of one drop has none
    if (!full and most > 1 and self.drops == most) {
        say(scene, "caught_great", 0);
    } else say(scene, "caught", self.drops);
    self.leaves_on_cloth(scene, if (full) .full else .kept);
}

fn washes_off(self: *Umbrella, scene: Scene) void {
    if (self.drops > 0) {
        self.leaves_on_cloth(scene, .washed);
        say(scene, "slack", 0);
    }
    self.drops = 0;
    self.taut = 0;
}

// how the cloth meets a blow this tick, and how he stands behind it
fn stands(self: *const Umbrella, scene: Scene) void {
    const player = scene.player;
    const let_go = player.move != fight_form_cyborg_umbrella.opens;
    if (let_go and self.shut) return stands_free(player);
    const guard = &player.arms.guard;
    guard.front = true;
    if (self.taut > 0) {
        guard.answer = .catches;
    } else if (scene.vitals.stamina > 0) guard.answer = .blocks;
    const still = @reduce(.And, player.pos == player.prev_pos);
    if (self.heels > 0) {
        player.arms.stance = .heels;
    } else player.arms.stance = if (self.taut > 0 or still) .braced else .none;
}

// the stances of another arm are not its to end
fn stands_free(player: *Player) void {
    switch (player.arms.stance) {
        .braced, .heels => player.arms.stance = .none,
        .none, .leads, .stands, .backs, .sidles, .caught => {},
        .bears, .leans_back, .leans_ahead => {},
    }
}

fn shoots(self: *Umbrella, context: Context, at: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (!self.shut) {
        // tapped: the cloth stays open until it has been taut for its whole time
        self.passes(scene);
        player.mode_ticks = 0;
        if (self.taut > 0) return;
        self.shut = true;
        self.sent = 0;
        say(scene, "shut", 0);
        const melts = player.gain == 2 and self.drops == holds[2];
        if (melts) player.follow(fight_form_cyborg_umbrella.great);
        return;
    }
    if (at <= turn_ticks) turns(scene);
    if (at < Volley.shut or at > Volley.done or (at - Volley.shut) % Volley.apart != 0) return;
    if (self.drops > 0) {
        self.drops -= 1;
        say(scene, "drop", self.sent);
        self.flight.sends(self, context, self.drops == 0);
        self.sent += 1;
    }
    if (self.drops == 0) player.mode_ticks = Volley.done;
}

// he turns to the stick, where he already looks to it he stays
fn turns(scene: Scene) void {
    const held = scene.held;
    const keys = std.EnumArray(SheetStrip.Dir, input_control.Action).init(.{
        .down = .down,
        .up = .up,
        .right = .right,
        .left = .left,
    });
    if (held.contains(keys.get(scene.player.dir))) return;
    for ([_]SheetStrip.Dir{ .left, .right, .up, .down }) |dir| {
        if (held.contains(keys.get(dir))) scene.player.dir = dir;
    }
}

/// which of the four stabs a move is, from 0; null: another move
pub fn stab_of(move: combat.Move) ?usize {
    for ([_]combat.Move{ .light1, .light2, .light3, .light4 }, 0..) |own, which| {
        if (move == own) return which;
    }
    return null;
}

// through its first foe, by level the light goes on out of it into the next ones
fn stabs(self: *Umbrella, context: Context, ticks: u32, which: usize) void {
    const player = context.scene.player;
    const spec = player.spec();
    if (ticks == 0) self.struck = .empty;
    if (ticks == spec.windup) {
        self.leaves_at_feet(context.scene);
        say(context.scene, "swing", which);
    }
    const met = self.struck.count();
    if (spec.out(ticks)) {
        const near = Staff.ahead_of(player, 4, reach[0], lane_px);
        fight_hit.hit_objects(context.scene, near, .light);
    }
    if (met == 0) {
        if (!spec.out(ticks)) return;
        self.first = ticks;
    } else {
        if (met >= through[player.gain][which]) return;
        if (ticks != self.first + fight_form_cyborg_umbrella.further * met) return;
    }
    const box = Staff.ahead_of(player, 4, reach[met], lane_px);
    fight_hit.hit_objects(context.scene, box, .light);
    const target = point.nearest(context.scene, box, player.dir, self.struck) orelse return;
    self.struck.set(point.bit(target));
    const last = which == 3;
    // the great blow is the one no further foe follows
    const next = met + 1;
    const further = Staff.ahead_of(player, 4, reach[@min(next, reach.len - 1)], lane_px);
    const goes_on = next < through[player.gain][which] and
        point.nearest(context.scene, further, player.dir, self.struck) != null;
    point.strike(context, target, .{
        .harm = spec.damage,
        .poise = spec.poise,
        .weight = if (last) .heavy else .light,
        .from = player.feet_middle(),
        .hurls = if (last) player.dir.way() else null,
    });
    self.leaves_at(context.scene, if (last) .last else .hit, target);
    const blooms = last and player.gain == 2 and met == 1;
    if (blooms) {
        self.leaves_at(context.scene, .flower, target);
        say(context.scene, "flower", 0);
    }
    if (last and !goes_on) return say(context.scene, "last_great", 0);
    // the second and the last stab strike a tone higher than the first
    switch (met + which % 2) {
        0 => say(context.scene, "hit1", which / 2),
        1 => say(context.scene, "hit2", which / 2),
        else => say(context.scene, "hit3", which / 2),
    }
}

// the field hums while the cloth stands open, higher the more it holds
fn hums(self: *const Umbrella, scene: Scene) void {
    if (scene.player.move != fight_form_cyborg_umbrella.opens) return;
    const full = @as(f32, @floatFromInt(self.drops)) / holds[scene.player.gain];
    scene.sounds.held[hum_voice] = .{
        .loop = @backingInt(arm_sound.id("cyborg_umbrella_open_hold", 0, 0)),
        .gain = arm_sound.set_gain,
        .pitch = Mixer.pitch_of(hum_bend * full),
    };
}

fn say(scene: Scene, comptime name: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_umbrella_" ++ name, scene.player.gain, nth);
}

/// a sound from where it is, by the level it left with
pub fn heard(
    scene: Scene,
    comptime name: []const u8,
    level: usize,
    at: [2]f32,
    nth: usize,
) void {
    const sound = arm_sound.id("cyborg_umbrella_" ++ name, level, nth);
    arm_sound.heard(scene, sound, at, arm_sound.pitch(nth));
}

fn leaves_on_cloth(self: *Umbrella, scene: Scene, kind: Kind) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    const dir = scene.player.dir;
    const spot = cloth_spots.get(dir);
    self.leave(scene, .{
        .kind = kind,
        .at = .{ feet[0] + spot[0], feet[1] + spot[1] },
        .ground = feet[1] + dir.ahead()[1] * cloth_px,
    });
}

fn leaves_at_feet(self: *Umbrella, scene: Scene) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    self.leave(scene, .{ .kind = .push, .at = feet, .ground = feet[1] });
}

/// a mark on the body it struck
pub fn leaves_at(self: *Umbrella, scene: Scene, kind: Kind, target: point.Target) void {
    const at = fixed.px_float(target.middle(scene.mobs));
    const ground = fixed.px_float(point.ground(scene, target))[1];
    self.leave(scene, .{ .kind = kind, .at = at, .ground = ground });
}

pub fn leave(self: *Umbrella, scene: Scene, how: Mark) void {
    const mark = &self.marks[self.next_mark];
    const seed = mark.seed +% self.next_mark +% 3;
    mark.* = how;
    mark.live = true;
    mark.tick = scene.tick;
    mark.dir = scene.player.dir;
    mark.level = scene.player.gain;
    mark.n = self.drops;
    mark.seed = seed;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

comptime {
    std.debug.assert(@as(usize, Volley.most) == holds[2] - 1);
}

test {
    _ = @import("test_umbrella.zig");
}
