//! the cyborg's rockets in the run: the fins his blows put on his back, the row that flies

// the row on his back: so many snapped out of it, so many of them gone again
fins: u8 = 0,
gone: u8 = 0,
// the tick each is out
out: [fight_form_cyborg_rockets.row_most]u32 = @splat(0),
// null: not full; else the level it was filled at, the next one goes at `ready`
full: ?u2 = null,
// the level its fins are of, his body's: one bought changes none, the next fin does
level: u2 = 0,
full_at: u32 = 0,
ready: u32 = 0,
// the tick a swing began that brought no fin yet; the tick of the last one that did
owed: ?u32 = null,
fed_at: u32 = 0,
// which row this is
volley: u8 = 0,
list: [most]Rocket = @splat(.{}),
// the row that fell off him as he changed back
shed: ?Shed = null,
tosses: Tosses = .{},
// the flood has him: it lasts until he stands on dry ground again (Game.zig)
drowns: bool = false,

const Rockets = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const arc = @import("../../art/form/cyborg/rockets/arc.zig");
const fight_form_cyborg_rockets = @import("../../fight/form/cyborg/rockets.zig");
const Player = @import("../../Player.zig");
const player_form_cyborg = @import("../../player/form/cyborg.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
const rockets_voice = @import("Rockets/voice.zig");
const point = @import("point.zig");

const Target = point.Target;

/// two rows of five: the last one's smoke still stands as the next flies
pub const most = 12;
/// ticks what a bang leaves is seen, and a row that fell off him
pub const left_ticks = 84;
pub const shed_ticks = 172;
/// the longest flight in ticks, a longer way is flown faster
pub const trail_most = 96;
/// ticks a frame of the strips lasts
pub const frame_ticks = 2;
const length_steps = 32;
// px over the ground of his back, where a fin's foot sits; ahead of his feet
const back_px = 11;
const back_off = 5;
// a fin leans back so far
const back_deg = 60;
// from the front and behind the row is splayed to both sides of him
const splay_deg = 45;
const splay_px = 4;
// wider than his body and the arm at his side
const bow_px = 26;
// two that hang so near each other, a hull and its first flame, keep a hull's height apart
const hangs_near = 26;
const hangs_apart = 7;
const moves_up = [_]f32{ 0, 7, -7, 14, 21, 28 };
// struck again in the air it goes on up from there, the less the higher it is
const juggled_less = 0.5;
const juggled_least = 5;
// px up or down the screen, the first that keeps its way apart from those in the air: by level so
// much, two strands are the widest smoke
const lanes = [_]f32{ 0, -8, 8, -16, 14 };
const lanes_apart = [3]f32{ 6, 9, 7 };
const lane_bow = 0.6;
// the point it hits: px before a foe's middle, and over its ground, however high that one was
// thrown: the star's foot stands in its crater
const before_px = 6;
const over_px = 10;
// nobody is left to go for: each bursts low over the grass, px beside where it was going
const strewn_over = 4;
const strewn = [fight_form_cyborg_rockets.row_most][2]f32{
    .{ 14, 0 }, .{ -15, -10 }, .{ 4, 12 }, .{ 6, -18 }, .{ -13, 9 },
};
// the top stands so far before the goal, nearer one that is near
const leads = [2]f64{ 14, 22 };
const lead_near = 60;

// each one that leaves throws him a px ahead, each that snaps out jars him back
const thrown_ticks = 4;
const jarred_ticks = 2;
// the nose tips over before the body falls after it: so many px ahead, degrees a tick at most
const nose_px = 4;
const most_turn = 13;
// it rolls once as it hops, nose back over at least so many degrees, then lifts it to light
const least_roll = 180;
const lifts_ticks = 12;
const lifts_deg = 1.5;

pub const Shed = struct {
    tick: u32,
    n: u8,
    level: u2,
    dir: SheetStrip.Dir,
    feet: [2]f32,
};

// a place is px on the ground and px over it
pub const Rocket = struct {
    phase: enum { none, hangs, flies, spent } = .none,
    level: u2 = 0,
    // its place in the row
    nth: u8 = 0,
    volley: u8 = 0,
    // the way he faced as it left
    dir: SheetStrip.Dir = .right,
    // no other of its row comes after it; its foe stood fast
    last: bool = false,
    stood: bool = false,
    // whom it is dealt to, null: nobody left; who it struck
    target: ?Target = null,
    struck: ?Target = null,
    // where it goes with nobody left; the flood took him as it flew: it goes for nobody more
    place: ?[3]f32 = null,
    lost: bool = false,
    // that one fell by it
    felled: bool = false,
    // kicked, lit, and its bang: planned until then
    born: u32 = 0,
    lit: u32 = 0,
    bang: u32 = 0,
    from: [3]f32 = @splat(0),
    hang: [3]f32 = @splat(0),
    goal: [3]f32 = @splat(0),
    // px its way swings out: down the screen round him, not over his face; aside of one that went
    // to the same foe before it, or their smoke is one lump
    bow: [2]f32 = .{ 0, 0 },
    at: [3]f32 = @splat(0),
    pace: arc.Pace = .{ .climb = 1, .fall = 1, .up = 1, .down = 1 },
    // where it was each tick since it was lit
    trail: [trail_most][3]f32 = @splat(@splat(0)),
    trail_n: u8 = 0,
    // its heading on the screen, degrees, 0 right, 90 down; the way to its goal, and how far it
    // rolls until it looks there, below 0 the other way round
    deg: f32 = 0,
    aim: f32 = 0,
    roll: f32 = 0,

    // as new but for its trail: 1 KB that trail_n says nothing is in
    fn blank(self: *Rocket) void {
        const new: Rocket = .{};
        inline for (comptime std.enums.values(std.meta.FieldEnum(Rocket))) |field| {
            if (field != .trail) @field(self, @tagName(field)) = @field(new, @tagName(field));
        }
    }

    pub fn flying(self: *const Rocket) bool {
        return self.phase == .hangs or self.phase == .flies;
    }

    /// ticks after it is lit its nose tips over
    pub fn climbs(self: *const Rocket) u32 {
        return @intFromFloat(self.pace.climb * frame_ticks);
    }

    // the nose has tipped over: it goes down where it is going
    fn falls(self: *const Rocket, tick: u32) bool {
        return self.phase == .flies and tick -% self.lit >= self.climbs();
    }

    // the ground it burst over: under the foe's middle, not at the side it hit
    pub fn ground(self: *const Rocket) [2]f32 {
        return .{ self.goal[0], self.goal[1] + self.ahead()[1] * before_px };
    }

    fn far(self: *const Rocket) f32 {
        return @floatCast(trig.hypot(self.goal[0] - self.hang[0], self.goal[1] - self.hang[1]));
    }

    // its way beside the ground line from the hang to the goal
    fn ends(self: *const Rocket) [3][2]f64 {
        const goal: f64 = self.far();
        const own = fight_form_cyborg_rockets.top_over(self.level, self.far());
        const top = @max(own, self.hang[2] + 1);
        const lead = leads[@intFromBool(goal > lead_near)];
        return .{
            .{ 0, -self.hang[2] },
            .{ @max(6, goal - lead), -top },
            .{ goal, -self.goal[2] },
        };
    }

    fn paces(self: *const Rocket) arc.Pace {
        const way = self.ends();
        var pace: arc.Pace = .of(way[0], way[1], way[2], length_steps);
        const slack = trail_most / frame_ticks - 1;
        pace.climb = @min(pace.climb, slack - pace.fall);
        return pace;
    }

    fn long(self: *const Rocket) u32 {
        return @intFromFloat(self.pace.long() * frame_ticks);
    }

    // the way on the screen a little ahead of it
    fn nose(self: *const Rocket, both: [2][3][2]f64, on: u1, share: f64) f32 {
        var bend = on;
        var there_by = share + nose_px / @max(1, if (on == 0) self.pace.up else self.pace.down);
        if (on == 0 and there_by > 1) {
            bend = 1;
            there_by = nose_px / @max(1, self.pace.down);
        }
        const spot = arc.along(both[bend], @min(1, there_by));
        const way = spot.way;
        const over = self.ahead();
        const long_way = @max(1, self.far());
        const gone_by = spot.at[0] / long_way;
        const turn = 4 * (1 - 2 * gone_by) / long_way;
        const x = (over[0] + self.bow[0] * turn) * way[0];
        return heading(x, (over[1] + self.bow[1] * turn) * way[0] + way[1]);
    }

    fn hop(self: *Rocket, tick: u32) void {
        const now = arc.hop(@as(f64, @floatFromInt(tick -% self.born)) / frame_ticks);
        for (0..2) |k| self.at[k] = between(self.from[k], self.hang[k], now.aside);
        self.at[2] = between(self.from[2], self.hang[2], now.up) - @as(f32, @floatCast(now.sunk));
        self.aim = nearer(self.aim, self.aimed());
        const left: i32 = @bitCast(self.bang -% tick -% self.long());
        const lights_in: f32 = @floatFromInt(left);
        const lifts = if (now.up < 1) 0 else @max(0, lifts_ticks - lights_in) * lifts_deg;
        const rest: f32 = @floatCast(1 - now.up);
        self.deg = self.aim + self.roll * rest - std.math.sign(self.roll) * lifts;
    }

    // the way to its goal over the ground, `one` long
    fn ahead(self: *const Rocket) [2]f32 {
        const long_way = self.far();
        if (long_way < 1) {
            const way = self.dir.way();
            return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
        }
        return .{
            (self.goal[0] - self.hang[0]) / long_way,
            (self.goal[1] - self.hang[1]) / long_way,
        };
    }

    fn aimed(self: *const Rocket) f32 {
        const way = self.ahead();
        return heading(way[0], way[1]);
    }

    // from the angle its fin stood at once round to its aim
    fn rolls(self: *Rocket, stood: f32, clockwise: bool) void {
        self.aim = self.aimed();
        const off = wrapped(stood - self.aim);
        const turn = if (off < 0) off + 360 else off;
        const right = if (turn < least_roll) turn + 360 else turn;
        const left = if (turn > 360 - least_roll) turn - 720 else turn - 360;
        self.roll = if (clockwise) left else right;
        self.deg = stood;
    }

    fn fly(self: *Rocket, tick: u32) void {
        const now = self.pace.share_at(@as(f64, @floatFromInt(tick -% self.lit)) / frame_ticks);
        const way = self.ends();
        const both = arc.bends(way[0], way[1], way[2]);
        const spot = arc.along(both[now.bend], now.share).at;
        const share = spot[0] / @max(0.01, way[2][0]);
        const swung: f32 = @floatCast(4 * share * (1 - share));
        for (0..2) |k| {
            self.at[k] = between(self.hang[k], self.goal[k], share) + self.bow[k] * swung;
        }
        self.at[2] = @floatCast(-spot[1]);
        self.deg = nearer(self.deg, self.nose(both, now.bend, now.share));
        if (self.trail_n == trail_most) return;
        self.trail[self.trail_n] = self.at;
        self.trail_n += 1;
    }
};

fn heading(x: f64, y: f64) f32 {
    return @floatCast(std.math.radiansToDegrees(trig.atan2(y, x)));
}

// degrees brought to half a turn each way
fn wrapped(deg: f32) f32 {
    var out = deg;
    while (out > 180) out -= 360;
    while (out < -180) out += 360;
    return out;
}

fn nearer(deg: f32, to: f32) f32 {
    return deg + std.math.clamp(wrapped(to - deg), -most_turn, most_turn);
}

fn between(a: f32, b: f32, share: f64) f32 {
    return a + (b - a) * @as(f32, @floatCast(share));
}

/// each tick after the mobs moved: every blow of his has landed by now
pub fn step(self: *Rockets, context: Context) void {
    const scene = context.scene;
    self.feeds(scene);
    self.goes(scene);
    var taken = scene.mobs.in_hand.iterator(.{});
    while (taken.next()) |mob| self.tosses.forget(@intCast(mob));
    for (&self.list) |*rocket| self.steps(context, rocket);
    _ = self.tosses.step(scene);
    scene.mobs.in_hand = .empty;
    self.jars(scene);
    rockets_voice.step(self, scene);
}

// the body alone, its feet stay
fn jars(self: *const Rockets, scene: Scene) void {
    const player = scene.player;
    if (player.form != .cyborg) return;
    var push: f32 = 0;
    for (self.out[self.gone..self.fins]) |out| {
        if (scene.tick -% out < jarred_ticks) push = -1;
    }
    for (&self.list) |*rocket| {
        if (rocket.phase == .hangs and scene.tick -% rocket.born < thrown_ticks) push = 1;
    }
    const way = fixed.to_float(fixed.from_px(player.dir.way()));
    player.arms.aside[0] += push * way[0];
    player.arms.aside[1] += push * way[1];
}

/// a respawn, the other side of the hollow: nothing of them is left; the flood gave him back: what
/// flies out there flies on
pub fn reset(self: *Rockets) void {
    self.bare();
    self.shed = null;
    if (!self.drowns) for (&self.list) |*rocket| {
        rocket.phase = .none;
    };
    self.tosses.clear();
}

// the row falls off his back, what flies flies on
fn sheds(self: *Rockets, scene: Scene) void {
    if (self.gone < self.fins) self.shed = .{
        .tick = scene.tick,
        .n = self.fins - self.gone,
        .level = self.level,
        .dir = scene.player.dir,
        .feet = fixed.to_float(scene.player.feet_middle()),
    };
    self.bare();
}

fn bare(self: *Rockets) void {
    // what has left it is no part of the next row
    if (self.gone > 0) self.volley +%= 1;
    self.fins = 0;
    self.gone = 0;
    self.full = null;
    self.owed = null;
}

/// a blow of his that landed in this tick snaps its swing's fin out
pub fn feeds(self: *Rockets, scene: Scene) void {
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.sheds(scene);
    if (player.events.started != null) self.owed = scene.tick;
    if (self.owed) |since| if (scene.tick -% since > fight_form_cyborg_rockets.owed_most) {
        self.owed = null;
    };
    // where a blow of his that went in ends, whoever dealt it (fight/hit.zig)
    const landed = scene.combo.since == 0;
    if (!landed) return;
    const again = scene.tick -% self.fed_at >= fight_form_cyborg_rockets.held_beat;
    const beats = again and in_held(player);
    if (self.owed == null and !beats) return;
    self.owed = null;
    self.fed_at = scene.tick;
    if (self.full != null) return;
    self.out[self.fins] = scene.tick + fight_form_cyborg_rockets.snap;
    self.fins += 1;
    self.level = @intCast(player_form_cyborg.body_level(player) - 1);
    if (self.fins < fight_form_cyborg_rockets.rows[self.level]) return;
    self.full = self.level;
    self.full_at = scene.tick + fight_form_cyborg_rockets.snap;
    self.ready = self.full_at + fight_form_cyborg_rockets.stands[self.level];
}

fn in_held(player: *const Player) bool {
    if (player.mode != .attack) return false;
    const keys = player.keys() orelse return false;
    return keys.light.hold == player.move or keys.heavy.hold == player.move;
}

// the next fin of a full row leaves, if somebody is there
fn goes(self: *Rockets, scene: Scene) void {
    const level = self.full orelse return;
    if (self.drowns or scene.tick < self.ready) return;
    const rocket = self.room() orelse return;
    const nth = self.gone;
    const target = self.deal(scene) orelse return;
    const before = self.last_bang();
    rocket.blank();
    rocket.phase = .hangs;
    rocket.level = level;
    rocket.nth = nth;
    rocket.volley = self.volley;
    rocket.last = nth + 1 == self.fins;
    rocket.dir = scene.player.dir;
    rocket.target = target;
    rocket.born = scene.tick;
    // a row that had to wait goes on as if it began anew
    const least = scene.tick + fight_form_cyborg_rockets.first_bang[level];
    const after = if (before) |bang| bang + fight_form_cyborg_rockets.bangs[level][nth] else least;
    rocket.bang = @max(least, after);
    rocket.goal = goal_of(scene, target, scene.player.feet_middle());
    self.kicked(scene, rocket);
    self.gone += 1;
    if (self.gone < self.fins) {
        self.ready = scene.tick + fight_form_cyborg_rockets.kicks[level][self.gone];
        return;
    }
    self.fins = 0;
    self.gone = 0;
    self.full = null;
    self.volley +%= 1;
}

fn kicked(self: *const Rockets, scene: Scene, rocket: *Rocket) void {
    const feet = fixed.to_float(scene.player.feet_middle());
    const way = rocket.dir.way();
    const ahead = [2]f32{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
    const turn = if (rocket.level == 0) self.volley % 2 else 0;
    const seat = (rocket.nth + turn) % fight_form_cyborg_rockets.row_most;
    const sideways = rocket.dir == .left or rocket.dir == .right;
    const spot = if (sideways)
        fight_form_cyborg_rockets.beside[rocket.level][seat]
    else
        fight_form_cyborg_rockets.about[rocket.level][seat];
    const aside = if (sideways) ahead[0] * spot[0] else spot[0];
    rocket.from = .{ feet[0] - ahead[0] * back_off, feet[1] - ahead[1], back_px };
    rocket.at = rocket.from;
    rocket.hang = .{ feet[0] + aside, feet[1], 0 };
    rocket.hang[2] = fight_form_cyborg_rockets.top_over(rocket.level, rocket.far()) - spot[1];
    if (sideways) {
        const lane = self.lane_of(rocket);
        rocket.hang[1] += lane;
        rocket.bow[1] = lane * lane_bow;
        rocket.hang[2] += self.clear_of(rocket);
    }
    const leans: f32 = if (aside < 0) -1 else 1;
    const from_deg = if (sideways) -90 - ahead[0] * back_deg else -90 + leans * splay_deg;
    if (!sideways) rocket.from[0] += leans * splay_px;
    if (rocket.dir == .down) rocket.bow[0] = leans * bow_px;
    rocket.rolls(from_deg, if (sideways) ahead[0] < 0 else leans < 0);
}

// half way there it is about this far down the screen
fn mid_of(rocket: *const Rocket) f32 {
    const top = fight_form_cyborg_rockets.top_over(rocket.level, rocket.far());
    return (rocket.hang[1] + rocket.goal[1]) / 2 + rocket.bow[1] - top;
}

fn lane_of(self: *const Rockets, rocket: *const Rocket) f32 {
    const own = mid_of(rocket);
    for (lanes) |lane| {
        const mid = own + lane * (0.5 + lane_bow);
        for (&self.list) |*other| {
            if (other == rocket or !other.flying()) continue;
            if (@abs(mid_of(other) - mid) < lanes_apart[rocket.level]) break;
        } else return lane;
    }
    return 0;
}

// px up or down until none that hangs there is in its way
fn clear_of(self: *const Rockets, rocket: *const Rocket) f32 {
    for (moves_up) |up| {
        const over = rocket.hang[2] - rocket.hang[1] + up;
        for (&self.list) |*other| {
            if (other == rocket or other.phase != .hangs) continue;
            const near = @abs(other.hang[0] - rocket.hang[0]) < hangs_near;
            if (near and @abs(other.hang[2] - other.hang[1] - over) < hangs_apart) break;
        } else return up;
    }
    return 0;
}

// a place in the list, the oldest one that has burst gives its up; null: all are in the air
fn room(self: *Rockets) ?*Rocket {
    var oldest: ?*Rocket = null;
    for (&self.list) |*rocket| switch (rocket.phase) {
        .none => return rocket,
        .hangs, .flies => {},
        .spent => if (oldest == null or rocket.bang < oldest.?.bang) {
            oldest = rocket;
        },
    };
    return oldest;
}

// the bang of the one that left before in this row
fn last_bang(self: *const Rockets) ?u32 {
    var last: ?u32 = null;
    for (&self.list) |*rocket| {
        if (rocket.phase == .none or rocket.volley != self.volley or self.gone == 0) continue;
        last = @max(last orelse 0, rocket.bang);
    }
    return last;
}

/// round the foes he sees: who has the fewest on the way, of those the weakest, then the nearest
fn deal(self: *const Rockets, scene: Scene) ?Target {
    const feet = scene.player.feet_middle();
    const both_ways: @Vector(2, i32) = @splat(2);
    const seen = fixed.box_about(feet, fight_form_cyborg_rockets.seen_px * both_ways);
    const Rank = struct { dealt: usize, hp: u16, far: i64 };
    var best: ?Target = null;
    var first: Rank = undefined;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !inside(seen, scene.mobs.feet(i))) continue;
        const target: Target = .{ .mob = @intCast(i) };
        const rank: Rank = .{
            .dealt = self.on_way(target),
            .hp = scene.mobs.hp[i],
            .far = fixed.squared(scene.mobs.feet(i) - feet),
        };
        if (best != null) {
            if (rank.dealt > first.dealt) continue;
            if (rank.dealt == first.dealt and rank.hp > first.hp) continue;
            const alike = rank.dealt == first.dealt and rank.hp == first.hp;
            if (alike and rank.far >= first.far) continue;
        }
        best = target;
        first = rank;
    }
    if (best == null and inside(seen, point.ground(scene, .dummy))) return .dummy;
    return best;
}

