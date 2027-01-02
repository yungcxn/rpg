//! Nerve in the run: whom it is sewn through, what runs down it, the tug, the current, its tears

const Nerve = @This();

// it was his since the last reset: only then anything here can be live
awake: bool = false,
/// it is in him now: its free end is seen
his: bool = false,
beat: Beat = .{},
chain: Sewn = .{},
/// frames of it: one is two ticks
clock: u32 = 0,
halved: bool = false,
pulses: [most_pulses]Pulse = @splat(.{}),
next_pulse: u8 = 0,
leap: ?Leap = null,
/// its last shapes as it leapt
ghosts: [most_ghosts]Ghost = @splat(.{}),
next_ghost: u8 = 0,
/// light held
taut: bool = false,
tug: ?Tug = null,
/// foes the tug threw, until they stop
thrown: Mobs.Set = .empty,
feed: Feed = .{},
burst: ?Burst = null,
/// a free foe is in reach of its end
feels: bool = false,
pictures: Pictures = .{},
tongues: Licks = .{},
tosses: Tosses = .{},
lifts: Lifts = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fresh = @import("fresh.zig");
const foe = @import("foe.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Lifts = @import("Lifts.zig");
const Tosses = @import("Tosses.zig");
pub const Sewn = @import("Nerve/Sewn.zig");
pub const Pictures = @import("Nerve/Pictures.zig");
pub const Licks = @import("Nerve/Licks.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const nerve_pen = @import("../../art/form/alien/nerve_pen.zig");
const fight_form_alien_nerve = @import("../../fight/form/alien/nerve.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const player_look = @import("../../player/look.zig");
const stored = @import("../../art/base/stored.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");
const Filament = Sewn.Filament;

const harm = fight_form_alien_nerve.harm;
const lump_reaches = fight_form_alien_nerve.lump_reaches;

/// one past the last takes the oldest's place: as fast as he can press there are three
pub const most_pulses = 4;
const most_ghosts = 4;
const most_lumps = lump_reaches.len;

/// px of its length at rest by the level: out of him, out of a foe
const rests_at = [2][3]f64{ .{ 27, 38, 50 }, .{ 17, 20, 24 } };
/// slack a cord keeps, him to the first, foe to foe
const slack_of = [2]f64{ 24, 19 };
const pulse_px = 15;
const tug_px = 17;
const lump_px = 6.5;
/// px past its end a pulse still glows
const glows_on = 20;
/// where it cracks with nobody near, px ahead, down, up
const cracks_at = @Vector(3, f64){ 34, 2, 12 };

pub const Pulse = struct {
    live: bool = false,
    light: nerve_pen.Pulse = .{ .at = 0 },
    /// the tug's own: it hurts as it throws
    tugs: bool = false,
    /// it has been at the end
    arrived: bool = false,
    /// whom it ran through
    struck: Mobs.Set = .empty,
};

/// its end on its way, two frames
const Leap = struct {
    to: Target,
    from: @Vector(3, f64),
    frame: u8 = 0,
    harm: u16,
    weight: combat.Weight,
};
const Target = union(enum) { mob: u8, point: @Vector(3, f64) };

const Ghost = struct { rope: Filament = .{}, age: u8 = 255 };

const Tug = struct { way: @Vector(2, i32), frame: u8 = 0, sides: [Sewn.most]i2 = @splat(1) };

/// what a held heavy has sent in
const Feed = struct {
    runs: bool = false,
    lumps: [most_lumps]nerve_pen.Lump = @splat(.{ .at = 0 }),
    reaches: [most_lumps]u8 = @splat(0),
    n: u8 = 0,
    sent: u8 = 0,
    fray: f64 = 0,
    dim: f64 = 0,
    /// who ran into the live nerve since the last lump left
    crossed: Mobs.Set = .empty,
};

/// whom it goes off in, from the first on, whoever of them falls of it
const Burst = struct {
    lumps: u8,
    row: [Sewn.most]u8 = @splat(0),
    n: u8 = 0,
    ticks: u16 = 0,
    next: u8 = 0,
    /// where it went off last, px
    from: [2]f32,
};

pub fn reset(self: *Nerve, context: Context) void {
    if (self.awake) {
        fresh.put_but(self, &.{"tongues"});
        self.tongues.clear();
    }
    context.scene.player.alien.nerve = .{};
}

/// px mob i is off the ground
pub fn height(self: *const Nerve, i: usize, tick: u32) f32 {
    const lifted = if (self.chain.has(i)) |j| self.chain.links[j].lift else 0;
    return @max(lifted, self.lifts.height(i, tick), self.tosses.height(i, tick));
}

/// it has no blade: all it does goes along it
pub fn blade(_: *Nerve, context: Context, box: ?[4]i32) ?[4]i32 {
    return if (context.held == .nerve) null else box;
}

pub fn next_foe(self: *const Nerve, player: *const Player, mobs: *const Mobs) ?u8 {
    return self.chain.next(mobs, player.feet_middle(), player.gain);
}

pub fn step(self: *Nerve, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .nerve and scene.player.mode != .morph;
    if (!self.awake and !his) return;
    self.awake = true;
    _ = self.tosses.step(scene);
    self.pictures.step();
    if (his and !self.his) self.grows(player);
    if (!his and self.his) self.lets_go(false);
    self.his = his;
    self.keeps(scene);
    const news = self.beat.step(player, his);
    if (news.ended) |ended| self.ends(player, ended);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
    };
    if (self.taut) self.draws_in(scene);
    self.throws_on(context);
    self.feeds(scene);
    self.bursts(context);
    self.halved = !self.halved;
    if (self.halved) self.frame(context);
    player.alien.nerve.holds = his and self.chain.n > 0;
    player.alien.nerve.fills = self.fills();
}

// out of him anew: it is short yet
fn grows(self: *Nerve, player: *const Player) void {
    self.chain.side = 0;
    self.roots(player, null);
    self.chain.begins(self.chain.root);
}

// swapped, changed back or dead: nobody stays on it
fn lets_go(self: *Nerve, his: bool) void {
    self.chain.drop(his);
    for (&self.pulses) |*pulse| pulse.live = false;
    self.leap = null;
    self.taut = false;
    self.tug = null;
    self.burst = null;
    self.feed.runs = false;
    self.feed.n = 0;
}

fn fills(self: *const Nerve) bool {
    for (self.feed.lumps[0..self.feed.n]) |own| if (own.passed == 0) return true;
    return false;
}

// who hangs on it is still the one it took; who is dead is healed over
fn keeps(self: *Nerve, scene: Scene) void {
    const feet = scene.player.feet_middle();
    var j: usize = 0;
    while (j < self.chain.n) {
        const link = &self.chain.links[j];
        if (Sewn.is_there(link, scene.mobs)) {
            link.feet = scene.mobs.feet(link.mob);
            j += 1;
            continue;
        }
        const were = self.chain.row();
        const at_once = self.feed.runs or self.burst != null;
        if (self.chain.heal(j, feet, at_once) == .tore) self.frees(scene, &were, j + 1);
    }
    if (self.leap) |leap| switch (leap.to) {
        .point => {},
        .mob => |i| if (i >= scene.mobs.n or !scene.mobs.alive(i)) {
            self.leap = null;
        },
    };
}

// those of `were` from the `from`-th on are let go: a start back, then they go their own way
fn frees(self: *Nerve, scene: Scene, were: *const Sewn.Row, from: usize) void {
    const feet = scene.player.feet_middle();
    for (were.mobs[@min(from, were.n)..were.n]) |i| {
        if (i >= scene.mobs.n or !scene.mobs.alive(i)) continue;
        self.lifts.up(i, @truncate(scene.tick), 2, 12);
        if (!foe.light(scene.mobs, i)) continue;
        const way = fixed.unit_or(scene.mobs.feet(i) - feet, .{ fixed.one, 0 });
        _ = scene.mobs.hurl(i, fixed.scale(way, Mobs.push_for(freed_by)));
    }
}
const freed_by = 5 * fixed.one;

// broken off by a blow: what ran in it is out
fn ends(self: *Nerve, player: *const Player, ended: combat.Move) void {
    const now: ?combat.Move = if (player.mode == .attack) player.move else null;
    if (ended == fight_form_alien_nerve.pulls) self.taut = false;
    if (ended == fight_form_alien_nerve.feeds and now != fight_form_alien_nerve.bursts) {
        self.feed.runs = false;
        self.feed.n = 0;
        for (self.chain.on()) |*link| link.charge = 0;
    }
    if (ended == fight_form_alien_nerve.bursts and self.burst != null) {
        // he was hurt or dashed: what was let go goes off all the same
        self.feed.runs = false;
    }
}

fn acts(self: *Nerve, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    const act = fight_form_alien_nerve.act_of(move) orelse return;
    if (tick == 0) self.turns_him(player, scene.mobs, act);
    switch (act) {
        .sends => if (tick == fight_form_alien_nerve.lands(act, gain)) {
            scene.sounds.insert(.swing);
            self.sends(.{ .live = true, .light = .{ .at = 0 } });
        },
        .pulls => {
            self.taut = true;
            if (tick > 0 and self.chain.n > 0) self.turns_him(player, scene.mobs, act);
        },
        .slackens => {},
        .tugs => if (tick == fight_form_alien_nerve.lands(act, gain)) self.tugs(scene),
        .feeds => {
            if (tick == 0) {
                self.feed.runs = true;
                self.feed.n = 0;
                self.feed.sent = 0;
                for (self.chain.on()) |*link| link.fill = 0;
            }
            const sent = fight_form_alien_nerve.lumps_at(tick, gain);
            if (sent > self.feed.sent) self.lump(scene, sent);
        },
        .bursts => if (tick == 0) {
            self.burst = .{
                .lumps = self.feed.sent,
                .n = self.chain.n,
                .from = fixed.to_float(player.feet_middle()),
            };
            for (self.chain.on(), 0..) |*link, j| self.burst.?.row[j] = link.mob;
            self.feed.fray = 1;
        },
    }
}

// he looks to whom he holds, or is about to, but where the stick says otherwise
fn turns_him(
    self: *const Nerve,
    player: *Player,
    mobs: *const Mobs,
    act: fight_form_alien_nerve.Act,
) void {
    const stick = player.alien.nerve.stick;
    const at = switch (act) {
        .sends => blk: {
            if (stick[0] != 0 or stick[1] != 0) return;
            if (self.chain.n > 0) break :blk self.chain.links[0].feet;
            break :blk mobs.feet(self.next_foe(player, mobs) orelse return);
        },
        .pulls, .tugs, .feeds => if (self.chain.n > 0) self.chain.links[0].feet else return,
        .slackens, .bursts => return,
    };
    const off = at - player.feet_middle();
    const own = fixed.dot(off, player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one)));
    // on a diagonal he does not turn to and fro
    if (own > @divTrunc(fixed.len(off) * 6, 10)) return;
    player.dir = SheetStrip.facing(off);
}

