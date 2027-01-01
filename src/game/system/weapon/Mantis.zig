//! Mantis in the run: his holes, whom they draw in and strike, how foes lose him, the great cut

const Mantis = @This();

// they were in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
holes: Holes = .{},
cut_line: Cut = .{},
chips: Chips = .{},
pictures: Pictures = .{},
/// foes in the air: thrown by a hole, startled as he is seen again
tosses: Tosses = .{},
lifts: Lifts = .{},
/// foes that have lost him go to where he was
blinds: Blinds = .{},
/// where his last leap began, and whether what it leaves is there
left_at: @Vector(2, i32) = .{ 0, 0 },
has_left: bool = false,
/// the hole his leap tore, by its number: it waits as a slit while he is unseen
slit: ?u32 = null,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const fresh = @import("fresh.zig");
const foe = @import("foe.zig");
const Beat = @import("Beat.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Lifts = @import("Lifts.zig");
const Tosses = @import("Tosses.zig");
pub const Holes = @import("Mantis/Holes.zig");
pub const Chips = @import("Mantis/Chips.zig");
pub const Cut = @import("Mantis/Cut.zig");
pub const Pictures = @import("pictures.zig").Of(.mantisfx, 28);
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Blinds = @import("../../entity/Blinds.zig");
const combat = @import("../../fight/combat.zig");
const alien_arms = @import("../../fight/form/alien/arms.zig");
const fight_form_alien_mantis = @import("../../fight/form/alien/mantis.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");

const harm = fight_form_alien_mantis.harm;

/// ticks one he lets go of, and one that waits on its own, still stands open
const lets_after = 4;
const lets_apart = 14;
const claps_apart = 18;
const forsaken = 40;
const great_waits = 40;
const shape_waits = 84;
const searched_waits = 16;
/// px a drawn foe comes from, along and across
const draws_from = [2]i32{ 52, 22 };
/// a lost foe looks elsewhere every so many ticks, so many px about the place
const gropes_every = 48;
const gropes_px = 12;

pub fn reset(self: *Mantis, context: Context) void {
    if (self.awake) fresh.put(self);
    context.scene.player.alien.mantis = .{};
}

pub fn height(self: *const Mantis, i: usize, tick: u32) f32 {
    return @max(self.lifts.height(i, tick), self.tosses.height(i, tick));
}

/// what his blades themselves reach, on their own ticks
pub fn blade(_: *Mantis, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .mantis or player.mode != .attack) return box;
    const blow = fight_form_alien_mantis.blow_at(player.move, player.mode_ticks, player.gain) orelse
        return null;
    return alien_arms.box_of(blow, fixed.px(player.feet_middle()), player.dir);
}

/// out of the held light the heavy takes up the holes he has laid
pub fn press(_: *Mantis, context: Context, pressed: Player.Pressed) bool {
    const player = context.scene.player;
    const laying = player.mode == .attack and player.move == fight_form_alien_mantis.lays;
    if (!laying or pressed.press != .heavy) return false;
    player.follow(fight_form_alien_mantis.draws);
    player.alien.mantis.from_laid = true;
    player.hold = true;
    player.hold_heavy = true;
    player.events.started = fight_form_alien_mantis.draws;
    return true;
}

pub fn cut(self: *Mantis, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    self.bites(context.scene, blow.mob, switch (fight_form_alien_mantis.act_of(
        context.scene.player.move,
    ) orelse return) {
        .first, .great => .bite_down,
        .second => .bite_up,
        .third, .claps, .lays, .lets, .draws, .strikes => .bite_flat,
    });
}

fn bites(self: *Mantis, scene: Scene, i: usize, move: Holes.Fx.Move) void {
    const at = foot_of(scene, i);
    const level = scene.player.gain + 1;
    const right = at[0] >= fixed.to_float(scene.player.feet_middle())[0];
    self.pictures.show(.{ .move = move, .level = level, .at = at, .flip = !right });
    self.chips.spray(scene.parts, .{
        .kind = Chips.shed(level),
        .level = level,
        .at = at,
        .up = 11,
        .n = 1 + @as(usize, level),
        .power = 1.1,
        .way = if (right) 0 else 180,
        .wide = 110,
    });
}

fn foot_of(scene: Scene, i: usize) [2]f32 {
    return fixed.to_float(scene.mobs.feet(i));
}

