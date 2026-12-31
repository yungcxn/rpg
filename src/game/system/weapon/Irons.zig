//! It Keeps Coming in the run: the irons on their chain, whom they meet, what they tear open

const Irons = @This();

// they hung on him since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
hung: Hung = .{},
furrow: Furrow = .{},
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
/// whom this throw, or this half round, has met
met: Mobs.Set = .empty,
/// whom the half round before it met: one pass strikes once
passed: Mobs.Set = .empty,
met_dummy: bool = false,
/// where they were in the last frames, px as seen and up, oldest first
trail: [trail_most]Trace = @splat(.{}),
/// degrees he has turned with them, half rounds of it
turned: f64 = 0,
angle: ?f64 = null,
halves: u8 = 0,
/// px he ran with them
ran: f64 = 0,
/// his hand and feet last tick, px he went since
hand: [3]f64 = .{ 0, 0, 0 },
feet: [2]f64 = .{ 0, 0 },
went: f64 = 0,
lifts: Lifts = .{},
din: IronsDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
pub const Hung = @import("Irons/Hung.zig");
pub const Furrow = @import("Irons/Furrow.zig");
const IronsDin = @import("Irons/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_irons = @import("../../fight/form/zombie/irons.zig");
const player_form_zombie_irons = @import("../../player/form/zombie/irons.zig");
const shackles = @import("../../player/form/zombie/shackles.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const number = @import("../../art/base/number.zig");
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const world_grid = @import("../../world/grid.zig");
const world_ground = @import("../../world/ground.zig");
const game_overworld = @import("../../overworld.zig");

pub const Fx = zombie_pack.Tables.Of(.ironfx);
pub const marks_most = 10;
pub const trail_most = 7;
/// px he is torn away at most before they lie anew beside him
const jumps_px = 60;
/// it glows from here on
const hot_from = 1.6;

pub const Trace = struct { at: [3]f64 = .{ 0, 0, 0 }, smears: bool = false };

/// the star where they meet somebody, the hole a heavy one leaves
pub const Mark = struct {
    move: Fx.Move = .blow0a,
    level: u2 = 1,
    flip: bool = false,
    at: [2]i16 = .{ 0, 0 },
    up: u8 = 0,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: it is spent
    pub fn at_frame(self: *const Mark) ?*const zombie_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, .right)) return null;
        const strip = Fx.strip(self.move, self.level, .right);
        const at = zombie_pack.Tables.frame_at(strip, self.age);
        return &zombie_pack.Tables.frames[strip.first + at];
    }

    pub fn lies(self: *const Mark) bool {
        return switch (self.move) {
            .hole0, .hole1, .hole2, .hole3, .holefly => true,
            .blow0a, .blow0b, .blow1a, .blow1b, .blow2a, .blow2b, .blow3a, .blow3b => false,
            .slam0, .slam1, .slam2, .slam3, .fly => false,
        };
    }
};

pub fn reset(self: *Irons, context: Context) void {
    if (!self.awake) return;
    // the rest is set anew where it begins
    self.awake = false;
    self.hung.laid = false;
    fresh.put(&self.beat);
    fresh.put(&self.furrow);
    fresh.put(&self.lifts);
    self.din = .{};
    for (&self.marks) |*mark| mark.* = .{};
    context.scene.player.zombie.irons = .{};
}

pub fn step(self: *Irons, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .irons;
    if (!self.awake and !his) return;
    self.awake = true;
    for (&self.marks) |*mark| mark.age +|= 1;
    self.furrow.step();
    const news = self.beat.step(player, his);
    if (!his) {
        self.hung.laid = false;
        return;
    }
    const him = self.sees(player);
    self.hangs(player, &him);
    if (news.ended) |move| self.ended(scene, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, &him, span.move, @intCast(tick));
    };
    self.goes(context, &him);
    IronsDin.step(scene);
    self.tells(player);
}

/// the irons' level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_irons.level_of(player) - 1;
}