fn sends(self: *Nerve, pulse: Pulse) void {
    self.pulses[self.next_pulse] = pulse;
    self.next_pulse = (self.next_pulse + 1) % most_pulses;
}

fn frame(self: *Nerve, context: Context) void {
    const scene = context.scene;
    self.clock +%= 1;
    for (&self.ghosts) |*ghost| ghost.age +|= 1;
    self.tongues.step();
    const feeding = self.feed.runs;
    self.feed.dim = if (feeding) @min(1, self.feed.dim + 0.25) else @max(0, self.feed.dim - 0.04);
    if (!feeding) self.feed.fray = @max(0, self.feed.fray - 0.014);
    for (self.chain.on()) |*link| {
        link.age +|= 1;
        if (!feeding) {
            link.lift *= 0.7;
            link.fill = @max(0, link.fill - 0.1);
            link.charge = if (link.fill == 0) 0 else link.charge;
        }
    }
    if (self.his) self.hangs(scene);
    for (&self.chain.dead) |*own| {
        if (!own.live()) continue;
        const sticks = if (own.mob) |i| i < scene.mobs.n and scene.mobs.alive(i) else false;
        const held = if (sticks) self.neck(scene.mobs, scene.tick, own.mob.?) else own.rope.p[0];
        own.rope.step(held, null, null, self.clock);
        own.rope.length *= 0.97;
        own.age += 1;
    }
    self.runs(scene);
    self.lumps_on(scene);
    self.combs(scene);
}

