//! the cyborg's iron in the run: one core, hotter each time it strikes, and the fuse it can end in

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
core: Core = .{},
fuse: Fuse = .{},
// the tick the last core was spent: the arm is dead till it has forged a new one
spent: u32 = 0,
// the heat of the last shot, where its kick will leave his feet, px he slid so far in the move
kick: u2 = 0,
rests: [2]f32 = .{ 0, 0 },
gone: f32 = 0,
// who stands behind the first one a hot core struck: struck a moment later
second: ?Second = null,
flights: [flights_most]Toss = @splat(.{}),
next_flight: u8 = 0,
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,
// which of its takes a sound plays
turn: u8 = 0,

const Iron = @This();

const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_iron = @import("../../fight/form/cyborg/iron.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const arm_sound = @import("arm_sound.zig");
const foe = @import("foe.zig");

/// ticks a frame of the page's strips lasts
pub const tick_frames = 2;
const marks_most = 24;
const flights_most = 8;

/// by the core's heat, 0 cold to 3 white: he is kicked back and lifted (px); a foe is struck,
/// thrown, lifted, for so many ticks
const kick_px = [4]f32{ 9, 17, 27, 38 };
const kick_lift = [4]f32{ 0, 2, 6, 13 };
const harm = [4]u16{ 10, 18, 30, 46 };
const poise = [4]u8{ 1, 2, 4, 6 };
const weight = [4]combat.Weight{ .light, .light, .heavy, .big };
const thrown_px = [4]i32{ 16, 30, 46, 74 };
const thrown_up = [4]f32{ 6, 14, 26, 42 };
const thrown_ticks = [4]u16{ 22, 32, 42, 56 };
// a big one only slides, a share of the way in 8ths
const big_slides = 3;

// the core from the lips: px ahead and up, a tick, at most
const lips_px = 22;
const lips_up = 9;
const speed = 6.5;
const reach_px = 120;
/// its way back over him, and the px behind where the kick ends that it comes down
pub const over_ticks = 42;
pub const over_px = 40;
const behind_px = 11;
const bounce_ticks = 10;
const bounce_px = 4;
const home_px = 9;
// lying: a step colder, cold it stays so long; he waits for it so long, so near
const cools_ticks = 120;
const wait_ticks = 90;
const wait_px = 40;
const lost_px = 160;
// a hot one goes on through the first foe
const second_px = 46;
const second_ticks = 6;
const second_from = 2;

// the heavy: where the core goes in, how far he flies back, how much of it in the air
const set_px = 17;
const back_px = [4]f32{ 34, 48, 68, 88 };
const back_air = 0.6;
const back_lift = 16;
const run_ticks = [4]u16{ 20, 22, 28, 34 };
// what it reaches is what is seen of it, the fire drawn at the sizes picked
const burst_px = [4]f32{ 16, 21, 27, 34 };
const burst_size = [4]f32{ 11, 15, 19, 24 };
const burst_harm = [4]u16{ 20, 45, 75, 120 };
const burst_poise = [4]u8{ 2, 6, 10, 12 };
const burst_rows = 0.6;
// thrown so high a foe turns over in the air, a moment after the blow
const tumble_up = 10;
const tumble_from = 4;
const row_most = [4]u8{ 0, 0, 2, 5 };
const row_ticks = 6;
const row_after = 8;
const row_harm = 15;
const spark_harm = 10;
const spark_px = 8;
const dead_ticks = 120;
const dead_after = 34;
/// after the burst the burnt line lies so long
pub const line_ticks = 40;
const click_tick = 12;
// the dry click is the spark's, short of breath
const dry_gain = Mixer.gain_of(0.35);
const dry_pitch = Mixer.pitch_of(5);
// the held voices: the core that howls through the air, the spark on the line
const howl_voice = 1;
const spark_voice = 2;

const Seen = struct { move: combat.Move, ticks: u32 };
const Second = struct { mob: u8, tick: u32, heat: u2 };

/// at: its place on the ground, px; up: over it
pub const Core = struct {
    pub const State = enum { home, flies, springs, lies, spent };
    state: State = .home,
    heat: u2 = 0,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    far: f32 = 0,

    const Place = struct { at: [2]f32, up: f32 };
    /// where it is so many ticks after it sprang off what it struck
    pub fn sprung(core: *const Core, age: u32) Place {
        const u = share(age, over_ticks);
        return .{
            .at = .{
                core.from[0] + (core.to[0] - core.from[0]) * u,
                core.from[1] + (core.to[1] - core.from[1]) * u,
            },
            .up = lips_up * (1 - u) + over_px * 4 * u * (1 - u),
        };
    }
};

/// the core in the ground and the line back to him: `long` px as far as he went
pub const Fuse = struct {
    pub const State = enum { none, held, runs, burst };
    state: State = .none,
    heat: u2 = 0,
    // set, then: runs, burst since
    set: u32 = 0,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    long: f32 = 0,
    // his heels still draw it
    drawn: bool = false,
    struck: Mobs.Set = .empty,

    /// the spark's part of the line, 0 at him, 1 at the core
    pub fn run(fuse: *const Fuse, tick: u32) f32 {
        return switch (fuse.state) {
            .none, .held => 0,
            .burst => 1,
            .runs => @min(1, share(tick -| fuse.tick, run_ticks[fuse.heat])),
        };
    }

    /// a point of the line, px back from the core
    pub fn point(fuse: *const Fuse, back: f32) [2]f32 {
        return along(fuse.at, fuse.dir, -back);
    }
};

const Toss = struct { live: bool = false, mob: u8 = 0, tick: u32 = 0, up: f32 = 0, ticks: u16 = 1 };

pub const Kind = enum {
    // his shot at the lips, into the ground; a blow of the core, a round one of the row
    flare,
    fan,
    strike,
    blown,
    // the core comes down, is in the arm; his heels' track, dust round a point
    thud,
    gained,
    skid,
    dusts,
    // the burst, a new core in the arm, a press on none
    burst,
    forged,
    click,
};
/// what went off lately, the oldest one's place taken: its ground, px over it
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .flare,
    heat: u2 = 0,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    size: f32 = 0,
    seed: u8 = 0,
    dir: SheetStrip.Dir = .right,
};
pub const mark_ticks = 80;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Iron, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.core = .{};
    self.fuse.state = .none;
    self.gone = 0;
    self.second = null;
    self.seen = null;
    for (&self.flights) |*one| one.live = false;
    for (&self.marks) |*one| one.live = false;
}