fn inside(box: [4]i32, at: @Vector(2, i32)) bool {
    const px = fixed.px(at);
    return px[0] >= box[0] and px[0] < box[0] + box[2] and
        px[1] >= box[1] and px[1] < box[1] + box[3];
}

// those dealt to it in this row, and any other still in the air
fn on_way(self: *const Rockets, target: Target) usize {
    var n: usize = 0;
    for (&self.list) |*rocket| {
        const same = rocket.phase == .spent and self.gone > 0 and rocket.volley == self.volley;
        if (!rocket.flying() and !same) continue;
        const own = rocket.target orelse continue;
        n += @intFromBool(std.meta.eql(own, target));
    }
    return n;
}

fn there(scene: Scene, target: Target) bool {
    return switch (target) {
        .mob => |i| i < scene.mobs.n and scene.mobs.alive(i),
        .dummy => true,
        .object => unreachable,
    };
}

// the near side of its body, seen from where it comes from
fn goal_of(scene: Scene, target: Target, from: @Vector(2, i32)) [3]f32 {
    const ground = point.ground(scene, target);
    const at = fixed.to_float(ground);
    const way = fixed.to_float(fixed.unit_or(ground - from, .{ 0, 0 }));
    return .{ at[0] - way[0] * before_px, at[1] - way[1] * before_px, over_px };
}

