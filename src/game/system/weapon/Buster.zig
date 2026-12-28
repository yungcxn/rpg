//! the cyborg's buster in the run: its loaded shots, the beat that hangs a sphere and strikes it

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
worlds: Worlds = .{},
spheres: [spheres_most]Sphere = @splat(.{}),
// the sphere his hands are on: hung, struck, or in a foe as his fist calls its rings
mine: ?u8 = null,
// ticks the load has run, on into the shot's own clock; the stage it is in, ticks since it began
load_clock: u16 = 0,
load_stage: u3 = 0,
load_age: u16 = 0,
// a press just before the claws bite, it lands with them
early: bool = false,
// the heavy key pressed while the sphere he missed is in the way: the next hangs once it is not
asked: bool = false,
// the last jaw that broke, for the view
slip: Slip = .{},
tosses: Tosses = .{},
// subpixels of his own way done by the move under way
shifted: i32 = 0,

const Buster = @This();

const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fight_form_cyborg_buster = @import("../../fight/form/cyborg/buster.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
const foe = @import("foe.zig");
const point = @import("point.zig");
const Worlds = @import("Buster/Worlds.zig");
const Sphere = @import("Buster/Sphere.zig");
const turbine = @import("Buster/turbine.zig");

const Beat = fight_form_cyborg_buster.Beat;
const sets = fight_form_cyborg_buster.sets;
const blow = fight_form_cyborg_buster.blow;
const calls = fight_form_cyborg_buster.calls;
const shuts = fight_form_cyborg_buster.shuts;
const bursts = fight_form_cyborg_buster.bursts;
const slips = fight_form_cyborg_buster.slips;

const spheres_most = 5;

/// how a jaw broke: `near` how far it had closed then, 0 to 1
const Slip = struct {
    live: bool = false,
    tick: u32 = 0,
    jaw: u2 = 0,
    near: f32 = 0,
    at: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
};

/// what a last blow does: a small foe goes `px` along its way (minus: back) and `up` px high for
/// `ticks`, a big one is shoved a share of it
pub const Throw = struct { px: f32, up: f32 = 0, ticks: u16 = 0 };
const big_share = 0.3;
/// px before his feet a foe thrown back lands at the nearest
const clear_of_him = 26;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Buster, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.worlds.clear();
    for (&self.spheres) |*sphere| sphere.phase = .none;
    self.mine = null;
    self.load_clock = 0;
    self.asked = false;
    self.slip.live = false;
    self.tosses.clear();
}

/// the sphere his hands are on
pub fn held_sphere(self: *Buster) ?*Sphere {
    return &self.spheres[self.mine orelse return null];
}

fn move_of(player: *const Player) ?combat.Move {
    if (player.in_hand() != .buster or player.mode != .attack) return null;
    return player.move;
}

/// the heavy key hangs no second sphere through one he missed: the press waits till that is gone,
/// any other key takes it back
pub fn bare(self: *Buster, scene: Scene, tapped: combat.Press) combat.Press {
    const player = scene.player;
    const asked = (self.asked or tapped == .heavy) and (tapped == .none or tapped == .heavy);
    self.asked = false;
    if (!self.awake or player.in_hand() != .buster) return tapped;
    // his hands are on another one: that press is the beat's
    if (player.mode == .attack and self.mine != null) return tapped;
    for (&self.spheres) |*sphere| {
        if (!sphere.in_the_way(player)) continue;
        if (player.buffered == .heavy) player.buffered = .none;
        self.asked = asked;
        return if (tapped == .heavy) .none else tapped;
    }
    return if (asked) .heavy else tapped;
}

/// a press as the claws stand lit lands his fist, one just before waits for their bite, any other
/// breaks the jaw
pub fn press(self: *Buster, context: Context, pressed: Player.Pressed) bool {
    const player = context.scene.player;
    if (pressed.press != .heavy or player.mode != .attack) return false;
    const k = Beat.jaw_of(player.move) orelse return player.move == blow;
    // no jaw stands there yet: a press too many breaks nothing, nor does the one that began a new
    // beat while the last sphere's rings still slam
    const sphere = self.held_sphere() orelse return true;
    if (sphere.phase != .hangs or pressed.tick < Beat.opens(k)) return true;
    if (self.early) return true;
    if (pressed.tick < Beat.keeps(k) or pressed.tick > Beat.lets_go(k)) {
        self.breaks(context, k, pressed.tick);
    } else if (pressed.tick < Beat.touches(k)) {
        self.early = true;
    } else self.lands(context, sphere, k);
    return true;
}