fn roots(self: *Nerve, player: *const Player, to: ?f64) void {
    const feet = stored.stand(player_look.sprite_at(player, 1));
    const sideways = player.dir == .left or player.dir == .right;
    const right = if (to) |x| x > feet[0] else false;
    const ahead = if (sideways) to != null and right == (player.dir == .right) else right;
    const side = &self.chain.side;
    const wanted: f64 = @floatFromInt(@intFromBool(ahead));
    side.* += std.math.clamp(wanted - side.*, -0.2, 0.2);
    self.chain.root = root_of(player, feet, side.*);
}

/// where it leaves him who stands at `feet`: round the back of his head, `side` 0 to 1
pub fn root_of(player: *const Player, feet: [2]f32, side: f64) @Vector(3, f64) {
    const shown = player_form_alien.shown(player).frame();
    const Strips = fight_form_alien_nerve.Strips;
    const a = Strips.mark(shown, .root0) orelse [2]i8{ -9, -22 };
    const b = Strips.mark(shown, .root1) orelse a;
    const x = std.math.lerp(px(a[0]), px(b[0]), side);
    const up = px(shown.lift) - std.math.lerp(px(a[1]), px(b[1]), side);
    return .{ feet[0] + if (player.dir == .left) -x else x, feet[1], up };
}

/// where the nerve goes into mob i: the top of it, a little behind its middle
pub fn neck(self: *const Nerve, mobs: *const Mobs, tick: u64, i: usize) @Vector(3, f64) {
    const feet = fixed.to_float(mobs.feet(i));
    const back: f64 = if (foe.light(mobs, i)) 3 else 5;
    const side: f64 = @floatFromInt(std.math.sign(mobs.face[i][0]));
    const row = mobs.row(i);
    const heap = mobs.kind[i] == .skeleton and mobs.state[i] == .own;
    const stands = px(row.base[1] + @divExact(row.base[3], 2) - row.body[1]);
    const high = if (heap) heap_high else stands - goes_into_it;
    const up = self.height(i, @truncate(tick));
    return .{ feet[0] - side * back, feet[1] + 0.4, high + up };
}

/// px under the top of its body
const goes_into_it = 1;
const heap_high = 9;

// the cords between him and them, then its free end
fn hangs(self: *Nerve, scene: Scene) void {
    const player = scene.player;
    const chain = &self.chain;
    const coming = self.next_foe(player, scene.mobs);
    const first = if (chain.n > 0) chain.links[0].mob else coming;
    self.roots(player, if (first) |i| fixed.float_of(scene.mobs.feet(i)[0]) else null);
    const feet = player.feet_middle();
    var from = chain.root;
    for (0..chain.n) |j| {
        const link = &chain.links[j];
        link.neck = self.neck(scene.mobs, scene.tick, link.mob);
        const rope = &link.rope;
        const far = Filament.len(link.neck - from);
        const limit = Sewn.limit(j);
        const held: f64 = if (self.taut) 0.1 else 1;
        const slack = @max(0, 1 - far / limit) * slack_of[@intFromBool(j > 0)] * held + 1;
        const grows_by: f64 = if (rope.length < far + slack) 0.35 else 0.2;
        rope.length += (far + slack - rope.length) * grows_by;
        const drawn = chain.drawn_out(j, feet);
        const strain = std.math.clamp((drawn - limit + 7) / 7, 0, 1);
        rope.tight += (strain - rope.tight) * 0.4;
        rope.step(from, link.neck, null, self.clock);
        rope.glow -|= 1;
        if (rope.gap > 0) {
            rope.gap -= 1;
            if (rope.gap == 0) self.knits(scene, rope);
        }
        from = link.neck;
        // held taut it lasts twice as long
        const counts = !self.taut or self.clock % 2 == 0;
        if (drawn > limit) rope.sings += @intFromBool(counts) else rope.sings -|= 2;
        if (rope.sings == 1 and drawn > limit) scene.play_at(.fork_crackle, link.feet[0]);
        if (rope.sings < Sewn.sings_for) continue;
        self.tears(scene, j);
        break;
    }
    self.free_end(scene, coming);
}

fn tears(self: *Nerve, scene: Scene, j: usize) void {
    const were = self.chain.row();
    const rope = &self.chain.links[j].rope;
    const way = rope.p[Filament.points - 1] - rope.p[0];
    const first = self.chain.links[j].feet[0];
    const at = self.chain.tear(j);
    self.show(scene, slanted(.tear, way), at, false);
    self.frees(scene, &were, j);
    scene.juice.shake = @max(scene.juice.shake, 3);
    scene.play_at(.thud, first);
}