fn steps(self: *Rockets, context: Context, rocket: *Rocket) void {
    const scene = context.scene;
    switch (rocket.phase) {
        .none => return,
        .spent => {
            if (scene.tick -% rocket.bang >= left_ticks) rocket.phase = .none;
            return;
        },
        .hangs, .flies => {},
    }
    self.homes(scene, rocket);
    if (rocket.phase == .hangs) {
        rocket.hop(scene.tick);
        if (scene.tick -% rocket.born < fight_form_cyborg_rockets.hang_least) return;
        rocket.pace = rocket.paces();
        if (scene.tick + rocket.long() < rocket.bang) return;
        rocket.phase = .flies;
        rocket.lit = scene.tick;
        rocket.bang = scene.tick + rocket.long();
        rocket.hang = rocket.at;
        self.waits(rocket);
    }
    rocket.fly(scene.tick);
    if (scene.tick >= rocket.bang) self.bursts(context, rocket);
}

// a long way made it late: those behind it keep their distance
fn waits(self: *Rockets, late: *const Rocket) void {
    for (&self.list) |*rocket| {
        const behind = rocket.phase == .hangs and rocket.volley == late.volley and
            rocket.nth > late.nth;
        if (!behind) continue;
        const apart = fight_form_cyborg_rockets.bangs_least * (rocket.nth - late.nth);
        rocket.bang = @max(rocket.bang, late.bang + apart);
    }
}