// his fist is on the sphere, the ring too
fn lands(self: *Buster, context: Context, sphere: *Sphere, k: u2) void {
    if (k + 1 == sphere.level)
        sphere.says(context.scene, "press_great", 0)
    else
        sphere.says(context.scene, "press", k);
    sphere.ring_on();
    const next = if (sphere.rings == sphere.level) blow else Beat.jaws[sphere.rings];
    self.turns(context.scene.player, next);
}

/// the claws bite: the sign to press, higher with each jaw
const bites = [Beat.most]i8{ 0, Mixer.pitch_of(3), Mixer.pitch_of(6) };
const slips_early: f32 = Mixer.pitch_of(-2);
const slips_late: f32 = Mixer.pitch_of(-7);

fn breaks(self: *Buster, context: Context, k: u2, tick: u32) void {
    const sphere = self.held_sphere() orelse return;
    const gone: f32 = @floatFromInt(tick -| Beat.opens(k));
    const whole: f32 = @floatFromInt(Beat.touches(k) - Beat.opens(k));
    self.slip = .{
        .live = true,
        .tick = context.scene.tick,
        .jaw = k,
        .near = @min(1, gone / whole),
        .at = sphere.at,
        .dir = sphere.dir,
    };
    // no word of the set is a miss: it slips past, the later the lower
    const low: i8 = @intFromFloat(slips_early + (slips_late - slips_early) * self.slip.near);
    turbine.bent(context.scene, "pass", sphere.at, sphere.level - 1, 0, low);
    self.mine = null;
    sphere.leaves(self, context);
    self.turns(context.scene.player, slips);
}

// the running move goes on into another one of the arm's
fn turns(self: *Buster, player: *Player, move: combat.Move) void {
    player.follow(move);
    self.shifted = 0;
    self.early = false;
}

pub fn step(self: *Buster, context: Context, _: ?[4]i32) void {
    const player = context.scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const in_hand = player.in_hand() == .buster;
    if (!self.awake and !in_hand) return;
    self.awake = true;
    self.worlds.step(self, context);
    for (&self.spheres) |*sphere| sphere.step(self, context);
    var down = self.tosses.step(context.scene).iterator(.{});
    while (down.next()) |i| {
        const at = fixed.px_float(context.scene.mobs.feet(i));
        turbine.say(context.scene, "land", at, turbine.level_of(player), i);
    }
    if (in_hand) self.loads(player);
    const move = move_of(player);
    self.lets_go(context, move);
    if (move) |own| self.acts(context, own);
    const waits = player.arms.release_stage != null and player.buffered == .light;
    const shoots = if (move) |own| own == .light1 or load.stage_of_move(own) > 0 else false;
    if (!in_hand or (player.arms.charge == 0 and !waits and !shoots)) self.load_clock = 0;
}

fn loads(self: *Buster, player: *Player) void {
    // a load let go waits for his hands: no press or dash between takes it
    if (player.arms.release_stage != null and player.buffered == .none) player.buffered = .light;
    const held = player.arms.charge;
    if (held == 0) return;
    // a blow on him took the one before, the key still down
    const anew = held == 1;
    const stage = player.charge_stage();
    self.load_clock = if (anew) 1 else self.load_clock +| 1;
    self.load_age = if (anew or stage != self.load_stage) 0 else self.load_age +| 1;
    self.load_stage = stage;
}

/// last in the tick, a slowed one too: what cuts the load or stops what flies cuts its hum
pub fn after_mobs(self: *Buster, context: Context) void {
    if (!self.awake) return;
    turbine.loads(context.scene);
    self.worlds.hums(context.scene);
    for (&self.spheres) |*sphere| {
        sphere.hums(context.scene);
        sphere.rams(context);
    }
}

