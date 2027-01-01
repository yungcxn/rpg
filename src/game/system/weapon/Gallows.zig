//! Room on the Rope in the run: the post in his hands, who hangs there, whom they strike

const Gallows = @This();

// they were in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// the post and the dead one are where he is
hung: bool = false,
/// how it stands, px round his feet: a strip cut into brings it over by and by
post: Stands = undefined,
/// where his hands have it on this tick, how his strip has it
grip: [3]f64 = .{ 0, 0, 0 },
told: Stands = undefined,
/// how far it gives under who hangs there
bent: f64 = 0,
corpse: Corpse = .{},
/// which way it looks, how awake it is
faces: f64 = 1,
awakes: f64 = 0,
/// ticks it still swings out by itself
stills: u8 = 0,
ropes: [ropes_most]Halter = @splat(.{}),
crawl: Crawl = .{},
prints: Prints = .{},
/// ticks till who was struck by one that hangs there is struck again
spared: [entity_mob.max]u8 = @splat(0),
dummy_spared: u8 = 0,
/// where the dead one was in the last frames, oldest first
trail: [trail_most]Trace = @splat(.{}),
tosses: Tosses = .{},
din: GallowsDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Tosses = @import("Tosses.zig");
pub const Corpse = @import("Gallows/Corpse.zig");
pub const Noose = @import("Gallows/Noose.zig");
pub const Halter = @import("Gallows/Halter.zig");
pub const Crawl = @import("Gallows/Crawl.zig");
pub const Prints = @import("Gallows/Prints.zig");
const GallowsDin = @import("Gallows/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Dummy = @import("../../entity/Dummy.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_gallows = @import("../../fight/form/zombie/gallows.zig");
const player_form_zombie_gallows = @import("../../player/form/zombie/gallows.zig");
const number = @import("../../art/base/number.zig");
const gibbet = @import("../../art/form/zombie/gibbet.zig");
const Stands = @import("../../art/form/zombie/gibbet_places.zig").Stands;
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const game_overworld = @import("../../overworld.zig");

const slant = Corpse.slant;
const ropes_most = 3;
pub const trail_most = 6;
/// px he is torn away at most before all of it hangs anew
const jumps_px = 60;
/// no picked move turns or tips the post faster, degrees a tick
const turns_most = 14;
const tips_most = 9;
/// a tick of a share a frame, two ticks, goes by
const a_fifth = 0.1056;

/// round his feet: the angle, how far off, how far up
pub const Trace = struct {
    neck: [3]f64 = .{ 0, 0, 0 },
    foot: [3]f64 = .{ 0, 0, 0 },
    live: bool = false,
};

pub fn reset(self: *Gallows, context: Context) void {
    if (!self.awake) return;
    // the post and the dead one are set anew where they begin
    self.awake = false;
    self.hung = false;
    fresh.put(&self.beat);
    fresh.put(&self.crawl);
    fresh.put(&self.prints);
    fresh.put(&self.tosses);
    for (&self.ropes) |*rope| rope.vanishes();
    self.spared = @splat(0);
    self.dummy_spared = 0;
    self.trail = @splat(.{});
    context.scene.player.zombie.gallows = .{};
}

pub fn step(self: *Gallows, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .gallows;
    if (!self.awake and !his) return;
    self.awake = true;
    self.prints.step();
    self.come_down(scene);
    const news = self.beat.step(player, his);
    if (!his) {
        // out on its rope it is carried off with the post all the same
        if (self.hung and self.crawl.is_out()) {
            self.corpse.hang(self.corpse.level, self.hook(player));
        }
        return self.put_away();
    }
    self.stands(player);
    if (news.ended) |move| self.ended(player, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        self.din.moves(scene, span.move, @intCast(tick), self.count());
    };
    self.stirs(player, scene.tick);
    self.drips(scene);
    self.hangs(context);
    self.follows(player);
    self.knocks_about(context);
    self.din.step(scene);
    self.tells(scene);
}

// all who hung there are free, the rest is not there
fn put_away(self: *Gallows) void {
    if (!self.hung) return;
    self.hung = false;
    self.din = .{};
    for (&self.ropes) |*rope| rope.vanishes();
    self.crawl.hangs_again();
    self.trail = @splat(.{});
}

/// the gallows' level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_gallows.level_of(player) - 1;
}