fn knits(self: *Nerve, scene: Scene, rope: *Filament) void {
    rope.glow = 12;
    const at = (rope.p[7] + rope.p[8]) * Filament.splat(0.5);
    self.show(scene, .knit, at + @Vector(3, f64){ 0, 0, 9 }, false);
    scene.juice.shake = @max(scene.juice.shake, 2);
    scene.play_at(.fork_crackle, fixed.from_float(@floatCast(at[0])));
}

fn free_end(self: *Nerve, scene: Scene, coming: ?u8) void {
    const player = scene.player;
    const chain = &self.chain;
    const tail = &chain.tail;
    const at_him = chain.n == 0;
    const from = if (at_him) chain.root else chain.links[chain.n - 1].neck;
    const full = rests_at[@intFromBool(!at_him)][player.gain];
    const blind = self.taut or self.feed.runs;
    chain.grown = @min(1, chain.grown + 0.09);
    self.feels = coming != null and !blind;
    if (self.leap != null) return self.leaps(scene, from);
    const t: f64 = @floatFromInt(self.clock);
    var aim: ?@Vector(3, f64) = null;
    if (self.feels) {
        const to = self.neck(scene.mobs, scene.tick, coming.?);
        const far = @max(1, Filament.len(to - from));
        const goes = @min(far - 7, full * 0.92) * (0.8 + 0.2 * trig.sin(t * 0.28)) / far;
        aim = from + (to - from) * Filament.splat(goes) +
            @Vector(3, f64){ 0, 1.6 * trig.sin(t * 0.19), 5 + 2.2 * trig.sin(t * 0.23) };
    } else if (at_him and @abs(player.last_step) < fixed.sub(0.2)) {
        const way = player.dir.way();
        const sideways: f64 = if (way[0] == 0) 0.9 else 1;
        const side: f64 = if (player.dir == .left) -1 else 1;
        const feet = fixed.to_float(player.feet_middle());
        aim = .{
            feet[0] - side * (full * 0.66 + 4) * sideways,
            feet[1] + 5 + 2 * trig.sin(t * 0.05),
            7 + 1.5 * px(player.gain + 1) + 2.5 * trig.sin(t * 0.11),
        };
    }
    tail.length += (full * chain.grown - tail.length) * 0.25;
    tail.step(from, null, aim, self.clock);
}

// two frames through the air, then it is in
fn leaps(self: *Nerve, scene: Scene, from: @Vector(3, f64)) void {
    const leap = &self.leap.?;
    const tail = &self.chain.tail;
    leap.frame += 1;
    if (leap.frame == 3) {
        const own = leap.*;
        self.leap = null;
        return self.lands(scene, own);
    }
    const goal = switch (leap.to) {
        .mob => |i| self.neck(scene.mobs, scene.tick, i),
        .point => |at| at,
    };
    const share: f64 = if (leap.frame == 1) 0.62 else 1;
    const end = leap.from + (goal - leap.from) * Filament.splat(share);
    self.ghosts[self.next_ghost].rope.take(tail);
    self.ghosts[self.next_ghost].age = 0;
    self.next_ghost = (self.next_ghost + 1) % most_ghosts;
    const bow: f64 = if (leap.frame == 1) 7 else 0;
    const middle = (from + end) * Filament.splat(0.5) + @Vector(3, f64){ 0, 0, bow };
    tail.length = Filament.len(end - from) + 3;
    tail.lay(&.{ from, middle, end }, Filament.points);
}

fn lands(self: *Nerve, scene: Scene, leap: Leap) void {
    const chain = &self.chain;
    const from = chain.tail.p[0];
    switch (leap.to) {
        .mob => |i| {
            const to = self.neck(scene.mobs, scene.tick, i);
            self.show(scene, slanted(.join, to - from), to, to[0] < from[0]);
            const at = from_vec(from);
            // who can not be hurt now it slides off of
            if (!fight_hit.goes_in(scene, i, leap.weight, leap.harm, 1, at, .thud)) return;
            fight_hit.hit_objects_near(scene, scene.mobs.feet(i), breaks_px, leap.weight);
            if (!scene.mobs.alive(i)) return;
            self.lifts.up(i, @truncate(scene.tick), 3, 14);
            chain.sew(scene.mobs, i, to);
        },
        .point => |at| {
            self.show(scene, slanted(.crack, at - from), at, at[0] < from[0]);
            const ground = from_vec(at);
            const box = [4]i32{
                fixed.px(ground)[0] - 9, fixed.px(ground)[1] - 9, 18, 14,
            };
            var met: Mobs.Set = .empty;
            var each = scene.mobs.meet(box, .body, &met);
            while (each.next()) |i| {
                met.set(i);
                _ = fight_hit.hit_mob(scene, i, leap.weight, leap.harm, 1, ground, .thud);
            }
            const dummy = Dummy.feet(game_overworld.built.dummy);
            if (fixed.within(dummy, ground, breaks_px)) {
                const side: i8 = if (at[0] >= from[0]) 1 else -1;
                fight_hit.hit_dummy(scene, side, leap.harm, leap.weight);
            }
            fight_hit.hit_objects_near(scene, ground, breaks_px, leap.weight);
        },
    }
}

/// light runs through it at mob i's back
pub fn is_hot(self: *const Nerve, mob: u8) bool {
    var room: [Sewn.most]f64 = undefined;
    const ways = self.chain.ways(&room);
    const way = ways[self.chain.has(mob) orelse return false];
    for (&self.pulses) |*pulse| {
        if (pulse.live and @abs(pulse.light.at - way) < 12) return true;
    }
    for (self.feed.lumps[0..self.feed.n]) |own| if (@abs(own.at - way) < 8) return true;
    return false;
}

const breaks_px = 12 * fixed.one;