pub fn step(self: *Mantis, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .mantis;
    if (!self.awake and !his) return;
    self.awake = true;
    self.chips.step();
    self.pictures.step();
    _ = self.tosses.step(scene);
    const news = self.beat.step(player, his);
    if (news.ended) |ended| self.ends(player, ended);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
    };
    if (his) self.leaps(scene);
    self.loses(scene, his);
    for (&self.holes.all) |*hole| if (hole.live) self.goes_on(context, hole);
    self.runs_through(context);
    if (his) self.lives(scene);
}

// broken off, what stood open for it shuts by itself
fn ends(self: *Mantis, player: *const Player, ended: combat.Move) void {
    const now: ?combat.Move = if (player.mode == .attack) player.move else null;
    const laid = ended == fight_form_alien_mantis.lays and now != fight_form_alien_mantis.lets and
        now != fight_form_alien_mantis.draws;
    const drawn = ended == fight_form_alien_mantis.draws and now != fight_form_alien_mantis.claps;
    if (!laid and !drawn) return;
    var room: [Holes.most]*Holes.Hole = undefined;
    for (self.holes.row(&room)) |hole| {
        hole.closes = forsaken;
        hole.drags = false;
        hole.swell = 0;
    }
}

fn acts(self: *Mantis, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    const act = fight_form_alien_mantis.act_of(move) orelse return;
    switch (act) {
        .first, .second, .third => {
            if (tick != fight_form_alien_mantis.lands(act, gain)) return;
            self.opens(scene, switch (act) {
                .second => .b,
                .third => .c,
                .first, .lays, .lets, .great, .draws, .claps, .strikes => .a,
            }, .{ .closes = Holes.waits, .harm = harm.hole[gain] });
        },
        .lays => for (fight_form_alien_mantis.laid_at, 0..) |at, nth| if (tick == at) {
            self.lays(scene, if (nth == 1) .b else .a);
        },
        .lets => if (tick == 0) {
            var room: [Holes.most]*Holes.Hole = undefined;
            for (self.holes.row(&room), 0..) |hole, nth| {
                if (hole.closes == null) hole.closes = @intCast(lets_after + lets_apart * nth);
            }
        },
        .great => {
            if (tick == 0) self.keeps_open();
            if (tick != fight_form_alien_mantis.great_at(gain)) return;
            self.opens(scene, .big, .{
                .closes = great_waits,
                .harm = harm.great[gain],
                .great = true,
                .drags = true,
            });
            scene.juice.shake = @max(scene.juice.shake, 6);
        },
        .draws => self.draws(scene, tick),
        .claps => if (tick == fight_form_alien_mantis.lands(.claps, gain)) self.claps(scene),
        .strikes => {
            if (tick == Cut.from[gain]) self.strikes(scene);
            if (tick == fight_form_alien_mantis.struck_at) scene.sounds.insert(.swing);
        },
    }
}

// a hole at the point of the blade that has just struck
fn opens(self: *Mantis, scene: Scene, kind: Holes.Kind, how: Holes.Hole) void {
    const player = scene.player;
    const frame = player_form_alien.shown(player).frame();
    const point = fight_form_alien_mantis.Strips.mark(frame, .hole) orelse
        [2]i8{ @intCast(fight_form_alien_mantis.reach[player.gain]), 0 };
    const flip = player.dir == .left;
    const across: i32 = if (flip) -@as(i32, point[0]) else point[0];
    var hole = how;
    hole.kind = kind;
    hole.level = player.gain + 1;
    hole.flip = flip;
    hole.at = player.feet_middle() + fixed.from_px(.{ across, point[1] });
    hole.crosswise = hole.level == 3;
    const own = self.holes.cut(hole);
    const at = fixed.to_float(own.at);
    self.chips.turf(scene.parts, hole.level, at, 2 + @as(usize, hole.level), 0.9);
}