/// his feet on the ground as it is
pub fn him_of(player: *const Player) [2]f64 {
    const at = fixed.to_float(player.feet_middle());
    return .{ at[0], @as(f64, at[1]) / slant };
}

fn way_of(player: *const Player) [2]f64 {
    const way = player.dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

/// on which side of a foe the dead one sits: always seen from the side
pub fn side_of(player: *const Player) f64 {
    return switch (player.dir) {
        .right, .down => 1,
        .left, .up => -1,
    };
}

fn hook_at(self: *const Gallows, player: *const Player, spot: f64) @Vector(3, f64) {
    const him = him_of(player);
    const level = player_form_zombie_gallows.level_of(player);
    return gibbet.hook(level, self.post, spot) + @Vector(3, f64){ him[0], him[1], 0 };
}

/// where the dead one's rope is tied
pub fn hook(self: *const Gallows, player: *const Player) @Vector(3, f64) {
    return self.hook_at(player, gibbet.builds[gain_of(player)].hangs_at);
}

// his strip says how he has it every other tick: between two it is half way
fn stands(self: *Gallows, player: *const Player) void {
    const own = player_form_zombie_gallows.post(player);
    const level = player_form_zombie_gallows.level_of(player);
    const him = him_of(player);
    const was = self.corpse.at[0];
    const torn = trig.hypot(was[0] - him[0], was[1] - him[1]) > 2 * jumps_px;
    self.grip = own.at;
    if (!self.hung or torn or self.corpse.level != level) {
        self.put_away();
        self.hung = true;
        self.post = own;
        self.told = own;
        self.bent = 0;
        self.faces = side_of(player);
        self.awakes = 0;
        self.corpse.hang(level, self.hook(player));
        return;
    }
    const share: f64 = if (std.meta.eql(own, self.told)) 1 else 0.5;
    self.told = own;
    self.bent += (@as(f64, @floatFromInt(self.count())) - self.bent) * a_fifth;
    const gives = 3 * self.bent * own.sag;
    const turns = (number.past(own.points - self.post.points + 180, 360) - 180) * share;
    const tips = (own.upright - gives - self.post.upright) * share;
    self.post = .{
        .points = number.past(
            self.post.points + std.math.clamp(turns, -turns_most, turns_most),
            360,
        ),
        .upright = self.post.upright + std.math.clamp(tips, -tips_most, tips_most),
        .hold = own.hold,
        .at = .{
            number.mix(self.post.at[0], own.at[0], share),
            number.mix(self.post.at[1], own.at[1], share),
            number.mix(self.post.at[2], own.at[2], share),
        },
        .reel = number.mix(self.post.reel, own.reel, share),
        .sag = own.sag,
        .side = own.side,
    };
}

/// the small ones that hang there
pub fn count(self: *const Gallows) u2 {
    var out: u2 = 0;
    for (&self.ropes) |*rope| out += @intFromBool(rope.small() != null);
    return out;
}

// ropes that hold somebody, a big one too
fn full_ropes(self: *const Gallows) u2 {
    var out: u2 = 0;
    for (&self.ropes) |*rope| out += @intFromBool(rope.small() != null or rope.holds_big());
    return out;
}

// it never hangs quite still: while he stands or walks it wakes now and then
fn stirs(self: *Gallows, player: *const Player, tick: u32) void {
    if (player.mode == .attack or self.crawl.is_out()) return;
    const Fit = struct { until: u32, wild: f64 };
    const fits = [_]Fit{
        .{ .until = 108, .wild = 0.55 },
        .{ .until = 108, .wild = 0.55 },
        .{ .until = 116, .wild = 0.3 },
    };
    const every = 168;
    const from = 80;
    const fit = fits[self.corpse.level - 1];
    const at = tick % every;
    self.corpse.wild = if (at > from and at < fit.until) fit.wild else 0;
}

// old wood: flakes off the first post, what ran down the others still runs
fn drips(self: *const Gallows, scene: Scene) void {
    if (scene.player.zombie.borne) return;
    const level = self.corpse.level;
    // known to the compiler, each: no divide while it runs
    const nth: i32 = switch (level) {
        0, 1 => drop_at(62, scene.tick),
        2 => drop_at(34, scene.tick),
        3 => drop_at(18, scene.tick),
    } orelse return;
    const up = gibbet.builds[level - 1].post * (0.45 + 0.5 * number.noise(nth, 1, 0));
    const him = him_of(scene.player);
    const at = gibbet.place(self.post, up, 0) + @Vector(3, f64){ him[0], him[1], 0 };
    const kind: @TypeOf(scene.parts.kind[0]) = if (level == 1) .rust_flake else .groove_drip;
    scene.parts.burst(kind, Crawl.seen(at), @floatCast(@max(0, at[2])), 1, 0, 0);
}

// which drop falls on this tick, null: none
fn drop_at(comptime every: u32, tick: u32) ?i32 {
    return if (tick % every == 0) @intCast(tick / every % 1000) else null;
}

fn swinging(player: *const Player) bool {
    if (player.mode != .attack) return false;
    return switch (fight_form_zombie_gallows.act_of(player.move) orelse return false) {
        .sways => true,
        .rounds => player.mode_ticks < fight_form_zombie_gallows.lets_at,
        .runs_out => player.zombie.gallows.phase == .rounds and
            player.zombie.gallows.phase_ticks < fight_form_zombie_gallows.lets_at,
        .nooses, .nooses_again, .drags, .steadies, .takes_home => false,
    };
}

// cut short by a dash or a blow, or over
fn ended(self: *Gallows, player: *const Player, move: combat.Move) void {
    // a noose not thrown yet is none
    for (&self.ropes) |*rope| if (rope.doing == .ready) {
        rope.vanishes();
    };
    if (move != fight_form_zombie_gallows.runs_out) return;
    const takes_home = fight_form_zombie_gallows.takes_home;
    if (player.mode == .attack and player.move == takes_home) return;
    self.comes_home();
}

fn comes_home(self: *Gallows) void {
    self.crawl.goes_home(&self.corpse);
    self.stills = 60;
}

fn acts(self: *Gallows, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const own = fight_form_zombie_gallows;
    // a fit it had as he began is over
    if (tick == 0) self.corpse.wild = 0;
    switch (own.act_of(move) orelse return) {
        .nooses, .nooses_again => |act| self.nooses(scene, act == .nooses_again, tick),
        .drags => self.drags(scene, tick),
        .sways => if (tick % own.swing_ticks == 0) {
            self.stills = 0;
        },
        .steadies => if (tick == 0) {
            self.stills = 60;
        },
        .rounds => self.goes_round(context, tick),
        .runs_out => self.runs_out(context, tick),
        .takes_home => {
            if (tick == 0) self.comes_home();
            if (tick == own.home_at) clods(scene, 5);
        },
    }
}

fn free_rope(self: *const Gallows, gain: usize) ?usize {
    for (self.ropes[0..fight_form_zombie_gallows.room[gain]], 0..) |*rope, nth| {
        if (rope.is_free()) return nth;
    }
    return null;
}

fn ready_rope(self: *const Gallows) ?usize {
    for (&self.ropes, 0..) |*rope, nth| if (rope.doing == .ready) return nth;
    return null;
}

fn nooses(self: *Gallows, scene: Scene, again: bool, tick: u32) void {
    const cast = fight_form_zombie_gallows.cast_of(again);
    const player = scene.player;
    const gain = gain_of(player);
    if (tick == 0) {
        const nth = self.free_rope(gain) orelse return;
        const place = fight_form_zombie_gallows.place[gain][nth];
        self.ropes[nth].readies(place, self.hook_at(player, place.spot));
        self.corpse.push(.{ 1.2 * side_of(player), 0, 0 });
        self.stills = 0;
    }
    const nth = self.ready_rope() orelse return;
    self.din.winds(scene, again, tick);
    if (tick != cast.leaves) return;
    const him = him_of(player);
    const way = way_of(player);
    const far = thing_ahead(scene) orelse fight_form_zombie_gallows.misses_at;
    const misses_at: @Vector(3, f64) = .{ him[0] + far * way[0], him[1] + far * way[1], 5 };
    const prey = self.prey_of(scene, true) orelse self.prey_of(scene, false);
    const spot = self.ropes[nth].noose.spot;
    self.ropes[nth].flies(cast, scene.mobs, prey, misses_at, self.hook_at(player, spot));
    self.din.throws(scene);
}

// px of the ground to the first thing in the noose's way, null: grass
fn thing_ahead(scene: Scene) ?f64 {
    const way = way_of(scene.player);
    const from = scene.player.feet_middle();
    const apart = 8;
    var far: f64 = apart;
    while (far <= fight_form_zombie_gallows.misses_at) : (far += apart) {
        const at = from + narrow(.{ far * way[0], far * way[1] * slant });
        if (fight_hit.object_in(scene, fixed.box_about(at, .{ 14, 14 })) != null) return far;
    }
    return null;
}

// who stands nearest ahead of him and hangs nowhere yet
fn prey_of(self: *const Gallows, scene: Scene, small: bool) ?u8 {
    const own = fight_form_zombie_gallows;
    const reach = own.noose_reach[gain_of(scene.player)];
    var best: ?u8 = null;
    var least = reach;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or self.has(i)) continue;
        if (foe.slips(scene.mobs, i) or foe.light(scene.mobs, i) != small) continue;
        const off = ahead_of(scene, i);
        if (off[0] < 4 or @abs(off[1]) > own.noose_aside) continue;
        const far = trig.hypot(off[0], off[1]);
        if (far >= least) continue;
        least = far;
        best = @intCast(i);
    }
    return best;
}