/// him as the iron meets him
pub fn him_of(player: *const Player) Hung.Him {
    const at = fixed.to_float(player.feet_middle());
    const feet = [2]f64{ at[0], at[1] };
    const held = shackles.held(player, feet);
    const way = player.dir.way();
    return .{
        .feet = feet,
        .way = .{ @floatFromInt(way[0]), @floatFromInt(way[1]) },
        .wrist = held.wrist,
        .ankle = held.ankle,
    };
}

fn sees(self: *Irons, player: *const Player) Hung.Him {
    var him = him_of(player);
    const moved = [3]f64{
        him.wrist[0] - self.hand[0],
        him.wrist[1] - self.hand[1],
        him.wrist[2] - self.hand[2],
    };
    self.hand = him.wrist;
    self.went = trig.hypot(him.feet[0] - self.feet[0], him.feet[1] - self.feet[1]);
    self.feet = him.feet;
    // his hand is elsewhere in the next picture: that throws nothing
    const jumps = 3;
    if (@abs(moved[0]) + @abs(moved[1]) + @abs(moved[2]) < jumps) him.hand_goes = moved;
    return him;
}

fn hangs(self: *Irons, player: *const Player, him: *const Hung.Him) void {
    const level = player_form_zombie_irons.level_of(player);
    const load = &self.hung.load;
    const off = @abs(load.at[0] - him.feet[0]) + @abs(load.seen_y() - him.feet[1]);
    const torn = off > jumps_px + Hung.Load.free[level - 1];
    if (self.hung.laid and load.level == level and !torn) return;
    self.hung.lay(level, him);
    self.trail = @splat(.{});
}

// cut short by a dash or a blow taken: what he turned with falls where it is
fn ended(self: *Irons, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    if (move != fight_form_zombie_irons.whirls) return;
    const lets_fly = player.mode == .attack and player.move == fight_form_zombie_irons.lets_fly;
    self.hung.lets_go();
    if (lets_fly) return;
    self.hung.load.flies = false;
    IronsDin.calms(scene);
}

fn acts(
    self: *Irons,
    scene: Scene,
    him: *const Hung.Him,
    move: combat.Move,
    tick: u32,
) void {
    const player = scene.player;
    const load = &self.hung.load;
    const own = fight_form_zombie_irons;
    switch (own.act_of(move) orelse return) {
        .jerks, .jerks_back => |act| if (tick == own.jerks_at) {
            self.heats(1);
            self.throws(scene, him, if (act == .jerks) .jerk else .jerk_back);
            // the wall's stones grate
            if (load.level == 3) self.crumbs(scene, 3);
        },
        .hauls => {
            if (tick == 0) {
                self.ran = 0;
                self.forgets();
            }
            self.hauls(scene);
        },
        .stops => {
            if (tick == 0) {
                self.throws(scene, him, .stop);
                kicks(scene, 6);
            }
            const goes_on = load.level == 3 and self.heat() == Hung.Load.heat_most;
            if (tick == own.stop_takes_at and goes_on) player.follow(own.taken);
        },
        .taken => {
            if (tick == 0) self.throws(scene, him, .takes_him);
            const lies_at = 22;
            if (tick == lies_at) {
                kicks(scene, 10);
                scene.juice.shake = @max(scene.juice.shake, 3);
            }
        },
        .slams => if (tick == own.slams_at) self.throws(scene, him, .slam),
        .whirls => self.whirls(scene, him, tick),
        .lets_fly => {
            if (tick == 0) self.throws(scene, him, .let_fly);
            if (tick == own.fly_takes_at and load.level == 3) player.follow(own.taken);
        },
    }
}

/// how much speed they have gathered, 0 to 3
pub fn heat(self: *const Irons) u2 {
    return @trunc(@min(Hung.Load.heat_most, self.hung.load.heat + 0.3));
}

fn heats(self: *Irons, by: f64) void {
    self.hung.load.heat = @min(Hung.Load.heat_most, self.hung.load.heat + by);
}

fn forgets(self: *Irons) void {
    self.met = .empty;
    self.passed = .empty;
    self.met_dummy = false;
}