// nobody is near: it goes for a thing that stands there, else it cracks in the air
fn strikes_out(self: *Nerve, scene: Scene, way: @Vector(2, i32), damage: u16) void {
    const weight: combat.Weight = .light;
    const feet = scene.player.feet_middle();
    var least: i64 = @as(i64, Sewn.first_leap * fixed.one) * (Sewn.first_leap * fixed.one);
    var thing: ?@Vector(2, i32) = null;
    const dummy = Dummy.feet(game_overworld.built.dummy);
    if (fixed.squared(dummy - feet) < least) {
        least = fixed.squared(dummy - feet);
        thing = dummy;
    }
    for (0..game_overworld.built.obj_pos.len) |i| {
        if (scene.progress.gone.isSet(i)) continue;
        const at = fight_hit.object_ground(i);
        if (fixed.squared(at - feet) >= least) continue;
        least = fixed.squared(at - feet);
        thing = at;
    }
    const to: @Vector(3, f64) = if (thing) |at| to_vec(at, 7) else blk: {
        const along = fixed.to_float(way);
        const at = fixed.to_float(feet);
        break :blk .{
            at[0] + along[0] * cracks_at[0], at[1] + along[1] * cracks_at[0] + cracks_at[1],
            cracks_at[2],
        };
    };
    self.leaps_to(.{ .point = to }, damage, weight);
}

fn leaps_to(self: *Nerve, to: Target, damage: u16, weight: combat.Weight) void {
    const tail = &self.chain.tail;
    const tip = tail.p[tail.n - 1];
    self.leap = .{ .to = to, .from = tip, .harm = damage, .weight = weight };
}

// what runs in it: who it reaches is hurt then, not before
fn runs(self: *Nerve, scene: Scene) void {
    var room: [Sewn.most]f64 = undefined;
    const gain = scene.player.gain;
    for (&self.pulses) |*pulse| {
        if (!pulse.live) continue;
        const ways = self.chain.ways(&room);
        const light = &pulse.light;
        const speed: f64 = if (pulse.tugs) tug_px else pulse_px;
        light.at += if (light.home) -speed else speed;
        if (!pulse.tugs) for (ways, 0..) |way, j| {
            const reached = if (light.home) light.at <= way + 1 else light.at >= way;
            const mob = self.chain.links[j].mob;
            if (!reached or pulse.struck.isSet(mob)) continue;
            pulse.struck.set(mob);
            self.jerks(scene, mob, if (light.home) .flown else felt(j), if (light.home)
                harm.home
            else
                harm.pulse[gain]);
        };
        const end = if (ways.len == 0) 0 else ways[ways.len - 1];
        if (light.home) {
            if (light.at < -glows_on) pulse.live = false;
            continue;
        }
        if (!pulse.arrived and light.at >= end) {
            pulse.arrived = true;
            if (!pulse.tugs) self.arrives(scene, end);
        }
        if (light.at > end + glows_on) pulse.live = false;
    }
}

// at its end it leaps to the next; at the last level, with nobody left to take, it runs home
fn arrives(self: *Nerve, scene: Scene, end: f64) void {
    const player = scene.player;
    if (!self.his or self.leap != null or self.feed.runs) return;
    const damage = harm.pulse[player.gain];
    if (self.next_foe(player, scene.mobs)) |i| {
        self.leaps_to(.{ .mob = i }, damage, .light);
    } else if (self.chain.n == 0) {
        const one: @Vector(2, i32) = @splat(fixed.one);
        self.strikes_out(scene, player.dir.way() * one, damage);
    } else if (player.gain == 2 and self.chain.n > 2) {
        self.sends(.{ .live = true, .light = .{ .at = end, .home = true, .size = 1.3 } });
    }
}

// one press is felt once: the world holds for the first of them alone
fn felt(j: usize) combat.Weight {
    return if (j == 0) .light else .flown;
}

fn jerks(self: *Nerve, scene: Scene, i: u8, weight: combat.Weight, damage: u16) void {
    const at = self.neck(scene.mobs, scene.tick, i);
    const moves = [_]Pictures.Fx.Move{ .jerk_a, .jerk_b, .jerk_c };
    self.show(scene, moves[(self.clock + i) % moves.len], at, false);
    const from = scene.player.feet_middle();
    if (fight_hit.hit_mob(scene, i, weight, damage, 1, from, .thud)) {
        self.lifts.up(i, @truncate(scene.tick), 1.5, 12);
    }
    fight_hit.hit_objects_near(scene, scene.mobs.feet(i), breaks_px, .light);
}

// light held: who hangs too far out comes along, the big one never
fn draws_in(self: *Nerve, scene: Scene) void {
    var before = scene.player.feet_middle();
    for (self.chain.on(), 0..) |*link, j| {
        const gap: i32 = draws_to + 3 * @as(i32, @intFromBool(j == 0)) * fixed.one;
        const off = before - link.feet;
        const far = fixed.len(off);
        before = link.feet;
        const over = far - gap;
        const pace = @min(fixed.sub(0.85), @divTrunc(over * 8, 100));
        if (pace <= fixed.sub(0.15) or !foe.light(scene.mobs, link.mob)) continue;
        const up = scene.mobs.middle(link.mob) - link.feet;
        foe.hold(scene, link.mob, link.feet + off + up, pace);
        if ((scene.tick + 6 * j) % 12 != 0) continue;
        const at = fixed.to_float(link.feet);
        self.pictures.show(.{
            .move = .drag,
            .level = scene.player.gain + 1,
            .at = at,
            .lies = true,
        });
    }
}
const draws_to = 27 * fixed.one;