/// px mob i is thrown up now
pub fn height(self: *const Iron, i: usize, tick: u32) f32 {
    for (&self.flights) |*toss| {
        if (!toss.live or toss.mob != i) continue;
        const u = share(tick -| toss.tick, toss.ticks);
        return if (u < 1) toss.up * 4 * u * (1 - u) else 0;
    }
    return 0;
}

/// what of a core is in the arm: its heat, null none
pub fn loaded(self: *const Iron) ?u2 {
    return if (self.core.state == .home) self.core.heat else null;
}

pub fn dead(self: *const Iron) bool {
    return self.core.state == .spent;
}

pub fn step(self: *Iron, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const holds = context.held == .iron;
    const fights = holds and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    if (self.second) |next| if (scene.tick >= next.tick) {
        self.second = null;
        self.meets(context, next.mob, next.heat, .on);
    };
    self.flies(context);
    self.tumbles(scene);
    self.burns(context, fights);
    self.forges(scene, holds);
    if (!fights) {
        self.seen = null;
        self.gone = 0;
        self.fuse.drawn = false;
        // out of his hand it is in the arm again, cold
        if (!holds and self.core.state != .spent) self.core = .{};
        return;
    }
    const ticks = player.mode_ticks;
    if (self.seen) |last| if (last.move == player.move and last.ticks == ticks) return;
    self.acts(context, ticks);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
}