fn throws(self: *Irons, scene: Scene, him: *const Hung.Him, what: Hung.Throw) void {
    self.forgets();
    self.hung.throw(him, what);
    self.din.leaves(scene, what, self.heat());
    if (self.hung.load.at[2] < 2) self.crumbs(scene, 2);
}

fn hauls(self: *Irons, scene: Scene) void {
    // a door or a fall took him elsewhere: he did not run there
    const runs_most = 4;
    if (self.went < runs_most) self.ran += self.went;
    if (self.ran < fight_form_zombie_irons.heats_every) return;
    self.ran -= fight_form_zombie_irons.heats_every;
    if (self.heat() == Hung.Load.heat_most) return;
    self.heats(1);
    self.forgets();
    self.crumbs(scene, 5);
}

// round he goes with it: whom it passes is struck once a half round
fn whirls(self: *Irons, scene: Scene, him: *const Hung.Him, tick: u32) void {
    const load = &self.hung.load;
    if (tick == 0) {
        self.turned = 0;
        self.angle = null;
        self.halves = 0;
        self.forgets();
    }
    const own = trig.atan2(
        load.at[1] - him.feet[1] / Hung.Links.slant,
        load.at[0] - him.feet[0],
    ) * 180.0 / std.math.pi;
    if (self.angle) |last| self.turned += @abs(number.past(own - last + 180, 360) - 180);
    self.angle = own;
    self.hung.turns(@min(1, self.turned / fight_form_zombie_irons.whirl_full));
    const halves: u8 = @min(200, @as(u8, @trunc(@min(200, self.turned / 180))));
    if (halves == self.halves) return;
    self.halves = halves;
    self.heats(fight_form_zombie_irons.whirl_heats);
    const met = self.met;
    self.forgets();
    self.passed = met;
    kicks(scene, 4);
}

fn seen(load: *const Hung.Load) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(load.at[0]), @floatCast(load.seen_y()) });
}

fn goes(self: *Irons, context: Context, him: *const Hung.Him) void {
    const scene = context.scene;
    const load = &self.hung.load;
    const before = load.*;
    const news = self.hung.step(him);
    self.stops_at_walls(scene, him, &before);
    if (news.lands) |hard| {
        if (load.flies) self.comes_down(context) else if (hard > 2) {
            self.din.drops(scene);
        }
        load.flies = false;
    }
    self.meets(context, him);
    self.keeps_out(scene);
    if (load.at[2] < 2 and news.goes > 0.28) self.ploughs(scene, news.goes);
    if (scene.tick % 2 != 0) return;
    load.looks(him);
    self.hung.fits(him);
    std.mem.copyForwards(Trace, self.trail[0 .. trail_most - 1], self.trail[1..]);
    const middle = load.at[2] + Hung.Load.wide[load.level - 1] * 0.8;
    self.trail[trail_most - 1] = .{
        .at = .{ load.at[0], load.seen_y(), middle },
        .smears = load.smears,
    };
    self.glows(scene);
}

// what stands in its way stops it; past what the chain gives he drags it over
fn stops_at_walls(
    self: *Irons,
    scene: Scene,
    him: *const Hung.Him,
    before: *const Hung.Load,
) void {
    const load = &self.hung.load;
    if (!blocked(scene, load.at) or blocked(scene, before.at)) return;
    // what it strikes and breaks does not stop it
    const strikes_it = load.flies or self.does(scene.player) != null;
    if (strikes_it and fight_hit.gives_way(scene, stands_on(load.at))) return;
    // turned with it goes on over what stands there, it only rings
    if (load.drives != null) return self.rings(scene);
    const slides = [_][3]f64{
        .{ load.at[0], before.at[1], load.at[2] },
        .{ before.at[0], load.at[1], load.at[2] },
        .{ before.at[0], before.at[1], load.at[2] },
    };
    const hand = Hung.Links.land_of(him.wrist);
    const gives = 14;
    for (slides, 0..) |at, nth| {
        if (blocked(scene, at)) continue;
        const off = [3]f64{ at[0] - hand[0], at[1] - hand[1], at[2] - hand[2] };
        if (Hung.Links.length_of(off) > Hung.Load.free[load.level - 1] + gives) return;
        const hard = trig.hypot(load.way[0], load.way[1]);
        const bounces = -0.25;
        load.at = at;
        if (nth != 0) load.way[0] *= bounces;
        if (nth != 1) load.way[1] *= bounces;
        load.path = null;
        self.hung.fits(him);
        const loud = 2;
        return if (hard > loud) self.rings(scene);
    }
}