// px of the ground mob i is ahead of him, and aside
fn ahead_of(scene: Scene, i: usize) [2]f64 {
    const at = Halter.ground_of(scene.mobs, i);
    const him = him_of(scene.player);
    const way = way_of(scene.player);
    const off = [2]f64{ at[0] - him[0], at[1] - him[1] };
    return .{ off[0] * way[0] + off[1] * way[1], off[1] * way[0] - off[0] * way[1] };
}

fn has(self: *const Gallows, i: usize) bool {
    for (&self.ropes) |*rope| if (rope.mob == @as(u8, @intCast(i))) return true;
    return self.crawl.has(i);
}

// he lets himself fall back: a big one comes a step
fn drags(self: *Gallows, scene: Scene, tick: u32) void {
    const own = fight_form_zombie_gallows;
    const player = scene.player;
    if (tick >= own.drag_ticks) return;
    const way = way_of(player);
    for (&self.ropes) |*rope| {
        if (!rope.holds_big()) continue;
        const i = rope.mob.?;
        const step_px = @as(f64, own.drag_px) / own.drag_ticks;
        scene.mobs.move(i, narrow(.{
            -step_px * way[0],
            -step_px * way[1] * slant,
        }), scene.solid);
        if (tick % 4 == 0) scene.parts.burst(.clod, scene.mobs.feet(i), 1, 3, 1, 1);
        const at = self.hook_at(player, rope.noose.spot);
        rope.noose.long = @max(20, Corpse.length_of(rope.noose.end() - at) * 1.04);
        if (tick + 1 != own.drag_ticks) continue;
        const harm = own.drag_harm[gain_of(player)];
        _ = fight_hit.hit_mob(scene, i, .light, harm, 3, player.feet_middle(), null);
        self.din.snaps(scene, 1);
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
}

fn narrow(at: [2]f64) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

// once round him with all of it, then the ropes let go
fn goes_round(self: *Gallows, context: Context, tick: u32) void {
    const scene = context.scene;
    const own = fight_form_zombie_gallows;
    if (tick == 0) self.stills = 0;
    self.din.goes_round(scene, tick);
    if (tick < own.lets_at) {
        if (tick % 2 == 0) self.big_slip(scene);
        return;
    }
    if (tick == own.lets_at) {
        self.corpse.wild = 0.6;
        self.lets_fly(context);
    }
    if (tick == own.lets_at + 32) {
        self.corpse.wild = 0;
        self.stills = 80;
    }
}

const slips_after = 7;

// a big one is pulled a step along, then its arm comes out of the noose
fn big_slip(self: *Gallows, scene: Scene) void {
    const player = scene.player;
    const way = way_of(player);
    for (&self.ropes) |*rope| {
        if (!rope.holds_big()) continue;
        const over = rope.over(self.hook_at(player, rope.noose.spot));
        if (over <= 0) continue;
        const i = rope.mob.?;
        rope.pulled += 1;
        rope.noose.long += over;
        const px = 1.3;
        scene.mobs.move(i, narrow(.{ -px * way[0], -px * way[1] * slant }), scene.solid);
        if (rope.pulled < slips_after) continue;
        rope.drops();
        const harm = fight_form_zombie_gallows.drag_harm[gain_of(player)];
        _ = fight_hit.hit_mob(scene, i, .heavy, harm, 4, player.feet_middle(), null);
        self.din.snaps(scene, 1);
        const up = scene.mobs.size_px(i) * 0.5;
        scene.parts.burst(.straw, scene.mobs.feet(i), up, 6, 1.2, 1);
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
}

// px to a side each of them flies at, by how many there are
const fan = [_][3]f64{ .{ 0, 0, 0 }, .{ -9, 9, 0 }, .{ -14, 1, 15 } };

// ahead of him in a fan, turning over
fn lets_fly(self: *Gallows, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const hung = self.count();
    const him = fixed.to_float(player.feet_middle());
    const way = way_of(player);
    const far = 100;
    var nth: usize = 0;
    for (&self.ropes) |*rope| {
        if (rope.holds_big()) rope.drops();
        const i = rope.small() orelse continue;
        const aside = fan[hung - 1][nth];
        nth += 1;
        const goal = [2]f64{
            him[0] + far * way[0] + aside * @abs(way[1]),
            him[1] + far * way[1] * slant + aside * @abs(way[0]),
        };
        const its = fixed.to_float(scene.mobs.feet(i));
        const off = narrow(.{ goal[0] - its[0], goal[1] - its[1] });
        const harm = fight_form_zombie_gallows.thrown_harm[gain_of(player)];
        const from = rope.lifted;
        rope.drops();
        self.tosses.fling(context, i, .{
            .way = fixed.unit_or(off, player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one))),
            .px = @min(fixed.float_of(fixed.len(off)), far),
            .from = @min(from, 14),
            .up = 9,
            .ticks = 34,
            .lies = 36,
            .harm = Knocks.slam_harm(harm),
            .turns = .quick,
            .rolls = true,
        });
        scene.parts.burst(.straw, scene.mobs.feet(i), from + 8, 5, 1.2, 1);
    }
    if (nth == 0) return;
    scene.juice.shake = @max(scene.juice.shake, 4);
}