// the blade that lays one only grazes: the hole is the blow
fn lays(self: *Mantis, scene: Scene, kind: Holes.Kind) void {
    const player = scene.player;
    const gain = player.gain;
    self.opens(scene, kind, .{ .harm = harm.hole[gain] });
    scene.sounds.insert(.swing);
    const blow: alien_arms.Blow = .{ .ahead = fight_form_alien_mantis.reach[gain], .back = 2 };
    const box = alien_arms.box_of(blow, fixed.px(player.feet_middle()), player.dir);
    var met: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        met.set(i);
        const from = player.feet_middle();
        if (fight_hit.hit_mob(scene, i, .light, harm.laid, 1, from, .thud)) {
            self.bites(scene, i, .bite_down);
        }
    }
    fight_hit.hit_objects(scene, box, .light);
}

// the heavy is on its way: none of them shuts before it is known whether he holds it
fn keeps_open(self: *Mantis) void {
    var room: [Holes.most]*Holes.Hole = undefined;
    for (self.holes.row(&room)) |hole| if (hole.closes) |left| {
        hole.closes = @max(left, forsaken);
    };
}

fn draws(self: *Mantis, scene: Scene, tick: u32) void {
    const gain = scene.player.gain;
    const stage = fight_form_alien_mantis.stage_of(tick, gain);
    var room: [Holes.most]*Holes.Hole = undefined;
    const row = self.holes.row(&room);
    for (row, 1..) |hole, nth| {
        hole.closes = null;
        hole.drags = true;
        // the farthest grows: it shuts last, on all of them
        if (nth == row.len and hole.kind != .big) hole.swell = stage;
    }
    const before = if (tick > 0) fight_form_alien_mantis.stage_of(tick - 1, gain) else 0;
    if (stage == before) return;
    const feet = fixed.to_float(scene.player.feet_middle());
    self.chips.turf(scene.parts, gain + 1, feet, 3 + @as(usize, stage), 0.8);
    scene.juice.shake = @max(scene.juice.shake, 2 * @as(u8, stage));
    scene.sounds.insert(.swing);
}

// near to far they shut, each throws what it holds into the next, the last strikes them all
fn claps(self: *Mantis, scene: Scene) void {
    const gain = scene.player.gain;
    var room: [Holes.most]*Holes.Hole = undefined;
    var row = self.holes.row(&room);
    if (row.len == 0) {
        // none is open: the clap leaves one, it shuts at once
        self.opens(scene, if (gain > 0) .c else .a, .{});
        row = self.holes.row(&room);
    }
    const stage = @max(1, fight_form_alien_mantis.stage_of(scene.player.niche.held_ticks, gain));
    for (row, 0..) |hole, nth| {
        const last = nth + 1 == row.len;
        hole.closes = @intCast(1 + claps_apart * nth);
        hole.next = if (last) null else row[nth + 1].number;
        hole.great = last;
        hole.crosswise = last and hole.level == 3;
        hole.harm = if (last)
            harm.last[gain] + harm.last_more * @as(u16, stage)
        else
            harm.thrown;
    }
}

fn goes_on(self: *Mantis, context: Context, hole: *Holes.Hole) void {
    const scene = context.scene;
    const slams = hole.step();
    if (hole.open()) {
        self.breathes(scene, hole);
        if (hole.drags) self.drags(scene, hole);
        if (self.is_searched(scene, hole)) {
            hole.searched = true;
            hole.swell = hole.level;
            hole.closes = @min(hole.closes orelse searched_waits, searched_waits);
        }
        return;
    }
    const ticks = hole.shutting orelse return;
    if (ticks <= Holes.slams_at) for (0..scene.mobs.n) |i| {
        if (!Holes.stands_in(hole, scene.mobs, i, 6)) continue;
        hole.held.set(i);
        const over = scene.mobs.middle(i) - scene.mobs.feet(i);
        foe.hold(scene, i, hole.at + over, fixed.sub(1.6));
    };
    if (slams) self.slam(context, hole);
}

// the grass is drawn to it
fn breathes(self: *Mantis, scene: Scene, hole: *const Holes.Hole) void {
    const beat = if (hole.great or hole.drags) hole.age % (2 * 6) else hole.age % (2 * 14);
    const other: u16 = if (hole.great or hole.drags) 6 + 4 else 14 + 4;
    if (beat != 4 and beat != other) return;
    const side: f32 = if (beat == 4) 1 else -1;
    const at = fixed.to_float(hole.at);
    const off = side * scene.parts.range(12, if (hole.drags) 34 else 20);
    self.chips.add(.{
        .kind = if (scene.parts.rand() % 2 == 0) .blade else .clod,
        .level = hole.level,
        .at = .{ at[0] + off, at[1] + scene.parts.range(-4, 4) },
        .up = 1,
        .way = .{ -off / 26, 0 },
        .climbs = 0.35,
        .weighs = 0,
        .life = 28,
    });
}