fn rings(self: *Irons, scene: Scene) void {
    const load = &self.hung.load;
    self.din.drops(scene);
    scene.parts.burst(.spark, seen(load), @floatCast(load.at[2] + 4), 6, 1.4, 1);
    scene.juice.shake = @max(scene.juice.shake, 2);
}

fn blocked(scene: Scene, at: [3]f64) bool {
    return world_grid.Tiles.first_solid_in(scene.solid, stands_on(at)) != null;
}

fn stands_on(at: [3]f64) [4]i32 {
    const spot = fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1] * Hung.Links.slant) });
    return fixed.box_about(spot, .{ 6, 4 });
}

const Doing = struct { damage: u16, weight: combat.Weight, poise: u8 };

// what it does to who it meets now, null: it is only dragged along
fn does(self: *const Irons, player: *const Player) ?Doing {
    const load = &self.hung.load;
    const gain = gain_of(player);
    const least = 0.7;
    if (load.speed() <= least) return null;
    const own = fight_form_zombie_irons;
    if (load.drives != null) return .{
        .damage = own.whirl_damage(gain, self.heat()),
        .weight = .light,
        .poise = 1,
    };
    if (player.mode == .attack) if (own.act_of(player.move)) |act| switch (act) {
        // over his head it meets nobody till it is down
        .slams => if (load.flies) return null,
        .lets_fly, .taken => return .{
            .damage = own.fly_damage(gain, self.heat()),
            .weight = .heavy,
            .poise = 3,
        },
        .hauls => return .{
            .damage = own.jerk_damage(gain, self.heat()),
            .weight = .light,
            .poise = 1,
        },
        .jerks, .jerks_back, .stops, .whirls => {},
    };
    if (!load.smears) return null;
    return .{
        .damage = own.jerk_damage(gain, self.heat()),
        .weight = if (self.heat() > 1) .heavy else .light,
        .poise = 1 + @as(u8, self.heat()) / 2,
    };
}

fn meets(self: *Irons, context: Context, him: *const Hung.Him) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const load = &self.hung.load;
    const doing = self.does(scene.player) orelse return;
    const wide = Hung.Load.wide[load.level - 1];
    const iron = [2]f64{ load.at[0], load.seen_y() };
    const had = self.met_dummy;
    self.meets_things(scene, doing, wide, 12);
    if (self.met_dummy and !had) self.din.hits(scene, self.heat());
    if (load.drives != null) {
        const swept: Swept = .{ .from = him.feet, .to = iron, .wide = wide };
        fight_hit.hit_objects_where(scene, doing.weight, swept, Swept.meets);
    }
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.met.isSet(i)) continue;
        if (self.passed.isSet(i)) continue;
        const its = fixed.to_float(mobs.feet(i));
        const half = @as(f64, @floatFromInt(mobs.row(i).base[2])) / 2;
        // as he turns the chain sweeps whoever stands inside the round
        const at = if (load.drives == null) iron else nearest(him.feet, iron, its);
        if (@abs(its[0] - at[0]) > wide + half * 1.1) continue;
        if (@abs(its[1] - at[1]) > sweeps_deep) continue;
        if (load.at[2] > mobs.size_px(i) + 6) continue;
        self.met.set(i);
        self.strikes(context, i, doing);
    }
}

const sweeps_deep = 9;

// the chain from his feet to the iron as he turns
const Swept = struct {
    from: [2]f64,
    to: [2]f64,
    wide: f64,

    fn meets(swept: Swept, ground: [2]f32) bool {
        const at = nearest(swept.from, swept.to, ground);
        const thing_half = 8;
        if (@abs(ground[0] - at[0]) > swept.wide + thing_half) return false;
        return @abs(ground[1] - at[1]) <= sweeps_deep;
    }
};

