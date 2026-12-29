//! the pirate's flag in the run: the white on its skull, the run, the skull let go, its crew

// a move of the flag was made since the last reset: only then anything here can be live
awake: bool = false,
// steps of white on the skull, a blow that lands adds one, a call takes one a man
white: u8 = 0,
// what is to be seen of it, 0 to 1: it climbs and sinks over a few ticks
shown: f32 = 0,
// what is left of `flare_ticks`
flares: u8 = 0,
skull: Skull = .{},
crew: Crew = .{},
hoods: [hoods_most]Hood = @splat(.{}),
// men the held flag has called up, the stage it stands at
raised: u8 = 0,
stage: u2 = 0,
opened_at: u32 = 0,
colours: Colours = .{},
din: FlagDin = .{},
// where the run began, the foes its point has met
run_from: @Vector(2, i32) = .{ 0, 0 },
run_met: Mobs.Set = .empty,
// the move's tick acted on last: a ledge or a grip holds his tick, not the systems'
seen: ?Seen = null,

const Flag = @This();

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_flag = @import("../../fight/form/pirate/flag.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Hood = @import("../../entity/Hood.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Colours = @import("Flag/Colours.zig");
const Crew = @import("Flag/Crew.zig");
const Skull = @import("Flag/Skull.zig");
const FlagDin = @import("Flag/Din.zig");
const Bite = @import("Bite.zig");

const Raise = fight_form_pirate_flag.Raise;
const Run = fight_form_pirate_flag.Run;
const Seen = struct { move: combat.Move, ticks: u32 };

/// blows that fill the skull by level: as many men as it then calls, or more
pub const white_full = [3]u8{ 2, 3, 4 };
const white_ticks = 8;
/// ticks its eyes and hem flare after it came full
pub const flare_ticks = 28;
// a blow that landed, the skull back on the cloth
const hit_flare_ticks = 10;
const home_flare_ticks = 12;
const hoods_most = 3;
const hood_ticks = 180;
const hood_turn_ticks = 104;
const hood_wander_px = 26;

/// a respawn or a change back: nothing of it left over, the white goes with him
pub fn reset(self: *Flag, _: Context) void {
    if (!self.awake) return;
    // field by field: the pool and the cloth are 10 KB, no more alive than their counts say
    inline for (comptime std.meta.fieldNames(Flag)) |name| {
        if (comptime std.mem.eql(u8, name, "colours")) continue;
        @field(self, name) = comptime @field(@as(Flag, .{}), name);
    }
    self.colours.clear();
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Flag, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .flag or player.mode != .attack) return box;
    const blow = fight_form_pirate_flag.blow_of(player.move) orelse return box;
    if (!blow.lands(player.mode_ticks)) return null;
    return reached(player, blow);
}

fn reached(player: *const Player, blow: fight_form_pirate_flag.Blow) [4]i32 {
    const at = fixed.px(player.feet_middle());
    const far = blow.reach[player.gain];
    const back = blow.behind[player.gain];
    const long = far + back;
    const side = blow.side;
    // up and down the field is seen shorter
    const deep = @divTrunc(long * 3, 4);
    const deep_back = @divTrunc(back * 3, 4);
    const high = 2 * side + 4;
    return switch (player.dir) {
        .right => .{ at[0] - back, at[1] - side - 4, long, high },
        .left => .{ at[0] - far, at[1] - side - 4, long, high },
        .down => .{ at[0] - side, at[1] - deep_back, 2 * side, deep },
        .up => .{ at[0] - side, at[1] + deep_back - deep, 2 * side, deep },
    };
}

/// the level's own word for a blow that goes in
pub fn bite(self: *const Flag, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    return .{ .damage = base, .sound = self.din.hit_id(player.move, player.gain) };
}