// a foe goes to the nearest hole that draws
fn drags(self: *Mantis, scene: Scene, hole: *const Holes.Hole) void {
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = fixed.px(hole.at - scene.mobs.feet(i));
        const across: i32 = @intCast(@abs(off[0]));
        if (across > draws_from[0] or @abs(off[1]) > draws_from[1]) continue;
        // thrown into the next one it is on its way there already
        if (self.tosses.height(i, @truncate(scene.tick)) > 0) continue;
        if (!self.is_nearest(hole, scene.mobs.feet(i))) continue;
        const share = 1 - @as(f32, @floatFromInt(across)) / 80;
        const speed: f32 = if (foe.light(scene.mobs, i)) 1.25 else 0.4;
        const over = scene.mobs.middle(i) - scene.mobs.feet(i);
        foe.hold(scene, i, hole.at + over, fixed.from_float(share * speed));
    }
}

fn is_nearest(self: *const Mantis, hole: *const Holes.Hole, feet: @Vector(2, i32)) bool {
    const own = fixed.squared(hole.at - feet);
    for (&self.holes.all) |*other| {
        if (other.number == hole.number or !other.open() or !other.drags) continue;
        if (fixed.squared(other.at - feet) < own) return false;
    }
    return true;
}

// from the second level on: a foe that looks for him in it
fn is_searched(self: *const Mantis, scene: Scene, hole: *const Holes.Hole) bool {
    const small = hole.own() and hole.kind != .big;
    if (hole.searched or hole.level < 2 or !small or hole.shape != null) return false;
    if (self.blinds.hides == null or hole.age < 12) return false;
    for (0..scene.mobs.n) |i| if (Holes.stands_in(hole, scene.mobs, i, 0)) return true;
    return false;
}

fn slam(self: *Mantis, context: Context, hole: *Holes.Hole) void {
    const scene = context.scene;
    const at = fixed.to_float(hole.at);
    for (0..scene.mobs.n) |i| if (Holes.stands_in(hole, scene.mobs, i, 5)) hole.held.set(i);
    self.pictures.show(.{
        .move = if (hole.great) .m_big else .m_a,
        .level = hole.level,
        .at = at,
        .flip = hole.flip,
        .lies = true,
    });
    const more: usize = if (hole.great) 5 else 0;
    self.chips.turf(scene.parts, hole.level, at, 3 + @as(usize, hole.level) + more, 1);
    self.chips.spray(scene.parts, .{
        .kind = Chips.shed(hole.level),
        .level = hole.level,
        .at = at,
        .up = 13,
        .n = 3 + @as(usize, hole.level) + more / 2,
        .power = 1.3,
    });
    const shake: u8 = if (hole.great) 9 else 4;
    scene.juice.shake = @max(scene.juice.shake, shake);
    scene.play_at(.thud, hole.at[0]);
    const deeper = hole.searched or hole.shape != null;
    const damage = hole.harm + if (deeper) @as(u16, harm.searched) else 0;
    const target = if (hole.next) |number| self.holes.numbered(number) else null;
    var held = hole.held.iterator(.{});
    while (held.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        const weight: combat.Weight = if (hole.great) .heavy else .flown;
        const poise: u8 = if (hole.great) 4 else 1;
        const from = scene.player.feet_middle();
        if (!fight_hit.hit_mob(scene, i, weight, damage, poise, from, null)) continue;
        self.pictures.show(.{
            .move = if (deeper or hole.great) .bite_hard else .bite_stand,
            .level = hole.level,
            .at = foot_of(scene, i),
        });
        if (hole.kind == .rift) continue;
        if (target) |next| self.throws(context, i, next.at) else self.pops(context, i, from);
    }
    self.strikes_dummy(scene, hole.at, hole.half() + 6, damage, hole.great);
    fight_hit.hit_objects_where(scene, if (hole.great) .heavy else .flown, hole, Holes.reaches);
    if (hole.crosswise) self.tears(hole);
}