// its goal goes with the foe
fn homes(self: *Rockets, scene: Scene, rocket: *Rocket) void {
    const falls = rocket.falls(scene.tick);
    if (rocket.target) |target| if (!there(scene, target)) {
        rocket.target = null;
    };
    if (!falls) self.aims(scene, rocket);
    const from = fixed.from_floats(.{ rocket.hang[0], rocket.hang[1] });
    const to = if (rocket.target) |target|
        goal_of(scene, target, from)
    else
        rocket.place orelse return;
    const off = [3]f32{
        to[0] - rocket.goal[0], to[1] - rocket.goal[1], to[2] - rocket.goal[2],
    };
    const away: f32 = @floatCast(trig.hypot(trig.hypot(off[0], off[1]), off[2]));
    const free = rocket.phase == .hangs;
    const most_px = fight_form_cyborg_rockets.follows[@intFromBool(falls)];
    const share = if (free or away <= most_px) 1 else most_px / away;
    for (&rocket.goal, off) |*own, one| own.* += one * share;
}

// one that fell gives it on to the next until the nose tips over
fn aims(self: *const Rockets, scene: Scene, rocket: *Rocket) void {
    if (self.drowns) rocket.lost = true;
    if (rocket.lost) rocket.target = null;
    if (rocket.target != null) return;
    if (!rocket.lost) rocket.target = self.deal(scene);
    if (rocket.target != null) {
        rocket.place = null;
        return;
    }
    if (rocket.place != null) return;
    const ahead = rocket.ahead();
    const aside = strewn[rocket.nth];
    rocket.place = .{
        rocket.goal[0] + ahead[0] * before_px + aside[0],
        rocket.goal[1] + ahead[1] * before_px + aside[1],
        strewn_over,
    };
}