// those the ropes let go of land: that is the blow
fn come_down(self: *Gallows, scene: Scene) void {
    var landed = self.tosses.step(scene).iterator(.{});
    while (landed.next()) |i| {
        const player = scene.player;
        const gain = gain_of(player);
        const at = scene.mobs.feet(i);
        const ground = fixed.to_float(at);
        const harm = fight_form_zombie_gallows.thrown_harm[gain];
        _ = fight_hit.hit_mob(scene, i, .heavy, harm, 4, player.feet_middle(), null);
        self.din.lands(scene);
        const move: Prints.Fx.Move = if (scene.tick % 2 == 0) .marka else .markb;
        if (!scene.wetness.is_water(fixed.px(at))) {
            self.prints.put(move, gain + 1, .{ ground[0], ground[1] + 1 });
        }
        system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, 10);
        fight_hit.hit_objects(scene, fixed.box_about(at, .{ 26, 16 }), .heavy);
        scene.parts.burst(.dust, at, 1, 7, 1.4, 0.4);
        scene.juice.shake = @max(scene.juice.shake, 5);
    }
}

fn clods(scene: Scene, amount: usize) void {
    const feet = scene.player.feet_middle();
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, feet, 0, std.math.pi, amount);
}

// the held heavy: the throw if there is one to throw, the post stands, a run a stage
fn runs_out(self: *Gallows, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const own = &player.zombie.gallows;
    const own_fight = fight_form_zombie_gallows;
    const gain = gain_of(player);
    if (tick == 0) {
        own.* = .{ .last_run = own_fight.runs_most[gain] - 1 };
        own.begins(if (self.throws_first()) .rounds else .plants);
        if (own.phase == .rounds) own.phase_ticks = own_fight.winds;
    } else own.phase_ticks +|= 1;
    if (own.over) {
        own.over = false;
        own.run += 1;
        own.pull = 0;
        own.begins(.bows);
    }
    const ticks = own.phase_ticks;
    switch (own.phase) {
        .rounds => {
            self.goes_round(context, ticks);
            if (ticks + 1 < own_fight.round_ticks) return;
            // let go by then it was only the throw
            if (player.hold) own.begins(.plants) else player.set_mode(.idle);
        },
        .plants => {
            if (ticks == 0) self.din.lifts(scene);
            if (ticks == own_fight.stands_at) self.is_planted(scene);
            if (ticks == own_fight.stands_at + 8) self.corpse.wild = 0.5;
            if (ticks + 1 >= own_fight.plant_ticks) own.begins(.tips);
        },
        .tips => {
            if (ticks == 1) self.crawl.lets_down(&self.corpse);
            if (ticks + 1 >= own_fight.down_ticks) own.begins(.runs);
        },
        .bows => if (ticks + 1 >= own_fight.bow_ticks) own.begins(.runs),
        .runs => {
            if (!self.crawl.waits()) return;
            if (!self.crawl.has_run) {
                const prey = self.run_for(scene, own_fight.holds_most(gain, own.run));
                return self.crawl.runs_at(&self.corpse, prey);
            }
            self.crawl.is_pulled(scene, own_fight.pulls_most(gain, own.run));
            own.begins(.pulls);
        },
        .pulls => {
            if (self.crawl.waits()) {
                own.over = true;
                return;
            }
            const more = own.pull + 1 < own_fight.pulls_most(gain, own.run);
            if (ticks + 1 < own_fight.pull_ticks or !more) return;
            own.pull += 1;
            own.begins(.pulls);
        },
    }
}