fn tugs(self: *Nerve, scene: Scene) void {
    const player = scene.player;
    const way = fight_form_alien_nerve.tug_way(player.alien.nerve, player.dir);
    scene.sounds.insert(.swing);
    self.sends(.{ .live = true, .tugs = true, .light = .{ .at = 0, .size = 1.6 } });
    if (self.chain.n == 0) {
        if (self.next_foe(player, scene.mobs)) |i| {
            return self.leaps_to(.{ .mob = i }, harm.tug[player.gain], .heavy);
        }
        return self.strikes_out(scene, way, harm.tug[player.gain]);
    }
    var tug: Tug = .{ .way = way };
    for (self.chain.on(), 0..) |*link, j| {
        tug.sides[j] = if (link.feet[0] >= player.feet_middle()[0]) 1 else -1;
    }
    self.tug = tug;
    self.thrown = .empty;
}

/// how far the tug throws a foe; no nearer to him than this
const tug_far = 26 * fixed.one;
const stops_from = 23 * fixed.one;
const tug_frames = 18;

// one after the other they go the way he tugs, into each other, never through him
fn throws_on(self: *Nerve, context: Context) void {
    const scene = context.scene;
    const feet = scene.player.feet_middle();
    var thrown = self.thrown.iterator(.{});
    while (thrown.next()) |i| {
        if (i >= scene.mobs.n or !scene.mobs.alive(i)) {
            self.thrown.unset(i);
            continue;
        }
        const off = scene.mobs.feet(i) - feet;
        const near = @abs(off[0]) < stops_from and @abs(off[1]) < 14 * fixed.one;
        if (near and fixed.dot(scene.mobs.aim[i], off) < 0) scene.mobs.aim[i] = .{ 0, 0 };
        if (context.knocks.flying.isSet(i)) continue;
        self.thrown.unset(i);
        const other = beside(scene.mobs, i) orelse continue;
        const middle = (scene.mobs.feet(i) + scene.mobs.feet(other)) >> @splat(1);
        const at = to_vec(.{ middle[0], @max(scene.mobs.foot_y(i), scene.mobs.foot_y(other)) }, 9);
        self.show(scene, .clash, at, false);
        scene.juice.shake = @max(scene.juice.shake, 3);
        for ([_]usize{ i, other }) |own| {
            if (scene.mobs.alive(own)) scene.mobs.grab(own, feet, clash_stuns);
        }
        fight_hit.hit_objects_near(scene, middle, breaks_px, .heavy);
    }
    const tug = if (self.tug) |*own| own else return;
    if (!self.halved) return;
    defer {
        tug.frame += 1;
        if (tug.frame > tug_frames) self.tug = null;
    }
    if (tug.frame % 2 == 0) return;
    const j = tug.frame / 2;
    if (j >= self.chain.n) return;
    const i = self.chain.links[j].mob;
    const from = scene.mobs.feet(i) - tug.way;
    const damage = harm.tug[scene.player.gain];
    const weight: combat.Weight = if (j == 0) .heavy else .flown;
    const went_in = fight_hit.hit_mob(scene, i, weight, damage, 2, from, .thud);
    fight_hit.hit_objects_near(scene, scene.mobs.feet(i), breaks_px, .heavy);
    self.show(scene, .jerk_b, self.neck(scene.mobs, scene.tick, i), false);
    if (!went_in or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) return;
    context.knocks.hurl(scene, i, tug.way, Mobs.push_for(tug_far), harm.clash);
    self.lifts.up(i, @truncate(scene.tick), 4, 16);
    self.thrown.set(i);
}
const clash_stuns = 32;

// the one mob i flew into
fn beside(mobs: *const Mobs, i: usize) ?usize {
    for (0..mobs.n) |k| {
        if (k == i or !mobs.alive(k)) continue;
        const off = fixed.px(mobs.feet(k) - mobs.feet(i));
        if (@abs(off[0]) <= 24 and @abs(off[1]) <= 13) return k;
    }
    return null;
}

// a lump leaves him
fn lump(self: *Nerve, scene: Scene, sent: u8) void {
    const feed = &self.feed;
    feed.sent = sent;
    feed.crossed = .empty;
    const whole: f64 = @floatFromInt(fight_form_alien_nerve.lumps[scene.player.gain]);
    feed.fray = @min(0.9, feed.fray + 0.55 / whole);
    scene.sounds.insert(.charge_zap);
    if (self.chain.n == 0) return;
    feed.lumps[feed.n] = .{ .at = 0 };
    feed.reaches[feed.n] = lump_reaches[sent - 1];
    feed.n += 1;
}

fn lumps_on(self: *Nerve, scene: Scene) void {
    const feed = &self.feed;
    var room: [Sewn.most]f64 = undefined;
    const ways = self.chain.ways(&room);
    var kept: u8 = 0;
    for (0..feed.n) |k| {
        var own = feed.lumps[k];
        own.at += lump_px;
        if (own.passed < ways.len and own.at >= ways[own.passed]) {
            self.fed(scene, own.passed);
            own.passed += 1;
        }
        if (own.passed >= @min(feed.reaches[k], ways.len)) continue;
        feed.lumps[kept] = own;
        feed.reaches[kept] = feed.reaches[k];
        kept += 1;
    }
    feed.n = kept;
}

// the first in the row keeps most of it, each further one a step less
fn fed(self: *Nerve, scene: Scene, j: u8) void {
    const link = &self.chain.links[j];
    const light = foe.light(scene.mobs, link.mob);
    scene.mobs.jolted[link.mob] = scene.tick;
    scene.mobs.whitened[link.mob].strike(scene.tick);
    switch (j) {
        0, 1 => {
            link.fill += if (j == 0) 1 else 0.5;
            link.charge = @min(3 - j, link.charge + 1);
            const more: f32 = if (j == 0) 1.7 else 1;
            if (light) link.lift = @min(if (j == 0) @as(f32, 5) else 2, link.lift + more);
        },
        2 => link.charge = 1,
        else => self.show(scene, .flick, link.neck, false),
    }
    scene.play_at(.charge_zap, link.feet[0]);
}