fn bursts(self: *Rockets, context: Context, rocket: *Rocket) void {
    const scene = context.scene;
    rocket.phase = .spent;
    rocket.bang = scene.tick;
    const ground = fixed.from_floats(.{ rocket.goal[0], rocket.goal[1] });
    const wide = fight_form_cyborg_rockets.hits_px * fixed.one;
    fight_hit.hit_objects_near(scene, ground, wide, .flown);
    const target = under(scene, rocket) orelse return;
    rocket.struck = target;
    rocket.stood = point.stops(scene, target);
    const hang = fixed.from_floats(.{ rocket.hang[0], rocket.hang[1] });
    const way = fixed.unit_or(ground - hang, fixed.from_px(rocket.dir.way()));
    const level = rocket.level;
    const from = point.ground(scene, target) - way * @as(@Vector(2, i32), @splat(before_px));
    const harm = fight_form_cyborg_rockets.harm[level];
    const poise = fight_form_cyborg_rockets.poise[level];
    const mob = switch (target) {
        .mob => |i| i,
        .dummy => return point.strike(context, .dummy, .{
            .harm = harm,
            .poise = poise,
            .weight = .flown,
            .from = from,
        }),
        .object => unreachable,
    };
    // held in an arm's grip or thrown by one: it is hurt, its flight is theirs
    const high = self.tosses.height(mob, scene.tick);
    const pinned = scene.mobs.held.isSet(mob) and scene.mobs.state[mob] == .stagger and high == 0;
    const gripped = pinned or scene.mobs.in_hand.isSet(mob);
    const jolts = if (rocket.stood) 0 else poise;
    const went_in = fight_hit.hit_mob(scene, mob, .flown, harm, jolts, from, null);
    rocket.felled = !scene.mobs.alive(mob);
    if (!went_in or rocket.felled) return;
    if (rocket.stood) return wears(scene.mobs, mob, poise);
    if (gripped) return;
    const throw = fight_form_cyborg_rockets.throws[level];
    self.tosses.fling(context, mob, .{
        .way = way,
        .px = throw.px,
        .from = high,
        .up = @max(juggled_least, throw.up - high * juggled_less),
        .ticks = throw.ticks,
        .lies = null,
        .rolls = high > 0,
    });
}