// the place between a and b nearest to `to`
fn nearest(a: [2]f64, b: [2]f64, to: @Vector(2, f32)) [2]f64 {
    const way = [2]f64{ b[0] - a[0], b[1] - a[1] };
    const long = @max(1, way[0] * way[0] + way[1] * way[1]);
    const along = (to[0] - a[0]) * way[0] + (to[1] - a[1]) * way[1];
    const share = std.math.clamp(along / long, 0, 1);
    return .{ a[0] + way[0] * share, a[1] + way[1] * share };
}

fn meets_things(self: *Irons, scene: Scene, doing: Doing, wide: f64, deep: i32) void {
    const load = &self.hung.load;
    const over = 14;
    if (load.at[2] > over) return;
    const across: i32 = @intFromFloat(2 * wide);
    const box = fixed.box_about(seen(load), .{ across, deep });
    fight_hit.hit_objects(scene, box, doing.weight);
    if (self.met_dummy or !fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) return;
    self.met_dummy = true;
    fight_hit.hit_dummy(scene, if (load.way[0] < 0) -1 else 1, doing.damage, doing.weight);
}

// it gives him speed and loses some
fn strikes(self: *Irons, context: Context, i: usize, doing: Doing) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const load = &self.hung.load;
    const small = foe.light(mobs, i);
    const way = fixed.unit_or(fixed.from_floats(.{
        @floatCast(load.way[0]),
        @floatCast(load.way[1] * Hung.Links.slant),
    }), .{ fixed.one, 0 });
    // it comes from where it came: into his back if he looks away
    const from = seen(load) - fixed.scale(way, fixed.sub(12));
    const its = fixed.to_float(mobs.feet(i));
    const between = [2]f64{ (load.at[0] + its[0]) / 2, its[1] };
    const stars = [_][2]Fx.Move{
        .{ .blow0a, .blow0b }, .{ .blow1a, .blow1b },
        .{ .blow2a, .blow2b }, .{ .blow3a, .blow3b },
    };
    const hard = @min(5.5, load.speed());
    if (fight_hit.hit_mob(scene, i, doing.weight, doing.damage, doing.poise, from, null)) {
        self.din.hits(scene, self.heat());
        const flip = load.way[0] < 0;
        const up = 8 + @min(8, load.at[2]);
        self.put(stars[self.heat()][scene.tick % 2], between, up, flip);
        self.shards(scene, between, up, 6 + 2 * @as(usize, self.heat()));
        scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, load.level) + self.heat());
        if (mobs.alive(i)) {
            const speed = 1.2 + 0.3 * hard + 0.12 * @as(f64, @floatFromInt(load.level));
            const given: f32 = @floatCast(if (small) speed else speed * 0.6);
            const harm = Knocks.slam_harm(doing.damage);
            context.knocks.hurl(scene, i, way, fixed.from_float(given), harm);
            if (small) self.lifts.up(i, @truncate(scene.tick), 5 + 2 * @as(
                f32,
                @floatFromInt(load.level),
            ), 22);
        }
    }
    const turned_keeps: f64 = if (small) 0.95 else 0.8;
    const thrown_keeps: f64 = if (small) 0.86 else 0.5;
    const keeps = if (load.drives != null) turned_keeps else thrown_keeps;
    load.way[0] *= keeps;
    load.way[1] *= keeps;
    if (load.path) |*path| path.held = if (small) 2 else 4;
}