fn acts(self: *Iron, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const move = player.move;
    if (move == fight_form_cyborg_iron.aims or move == fight_form_cyborg_iron.sets) {
        if (ticks == 0) {
            self.gone = 0;
            if (self.core.state != .home) return player.follow(fight_form_cyborg_iron.clicks);
        }
        if (move == fight_form_cyborg_iron.sets) return self.setting(scene, ticks);
        if (ticks == fight_form_cyborg_iron.shot_tick) self.fires(scene);
    } else if (move == fight_form_cyborg_iron.kicked or move == fight_form_cyborg_iron.thrown) {
        const heat = self.kick;
        const long = fight_form_cyborg_iron.kick_ticks[heat];
        self.slides(scene, kick_px[heat], share(ticks, long), kick_lift[heat]);
        if (ticks >= long + 6) self.after_kick(player);
    } else if (move == fight_form_cyborg_iron.backs or move == fight_form_cyborg_iron.waits) {
        self.waiting(player);
    } else if (move == fight_form_cyborg_iron.holds) {
        self.fuse.drawn = false;
    } else if (move == fight_form_cyborg_iron.looks) {
        const over = self.fuse.state == .none or
            (self.fuse.state == .burst and scene.tick -| self.fuse.tick > 20);
        if (over) player.set_mode(.idle);
    } else if (move == fight_form_cyborg_iron.clicks) {
        if (ticks == click_tick) {
            self.leave(scene, .{ .kind = .click, .at = lips(player), .up = lips_up });
            scene.put(arm_sound.id("cyborg_iron_spark", 0, 0), dry_gain, 0, dry_pitch);
        }
    }
}

fn fires(self: *Iron, scene: Scene) void {
    const player = scene.player;
    const heat = self.core.heat;
    self.kick = heat;
    self.gone = 0;
    self.turn +%= 1;
    self.rests = kicked_to(scene, kick_px[heat]);
    self.core.state = .flies;
    self.core.tick = scene.tick;
    self.core.dir = player.dir;
    self.core.at = lips(player);
    self.core.up = lips_up;
    self.core.far = 0;
    self.leave(scene, .{ .kind = .flare, .heat = heat, .at = self.core.at, .up = lips_up });
    self.leave(scene, .{ .kind = .skid, .heat = heat, .at = self.rests, .size = kick_px[heat] });
    if (heat == top(scene)) say(scene, "shot_great", 0) else say(scene, "shot", self.turn);
    player.follow(if (heat < 2) fight_form_cyborg_iron.kicked else fight_form_cyborg_iron.thrown);
}

// where a kick of `far` px leaves his feet: walls stop him
fn kicked_to(scene: Scene, far: f32) [2]f32 {
    var probe = scene.player.*;
    for (0..@intFromFloat(far)) |_| {
        probe.move_by(probe.dir.way() * @as(@Vector(2, i32), @splat(-fixed.one)), scene.solid);
    }
    return fixed.px_float(probe.feet_middle());
}

/// `u` of the way back, fast first, in one low arc
fn slides(self: *Iron, scene: Scene, far: f32, u: f32, lift: f32) void {
    const to = far * (1 - (1 - u) * (1 - u) * (1 - u));
    self.goes_back(scene, to);
    scene.player.arms.lift = @intFromFloat(@round(lift * 4 * u * (1 - u) * fixed.one));
}

fn goes_back(self: *Iron, scene: Scene, to: f32) void {
    const units: i32 = @intFromFloat(@round((to - self.gone) * fixed.one));
    self.gone += fixed.float_of(units);
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(-units));
    scene.player.move_by(way, scene.solid);
}

// what he does till the core is home: his front stays on the foe, he walks or stands
fn after_kick(self: *const Iron, player: *Player) void {
    if (self.core.state == .home) return player.set_mode(.idle);
    player.follow(fight_form_cyborg_iron.waits);
}

fn waiting(self: *const Iron, player: *Player) void {
    const core = &self.core;
    if (core.state == .home or core.state == .spent) return player.set_mode(.idle);
    if (core.state == .lies) {
        if (core.far > wait_ticks or away(player, core.at) > wait_px) return player.set_mode(.idle);
    }
    const walks = @reduce(.Or, player.pos != player.prev_pos);
    const move = if (walks) fight_form_cyborg_iron.backs else fight_form_cyborg_iron.waits;
    if (move != player.move) player.follow(move);
}