/// a blow of his on a foe: it names it to his men, the over hand leaves the cloth on its head
pub fn cut(self: *Flag, context: Context, blow: Blow) void {
    const scene = context.scene;
    self.awake = true;
    if (!blow.went_in or !scene.mobs.alive(blow.mob)) return;
    self.crew.name(blow.mob);
    const player = scene.player;
    self.colours.struck(scene, blow.mob, if (player.move == .light4) 1.4 else 1);
    if (player.move == .light2 and foe.light(scene.mobs, blow.mob)) self.hood(scene, blow.mob);
}

/// one step a blow, however many it meets
pub fn landed(self: *Flag, context: Context, _: [4]i32) void {
    self.awake = true;
    self.flares = @max(self.flares, hit_flare_ticks);
    self.fill(context.scene.player.gain);
    // over what each foe put for the same sound
    self.din.met(context.scene);
}

fn fill(self: *Flag, gain: usize) void {
    const full = white_full[gain];
    if (self.white >= full) return;
    self.white += 1;
    if (self.white == full) self.flares = flare_ticks;
}

fn hood(self: *Flag, scene: Scene, i: usize) void {
    var slot = &self.hoods[0];
    for (&self.hoods) |*one| {
        if (one.on(i)) return;
        if (one.left < slot.left) slot = one;
    }
    slot.* = .{ .left = hood_ticks, .mob = @intCast(i), .goal = scene.mobs.middle(i) };
}

pub fn step(self: *Flag, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .pirate;
    const fights = context.held == .flag and player.mode == .attack;
    const carries = his and context.held == .flag;
    if (!self.awake and !carries) return;
    self.awake = true;
    if (!carries) self.let_be(scene);
    self.flares -|= 1;
    self.whiten(player.gain);
    for (&self.hoods) |*one| wanders(scene, one);
    const was_out = self.skull.out();
    if (self.skull.step(scene) == .bit) self.crew.prey = self.skull.prey;
    if (was_out and !self.skull.out()) self.flares = @max(self.flares, home_flare_ticks);
    self.crew.step(scene, self.skull.phase != .flies and self.skull.phase != .bites);
    if (fights) {
        self.acts(context);
        self.din.holding(scene, self.stage);
    } else {
        self.seen = null;
        // a hold broken off: whom it had raised so far never come
        self.raised = 0;
    }
    // after his move: it reads the stage and the skull as they are now
    self.colours.step(scene, self);
}

fn acts(self: *Flag, context: Context) void {
    const player = context.scene.player;
    if (self.seen) |last| if (last.move == player.move and last.ticks == player.mode_ticks) return;
    self.act(context);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
}

// another weapon or no pirate: the skull is ash, the men come apart
fn let_be(self: *Flag, scene: Scene) void {
    self.skull.crumble(scene);
    self.crew.dismiss(scene);
}

fn whiten(self: *Flag, gain: usize) void {
    const full: f32 = @floatFromInt(white_full[gain]);
    const goal = @min(1, @as(f32, @floatFromInt(self.white)) / full);
    const most = 1 / full / white_ticks;
    self.shown += std.math.clamp(goal - self.shown, -most, most);
}

fn wanders(scene: Scene, one: *Hood) void {
    one.left -|= 1;
    if (one.left == 0) return;
    if (!scene.mobs.alive(one.mob)) {
        one.left = 0;
        return;
    }
    if (one.left % hood_turn_ticks != 0) return;
    const way = Mobs.way_of(Rng.hash(scene.tick, one.mob));
    one.goal = scene.mobs.middle(one.mob) + fixed.scale(way, hood_wander_px * fixed.one);
}

fn act(self: *Flag, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    self.din.moves(scene, ticks);
    const runs = player.move == fight_form_pirate_flag.runs;
    const raises = player.move == fight_form_pirate_flag.raises;
    const goes = player.move == fight_form_pirate_flag.throws;
    const taps = player.move == .heavy;
    if (runs) self.running(context, ticks);
    if (raises) self.raising(scene, ticks);
    if (goes and ticks == 0 and player.niche.held_ticks < Raise.least) return taps_instead(scene);
    if (goes and ticks == fight_form_pirate_flag.thrown_at) self.throws(scene, self.raised, true);
    if (taps and ticks == fight_form_pirate_flag.called_at) {
        const men: u8 = if (self.raised > 0) self.raised else @min(1, self.white);
        if (self.raised == 0) self.white -= men;
        self.throws(scene, men, false);
    }
    if (!raises and !goes and !taps) self.raised = 0;
}