fn put(self: *Irons, move: Fx.Move, at: [2]f64, up: f64, flip: bool) void {
    self.marks[self.next_mark] = .{
        .move = move,
        .level = self.hung.load.level,
        .flip = flip,
        .at = .{ @intFromFloat(@round(at[0])), @intFromFloat(@round(at[1])) },
        .up = @intFromFloat(@round(@max(0, up))),
        .age = 0,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

fn surface_at(at: @Vector(2, i32)) world_ground.Surface {
    return game_overworld.grids.surface[game_overworld.tile_index(fixed.px(at))];
}

// wood does not tear, water closes
fn tears_at(scene: Scene, at: @Vector(2, i32)) bool {
    return surface_at(at) != .wood and !scene.wetness.is_water(fixed.px(at));
}

// down at the chain's end: the hotter it was the bigger the hole
fn comes_down(self: *Irons, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const load = &self.hung.load;
    const own = fight_form_zombie_irons;
    const gain = gain_of(player);
    const was = self.heat();
    const at = seen(load);
    const spot = [2]f64{ load.at[0], load.seen_y() };
    const slams = player.mode == .attack and player.move == .heavy;
    const holes = [_]Fx.Move{ .hole0, .hole1, .hole2, .hole3 };
    const stars = [_]Fx.Move{ .slam0, .slam1, .slam2, .slam3 };
    if (tears_at(scene, at)) {
        self.put(if (slams) holes[was] else .holefly, .{ spot[0], spot[1] + 2 }, 0, false);
        scene.parts.burst(.clod, at, 2, 8 + 3 * @as(usize, was), 1.5, 1.5);
    } else {
        system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, 0, std.math.pi, 14);
    }
    self.put(if (slams) stars[was] else .fly, spot, 5, load.way[0] < 0);
    self.shards(scene, spot, 5, 8 + 3 * @as(usize, was));
    scene.parts.burst(.dust, at, 1, 8 + 2 * @as(usize, load.level), 1.4, 0.4);
    scene.juice.shake = @max(scene.juice.shake, 2 + 2 * @as(u8, load.level) + was);
    IronsDin.comes_down(scene, slams);

    const hot: f64 = @floatFromInt(was);
    const past: f64 = if (slams) own.slam_reach + own.slam_more * hot else own.fly_reach;
    const reach = Hung.Load.wide[load.level - 1] + past;
    const damage = if (slams) own.slam_damage(gain, was) else own.fly_damage(gain, was);
    const doing: Doing = .{ .damage = damage, .weight = .heavy, .poise = 4 };
    self.meets_things(scene, doing, reach, 2 * comes_deep);
    self.throws_off(context, spot, reach, doing);
    load.heat = 0;
    if (slams) {
        load.way[0] *= 0.3;
        load.way[1] *= 0.3;
    }
}

const comes_deep = 14;

// whoever stands about where it comes down
fn throws_off(self: *Irons, context: Context, spot: [2]f64, reach: f64, doing: Doing) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const load = &self.hung.load;
    const at = seen(load);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.met.isSet(i)) continue;
        const its = fixed.to_float(mobs.feet(i));
        const half = @as(f64, @floatFromInt(mobs.row(i).base[2])) / 2;
        if (@abs(its[0] - spot[0]) > reach + half) continue;
        if (@abs(its[1] - spot[1]) > comes_deep) continue;
        self.met.set(i);
        const from = scene.player.feet_middle();
        if (!fight_hit.hit_mob(scene, i, .heavy, doing.damage, doing.poise, from, null)) continue;
        if (!mobs.alive(i)) continue;
        const out = fixed.unit_or(mobs.feet(i) - at, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, out, fixed.sub(1.8), Knocks.slam_harm(doing.damage));
        if (foe.light(mobs, i)) self.lifts.up(i, @truncate(scene.tick), 14, 28);
    }
}

// nobody stands in it
fn keeps_out(self: *const Irons, scene: Scene) void {
    const mobs = scene.mobs;
    const load = &self.hung.load;
    if (load.at[2] > 8) return;
    const at = [2]f64{ load.at[0], load.seen_y() };
    const across = Hung.Load.wide[load.level - 1] * 0.7 + 5.5;
    const deep = 5.5;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i)) continue;
        const its = fixed.to_float(mobs.feet(i));
        const off = [2]f64{ its[0] - at[0], its[1] - at[1] };
        if (@abs(off[0]) >= across or @abs(off[1]) >= deep) continue;
        const aside = @min(0.75, across - @abs(off[0]));
        const x: f64 = if (off[0] < 0) -aside else aside;
        const y: f64 = if (off[1] < 0) -0.25 else 0.25;
        mobs.move(i, fixed.from_floats(.{ @floatCast(x), @floatCast(y) }), scene.solid);
    }
}