fn setting(self: *Iron, scene: Scene, ticks: u32) void {
    const player = scene.player;
    if (ticks == 0) say(scene, "load1", 0);
    if (ticks == fight_form_cyborg_iron.set_tick) self.sets(scene);
    const past = ticks -| fight_form_cyborg_iron.set_tick;
    if (past == 0) return;
    const far = back_px[self.fuse.heat];
    const air: f32 = fight_form_cyborg_iron.flight_ticks / 2 - 1;
    const now: f32 = @floatFromInt(past);
    if (now <= air) {
        const u = now / air;
        const out = 1 - (1 - u) * (1 - u) * (1 - u);
        self.goes_back(scene, far * back_air * out);
        player.arms.lift = @intFromFloat(@round(back_lift * 4 * u * (1 - u) * fixed.one));
    } else {
        const u = @min(1, (now - air) / (fight_form_cyborg_iron.flight_ticks - air));
        const out = 1 - (1 - u) * (1 - u) * (1 - u);
        self.goes_back(scene, far * (back_air + (1 - back_air) * out));
        if (past == @as(u32, @intFromFloat(air)) + 1) {
            say(scene, "skid", 0);
            self.leave(scene, .{
                .kind = .skid,
                .heat = 2,
                .at = kicked_to(scene, far * (1 - back_air)),
                .size = far * (1 - back_air),
            });
        }
    }
    const lands = fight_form_cyborg_iron.set_tick + fight_form_cyborg_iron.flight_ticks;
    if (ticks > lands) player.follow(fight_form_cyborg_iron.looks);
}

// the core goes into the ground: all its heat is spent, the arm is dead
fn sets(self: *Iron, scene: Scene) void {
    const player = scene.player;
    const heat = self.core.heat;
    const at = along(feet_of(player), player.dir, set_px);
    self.gone = 0;
    self.turn +%= 1;
    self.core = .{ .state = .spent };
    self.spent = scene.tick;
    self.fuse = .{
        .state = .held,
        .heat = heat,
        .set = scene.tick,
        .tick = scene.tick,
        .at = at,
        .dir = player.dir,
        .drawn = true,
    };
    self.leave(scene, .{ .kind = .fan, .heat = heat, .at = lips(player), .up = 4 });
    self.leave(scene, .{ .kind = .blown, .heat = heat, .at = at, .up = 3, .size = 8 });
    self.leave(scene, .{ .kind = .dusts, .at = feet_of(player), .size = 18 });
    // said last: a hit's own cue is the same sound at full gain
    defer say(scene, "set", 0);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !in_round(scene, i, at, 14)) continue;
        const own = arm_sound.id("cyborg_iron_set", gain_of(scene), 0);
        _ = fight_hit.hit_mob(scene, i, .flown, harm[0] / 2, 1, player.feet_middle(), own);
        if (!foe.light(scene.mobs, i)) continue;
        _ = scene.mobs.hurl(i, fixed.scale(way_of(player.dir), Mobs.push_for(fixed.sub(7))));
    }
}

fn flies(self: *Iron, context: Context) void {
    const scene = context.scene;
    const core = &self.core;
    const age = scene.tick -| core.tick;
    switch (core.state) {
        .home, .spent => {},
        .flies => {
            const held = arm_sound.id("cyborg_iron_shot_hold", 0, 0);
            scene.sounds.held[howl_voice] = .{
                .loop = @backingInt(held),
                .gain = arm_sound.set_gain,
                .pitch = Mixer.pitch_of(5 * core.far / reach_px),
            };
            for (0..2) |_| {
                core.far += speed / 2.0;
                core.at = along(core.at, core.dir, speed / 2.0);
                if (self.strikes(context)) return;
            }
        },
        .springs => {
            const now = core.sprung(age);
            core.at = now.at;
            core.up = now.up;
            if (age + 2 >= over_ticks and self.home(scene)) return;
            if (age < over_ticks) return;
            core.state = .lies;
            core.tick = scene.tick;
            core.far = 0;
            core.at = core.to;
            self.leave(scene, .{ .kind = .thud, .heat = core.heat, .at = core.at });
            heard(scene, "land", core.at, 0);
        },
        .lies => {
            const bounce = share(age, bounce_ticks);
            core.up = bounce_px * 4 * bounce * (1 - bounce);
            core.far += 1;
            if (self.home(scene)) return;
            const cold = core.heat == 0;
            if (age >= cools_ticks) {
                core.tick = scene.tick;
                if (cold) {
                    core.* = .{};
                } else core.heat -= 1;
            }
            if (away(scene.player, core.at) > lost_px) core.* = .{};
        },
    }
}