// let go before the first stage is full it is the tapped call, from its throw on
fn taps_instead(scene: Scene) void {
    const player = scene.player;
    player.move = .heavy;
    player.mode_ticks = player.spec().windup;
    FlagDin.say(scene, "skull_swing", player.gain, 0);
}

// a stage opens: a man more, while there is white for him
fn raising(self: *Flag, scene: Scene, ticks: u32) void {
    if (ticks <= 1) {
        self.raised = 0;
        self.stage = 0;
    }
    const stage = Raise.stage_at(ticks, scene.player.gain);
    if (stage == self.stage) return;
    self.stage = stage;
    self.opened_at = ticks;
    scene.juice.shake = @max(scene.juice.shake, stage);
    if (self.white == 0) return;
    if (Crew.spot(scene, self.raised)) |at| self.colours.crack(self.raised, at);
    self.white -= 1;
    self.raised += 1;
}

fn throws(self: *Flag, scene: Scene, men: u8, held: bool) void {
    self.crew.dismiss(scene);
    const lit = men > 0;
    self.skull = .let_go(scene, pole_off(scene.player), lit);
    FlagDin.skull_off(scene, men, scene.player.gain);
    // the new men take the places of those who just fell apart
    if (lit) for (&self.crew.men) |*man| {
        if (man.phase == .scatters) self.colours.falls_apart(man, self.crew.level + 1);
    };
    if (lit) self.crew.call(scene, men, held);
    self.raised = 0;
}

// how far beside his line the pole's head is: cast up the screen it leans to the side
fn pole_off(player: *const Player) f32 {
    return if (player.dir == .up) 22 else 0;
}

/// how far before him the run's point may still go, until a wall or a big foe
fn running(self: *Flag, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (ticks <= 1) {
        self.run_from = player.pos;
        self.run_met = .empty;
    }
    if (ticks < Run.from) return;
    const pace = Run.speed[player.gain];
    const before = player.pos;
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(pace)), scene.solid);
    const walled = fixed.len(player.pos - before) < @divTrunc(pace, 2);
    const far = fixed.distance(player.pos, self.run_from) >= Run.most_px * fixed.one;
    if (self.runs_down(context) or walled or far) player.hold = false;
}

// the point meets each foe once: a small one is thrown, a big one ends the run
fn runs_down(self: *Flag, context: Context) bool {
    const scene = context.scene;
    const player = scene.player;
    const box = reached(player, fight_form_pirate_flag.run_blow);
    const had = self.run_met.count();
    var stopped = false;
    fight_hit.hit_objects(scene, box, .heavy);
    var met = scene.mobs.meet(box, .body, &self.run_met);
    while (met.next()) |i| {
        const from = player.feet_middle();
        const nth = self.run_met.count() - 1;
        const hurts = fight_form_pirate_flag.run_harm[player.gain];
        for (&self.hoods) |*one| if (one.on(i)) {
            one.left = 0;
        };
        const went_in = fight_hit.hit_mob(scene, i, .heavy, hurts, 3, from, null);
        const small = foe.light(scene.mobs, i);
        stopped = stopped or !small;
        if (!went_in) continue;
        FlagDin.say(scene, "run_ram", player.gain, nth);
        self.crew.name(i);
        self.colours.struck(scene, i, 2);
        if (!small or !scene.mobs.alive(i)) continue;
        const way = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, way, fixed.sub(3), 8);
    }
    if (had == 0 and self.run_met.count() > 0) self.fill(player.gain);
    return stopped;
}

test {
    _ = @import("test_flag.zig");
}