// while it goes in the first two hang fast; at the last level nobody steps through the nerve
fn feeds(self: *Nerve, scene: Scene) void {
    if (!self.feed.runs) return;
    for (self.chain.on()[0..@min(2, self.chain.n)]) |*link| {
        if (link.fill == 0) continue;
        foe.hold(scene, link.mob, scene.mobs.middle(link.mob), 0);
        if (scene.tick % 5 == 0) scene.mobs.jolted[link.mob] = scene.tick;
    }
    if (scene.player.gain < 2 or self.chain.n == 0) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or self.feed.crossed.isSet(i)) continue;
        if (self.chain.has(i) != null or !self.crosses(scene.mobs, i)) continue;
        self.feed.crossed.set(i);
        const from = scene.player.feet_middle();
        const back = self.neck(scene.mobs, scene.tick, i);
        self.show(scene, .cross, back, scene.mobs.feet(i)[0] < from[0]);
        if (!fight_hit.hit_mob(scene, i, .light, harm.live, 2, from, .thud)) continue;
        const way = fixed.unit_or(-scene.mobs.face[i], .{ fixed.one, 0 });
        if (!foe.light(scene.mobs, i)) continue;
        _ = scene.mobs.hurl(i, fixed.scale(way, Mobs.push_for(crossed_by)));
    }
}

const crossed_by = 20 * fixed.one;

fn crosses(self: *const Nerve, mobs: *const Mobs, i: usize) bool {
    const feet = fixed.to_float(mobs.feet(i));
    const ends_at = Filament.points - 1;
    for (self.chain.links[0..self.chain.n]) |*link| for (link.rope.p[1..ends_at]) |p| {
        if (@abs(p[0] - feet[0]) < 8 and @abs(p[1] - feet[1]) < 5 and p[2] < 16) return true;
    };
    return false;
}

/// ticks between one of them and the next
const burst_apart = 8;
/// ticks the first one is thrown at the next, and px short of it
const burst_flies = 12;
const burst_short = 13;

// let go: the first takes the most, each further one a step less, one after the other
fn bursts(self: *Nerve, context: Context) void {
    const scene = context.scene;
    const own = if (self.burst) |*own| own else return;
    const at: u16 = fight_form_alien_nerve.lands(.bursts, scene.player.gain);
    defer own.ticks += 1;
    if (own.ticks + burst_flies == at) self.runs_into_next(context, own);
    if (own.ticks < at + burst_apart * @as(u16, own.next)) return;
    if (own.n == 0) self.fizzles(scene, own.lumps);
    if (own.next < own.n) self.goes_off(context, own);
    own.next += 1;
    if (own.next < own.n) return;
    self.burst = null;
    self.feed.runs = false;
}

// fed full the first one runs on the nerve into the next, a big one stays
fn runs_into_next(self: *Nerve, context: Context, own: *const Burst) void {
    const mobs = context.scene.mobs;
    if (own.n < 2) return;
    const first = own.row[0];
    const second = own.row[1];
    if (!mobs.alive(first) or !mobs.alive(second) or !foe.light(mobs, first)) return;
    const off = mobs.feet(second) - mobs.feet(first);
    const far = fixed.float_of(fixed.len(off)) - burst_short;
    if (far <= 0) return;
    self.tosses.fling(context, first, .{
        .way = fixed.unit_or(off, .{ fixed.one, 0 }),
        .px = far,
        .up = 3,
        .ticks = burst_flies,
        .lies = null,
        .turns = null,
    });
}

fn goes_off(self: *Nerve, context: Context, own: *Burst) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const j = own.next;
    const i = own.row[j];
    if (i >= scene.mobs.n or !scene.mobs.alive(i)) return;
    const level = gain + 1;
    const light = foe.light(scene.mobs, i);
    const feet = scene.mobs.feet(i);
    const at = fixed.to_float(feet);
    const back = self.neck(scene.mobs, scene.tick, i);
    const way = [2]f32{ at[0] - own.from[0], at[1] - own.from[1] };
    const from = fixed.from_floats(own.from);
    const whole = harm.burst[gain] + harm.burst_lump * @as(u16, own.lumps);
    const share = harm.tenths[@min(j, harm.tenths.len - 1)];
    const damage = @max(1, whole * share / 10);
    if (self.chain.has(i)) |k| {
        self.chain.links[k].charge = 0;
        self.chain.links[k].fill = 0;
    }
    const sizes = [_]f32{ 1.1, 0.72, 0.45 };
    const flames = j == 0 or (gain == 2 and j < sizes.len and j + 1 < own.n);
    if (flames) self.lights(level, at, way, if (j == 0 and !light) 1.25 else sizes[j]);
    self.show(scene, switch (j) {
        0 => .burst,
        1 => .jerk_a,
        2 => .jerk_b,
        else => .flick,
    }, back, false);
    if (j < scorches.len) self.pictures.show(.{
        .move = scorches[j],
        .level = level,
        .at = at,
        .lies = true,
    });
    const weight: combat.Weight = if (j == 0) .big else .flown;
    scene.juice.shake = @max(scene.juice.shake, if (j == 0) 8 + 2 * @as(u8, level) else 2);
    scene.play_at(if (j == 0) .wall_slam else .charge_zap, feet[0]);
    fight_hit.hit_objects_near(scene, feet, if (j == 0) 20 * fixed.one else breaks_px, weight);
    own.from = at;
    // a stack goes on leaping as it does anywhere
    if (j < fight_form_alien_nerve.charges.len) {
        const most = Status.max_for(scene.mobs.kind[i], .charge);
        const ticks = Status.rules.get(.charge).ticks;
        for (0..fight_form_alien_nerve.charges[j]) |_| {
            scene.statuses.add(.mob(i), .charge, ticks, most);
        }
    }
    const poise: u8 = ([_]u8{ 4, 2, 1 })[@min(j, 2)];
    if (!fight_hit.hit_mob(scene, i, weight, damage, poise, from, .thud)) return;
    if (!scene.mobs.alive(i)) return;
    scene.mobs.jolted[i] = scene.tick;
    const flies = [_]f32{ 14, 9 };
    if (j < flies.len and light) self.tosses.fling(context, i, .{
        .way = fixed.unit_or(feet - scene.player.feet_middle(), .{ fixed.one, 0 }),
        .px = flies[j],
        .up = 8 - 3 * px(j),
        .ticks = 20,
        .lies = 14,
        .turns = null,
    }) else if (j == 2) self.lifts.up(i, @truncate(scene.tick), 3, 14);
}
const scorches = [_]Pictures.Fx.Move{ .scorch_a, .scorch_b, .scorch_c };