// his feet on it: it is in the arm, as hot as it lay
fn home(self: *Iron, scene: Scene) bool {
    const core = &self.core;
    if (away(scene.player, core.to) > home_px or scene.player.in_hand() != .iron) return false;
    core.* = .{ .heat = core.heat };
    const at = lips(scene.player);
    self.leave(scene, .{ .kind = .gained, .heat = core.heat, .at = at, .up = lips_up });
    say(scene, "home", 0);
    return true;
}

// the first foe, dummy, thing or wall the flying core meets; true: it springs back
fn strikes(self: *Iron, context: Context) bool {
    const scene = context.scene;
    const core = &self.core;
    const x: i32 = @intFromFloat(@round(core.at[0]));
    const y: i32 = @intFromFloat(@round(core.at[1]));
    const box = [4]i32{ x - 4, y - 10, 8, 12 };
    const heat = core.heat;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        self.meets(context, i, heat, .first);
        if (heat >= second_from) if (behind(scene, i, core.dir)) |k| {
            const mob: u8 = @intCast(k);
            self.second = .{ .mob = mob, .tick = scene.tick + second_ticks, .heat = heat };
        };
        core.heat = hotter(scene, heat);
        self.springs(scene);
        return true;
    }
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        const middle = Dummy.feet(game_overworld.built.dummy)[0];
        const side: i8 = if (middle < scene.player.feet_middle()[0]) -1 else 1;
        fight_hit.hit_dummy(scene, side, harm[heat], weight[heat]);
        self.struck(scene, core.at, heat);
        heard(scene, "hit1", core.at, self.turn);
        core.heat = hotter(scene, heat);
        self.springs(scene);
        return true;
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (!fixed.overlaps(box, fight_hit.object_box(spot))) continue;
        _ = fight_hit.hit_object(scene, i);
        self.struck(scene, core.at, heat);
        self.springs(scene);
        return true;
    }
    const walled = world_grid.Tiles.first_solid_in(scene.solid, .{ x - 1, y - 2, 2, 2 }) != null;
    if (walled) self.struck(scene, core.at, heat);
    if (!walled and core.far < reach_px) return false;
    self.springs(scene);
    return true;
}

// off what it struck, over him, down behind where the kick leaves him, where he can stand
fn springs(self: *Iron, scene: Scene) void {
    const core = &self.core;
    core.state = .springs;
    core.tick = scene.tick;
    core.from = core.at;
    var far: f32 = behind_px;
    while (far > 0) : (far -= 1) {
        const at = along(self.rests, core.dir, -far);
        const x: i32 = @intFromFloat(at[0]);
        const y: i32 = @intFromFloat(at[1]);
        if (world_grid.Tiles.first_solid_in(scene.solid, .{ x - 2, y - 2, 4, 3 }) == null) break;
    }
    core.to = along(self.rests, core.dir, -far);
}

const Order = enum { first, on };

fn meets(self: *Iron, context: Context, i: usize, heat: u2, order: Order) void {
    const scene = context.scene;
    if (i >= scene.mobs.n or !scene.mobs.alive(i)) return;
    const at = fixed.px_float(scene.mobs.feet(i));
    const first = order == .first;
    const damage = if (first) harm[heat] else harm[heat] * 6 / 10;
    const level = gain_of(scene);
    const own = switch (order) {
        .first => arm_sound.id("cyborg_iron_hit1", level, self.turn),
        .on => arm_sound.id("cyborg_iron_hit2", level, self.turn),
    };
    const from = scene.player.feet_middle();
    self.struck(scene, at, heat);
    if (!fight_hit.hit_mob(scene, i, weight[heat], damage, poise[heat], from, own)) return;
    arm_sound.heard(scene, own, at, 0);
    const way = way_of(self.core.dir);
    self.throws(context, i, way, if (first) .{
        .px = thrown_px[heat],
        .up = thrown_up[heat],
        .ticks = thrown_ticks[heat],
        .harm = damage / 2,
    } else .{ .px = 60, .up = 14, .ticks = 36, .harm = damage / 2 });
}