fn throws_first(self: *const Gallows) bool {
    for (&self.ropes) |*rope| if (rope.small() != null or rope.holds_big()) return true;
    return false;
}

fn is_planted(self: *Gallows, scene: Scene) void {
    const level: u8 = self.corpse.level;
    clods(scene, 7 + 2 * @as(usize, level));
    scene.juice.shake = @max(scene.juice.shake, 3 + level);
    self.din.plants(scene);
    self.corpse.push(.{ 0, 0, -0.8 });
}

/// px of the ground it runs, px to a side
const runs_reach = 118;
const runs_aside = 48;

// the nearest ahead, small ones before a big one; the second stands near the first
fn run_for(self: *const Gallows, scene: Scene, most: u2) Crawl.Prey {
    var out: Crawl.Prey = .{};
    while (out.count < most) {
        const first: ?u8 = if (out.count > 0) out.foes[0] else null;
        const i = self.nearest_but(scene, first) orelse break;
        out.foes[out.count] = i;
        out.count += 1;
        // it holds one big one, or small ones
        if (!foe.light(scene.mobs, i)) break;
    }
    return out;
}

fn nearest_but(self: *const Gallows, scene: Scene, first: ?u8) ?u8 {
    var best: ?u8 = null;
    var least = std.math.inf(f64);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or self.has(i) or foe.slips(scene.mobs, i)) continue;
        const light = foe.light(scene.mobs, i);
        if (first) |had| if (had == i or !light) continue;
        const off = ahead_of(scene, i);
        if (off[0] < 6 or off[0] > runs_reach or @abs(off[1]) > runs_aside) continue;
        const far = trig.hypot(off[0], off[1]) + @as(f64, if (light) 0 else 1000);
        if (far >= least) continue;
        least = far;
        best = @intCast(i);
    }
    return best;
}