fn strikes_dummy(
    _: *const Mantis,
    scene: Scene,
    at: @Vector(2, i32),
    wide: i32,
    damage: u16,
    great: bool,
) void {
    const dummy = Dummy.feet(game_overworld.built.dummy);
    const off = fixed.px(dummy - at);
    if (@abs(off[0]) > wide + 4 or @abs(off[1]) > 10) return;
    const side: i8 = if (dummy[0] >= scene.player.feet_middle()[0]) 1 else -1;
    fight_hit.hit_dummy(scene, side, damage, if (great) .heavy else .flown);
}

// the second one, across the seam of the first
fn tears(self: *Mantis, hole: *const Holes.Hole) void {
    _ = self.holes.cut(.{
        .kind = switch (hole.kind) {
            .a => .xa,
            .b => .xb,
            .c => .xc,
            .big => .xbig,
            .slit, .rift, .xa, .xb, .xc, .xbig => return,
        },
        .level = hole.level,
        .flip = hole.flip,
        .at = hole.at,
        .closes = 14,
        .harm = harm.crosswise,
        .held = hole.held,
    });
}

/// a foe goes from one hole into the other in the ticks it has
fn throws(self: *Mantis, context: Context, i: usize, to: @Vector(2, i32)) void {
    const feet = context.scene.mobs.feet(i);
    const far = fixed.float_of(fixed.len(to - feet));
    self.tosses.fling(context, @intCast(i), .{
        .way = fixed.unit_or(to - feet, .{ fixed.one, 0 }),
        .px = far,
        .up = 7,
        .ticks = claps_apart - Holes.slams_at,
        .lies = 8,
        .turns = null,
    });
}

fn pops(self: *Mantis, context: Context, i: usize, from: @Vector(2, i32)) void {
    if (!context.scene.mobs.alive(i)) return;
    self.tosses.fling(context, @intCast(i), .{
        .way = fixed.unit_or(context.scene.mobs.feet(i) - from, .{ fixed.one, 0 }),
        .px = 12,
        .up = 9,
        .ticks = 20,
        .lies = 8,
        .turns = null,
    });
}

// what his leap leaves: a slit, or his own shape in the first of his holes
fn leaps(self: *Mantis, scene: Scene) void {
    const player = scene.player;
    if (player.mode != .roll) return;
    if (player.mode_ticks <= 1) {
        self.left_at = player.feet_middle();
        self.has_left = false;
    }
    if (self.has_left or player.mode_ticks < fight_form_alien_mantis.leap.gone_at) return;
    if (!player.alien.mantis.unseen) return;
    self.has_left = true;
    self.forsakes_slit();
    var room: [Holes.most]*Holes.Hole = undefined;
    const row = self.holes.row(&room);
    const level = player.gain + 1;
    if (level == 3 and row.len > 0) {
        const first = row[row.len - 1];
        first.shape = 0;
        first.closes = shape_waits;
        first.flip = player.dir == .left;
        self.left_at = first.at;
        for (row[0 .. row.len - 1]) |hole| hole.melting = 0;
    }
    if (level == 2 and row.len == 0) self.slit = self.holes.cut(.{
        .kind = .slit,
        .level = level,
        .flip = player.dir == .left,
        .at = self.left_at,
        .harm = harm.hole[level - 1],
    }).number;
}

fn forsakes_slit(self: *Mantis) void {
    const number = self.slit orelse return;
    if (self.holes.numbered(number)) |hole| hole.closes = lets_after;
    self.slit = null;
}