const Throw = struct { px: i32, up: f32, ticks: u16, harm: u16 };

// a small one flies, a big one only slides
fn throws(self: *Iron, context: Context, i: usize, way: @Vector(2, i32), how: Throw) void {
    const scene = context.scene;
    if (!scene.mobs.alive(i)) return;
    const light = foe.light(scene.mobs, i);
    const px = if (light) how.px else @divTrunc(how.px * big_slides, 8);
    if (light) scene.mobs.grab(i, scene.player.feet_middle(), how.ticks);
    context.knocks.hurl(scene, i, way, Mobs.push_for(px * fixed.one), how.harm);
    if (!light) return;
    for (&self.flights) |*toss| if (toss.mob == i) {
        toss.live = false;
    };
    self.flights[self.next_flight] = .{
        .live = true,
        .mob = @intCast(i),
        .tick = scene.tick,
        .up = how.up,
        .ticks = how.ticks,
    };
    self.next_flight = (self.next_flight + 1) % flights_most;
}

// thrown high it turns by its four sides, down again it faces who threw it
fn tumbles(self: *Iron, scene: Scene) void {
    for (&self.flights) |*toss| {
        if (!toss.live or toss.up < tumble_up) continue;
        const i = toss.mob;
        const age = scene.tick -| toss.tick;
        if (i >= scene.mobs.n or age > toss.ticks) {
            toss.live = false;
            continue;
        }
        if (age < tumble_from or !scene.mobs.alive(i)) continue;
        const turning = age - tumble_from;
        const quarter = if (toss.up > 24) turning / 4 else turning / 6;
        const sides = [4]SheetStrip.Dir{ .left, .up, .right, .down };
        const off = scene.player.feet_middle() - scene.mobs.feet(i);
        const side = if (age == toss.ticks) SheetStrip.facing(off) else sides[quarter % 4];
        scene.mobs.face[i] = way_of(side);
    }
}