// the ropes, who is on them, the dead one
fn hangs(self: *Gallows, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const swings = swinging(player);
    var reels = false;
    for (&self.ropes) |*rope| {
        const at = self.hook_at(player, rope.noose.spot);
        if (rope.small()) |i| if (!scene.mobs.alive(i)) self.din.breaks(scene);
        const news = rope.step(scene, .{
            .hook = at,
            .swinging = swings,
            .harm = fight_form_zombie_gallows.noose_harm[gain],
        });
        if (news.met) self.din.snaps(scene, self.full_ropes());
        if (rope.hauls_at(GallowsDin.hauled_at)) self.din.hauls_up(scene);
        reels = reels or news.reels;
        if (news.shuts) {
            const i = rope.mob.?;
            const up = scene.mobs.size_px(i) * 0.7;
            scene.parts.burst(.straw, scene.mobs.feet(i), up, 6, 1.2, 0.8);
            scene.juice.shake = @max(scene.juice.shake, 2);
        }
        if (!swings) self.tethers(scene, rope, at);
    }
    if (reels) self.din.reels(scene);
    const at = self.hook(player);
    if (!self.crawl.is_out()) self.corpse.reel = self.post.reel;
    self.crawl.step(context, &.{
        .corpse = &self.corpse,
        .prints = &self.prints,
        .din = &self.din,
        .hook = at,
        .him = him_of(player),
        .way = way_of(player),
        .side = side_of(player),
        .level = gain + 1,
        .run = player.zombie.gallows.run,
    });
    if (self.stills > 0) {
        self.stills -= 1;
        const slows = Corpse.all(0.06);
        for (self.corpse.before[1..], self.corpse.at[1..]) |*old, now| {
            old.* += (now - old.*) * slows;
        }
    }
    self.corpse.step(at, scene.tick / 2);
}