// unseen he is lost to every foe: they go to where he was and look about there
fn loses(self: *Mantis, scene: Scene, his: bool) void {
    const blinds = &self.blinds;
    if (!his or !scene.player.alien.mantis.unseen) {
        if (blinds.hides == null) return;
        blinds.hides = null;
        for (&blinds.left) |*left| left.* = 0;
        if (!self.cut_line.live) self.forsakes_slit();
        for (0..scene.mobs.n) |i| {
            const off = scene.mobs.feet(i) - scene.player.feet_middle();
            const near = fixed.within(off, .{ 0, 0 }, startles_from);
            if (!near or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
            if (!scene.mobs.reeling(i)) self.lifts.up(i, @truncate(scene.tick), 3, 14);
        }
        return;
    }
    const first = blinds.hides == null;
    blinds.hides = self.left_at;
    for (0..scene.mobs.n) |i| {
        blinds.left[i] = 2;
        const looks = (scene.tick + 7 * i) % gropes_every == 0;
        if (!first and !looks) continue;
        const way = Mobs.way_of(Rng.hash(scene.tick, @intCast(i)));
        blinds.goal[i] = self.left_at + fixed.scale(way, gropes_px * fixed.one);
    }
}
const startles_from = 90 * fixed.one;

fn strikes(self: *Mantis, scene: Scene) void {
    const player = scene.player;
    const frame = player_form_alien.shown(player).frame();
    const start = fight_form_alien_mantis.Strips.mark(frame, .cut) orelse [2]i8{ 0, 0 };
    const flip = player.dir == .left;
    const across: i32 = if (flip) -@as(i32, start[0]) else start[0];
    self.cut_line = .{
        .live = true,
        .at = player.feet_middle() + fixed.from_px(.{ across, start[1] }),
        .facing = player_form_alien.facing(player),
        .flip = flip,
        .level = player.gain + 1,
    };
    const feet = fixed.to_float(player.feet_middle());
    self.chips.turf(scene.parts, player.gain + 1, feet, 8, 1.1);
}

// whom he passes hangs in it, then it claps on them
fn runs_through(self: *Mantis, context: Context) void {
    const line = &self.cut_line;
    if (!line.live) return;
    const scene = context.scene;
    const claps_now = line.step();
    const growing = scene.player.mode == .attack and
        scene.player.move == fight_form_alien_mantis.strikes and
        scene.player.mode_ticks <= fight_form_alien_mantis.struck_at + 2;
    if (growing) for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or line.held.isSet(i)) continue;
        if (!line.meets(scene.player, scene.mobs.feet(i), scene.mobs.body_of(i)[2])) continue;
        line.held.set(i);
        self.bites(scene, i, .bite_flat);
        scene.juice.shake = @max(scene.juice.shake, 3);
    };
    var held = line.held.iterator(.{});
    while (held.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (!claps_now) foe.hold(scene, i, scene.mobs.middle(i), 0);
        const opens_now = line.age == Cut.opens_at and !line.is_ring();
        if (opens_now and foe.light(scene.mobs, i)) {
            const ticks = Cut.claps_at(line.level) - Cut.opens_at + 8;
            self.lifts.up(i, @truncate(scene.tick), 5, ticks);
        }
    }
    if (!claps_now) return;
    self.claps_on(context);
    // let go: none of them hangs in it any more
    line.held = .empty;
}

fn claps_on(self: *Mantis, context: Context) void {
    const scene = context.scene;
    const line = &self.cut_line;
    const level = line.level;
    const damage = harm.cut[level - 1];
    const middle = fixed.to_float(line.middle());
    const long: f32 = @floatFromInt(@divTrunc(Cut.far[level - 1], 2));
    const down = line.facing != .right and !line.is_ring();
    for ([_]f32{ -0.55, 0, 0.55 }) |share| {
        const off = share * long;
        const at = if (down)
            [2]f32{ middle[0], middle[1] + off }
        else
            [2]f32{ middle[0] + off, middle[1] + if (share == 0) @as(f32, 3) else 1 };
        self.pictures.show(.{ .move = .m_cut, .level = level, .at = at, .lies = true });
        self.chips.turf(scene.parts, level, at, 5, 1.2);
        self.chips.spray(scene.parts, .{
            .kind = Chips.shed(level),
            .level = level,
            .at = at,
            .up = 12,
            .n = 3,
            .power = 1.3,
        });
    }
    scene.juice.shake = @max(scene.juice.shake, 12);
    scene.play_at(.wall_slam, line.at[0]);
    const slit = if (self.slit) |number| self.holes.numbered(number) else null;
    var struck = false;
    var held = line.held.iterator(.{});
    while (held.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        const from = if (line.is_ring()) line.at else scene.mobs.feet(i) - behind(line);
        if (!fight_hit.hit_mob(scene, i, .big, damage, 5, from, .thud)) continue;
        struck = true;
        self.pictures.show(.{
            .move = if (level == 3) .ring_shut else .bite_hard,
            .level = level,
            .at = foot_of(scene, i),
        });
        if (!scene.mobs.alive(i)) continue;
        if (slit) |hole| self.throws(context, i, hole.at) else self.pops(context, i, from);
    }
    fight_hit.hit_objects_where(scene, .big, @as(*const Cut, line), Cut.reaches);
    const wide = if (line.is_ring()) Cut.far[level - 1] else @divTrunc(Cut.far[level - 1], 2);
    if (!down) self.strikes_dummy(scene, line.middle(), wide, damage, true);
    if (slit) |hole| if (struck) {
        hole.kind = .rift;
        hole.age = 0;
        hole.closes = claps_apart;
        hole.great = true;
        hole.drags = true;
        hole.harm = harm.rift;
        self.slit = null;
    };
    self.forsakes_slit();
}