// the nearest foe close behind the one struck, on the core's way
fn behind(scene: Scene, struck_mob: usize, dir: SheetStrip.Dir) ?usize {
    const from = fixed.px_float(scene.mobs.feet(struck_mob));
    var best: ?usize = null;
    var near: f32 = second_px;
    for (0..scene.mobs.n) |i| {
        if (i == struck_mob or !scene.mobs.alive(i)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        const ahead = dir.ahead();
        const far = (at[0] - from[0]) * ahead[0] + (at[1] - from[1]) * ahead[1];
        const aside = @abs((at[0] - from[0]) * ahead[1] - (at[1] - from[1]) * ahead[0]);
        if (far < 0 or far > near or aside > 14) continue;
        near = far;
        best = i;
    }
    return best;
}

fn struck(self: *Iron, scene: Scene, at: [2]f32, heat: u2) void {
    self.leave(scene, .{ .kind = .strike, .heat = heat, .at = at, .up = 9, .size = 10 });
}

/// the fuse: he draws the line, holds the spark, it runs, it bursts, the line goes up after it
fn burns(self: *Iron, context: Context, fights: bool) void {
    const scene = context.scene;
    const player = scene.player;
    const fuse = &self.fuse;
    const age = scene.tick -| fuse.tick;
    switch (fuse.state) {
        .none => {},
        .held => {
            const sets_it = fights and player.move == fight_form_cyborg_iron.sets;
            const holds_it = fights and player.move == fight_form_cyborg_iron.holds;
            if (fuse.drawn) {
                const feet = feet_of(player);
                const ahead = fuse.dir.ahead();
                fuse.long = @max(fuse.long, (fuse.at[0] - feet[0]) * ahead[0] +
                    (fuse.at[1] - feet[1]) * ahead[1] - 4);
            }
            if (!sets_it and !holds_it) {
                fuse.state = .runs;
                fuse.tick = scene.tick;
                say(scene, "run", 0);
                return;
            }
            const flown = scene.tick -| fuse.set;
            if (flown < fight_form_cyborg_iron.flight_ticks) return;
            if (flown == fight_form_cyborg_iron.flight_ticks) say(scene, "spark", 0);
            const held = arm_sound.id("cyborg_iron_spark_hold", 0, 0);
            scene.sounds.held[spark_voice] = .{
                .loop = @backingInt(held),
                .gain = arm_sound.set_gain,
            };
            if (age >= cools_ticks) {
                fuse.tick = scene.tick;
                fuse.heat -|= 1;
            }
        },
        .runs => {
            const u = fuse.run(scene.tick);
            const held = arm_sound.id("cyborg_iron_run_hold", 0, 0);
            const gain = @as(f32, arm_sound.set_gain) * (0.6 + 0.8 * u);
            scene.sounds.held[spark_voice] = .{
                .loop = @backingInt(held),
                .gain = @intFromFloat(@min(Mixer.full, gain)),
                .pitch = Mixer.pitch_of(-5 + 15 * u),
            };
            if (fuse.heat >= second_from) self.passes(context, fuse.point(fuse.long * (1 - u * u)));
            if (u >= 1) self.bursts(context);
        },
        .burst => {
            const past = age -| row_after;
            const nth = past / row_ticks;
            const row = age >= row_after and past % row_ticks == 0 and nth < row_most[fuse.heat];
            if (row and nth * 11 + 19 < @as(u32, @intFromFloat(fuse.long))) {
                self.goes_up(context, @intCast(nth));
            }
            if (age >= line_ticks) fuse.state = .none;
        },
    }
}

// the running spark strikes who stands on the line, each once
fn passes(self: *Iron, context: Context, at: [2]f32) void {
    const scene = context.scene;
    for (0..scene.mobs.n) |i| {
        if (self.fuse.struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!in_round(scene, i, at, spark_px)) continue;
        self.fuse.struck.set(i);
        self.lashes(scene, i, spark_harm, at);
    }
}

fn lashes(self: *Iron, scene: Scene, i: usize, damage: u16, at: [2]f32) void {
    const own = arm_sound.id("cyborg_iron_hit1", gain_of(scene), self.turn);
    _ = fight_hit.hit_mob(scene, i, .flown, damage, 1, subpixels(at), own);
    heard(scene, "hit1", at, self.turn);
}

fn bursts(self: *Iron, context: Context) void {
    const scene = context.scene;
    const fuse = &self.fuse;
    const heat = fuse.heat;
    const at = fuse.at;
    fuse.state = .burst;
    fuse.tick = scene.tick;
    fuse.struck = .empty;
    const size = burst_size[heat];
    self.leave(scene, .{ .kind = .burst, .heat = heat, .at = at, .up = 7, .size = size });
    self.leave(scene, .{ .kind = .dusts, .at = at, .size = size * 1.7 });
    scene.juice.shake = @max(scene.juice.shake, 5 + 3 * @as(u8, heat));
    defer heard(scene, "burst_great", at, 0);
    const own = arm_sound.id("cyborg_iron_burst_great", gain_of(scene), 0);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !in_round(scene, i, at, burst_px[heat])) continue;
        const damage = burst_harm[heat];
        const from = subpixels(at);
        const big = weight[@max(1, heat)];
        if (!fight_hit.hit_mob(scene, i, big, damage, burst_poise[heat], from, own)) continue;
        const off = scene.mobs.feet(i) - from;
        // who stands on it goes ahead
        const on_it = fixed.within(off, .{ 0, 0 }, 5 * fixed.one);
        const way = if (on_it) way_of(fuse.dir) else fixed.unit_or(off, way_of(fuse.dir));
        const more: i32 = heat;
        self.throws(context, i, way, .{
            .px = 26 + 11 * more,
            .up = 26 + 6 * @as(f32, @floatFromInt(heat)),
            .ticks = 48 + 5 * @as(u16, heat),
            .harm = damage / 4,
        });
    }
    const x: i32 = @intFromFloat(at[0] - burst_px[heat]);
    const y: i32 = @intFromFloat(at[1] - burst_px[heat] * burst_rows);
    const wide: i32 = @intFromFloat(2 * burst_px[heat]);
    const tall: i32 = @intFromFloat(2 * burst_px[heat] * burst_rows);
    const box = [4]i32{ x, y, wide, tall };
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        const middle = Dummy.feet(game_overworld.built.dummy)[0];
        const side: i8 = if (middle < subpixels(at)[0]) -1 else 1;
        fight_hit.hit_dummy(scene, side, burst_harm[heat], .big);
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}