/// px past the rope's length its arm comes out of the noose
const slips_px = 26;

// a big one on a rope goes no further than that lets it
fn tethers(_: *Gallows, scene: Scene, rope: *Halter, at: @Vector(3, f64)) void {
    if (!rope.holds_big()) return;
    const over = rope.over(at);
    if (over <= 0) return;
    if (over > slips_px) return rope.drops();
    const end = rope.noose.end();
    const back = at - end;
    const long = @max(1, trig.hypot(back[0], back[1]));
    const px = @min(over, 0.7);
    scene.mobs.move(rope.mob.?, narrow(.{
        back[0] / long * px,
        back[1] / long * px * slant,
    }), scene.solid);
}

// how it looks and where it was: what the picture needs
fn follows(self: *Gallows, player: *const Player) void {
    const corpse = &self.corpse;
    const hip = corpse.parts().of(.hip);
    const goes = corpse.at[hip][0] - corpse.before[hip][0];
    const turns_from = 0.5;
    if (@abs(goes) > turns_from) self.faces = if (goes > 0) 1 else -1;
    if (self.crawl.arms != null) self.faces = side_of(player);
    const busy: f64 = if (corpse.hands[0] != null) 1 else 0;
    self.awakes += (@min(1, corpse.wild + busy) - self.awakes) * a_fifth;
    if (corpse.ticks % 2 != 0) return;
    std.mem.copyForwards(Trace, self.trail[0 .. trail_most - 1], self.trail[1..]);
    const him = him_of(player);
    self.trail[trail_most - 1] = .{
        .neck = polar(him, corpse.neck()),
        .foot = polar(him, corpse.at[lowest(corpse)]),
        .live = swinging(player),
    };
}

// the end of it: a foot, the hem, the cloth
fn lowest(corpse: *const Corpse) usize {
    const own = corpse.parts();
    return switch (corpse.level) {
        0, 1 => own.of(.foot_r),
        2 => own.of(.foot_r) + 5,
        3 => own.of(.foot_r) + 4,
    };
}

fn polar(him: [2]f64, at: @Vector(3, f64)) [3]f64 {
    const off = [2]f64{ at[0] - him[0], at[1] - him[1] };
    return .{ trig.atan2(off[1], off[0]), trig.hypot(off[0], off[1]), at[2] };
}

const spares_for = 22;

// everyone who hangs there strikes with all of himself, by how fast he goes
fn knocks_about(self: *Gallows, context: Context) void {
    for (&self.spared) |*left| left.* -|= 1;
    self.dummy_spared -|= 1;
    const player = context.scene.player;
    if (!swinging(player)) return;
    const corpse = &self.corpse;
    const hip = corpse.parts().of(.hip);
    self.strikes(context, null, corpse.before[hip], corpse.at[hip]);
    for (&self.ropes) |*rope| {
        const i = rope.small() orelse continue;
        self.strikes(context, i, rope.noose.before[Noose.links], rope.noose.at[Noose.links]);
    }
}