// rolled away, hurt or stopped in the beat: it leaves with the rings it has
fn lets_go(self: *Buster, context: Context, move: ?combat.Move) void {
    const sphere = self.held_sphere() orelse return;
    switch (sphere.phase) {
        .hangs => {
            const at_it = if (move) |own| Beat.jaw_of(own) != null or own == blow else false;
            if (at_it) return;
            self.mine = null;
            sphere.leaves(self, context);
        },
        .held, .flies, .sticks => {},
        .none, .creeps, .bursts, .pops, .spent => self.mine = null,
    }
}

fn acts(self: *Buster, context: Context, move: combat.Move) void {
    const player = context.scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) {
        self.shifted = 0;
        self.early = false;
    }
    self.shifts(context.scene, move);
    if (Beat.jaw_of(move)) |k| {
        if (move == sets and ticks == Beat.born) self.hangs(context);
        const sphere = self.held_sphere() orelse {
            // it is gone from under his hands: nothing holds him there
            if (ticks > Beat.born) player.mode_ticks = player.spec().total();
            return;
        };
        if (ticks == Beat.opens(k)) sphere.says(context.scene, "ring", k);
        if (ticks == Beat.touches(k)) {
            turbine.bent(context.scene, "ready", sphere.at, sphere.level - 1, 0, bites[k]);
        }
        if (self.early and ticks >= Beat.touches(k)) return self.lands(context, sphere, k);
        // a press on the last tick he sees of the window is heard before this
        if (ticks > Beat.lets_go(k)) self.breaks(context, k, ticks);
        return;
    }
    if (move == blow) {
        const sphere = self.held_sphere() orelse return;
        if (ticks == Beat.struck and sphere.phase == .hangs) sphere.takes_blow(context.scene);
        if (ticks + 1 >= player.spec().total()) self.turns(player, calls);
        return;
    }
    if (move == calls or move == shuts or move == bursts) return self.commands(context, move);
    const stage = load.stage_of_move(move);
    if (stage == 0 and move != .light1) return;
    if (ticks == fight_form_cyborg_buster.leaves) {
        // a blow before it is out costs him the shot alone
        context.scene.vitals.spend(player.spec().stamina);
        self.worlds.shoots(self, context, stage, self.load_clock);
        self.load_clock = 0;
    }
}

// in a free place, else in that of the oldest
fn hangs(self: *Buster, context: Context) void {
    var best: usize = 0;
    for (&self.spheres, 0..) |*sphere, i| {
        if (sphere.phase == .none) {
            best = i;
            break;
        }
        if (sphere.clock > self.spheres[best].clock) best = i;
    }
    self.spheres[best].hangs(context, @min(context.scene.player.gain + 1, Beat.most));
    self.mine = @intCast(best);
}

// his fist calls ring after ring down; the stick, a load let go or the end of it frees him
fn commands(self: *Buster, context: Context, move: combat.Move) void {
    const scene = context.scene;
    const player = scene.player;
    const walks = scene.held.contains(.left) != scene.held.contains(.right) or
        scene.held.contains(.up) != scene.held.contains(.down);
    const shoots = player.buffered == .light and player.releases();
    const over = move != bursts and self.mine == null;
    if (walks or shoots or over) {
        player.mode_ticks = player.spec().total();
        return;
    }
    const sphere = self.held_sphere() orelse return;
    if (move == bursts or sphere.phase != .sticks) return;
    const left = sphere.burst_at() -| sphere.age;
    if (left <= Beat.ahead_of_burst) self.turns(player, bursts);
}

/// a ring slams: his fist shuts with it while he stands there
pub fn ring_slams(self: *Buster, context: Context, sphere: *const Sphere) void {
    const own = self.held_sphere() orelse return;
    const move = move_of(context.scene.player) orelse return;
    if (own != sphere or !(move == blow or move == calls or move == shuts)) return;
    self.turns(context.scene.player, shuts);
}