// the fire along the nerve, from where the last one went off over this one
fn lights(self: *Nerve, level: u2, at: [2]f32, way: [2]f32, size: f32) void {
    const long = @sqrt(way[0] * way[0] + way[1] * way[1]);
    const along: [2]f32 = if (long < 1) .{ 1, 0 } else .{ way[0] / long, way[1] / long };
    const back = @min(long, 34);
    const root = [2]f32{ at[0] - along[0] * back, at[1] - along[1] * back };
    const tongue = self.tongues.take();
    const flame = &tongue.flame;
    flame.level = level;
    flame.long = (back + 20) * if (size > 0.6) @as(f32, 1) else 0.85;
    flame.size = size;
    flame.way = .{ along[0], along[1] };
    flame.life = @intFromFloat(@round(9 + 4 * size));
    tongue.at = root;
    tongue.far = at;
    tongue.lit();
}

// nobody hung on it any more: it cracks at its own end
fn fizzles(self: *Nerve, scene: Scene, lumps: u8) void {
    if (lumps == 0 or !self.his) return;
    const tail = &self.chain.tail;
    self.show(scene, .knit, tail.p[tail.n - 1], false);
    scene.juice.shake = @max(scene.juice.shake, 3);
}

// what drags in the grass combs it, what lets go of light sheds it
fn combs(self: *Nerve, scene: Scene) void {
    const level = scene.player.gain + 1;
    for (self.chain.links[0..self.chain.n]) |*link| self.combs_along(&link.rope, level);
    if (self.his) self.combs_along(&self.chain.tail, level);
    if (!self.his) return;
    const flecks = [_]Pictures.Fx.Move{ .fleck_a, .fleck_b, .fleck_c };
    const move = flecks[self.clock % flecks.len];
    for (self.chain.links[0..self.chain.n], 0..) |*link, j| {
        if (!self.taut and link.rope.tight <= 0.5) continue;
        if ((self.clock + j) % 4 != 0) continue;
        self.show(scene, move, link.rope.p[2 + (self.clock + 5 * j) % 12], false);
    }
    const rests = switch (scene.player.gain) {
        0 => self.clock % 26,
        1 => self.clock % 17,
        else => self.clock % 11,
    };
    const tail = &self.chain.tail;
    if (rests == 0) self.show(scene, move, tail.p[tail.n - 1], false);
}

fn combs_along(self: *Nerve, rope: *const Filament, level: u2) void {
    // as often as it has gone two px: every frame would be one on the other
    if (self.clock % 2 != 0) return;
    var i: usize = 2;
    while (i + 1 < rope.n) : (i += 2) {
        const goes = rope.p[i] - rope.old[i];
        if (rope.p[i][2] >= 1.2 or goes[0] * goes[0] + goes[1] * goes[1] < 0.49) continue;
        self.pictures.combs(level, .{ @floatCast(rope.p[i][0]), @floatCast(rope.p[i][1]) });
    }
}

const Slant = enum { tear, join, crack };

// of a picture's five slants, up to down, the one a cord's way has
fn slanted(comptime what: Slant, way: @Vector(3, f64)) Pictures.Fx.Move {
    const across = @abs(way[0]);
    const down = way[1] - way[2];
    const steep = @abs(down) > 2.4 * across;
    const half = @abs(down) > 0.41 * across;
    const out: usize = @as(usize, @intFromBool(half)) + @intFromBool(half and steep);
    const at = if (down < 0) 2 - out else 2 + out;
    return switch (what) {
        .tear => ([_]Pictures.Fx.Move{ .tear_0, .tear_1, .tear_2, .tear_3, .tear_4 })[at],
        .join => ([_]Pictures.Fx.Move{ .join_0, .join_1, .join_2, .join_3, .join_4 })[at],
        .crack => ([_]Pictures.Fx.Move{ .crack_0, .crack_2, .crack_2, .crack_2, .crack_4 })[at],
    };
}

fn show(self: *Nerve, scene: Scene, move: Pictures.Fx.Move, at: @Vector(3, f64), flip: bool) void {
    self.pictures.show(.{
        .move = move,
        .level = scene.player.gain + 1,
        .at = .{ @floatCast(at[0]), @floatCast(at[1]) },
        .up = @floatCast(at[2]),
        .flip = flip,
    });
}

fn to_vec(at: @Vector(2, i32), up: f64) @Vector(3, f64) {
    const own = fixed.to_float(at);
    return .{ own[0], own[1], up };
}

fn from_vec(at: @Vector(3, f64)) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

fn px(value: anytype) f32 {
    return @floatFromInt(value);
}

test {
    _ = Sewn;
    _ = Pictures;
    _ = Licks;
    _ = @import("test_nerve.zig");
}