fn strikes(
    self: *Gallows,
    context: Context,
    who: ?u8,
    from: @Vector(3, f64),
    to: @Vector(3, f64),
) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const goes = to - from;
    const least = 2;
    if (Corpse.length_of(goes) < least) return;
    const gain = gain_of(scene.player);
    const hung = self.count();
    const harm = fight_form_zombie_gallows.swing_damage(gain, hung);
    const way = narrow(.{ goes[0], goes[1] * slant });
    const swing: Swing = .{ .at = to, .goes = goes, .him = him_of(scene.player) };
    if (to[2] < 30) {
        fight_hit.hit_objects_where(scene, .light, swing, Swing.meets);
        const box = fixed.box_about(Crawl.seen(to), .{ 18, 12 });
        const on_dummy = fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
        if (self.dummy_spared == 0 and on_dummy) {
            self.dummy_spared = spares_for;
            fight_hit.hit_dummy(scene, if (goes[0] < 0) -1 else 1, harm, .light);
            self.din.knocks(scene, hung);
        }
    }
    var met = false;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.has(i) or self.spared[i] > 0) continue;
        const its = Halter.ground_of(mobs, i);
        const half = @as(f64, @floatFromInt(mobs.row(i).base[2])) / 2;
        if (to[2] >= mobs.size_px(i) + 14 or !swing.near(its, half + 8)) continue;
        self.spared[i] = spares_for;
        const weight: combat.Weight = if (hung > 1) .heavy else .light;
        const at = scene.player.feet_middle();
        if (!fight_hit.hit_mob(scene, i, weight, harm, 1 + @as(u8, hung), at, null)) continue;
        met = true;
        scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, hung));
        scene.parts.burst(.shard, mobs.feet(i), mobs.size_px(i) * 0.5, 5, 1.4, 1);
        if (!mobs.alive(i) or !foe.light(mobs, i)) continue;
        const out = fixed.unit_or(way, .{ fixed.one, 0 });
        const speed = 1 + 0.4 * @as(f32, @floatFromInt(hung));
        context.knocks.hurl(scene, i, out, fixed.from_float(speed), Knocks.slam_harm(harm));
    }
    if (met) self.din.knocks(scene, hung);
    const i = who orelse return;
    // he feels it too
    const share = fight_form_zombie_gallows.own_share(harm);
    if (met) fight_hit.mob_bump(scene, i, share, scene.player.feet_middle(), 0);
}

// the way one goes on this tick and the next few
const Swing = struct {
    at: @Vector(3, f64),
    goes: @Vector(3, f64),
    him: [2]f64,

    /// px nearer to him who stands inside the round is struck too
    const inward = 18;

    fn near(swing: Swing, its: [2]f64, reach: f64) bool {
        const off = [2]f64{ swing.him[0] - swing.at[0], swing.him[1] - swing.at[1] };
        const far = @max(1, trig.hypot(off[0], off[1]));
        for ([_]f64{ 0, 0.7, 1.4, 2 }) |share| for ([_]f64{ 0, 0.5, 1 }) |nearer| {
            const in = @min(far, inward * nearer) / far;
            const x = swing.at[0] + swing.goes[0] * share + off[0] * in;
            const y = swing.at[1] + swing.goes[1] * share + off[1] * in;
            if (trig.hypot(its[0] - x, its[1] - y) < reach) return true;
        };
        return false;
    }

    fn meets(swing: Swing, ground: [2]f32) bool {
        return swing.near(.{ ground[0], @as(f64, ground[1]) / slant }, 15);
    }
};

fn tells(self: *const Gallows, scene: Scene) void {
    const player = scene.player;
    const own = &player.zombie.gallows;
    own.full = self.free_rope(gain_of(player)) == null;
    own.small_ahead = self.prey_of(scene, true) != null;
    own.has_big = false;
    for (&self.ropes) |*rope| own.has_big = own.has_big or rope.holds_big();
}

pub fn after_mobs(self: *Gallows, context: Context) void {
    if (!self.hung) return;
    for (&self.ropes) |*rope| rope.after_mobs(context.scene);
}

fn rope_of(self: *const Gallows, i: usize) ?*const Halter {
    for (&self.ropes) |*rope| if (rope.small() == @as(u8, @intCast(i))) return rope;
    return null;
}

/// px mob i is off the ground: on a rope, or let go of
pub fn height(self: *const Gallows, i: usize, tick: u32) f32 {
    if (!self.awake) return 0;
    if (self.rope_of(i)) |rope| return rope.lifted;
    return self.tosses.height(i, tick);
}

/// px off from where mob i stands it is drawn: under the noose that has it
pub fn apart_of(self: *const Gallows, i: usize) [2]f32 {
    return if (self.rope_of(i)) |rope| rope.apart else .{ 0, 0 };
}

/// how far mob i leans on its rope, in turns
pub fn turn_of(self: *const Gallows, i: usize) ?f32 {
    return if (self.rope_of(i)) |rope| rope.turned / 360 else null;
}

test {
    _ = Prints;
    _ = GallowsDin;
    _ = @import("Gallows/test_hanged.zig");
    _ = @import("test_gallows.zig");
    _ = @import("test_gallows_heard.zig");
}