const Shift = struct { ticks: u8, px: f32 };
const kicked = [_]Shift{
    .{ .ticks = 6, .px = 1 },
    .{ .ticks = 6, .px = -4 },
    .{ .ticks = 8, .px = -2 },
};
// thrown back fastest at the shot, a step slower with every pose
const kicked_full = [_]Shift{
    .{ .ticks = 6, .px = 1 },
    .{ .ticks = 4, .px = -5 },
    .{ .ticks = 6, .px = -5 },
    .{ .ticks = 6, .px = -3 },
    .{ .ticks = 8, .px = -3 },
    .{ .ticks = 8, .px = -2 },
    .{ .ticks = 10, .px = -1 },
    .{ .ticks = 8, .px = 1 },
};
// back out of the way of the great fist, then driven in: he ends where it still finds the sphere
const leans = [Beat.most][4]Shift{ leaned(7), leaned(6), leaned(4) };
fn leaned(gives: f32) [4]Shift {
    return .{
        .{ .ticks = 4, .px = -2 },
        .{ .ticks = 4, .px = -2 },
        .{ .ticks = 6, .px = -(gives + 1) },
        .{ .ticks = 8, .px = 5 },
    };
}
const thrown_up = [_]Shift{
    .{ .ticks = 4, .px = 0 },
    .{ .ticks = 10, .px = -1 },
    .{ .ticks = 12, .px = 5 },
};

fn shifts(self: *Buster, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    const stage = load.stage_of_move(move);
    const steps: []const Shift = steps: {
        if (stage == load.stages) break :steps &kicked_full;
        if (stage > 0) break :steps &kicked;
        if (move == blow) break :steps &leans[@min(player.gain, Beat.most - 1)];
        if (move == bursts) break :steps &thrown_up;
        return;
    };
    const by: i32 = shift_at(steps, player.mode_ticks) - self.shifted;
    if (by == 0) return;
    const before = player.pos;
    const way = player.dir.way();
    player.move_by(way * @as(@Vector(2, i32), @splat(by)), scene.solid);
    // what a wall took is not made up for
    self.shifted += @reduce(.Add, (player.pos - before) * way);
}

fn shift_at(steps: []const Shift, tick: u32) i32 {
    var px: f32 = 0;
    var from: u32 = 0;
    for (steps) |one| {
        const share = @as(f32, @floatFromInt(@min(tick -| from, one.ticks))) /
            @as(f32, @floatFromInt(one.ticks));
        px += one.px * share;
        from += one.ticks;
    }
    return @intFromFloat(@round(px * fixed.one));
}

pub fn throws(
    self: *Buster,
    context: Context,
    target: point.Target,
    way: @Vector(2, i32),
    how: Throw,
    harm: u16,
) void {
    const scene = context.scene;
    const i = switch (target) {
        .dummy => return,
        .mob => |i| i,
        .object => unreachable,
    };
    if (!scene.mobs.alive(i)) return;
    const back = how.px < 0;
    const along = way * @as(@Vector(2, i32), @splat(if (back) -fixed.one else fixed.one));
    var far = @abs(how.px);
    if (back) {
        const off = fixed.px_float(scene.mobs.feet(i) - scene.player.feet_middle());
        const between = @reduce(.Add, off * @as(@Vector(2, f32), @floatFromInt(way)));
        far = @min(far, @max(0, between - clear_of_him));
    }
    const light = foe.light(scene.mobs, i);
    if (how.up > 0 and light) return self.tosses.fling(context, i, .{
        .way = along,
        .px = far,
        .up = how.up,
        .ticks = how.ticks,
        .harm = harm,
    });
    const share: f32 = if (light) 1 else big_share;
    const speed = Mobs.push_for(@intFromFloat(far * share * fixed.one));
    context.knocks.hurl(scene, i, along, speed, harm);
}

/// px mob i is in the air now
pub fn height(self: *const Buster, i: usize, tick: u32) f32 {
    return self.tosses.height(i, tick);
}

test {
    _ = @import("test_buster.zig");
    _ = @import("test_buster_edges.zig");
    _ = @import("test_buster_heard.zig");
}