// a point on the side a foe was struck from
fn behind(line: *const Cut) @Vector(2, i32) {
    return fixed.from_px(switch (line.facing) {
        .right => .{ if (line.flip) -16 else 16, 0 },
        .down => .{ 0, 16 },
        .up => .{ 0, -16 },
    });
}

// at rest his blades twitch and shed; the air shivers over the saws, light rises off the glass
fn lives(self: *Mantis, scene: Scene) void {
    const player = scene.player;
    const carried = &player.alien.mantis;
    const level = player.gain + 1;
    const feet = fixed.to_float(player.feet_middle());
    if (carried.veil > 0) {
        const walks = player.mode == .walk and player.mode_ticks % 10 == 0;
        if (walks) self.chips.turf(scene.parts, level, feet, 1, 0.3);
        return;
    }
    const rests = player.mode == .idle and !player.tired;
    if (rests and beat_of(twitches, level, carried.still) == twitch_at) {
        const blade_tip = self.on_blade(scene, 0.6);
        self.chips.spray(scene.parts, .{
            .kind = Chips.shed(level),
            .level = level,
            .at = blade_tip.at,
            .up = blade_tip.up,
            .n = 1,
            .power = 0.15,
            .life = 80,
        });
        if (level == 3) self.chips.turf(scene.parts, level, feet, 5, 0.7);
    }
    if (level == 1 or player.mode == .roll or beat_of(shimmers, level, scene.tick) != 0) return;
    const from = self.on_blade(scene, if (level == 2) 0 else scene.parts.range(0.5, 1));
    self.chips.add(.{
        .kind = if (level == 2) .ripple else .mote,
        .level = level,
        .at = .{ from.at[0] + scene.parts.range(-2, 2), from.at[1] },
        .up = from.up,
        .way = .{ scene.parts.range(-0.12, 0.12), 0 },
        .climbs = if (level == 2) 0.14 else 0.02,
        .weighs = if (level == 2) 0 else -0.003,
        .life = if (level == 2) 40 else 52,
    });
}
/// ticks between two twitches of his strip, and the tick of it something falls
const twitches = [_]u16{ 94, 106, 120 };
const twitch_at = 62;
// ticks between two ripples, two motes; none at the first level
const shimmers = [_]u16{ 1, 18, 16 };

// where `tick` stands in the round the level has
fn beat_of(comptime rounds: [3]u16, level: u2, tick: u32) u32 {
    return switch (level) {
        0 => unreachable,
        inline else => |own| tick % rounds[own - 1],
    };
}

const Spot = struct { at: [2]f32, up: f32 };

// a place on one of his blades, 0 its joint, 1 its point
fn on_blade(_: *const Mantis, scene: Scene, share: f32) Spot {
    const player = scene.player;
    const frame = player_form_alien.shown(player).frame();
    const Strips = fight_form_alien_mantis.Strips;
    const far = scene.parts.rand() % 2 == 0;
    const joint = Strips.mark(frame, if (far) .el1 else .el0) orelse [2]i8{ 0, -16 };
    const point = Strips.mark(frame, if (far) .tip1 else .tip0) orelse joint;
    const feet = fixed.to_float(player.feet_middle());
    const x = std.math.lerp(px(joint[0]), px(point[0]), share);
    const y = std.math.lerp(px(joint[1]), px(point[1]), share);
    const side: f32 = if (player.dir == .left) -1 else 1;
    return .{ .at = .{ feet[0] + side * x, feet[1] }, .up = @max(1, -y) };
}

fn px(value: i8) f32 {
    return @floatFromInt(value);
}

test {
    _ = Holes;
    _ = Chips;
    _ = Cut;
    _ = @import("test_mantis.zig");
}