// a big one goes on with what it is about, the last of its poise is left for a blow of his
fn wears(mobs: *Mobs, i: usize, poise: u8) void {
    if (mobs.poise[i] < 2) return;
    mobs.poise[i] = @max(1, mobs.poise[i] -| poise);
    mobs.poise_rest[i] = mobs.row(i).rest;
}

// whom the burst strikes: the one it was meant for, else who stands there
fn under(scene: Scene, rocket: *const Rocket) ?Target {
    const at = fixed.from_floats(.{ rocket.goal[0], rocket.goal[1] });
    const reach = fight_form_cyborg_rockets.hits_px * fixed.one;
    if (rocket.target) |target| {
        if (there(scene, target) and fixed.within(point.ground(scene, target), at, reach))
            return target;
    }
    var best: ?Target = null;
    var near: i64 = std.math.maxInt(i64);
    for (0..scene.mobs.n + 1) |i| {
        const target: Target = if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (!there(scene, target)) continue;
        const off = point.ground(scene, target) - at;
        const squared = fixed.squared(off);
        if (squared >= near or !fixed.within(off, .{ 0, 0 }, reach)) continue;
        near = squared;
        best = target;
    }
    return best;
}

test {
    _ = @import("test_rockets.zig");
    _ = @import("test_rockets_foes.zig");
}