fn ploughs(self: *Irons, scene: Scene, far: f64) void {
    const load = &self.hung.load;
    const at = seen(load);
    if (scene.wetness.is_water(fixed.px(at))) {
        if (scene.tick % 5 == 0) scene.parts.burst(.drop, at, 1, 2, 0.8, 0.9);
        return;
    }
    if (surface_at(at) == .wood) return;
    const wides = [3]f64{ 2.7, 3.4, 3.4 };
    self.furrow.tears(.{ load.at[0], load.seen_y() + 1 }, .{
        .wide = wides[load.level - 1],
        .hot = load.heat > hot_from,
        .lanes = if (load.level == 3) &.{ -2, 3 } else &.{0},
    });
    if (far > 1.1 and scene.parts.chance(2)) scene.parts.burst(.clod, at, 1, 1, 0.9, 1);
    const sparks = load.level == 2 and far > 0.9 or load.heat > hot_from;
    if (sparks and scene.parts.chance(3)) {
        scene.parts.burst(if (load.level < 3) .spark else .light_mote, at, 1, 1, 1.2, 0.7);
    }
}

// splinters of rust, of the ball, of the wall
fn shards(self: *const Irons, scene: Scene, at: [2]f64, up: f64, count: usize) void {
    const spot = fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1] + 1) });
    const high: f32 = @floatCast(up);
    switch (self.hung.load.level) {
        0, 1 => scene.parts.burst(.rust_flake, spot, high, count, 1.4, 1),
        2 => {
            scene.parts.burst(.spark, spot, high, count, 1.8, 1);
            scene.parts.burst(.shard, spot, high, count / 3, 1.2, 1.2);
        },
        3 => {
            scene.parts.burst(.stone, spot, high, count / 2, 1.2, 1.4);
            scene.parts.burst(.light_mote, spot, high, count, 1.6, 0.9);
        },
    }
}

fn crumbs(self: *const Irons, scene: Scene, count: usize) void {
    const at = seen(&self.hung.load);
    scene.parts.burst(if (self.hung.load.level == 3) .stone else .clod, at, 1, count, 0.9, 1);
}

fn kicks(scene: Scene, count: usize) void {
    const feet = scene.player.feet_middle();
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, feet, 0, std.math.pi, count);
}

// hot it sheds embers as it goes, the last one light
fn glows(self: *const Irons, scene: Scene) void {
    const load = &self.hung.load;
    if (load.heat < 1 or load.speed() < 0.3) return;
    const every = @max(1, 5 - @as(u32, @trunc(load.heat)));
    if (quick.split(@truncate(scene.tick / 2), every).rest != 0) return;
    const high: f32 = @floatCast(load.at[2] + Hung.Load.wide[load.level - 1]);
    const at = seen(load);
    if (load.level < 3) {
        scene.parts.burst(.ember_mote, at, high, 1, 0.4, 0.4);
    } else scene.parts.burst(.light_mote, at, high, 1, 0.4, 0.4);
}

fn tells(self: *const Irons, player: *Player) void {
    const him = him_of(player);
    const load = &self.hung.load;
    const off = [2]f64{ load.at[0] - him.feet[0], load.at[1] - him.feet[1] / Hung.Links.slant };
    const ahead = off[0] * him.way[0] + off[1] * him.way[1];
    const own = &player.zombie.irons;
    own.ahead = ahead > 0;
    const degrees = trig.atan2(off[1], off[0]) * 180.0 / std.math.pi;
    own.place = @intFromFloat(number.past(number.half_even(degrees / 10), 36));
}

/// px mob i is off the ground
pub fn height(self: *const Irons, i: usize, tick: u32) f32 {
    return self.lifts.height(i, tick);
}

test {
    _ = Hung;
    _ = Furrow;
    _ = @import("test_irons.zig");
    _ = @import("test_irons_heard.zig");
}