fn goes_up(self: *Iron, context: Context, nth: u8) void {
    const scene = context.scene;
    const fuse = &self.fuse;
    const at = fuse.point(19 + 11 * @as(f32, @floatFromInt(nth)));
    const heat: u2 = if (fuse.heat == 3 and nth < 3) 2 else 1;
    const size: f32 = 9 - @as(f32, @floatFromInt(nth));
    self.leave(scene, .{ .kind = .blown, .heat = heat, .at = at, .up = 4, .size = size });
    if (nth == 0) heard(scene, "line", at, 0);
    for (0..scene.mobs.n) |i| {
        if (fuse.struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!in_round(scene, i, at, 12)) continue;
        fuse.struck.set(i);
        self.lashes(scene, i, row_harm, at);
    }
}

// a while after the core is spent and gone up there is a new one in the arm, cold
fn forges(self: *Iron, scene: Scene, holds: bool) void {
    if (self.core.state != .spent or scene.tick -| self.spent < dead_ticks) return;
    const fuse = &self.fuse;
    if (fuse.state == .held or fuse.state == .runs) return;
    if (fuse.state == .burst and scene.tick -| fuse.tick < dead_after) return;
    self.core = .{};
    if (!holds) return;
    const player = scene.player;
    self.leave(scene, .{ .kind = .forged, .at = lips(player), .up = lips_up });
    say(scene, "forged", 0);
    if (player.mode != .idle) return;
    player.set_mode(.attack);
    player.follow(fight_form_cyborg_iron.snaps);
}

fn leave(self: *Iron, scene: Scene, how: Mark) void {
    const out = &self.marks[self.next_mark];
    out.* = how;
    out.live = true;
    out.tick = scene.tick;
    out.seed = self.next_mark *% 7 +% self.turn;
    out.dir = scene.player.dir;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

fn gain_of(scene: Scene) u2 {
    return @min(scene.player.gain, 2);
}

// how hot the core gets: a step a level
fn top(scene: Scene) u2 {
    return gain_of(scene) + 1;
}

fn hotter(scene: Scene, heat: u2) u2 {
    return @min(top(scene), heat +| 1);
}

fn say(scene: Scene, comptime name: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_iron_" ++ name, gain_of(scene), nth);
}

// a sound from where it is
fn heard(scene: Scene, comptime name: []const u8, at: [2]f32, nth: usize) void {
    arm_sound.heard(scene, arm_sound.id("cyborg_iron_" ++ name, gain_of(scene), nth), at, 0);
}

fn feet_of(player: *const Player) [2]f32 {
    return fixed.px_float(player.feet_middle());
}

fn lips(player: *const Player) [2]f32 {
    return along(feet_of(player), player.dir, if (player.dir.ahead()[1] == 0) lips_px else 14);
}

fn along(from: [2]f32, dir: SheetStrip.Dir, far: f32) [2]f32 {
    const ahead = dir.ahead();
    return .{ from[0] + ahead[0] * far, from[1] + ahead[1] * far };
}

fn way_of(dir: SheetStrip.Dir) @Vector(2, i32) {
    return dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
}

fn away(player: *const Player, at: [2]f32) f32 {
    const feet = feet_of(player);
    return vecmath.len(@Vector(2, f32){ at[0] - feet[0], at[1] - feet[1] });
}

fn subpixels(at: [2]f32) @Vector(2, i32) {
    return fixed.from_floats(at);
}

/// mob i's feet in a flat round of `reach` px, half a body more
fn in_round(scene: Scene, i: usize, at: [2]f32, reach: f32) bool {
    const feet = fixed.px_float(scene.mobs.feet(i));
    const dx = feet[0] - at[0];
    const dy = (feet[1] - at[1]) / burst_rows;
    const most = reach + 6;
    return dx * dx + dy * dy <= most * most;
}

fn share(age: u32, of: u32) f32 {
    return @min(1, @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(of)));
}

test {
    _ = @import("test_iron.zig");
}
