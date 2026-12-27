//! Bridgebreaker in play: whom it goes round into, whom it comes down on, what stays in the ground

const std = @import("std");
const quick = @import("engine:quick.zig");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const fresh = @import("fresh.zig");
const Context = @import("Context.zig");
const bridgebreaker_din = @import("Bridgebreaker/din.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const class = @import("../../fight/class.zig");
const combat = @import("../../fight/combat.zig");
const wield = @import("../../player/wield.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const fight_weapon_bridgebreaker = @import("../../fight/weapon/bridgebreaker.zig");
const art_weapon_bridgebreaker = @import("../../art/weapon/bridgebreaker.zig");
const Film = @import("../../art/weapon/bridgebreaker/Film.zig");
const Place = @import("../../art/weapon/bridgebreaker/Place.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Bridgebreaker = @This();

const Pool = @import("engine:data/pool.zig").Of;
const marks_most = 24;

marks: Pool(Mark, marks_most) = .{},
beat: Beat = .{},
// it struck twice in the move under way
twice: bool = false,
// who lies under it
under: Mobs.Set = .empty,
// how he carried it a tick ago, and the ticks till its long end tips over behind him, 0: it rests
was: struct { mode: Player.Mode = .idle, dir: SheetStrip.Dir = .right } = .{},
tips: u16 = 0,

/// trench: where it lay; furrow: where its end was dragged; dust: the air it pressed out; lips,
/// wedges, slabs: what it broke up, by level; plate and stub: the road under its nose, a post
/// off its rail
pub const Kind = enum { trench, furrow, dust, lips, wedges, slabs, plate, stub };

pub const Mark = struct {
    kind: Kind = .furrow,
    /// ticks since it was made
    age: u16 = std.math.maxInt(u16),
    /// px on the world
    at: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    seed: u8 = 0,
    long: u8 = 0,
    strong: f32 = 1,
    /// frames it is seen
    life: u8 = 0,

    pub fn live(mark: Mark) bool {
        return mark.age < @as(u16, mark.life) * Film.frame_ticks;
    }

    pub fn place(mark: Mark) Place {
        return .{ .at = .{ @round(mark.at[0]), @round(mark.at[1]) }, .dir = mark.dir };
    }
};

/// it strikes where it comes down, and with all its length; round him while it goes round
pub fn blade(self: *Bridgebreaker, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .bridgebreaker) return box;
    const film = wield.film(player) orelse return box;
    const tick = player.mode_ticks;
    if (film.again) |again| {
        if (tick < again) self.twice = false;
        if (tick >= again and !self.twice) {
            self.twice = true;
            scene.swing.mobs = .empty;
            scene.swing.landed = false;
        }
    } else self.twice = false;
    const out = box orelse return null;
    if (!fight_weapon_bridgebreaker.falls(player.move)) return out;
    if (!lies(film, tick)) return null;
    return seen_long(player, out);
}

// on the ticks it has just come down
fn lies(film: *const Film, tick: u32) bool {
    for ([_]Film.What{ .lands, .slaps }) |what| {
        const from = film.tick_of(what) orelse continue;
        if (tick >= from and tick < from + Film.frame_ticks) return true;
    }
    return false;
}

// up and down it lies as long as it is drawn
fn seen_long(player: *const Player, box: [4]i32) [4]i32 {
    if (player.dir == .left or player.dir == .right) return box;
    const long: i32 = @intFromFloat(@as(f64, @floatFromInt(box[3])) * Place.share_seen);
    var out = box;
    if (player.dir == .up) out[1] += box[3] - long;
    out[3] = long;
    return out;
}

/// the truss springing back and the second slap take half
pub fn bite(
    self: *const Bridgebreaker,
    context: Context,
    base: u16,
    _: ?usize,
    _: @Vector(2, i32),
) Bite {
    const player = context.scene.player;
    const nth = context.scene.swing.mobs.count() + bridgebreaker_din.take(context.scene);
    return .{
        .damage = if (self.twice) @max(1, base / 2) else base,
        .sound = bridgebreaker_din.hit_id(player, self.twice, nth),
    };
}

pub const collapse_hold = 2;
const collapse_dust = 10;

/// whom it came down on lies under it till it is taken up; a guard this blow broke open stays
/// open twice as long with the node (kb/design/weapons.txt class perks)
pub fn cut(self: *Bridgebreaker, context: Context, blow: Blow) void {
    const scene = context.scene;
    const i = blow.mob;
    if (!scene.mobs.alive(i)) return;
    const player = scene.player;
    if (blow.breaks and scene.mobs.open(i) and scene.skilltree.has_class_art(.bridgebreaker)) {
        scene.mobs.timer[i] *|= collapse_hold;
        const middle = scene.mobs.middle(i);
        const dust = @Vector(2, i32){ middle[0], scene.mobs.foot_y(i) + fixed.one };
        scene.parts.burst(.dust, dust, 1, collapse_dust, 1.2, 0.3);
        scene.play_at(.long_collapse, middle[0]);
        return;
    }
    const film = wield.film(player) orelse return;
    if (!fight_weapon_bridgebreaker.falls(player.move) or !blow.went_in) return;
    const far = ahead_px(player, scene.mobs.feet(i));
    if (far > fight_weapon_bridgebreaker.lies_to(player.gain) + 4) return;
    const up = film.tick_of(.heaves) orelse return;
    scene.mobs.pin(i, up -| @as(u16, @intCast(player.mode_ticks)));
    self.under.set(i);
}

// px ahead of him the way he looks
fn ahead_px(player: *const Player, at: @Vector(2, i32)) i32 {
    return @reduce(.Add, fixed.px(at - player.feet_middle()) * player.dir.way());
}

pub fn step(self: *Bridgebreaker, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    for (&self.marks.items) |*mark| mark.age +|= 1;
    const his = context.held == .bridgebreaker;
    const news = self.beat.step(scene.player, his);
    if (news.ended) |move| {
        // end over end takes them along as its first deed
        const hoists = if (news.runs) |runs| runs.move == .heavy2 else false;
        if (!hoists) self.under = .empty;
        if (his) self.comes_to_rest(scene, move);
    }
    defer self.was = .{ .mode = scene.player.mode, .dir = scene.player.dir };
    if (!his) return;
    sheds(scene);
    bridgebreaker_din.carried(scene);
    self.goes_with_him(scene);
    const runs = news.runs orelse return;
    if (runs.move == .charge) {
        for (runs.from..runs.until) |tick| held_up(scene, @intCast(tick));
        return;
    }
    const film = wield.film(scene.player) orelse return;
    for (runs.from..runs.until) |tick| for (film.moments) |moment| {
        if (moment.tick == tick) self.falls_due(context, moment.what);
    };
    for (runs.from..runs.until) |tick| bridgebreaker_din.follow(scene, film, @intCast(tick));
}

// a film that ends as its far end comes down: the knock is the first of his rest
fn comes_to_rest(_: *Bridgebreaker, scene: Scene, move: combat.Move) void {
    if (scene.player.mode == .attack or scene.player.flinching()) return;
    const film = fight_weapon_bridgebreaker.drawn(move, scene.player.gain) orelse return;
    const last = film.tick_of(.knocks) orelse return;
    if (last < film.ticks()) return;
    knocks(scene);
    bridgebreaker_din.say(scene, "knocks");
}

// a roll takes it along over the ground and back on his shoulder; it comes round as he turns about
fn goes_with_him(self: *Bridgebreaker, scene: Scene) void {
    const player = scene.player;
    if (player.mode == .roll) {
        if (self.was.mode != .roll) bridgebreaker_din.say(scene, "rolls");
        self.tips = 0;
        return;
    }
    if (player.mode == .attack or player.flinching()) {
        self.tips = 0;
        return;
    }
    if (self.was.mode == .roll) {
        bridgebreaker_din.say(scene, "shoulders");
        self.tips = bridgebreaker_din.tips_after[player.gain];
    } else if (self.tips > 0) {
        self.tips -= 1;
        if (self.tips == 0) bridgebreaker_din.say(scene, "knocks");
    }
    const about = @reduce(.And, player.dir.way() == -self.was.dir.way());
    if (about) bridgebreaker_din.say(scene, "turns");
}

// rust, a spark, a chip of paint now and then, off its far end
fn sheds(scene: Scene) void {
    const player = scene.player;
    if (!wield.is_drawn(player) or player.mode == .attack) return;
    const every = ([3]u32{ 40, 52, 34 })[player.gain];
    const nth = quick.split(scene.tick, every);
    if (nth.rest != 0 or player.mode == .roll) return;
    const spot = ahead(player, @intFromFloat(scene.parts.range(4, 14)));
    scene.parts.emit(chip(player.gain, nth.times), spot, 14, .{ 0, 0, 0 });
}

fn chip(level: u2, nth: u32) particle_kind.Id {
    return switch (level) {
        0 => if (nth % 3 == 0) .spark else .rust_flake,
        1 => if (nth % 2 == 0) .spark else .clod,
        else => if (nth % 2 == 0) .paint else .clod,
    };
}

// the longer it is held the more comes down off it
fn held_up(scene: Scene, tick: u32) void {
    const player = scene.player;
    const full = class.by_weapon.getPtrConst(.bridgebreaker).charge.full;
    const third = full / 3;
    bridgebreaker_din.held(scene, tick, third);
    if (tick % third != 0 or tick == 0 or tick > full) return;
    scene.juice.shake = @max(scene.juice.shake, 2);
    const feet = player.feet_middle();
    scene.parts.burst(.dust, feet, 1, 4 + tick / third * 2, 1.1, 0.3);
    for (0..4) |nth| scene.parts.burst(chip(player.gain, @intCast(nth)), feet, 34, 1, 0.8, 0.6);
}

fn falls_due(self: *Bridgebreaker, context: Context, what: Film.What) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const juice = scene.juice;
    switch (what) {
        .drags => {
            const on = player.move != .light2;
            const from: i32 = if (on) -24 else 14;
            self.leave(scene, .{ .kind = .furrow, .long = 18, .life = 40 }, from, 1);
            const spot = ahead(player, if (on) from + 8 else from + 4);
            scene.parts.burst(.clod, spot, 1, 3, 1.1, 1.4);
            if (!on) scene.parts.burst(.spark, spot, 1, 4, 1.2, 0.9);
        },
        .swings, .swings_back, .springs => self.sheds_far(scene, 5 + 2 * @as(usize, gain)),
        .slab => {
            juice.shake = @max(juice.shake, 6);
            self.leave(scene, .{ .kind = .plate, .long = 17, .strong = 66, .life = 24 }, 17, 4);
            self.leave(scene, .{ .kind = .stub, .life = 30, .seed = 0 }, 21, 9);
            self.leave(scene, .{ .kind = .stub, .life = 30, .seed = 1 }, 32, -4);
            scene.parts.burst(.clod, ahead(player, 20), 4, 6, 1.6, 2);
        },
        .stands => {
            juice.shake = @max(juice.shake, 4);
            const foot = ahead(player, 10);
            scene.parts.burst(.dust, foot, 1, 5, 1, 0.3);
            scene.parts.burst(.clod, foot, 1, 3, 1, 1.2);
        },
        .falls => {},
        .lands => self.lands(scene),
        .slaps => {
            juice.shake = @max(juice.shake, 9);
            self.air(scene, 1);
            self.sheds_far(scene, 8);
        },
        .under => scene.parts.burst(.dust, player.feet_middle(), 1, 3, 0.8, 0.3),
        .fails => {
            juice.shake = @max(juice.shake, 2);
            self.sheds_far(scene, 3);
        },
        .heaves => self.under = .empty,
        .hoists => self.throws(scene),
        .knocks => knocks(scene),
        .rams => scene.parts.burst(.dust, ahead(player, -4), 1, 6, 1.2, 0.3),
    }
}

// its long end on the ground behind him
fn knocks(scene: Scene) void {
    const gain = scene.player.gain;
    const juice = scene.juice;
    juice.shake = @max(juice.shake, 2 + @as(@TypeOf(juice.shake), gain));
    const back = ahead(scene.player, -20);
    scene.parts.burst(.dust, back, 1, 4, 1, 0.3);
    scene.parts.burst(chip(gain, 1), back, 3, 3, 1, 1.2);
}

// px before him its foot stands and turns on
const foot_at = 8;

fn lands(self: *Bridgebreaker, scene: Scene) void {
    const player = scene.player;
    const gain = player.gain;
    const long = art_weapon_bridgebreaker.long[gain];
    const heavy = combat.is_heavy(player.move);
    const strong: f32 = if (player.move == .charged) 1.3 else 1;
    const light_shakes = ([3]u8{ 6, 8, 10 })[gain];
    const shakes = if (heavy) light_shakes + 4 else light_shakes;
    scene.juice.shake = @max(scene.juice.shake, shakes);
    self.air(scene, if (heavy) 1.3 else 1);
    const wet = scene.wetness.is_water(fixed.px(ahead(player, 24)));
    if (!wet) {
        const breaks: f64 = @floatFromInt(fight_weapon_bridgebreaker.breaks[gain] - foot_at);
        const life = if (heavy) ([3]u8{ 70, 74, 80 })[gain] else 62;
        self.leave(scene, .{
            .kind = .trench,
            .long = @intFromFloat(if (heavy) breaks else long),
            .strong = if (heavy) ([3]f32{ 1.3, 1.1, 1.2 })[gain] * strong else 0.9,
            .life = life,
        }, foot_at, 1);
        if (heavy) self.leave(scene, .{
            .kind = ([3]Kind{ .lips, .wedges, .slabs })[gain],
            .long = @intFromFloat(breaks),
            .strong = strong,
            .life = ([3]u8{ 34, 30, 38 })[gain],
        }, foot_at, 0) else if (gain == 1) self.leave(scene, .{
            .kind = .wedges,
            .long = @intFromFloat(long),
            .strong = 0.62,
            .life = 15,
        }, foot_at, 0) else if (gain == 2) self.leave(scene, .{
            .kind = .plate,
            .long = 15,
            .strong = 62,
            .life = 24,
        }, foot_at + @as(i32, @intFromFloat(long)) + 1, 0);
    }
    const lies_long: i32 = @intFromFloat(long);
    const far = if (heavy) fight_weapon_bridgebreaker.breaks[gain] else lies_long;
    const each: usize = if (heavy) 3 else 2;
    var at: i32 = foot_at;
    while (at < far) : (at += 12) {
        scene.parts.burst(.clod, ahead(player, at), 3, each, 1.3, 1.7);
        scene.parts.burst(chip(gain, @intCast(at)), ahead(player, at), 5, each, 1.4, 1.5);
    }
}

fn air(self: *Bridgebreaker, scene: Scene, more: f32) void {
    const gain = scene.player.gain;
    const strong = ([3]f32{ 0.65, 0.85, 1.1 })[gain] * more;
    self.leave(scene, .{
        .kind = .dust,
        .long = @intFromFloat(art_weapon_bridgebreaker.long[gain]),
        .strong = strong,
        .life = @intFromFloat(@round(9 + 3 * strong)),
        .seed = @truncate(scene.tick),
    }, foot_at, 0);
}

// what comes loose off its far end
fn sheds_far(_: *const Bridgebreaker, scene: Scene, count: usize) void {
    const player = scene.player;
    const spot = ahead(player, @intFromFloat(art_weapon_bridgebreaker.long[player.gain] * 0.8));
    for (0..count) |nth| {
        scene.parts.burst(chip(player.gain, @intCast(nth)), spot, 8, 1, 1.6, 1.4);
    }
}

// the hoist takes who lies there with it and throws them ahead
fn throws(self: *Bridgebreaker, scene: Scene) void {
    var lying = self.under.iterator(.{});
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(hoist_speed));
    while (lying.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (!scene.mobs.hurl(i, way)) continue;
        scene.parts.burst(.dust, scene.mobs.feet(i), 1, 5, 1.2, 0.4);
    }
    self.under = .empty;
}
const hoist_speed = fixed.sub(2.4);

fn ahead(player: *const Player, long: i32) @Vector(2, i32) {
    const way = player.dir.way();
    const seen: i32 = if (way[1] == 0) long else @intFromFloat(
        @as(f64, @floatFromInt(long)) * Place.share_seen,
    );
    return player.feet_middle() + fixed.from_px(way * @as(@Vector(2, i32), @splat(seen)));
}

// `far` px ahead of him and `down` px nearer the eye
fn leave(self: *Bridgebreaker, scene: Scene, mark: Mark, far: i32, down: i32) void {
    const player = scene.player;
    var made = mark;
    made.age = 0;
    // as he looks at the eye it goes over beside him
    const beside: i32 = if (player.dir == .down) Place.beside_px else 0;
    const spot = ahead(player, far) + fixed.from_px(.{ beside, down });
    if (scene.wetness.is_water(fixed.px(spot)) and mark.kind != .dust) return;
    made.at = fixed.px_float(spot);
    made.dir = player.dir;
    made.level = player.gain;
    self.marks.take().* = made;
}

pub fn reset(self: *Bridgebreaker, _: Context) void {
    fresh.put(self);
}
