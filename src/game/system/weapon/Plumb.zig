//! Plumb in the run: the weight his stone has taken, who circles it, falls into it, is flung out

const Plumb = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
stone: Stone = .{},
foes: Foes = .{},
pictures: Pictures = .{},
/// foes flung out, until they have lain
tosses: Tosses = .{},
steals: [most_steals]Steal = @splat(.{}),
next_steal: u8 = 0,
drawn_up: [most_drawn]Drawn = @splat(.{}),
next_drawn: u8 = 0,
/// weights it has round it now
slivers: u8 = 0,
/// the share of its way out no wall stands in
free: f64 = 1,
/// ticks it still shines of the last one
shines: u8 = 0,
squash: f32 = 1,
/// it pulls: the grass says where down is, 0 to 1
pulls: f32 = 0,
/// the held ring: px from the stone, radians a frame, how much of its air is seen
ring: f32 = 0,
ring_pace: f32 = 0,
air: f32 = 0,
/// ticks until mob i can be struck again by one that circles
struck: [entity_mob.max]u8 = @splat(0),

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const trig = @import("engine:trig.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
pub const Stone = @import("Plumb/Stone.zig");
pub const Foes = @import("Plumb/Foes.zig");
pub const Pictures = @import("pictures.zig").Of(.plumbfx, 24);
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_alien_plumb = @import("../../fight/form/alien/plumb.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const player_form_alien_plumb = @import("../../player/form/alien/plumb.zig");
const plumb_pen = @import("../../art/form/alien/plumb_pen.zig");
const alien_plumb_places = @import("../../art/form/alien/plumb_places.zig");
const fight_hit = @import("../fight/hit.zig");
const afloat = @import("../fight/afloat.zig");
const game_overworld = @import("../../overworld.zig");

const harm = fight_form_alien_plumb.harm;

const most_steals = 8;
/// the shadow of a foe on its way into the stone
const Steal = struct {
    live: bool = false,
    /// px on the ground
    from: [2]f32 = .{ 0, 0 },
    age: u8 = 0,
};

pub const most_drawn = 14;
/// what the stone draws up out of the ground, by level
pub const Drawn = struct {
    pub const Kind = enum { dust, blade, grit, pebble, clod };
    pub const life = 52;

    live: bool = false,
    kind: Kind = .blade,
    from: [2]f32 = .{ 0, 0 },
    age: u8 = 0,
    seed: u8 = 0,
};

/// who floats farther off does not feel it
const falls_from = 150 * fixed.one;
const circles_from = 96 * fixed.one;
const push_small = fixed.sub(0.35);
const push_big = fixed.sub(0.56);
const push_near = fixed.sub(0.1);
const struck_again = 28;
// a stone this near to him no wall stops
const beside_him = 16;
// shown as far as this from a foe's shadow, its sliver is there
const sliver_at = 2 * plumb_pen.stolen_at;

pub fn reset(self: *Plumb, _: Context) void {
    if (!self.awake) return;
    self.foes.clear();
    self.stone.forget();
    fresh.put_but(self, &.{ "foes", "stone" });
}

pub fn height(self: *const Plumb, i: usize, tick: u32) f32 {
    return if (self.awake) self.tosses.height(i, tick) else 0;
}

/// what the stone strikes on its own ticks as a light; the others strike by themselves
pub fn blade(_: *Plumb, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .plumb or player.mode != .attack) return box;
    return switch (fight_form_alien_plumb.act_of(player.move) orelse return box) {
        .first, .second, .third => reaches(player),
        .fourth, .throws, .onward, .circles, .lets, .draws, .flings => null,
    };
}

// a wall on its way cuts it short
fn reaches(player: *const Player) ?[4]i32 {
    const blow = fight_form_alien_plumb.blow_at(
        player.move,
        player.mode_ticks,
        player.gain,
    ) orelse return null;
    return box_of(blow, player);
}

/// the px `blow` strikes, a wall in its way cuts it short
pub fn box_of(blow: fight_form_alien_plumb.Blow, player: *const Player) [4]i32 {
    return box_to(blow, player, player.dir);
}

/// the same to another side than he looks; `back` below 0: it begins so far out
pub fn box_to(
    blow: fight_form_alien_plumb.Blow,
    player: *const Player,
    dir: SheetStrip.Dir,
) [4]i32 {
    const feet = fixed.px(player.feet_middle());
    const side = blow.side;
    const both = @min(blow.ahead, blow.back);
    // round him it goes round the same way wherever he looks
    if (both > 2 * side) return .{ feet[0] - blow.back, feet[1] - side, 2 * blow.back, 2 * side };
    const way: @Vector(2, f64) = @floatFromInt(dir.way());
    const ahead: f64 = @floatFromInt(blow.ahead);
    const out = way * @as(@Vector(2, f64), @splat(ahead));
    const free: i32 = @intFromFloat(ahead * free_share(player, out));
    const long = @max(1, free + blow.back);
    return switch (dir) {
        .right => .{ feet[0] - blow.back, feet[1] - side, long, 2 * side },
        .left => .{ feet[0] - free, feet[1] - side, long, 2 * side },
        .down => .{ feet[0] - side, feet[1] - blow.back, 2 * side, long },
        .up => .{ feet[0] - side, feet[1] - free, 2 * side, long },
    };
}

/// the share of its way `out`, px from his feet, the stone has until a wall stands there; water
/// and pits stop nothing
fn free_share(player: *const Player, out: @Vector(2, f64)) f64 {
    const long = @sqrt(@reduce(.Add, out * out));
    const feet: @Vector(2, f64) = fixed.to_float(player.feet_middle());
    var gone: f64 = beside_him;
    while (gone < long) : (gone += wall_step) {
        const at = feet + out * @as(@Vector(2, f64), @splat(gone / long));
        const px = [2]i32{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
        if (!game_overworld.grids.cover.isSet(game_overworld.tile_index(px))) continue;
        return (gone - wall_step) / long;
    }
    return 1;
}
const wall_step = 4;

/// a touch takes weight
pub fn cut(self: *Plumb, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    self.takes(context.scene, blow.mob);
}

fn takes(self: *Plumb, scene: Scene, i: usize) void {
    const level = scene.player.gain + 1;
    const feet = fixed.to_float(scene.mobs.feet(i));
    const way = scene.mobs.feet(i) - scene.player.feet_middle();
    self.clangs(scene, i, .clang1);
    if (!scene.mobs.alive(i)) return self.dies(scene, i);
    const size = afloat.size_of(scene.mobs, i);
    const own: Status.Carrier = .mob(i);
    scene.statuses.lift.take(own, size, 1);
    const fourth = scene.player.move == .light4;
    const small = if (fourth) push_near else push_small;
    const push = if (size == .big) push_big else small;
    scene.statuses.lift.push(own, fixed.scale(fixed.unit_or(way, .{ 0, 0 }), push));
    if (size == .big) self.furrow(scene, i);
    self.steals[self.next_steal] = .{ .live = true, .from = feet };
    self.next_steal = (self.next_steal + 1) % most_steals;
    scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, level));
}

fn clangs(self: *Plumb, scene: Scene, i: usize, move: Pictures.Fx.Move) void {
    const at = fixed.to_float(scene.mobs.feet(i));
    self.pictures.show(.{
        .move = move,
        .level = scene.player.gain + 1,
        .at = at,
        .up = scene.statuses.lift.height(.mob(i)) + Foes.high(scene.mobs, i),
        .flip = at[0] < fixed.to_float(scene.player.feet_middle())[0],
    });
}

// one that was flung skids where it comes down, a big one from where it was struck
fn furrow(self: *Plumb, scene: Scene, i: usize) void {
    self.pictures.show(.{
        .move = .scar,
        .level = scene.player.gain + 1,
        .at = fixed.to_float(scene.mobs.feet(i)),
        .flip = scene.mobs.feet(i)[0] < scene.player.feet_middle()[0],
        .lies = true,
    });
}

// what was left of its weight tears off it
fn dies(self: *Plumb, scene: Scene, i: usize) void {
    const big = afloat.size_of(scene.mobs, i) == .big;
    self.clangs(scene, i, if (big) .torn2 else .torn1);
    self.foes.leaves(i);
}

pub fn step(self: *Plumb, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .plumb;
    if (!self.awake and !his) return;
    self.awake = true;
    self.pictures.step();
    var landed = self.tosses.step(scene).iterator(.{});
    while (landed.next()) |i| self.furrow(scene, i);
    const news = self.beat.step(player, his);
    if (news.ended) |ended| self.ends(scene, ended, his);
    if (his) self.hangs(scene) else self.stone.forget();
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
    };
    self.ages(scene);
    if (his) self.lives(scene);
}

// the stone where his strip has it
fn hangs(self: *Plumb, scene: Scene) void {
    const player = scene.player;
    const now = player_form_alien.shown(player);
    const feet = fixed.to_float(player.feet_middle());
    const places = player_form_alien_plumb.places(player);
    const out = alien_plumb_places.tenths(places.stone().at);
    const side: f64 = if (player.dir == .left) -1 else 1;
    const free = free_share(player, .{ side * out[0], out[1] });
    self.free = @min(free, self.free + opens_again);
    self.stone.step(&.{
        .places = places,
        .first = now.strip.first,
        .frame = now.at,
        .flip = player.dir == .left,
        .feet = .{ feet[0], feet[1] },
        .free = self.free,
        .clock = @truncate(scene.tick),
    });
}

const opens_again = 0.06;

/// the stone as the foes feel it
pub fn down(self: *const Plumb, player: *const Player) Foes.Down {
    const feet = fixed.to_float(player.feet_middle());
    const at = self.stone.ground(.{ feet[0], feet[1] });
    return .{
        .at = .{ @floatCast(at[0]), @floatCast(at[1]) },
        .up = @floatCast(self.stone.now.up),
        .radius = @floatCast(plumb_pen.radius[player.gain]),
    };
}

// broken off or done: who hung on it is free, by a heavy's end its weight is back
fn ends(self: *Plumb, scene: Scene, ended: combat.Move, his: bool) void {
    const act = fight_form_alien_plumb.act_of(ended) orelse return;
    const strikes_on = his and scene.player.mode == .attack;
    const now: ?combat.Move = if (strikes_on) scene.player.move else null;
    const goes_on = switch (act) {
        .throws => now == fight_form_alien_plumb.onward,
        .draws => now == fight_form_alien_plumb.flings,
        .first, .second, .third, .fourth, .circles, .lets, .onward, .flings => false,
    };
    if (!goes_on) self.lets_go(scene, act != .circles);
}

fn lets_go(self: *Plumb, scene: Scene, drops: bool) void {
    var each = self.foes.all.iterator(.{});
    while (each.next()) |i| {
        if (drops) scene.statuses.lift.drop(.mob(i));
        self.foes.leaves(i);
    }
}

fn acts(self: *Plumb, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const act = fight_form_alien_plumb.act_of(move) orelse return;
    const lands = tick == fight_form_alien_plumb.lands.get(act);
    switch (act) {
        .first, .second, .third => if (lands) scene.sounds.insert(.swing),
        .fourth => if (lands) self.gulps(scene),
        .circles => self.circles(scene, tick),
        .lets => {},
        .throws => {
            if (tick + swings_before == fight_form_alien_plumb.lands.get(act)) {
                scene.sounds.insert(.swing);
            }
            if (lands) self.stops(scene);
            if (tick == fight_form_alien_plumb.calls_at) self.lets_go(scene, true);
        },
        .onward => {
            if (lands) self.goes_through(scene);
            if (tick == fight_form_alien_plumb.dropped_at) self.lets_go(scene, true);
        },
        .draws => self.draws(scene, tick),
        .flings => if (lands) self.flings(context),
    }
}
const swings_before = 10;

// every shadow near comes to it at once
fn gulps(self: *Plumb, scene: Scene) void {
    const player = scene.player;
    const feet = fixed.px(player.feet_middle());
    const near = fight_form_alien_plumb.near;
    const box = [4]i32{ feet[0] - near[0], feet[1] - near[1], 2 * near[0], 2 * near[1] };
    const from = player.feet_middle();
    var met: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        met.set(i);
        if (fight_hit.hit_mob(scene, i, .light, harm.fourth, 1, from, .boulder_hoop_clang)) {
            self.takes(scene, i);
        }
    }
    strikes_dummy(scene, box, harm.fourth, .light);
    fight_hit.hit_objects(scene, box, .light);
    self.shines = 8;
    self.squash = 1.3;
    scene.sounds.insert(.boulder_hoop_clang);
    scene.juice.shake = @max(scene.juice.shake, 5);
}

fn strikes_dummy(scene: Scene, box: [4]i32, damage: u16, weight: combat.Weight) void {
    const dummy = game_overworld.built.dummy;
    if (!fixed.overlaps(box, Dummy.body(dummy))) return;
    const right = Dummy.feet(dummy)[0] >= scene.player.feet_middle()[0];
    fight_hit.hit_dummy(scene, if (right) 1 else -1, damage, weight);
}

// who stands in `box` takes it, none of those that hang on the stone themselves
fn strikes(self: *Plumb, scene: Scene, box: [4]i32, damage: u16, poise: u8) bool {
    const from = scene.player.feet_middle();
    var met: Mobs.Set = .empty;
    met.setUnion(self.foes.all);
    var struck = false;
    var each = scene.mobs.meet(box, .body, &met);
    while (each.next()) |i| {
        met.set(i);
        if (!fight_hit.hit_mob(scene, i, .heavy, damage, poise, from, .thud)) continue;
        struck = true;
        self.clangs(scene, i, .clang2);
        if (!scene.mobs.alive(i)) self.dies(scene, i);
    }
    strikes_dummy(scene, box, damage, .heavy);
    fight_hit.hit_objects(scene, box, .heavy);
    return struck;
}

// it stops in the air: all that float fall to it
fn stops(self: *Plumb, scene: Scene) void {
    const player = scene.player;
    const below = self.down(player);
    const middle = [2]i32{
        @intFromFloat(@round(below.at[0])),
        @intFromFloat(@round(below.at[1])),
    };
    const box = [4]i32{ middle[0] - 12, middle[1] - 12, 24, 24 };
    _ = self.strikes(scene, box, harm.stops[player.gain], 2);
    self.sounds_off(scene, below, .clang1);
    for (0..scene.mobs.n) |i| if (self.feels(scene, i, falls_from)) {
        self.foes.joins(i, .falls);
    };
    self.foes.places(scene, below);
}

fn sounds_off(self: *Plumb, scene: Scene, below: Foes.Down, move: Pictures.Fx.Move) void {
    self.pictures.show(.{
        .move = move,
        .level = scene.player.gain + 1,
        .at = below.at,
        .up = below.up,
        .flip = scene.player.dir == .left,
    });
    self.shines = 8;
    scene.juice.shake = @max(scene.juice.shake, 4);
    scene.play_at(.boulder_hoop_clang, fixed.from_float(below.at[0]));
}

// a live one without weight, near enough to the stone
fn feels(self: *const Plumb, scene: Scene, i: usize, from: i32) bool {
    const own: Status.Carrier = .mob(i);
    if (!scene.mobs.alive(i) or self.foes.all.isSet(i)) return false;
    if (scene.statuses.lift.count(own) == 0 or !scene.statuses.lift.afloat(own)) return false;
    if (self.tosses.height(i, @truncate(scene.tick)) > 0) return false;
    const at = fixed.from_floats(self.down(scene.player).at);
    return fixed.within(scene.mobs.feet(i), at, from);
}

// two bodies or more meet at the stone, and all of them feel it
fn meets(self: *Plumb, scene: Scene, arrived: usize, below: Foes.Down) void {
    const gain = scene.player.gain;
    var there: u16 = 0;
    for (self.foes.mode) |mode| there += @intFromBool(mode == .sticks);
    const from = fixed.from_floats(below.at);
    const first = there <= 1;
    const damage = harm.falls[gain] + harm.falls_more * (there - 1);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const here = self.foes.mode[i] == .sticks;
        const feet = scene.mobs.feet(i);
        const beside = !self.foes.all.isSet(i) and fixed.within(feet, from, beside_stone);
        if (!here and !beside) continue;
        const own = i == arrived or beside;
        const weight: combat.Weight = if (i == arrived) .heavy else .flown;
        const taken = if (own) damage else harm.falls_more;
        if (!fight_hit.hit_mob(scene, i, weight, taken, if (own) 3 else 1, from, null)) continue;
        if (!scene.mobs.alive(i)) self.dies(scene, i);
    }
    self.clangs(scene, arrived, if (first) .clang1 else .clang2);
    self.squash = 0.9;
    self.shines = 6;
    scene.play_at(if (first) .thud else .wall_slam, from[0]);
    fight_hit.hit_objects_near(scene, from, beside_stone, .heavy);
}
const beside_stone = 20 * fixed.one;

// on it goes, with them: who stands in the way is struck
fn goes_through(self: *Plumb, scene: Scene) void {
    const player = scene.player;
    const gain = player.gain;
    const box = box_of(fight_form_alien_plumb.blow_at(
        player.move,
        fight_form_alien_plumb.lands.get(.onward),
        gain,
    ).?, player);
    const more = harm.falls_more * @as(u16, @intCast(self.foes.all.count()));
    _ = self.strikes(scene, box, harm.onward[gain] + more, 4);
    self.sounds_off(scene, self.down(player), .clang3);
    scene.juice.shake = @max(scene.juice.shake, 9);
}

// they go round it like moons, who stands in their way is struck
fn circles(self: *Plumb, scene: Scene, tick: u32) void {
    if (tick < circles_at) return;
    const player = scene.player;
    const gain = player.gain;
    const below = self.down(player);
    const before = self.foes.count;
    for (0..scene.mobs.n) |i| {
        if (self.foes.all.count() >= Foes.most_circle) break;
        if (self.feels(scene, i, circles_from)) self.foes.joins(i, .circles);
    }
    const now: u8 = @intCast(self.foes.all.count());
    if (now != before) {
        var angles: [entity_mob.max]f32 = undefined;
        var each = self.foes.all.iterator(.{});
        while (each.next()) |i| {
            const feet = fixed.to_float(scene.mobs.feet(i));
            angles[i] = @floatCast(trig.atan2(
                (feet[1] - below.at[1]) * 2.2,
                feet[0] - below.at[0],
            ));
        }
        self.foes.orders(.circles, &angles);
    }
    const way: f32 = if (player.dir == .left) -1 else 1;
    self.foes.spun += way * ([_]f32{ 0.17, 0.19, 0.2 })[gain] / 2;
    const wider: f32 = if (gain == 2) 9 * @min(1, float(tick) / 120) else 0;
    const far = ([_]f32{ 24, 26, 25 })[gain] + wider;
    var each = self.foes.all.iterator(.{});
    while (each.next()) |i| {
        if (!self.is_held(scene, i)) continue;
        self.foes.ticks[i] +|= 1;
        const at_angle = self.foes.angle(i);
        const at = [2]f32{
            below.at[0] + Foes.cos(at_angle) * far,
            below.at[1] + Foes.sin(at_angle) * far * 0.42,
        };
        const up = @max(4, below.up - Foes.high(scene.mobs, i) + 1);
        const into = @min(1, float(self.foes.ticks[i]) / 28);
        _ = self.foes.carries(scene, i, at, up, 0.8 + 3.4 * into);
        if (self.foes.ticks[i] < 24) continue;
        self.sweeps(scene, i);
    }
}
const circles_at = 8;

// one that circles meets those that stand
fn sweeps(self: *Plumb, scene: Scene, i: usize) void {
    const gain = scene.player.gain;
    const own = scene.mobs.feet(i);
    if ((scene.tick + i) % 8 == 0) fight_hit.hit_objects(scene, scene.mobs.body_of(i), .light);
    for (0..scene.mobs.n) |o| {
        if (self.struck[o] > 0 or self.foes.all.isSet(o) or !scene.mobs.alive(o)) continue;
        const off = fixed.px(scene.mobs.feet(o) - own);
        const big = afloat.size_of(scene.mobs, o) == .big;
        if (@abs(off[0]) >= @as(u32, if (big) 17 else 14) or @abs(off[1]) >= 9) continue;
        self.struck[o] = struck_again;
        const from = fixed.from_floats(self.down(scene.player).at);
        if (!fight_hit.hit_mob(scene, o, .light, harm.circle[gain], 1, from, .thud)) continue;
        self.clangs(scene, o, .clang2);
        if (!scene.mobs.alive(o)) {
            self.dies(scene, o);
            continue;
        }
        const way = fixed.unit_or(scene.mobs.feet(o) - from, .{ fixed.one, 0 });
        if (!big) _ = scene.mobs.hurl(o, fixed.scale(way, thrown_by));
        scene.statuses.lift.push(.mob(o), fixed.scale(way, push_big));
    }
}
const thrown_by = fixed.sub(1.6);

// still alive and without weight: else the stone has it no more
fn is_held(self: *Plumb, scene: Scene, i: usize) bool {
    if (scene.mobs.alive(i) and scene.statuses.lift.count(.mob(i)) > 0) return true;
    self.foes.leaves(i);
    return false;
}

// a ring round the stone, tighter each stage
fn draws(self: *Plumb, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    const below = self.down(player);
    const stage = fight_form_alien_plumb.stage_of(tick, gain);
    if (tick == 0) {
        self.ring = ring_from;
        self.ring_pace = 0.02;
        self.air = 0;
    }
    if (tick == draws_at) {
        var angles: [entity_mob.max]f32 = undefined;
        for (0..scene.mobs.n) |i| if (self.feels(scene, i, falls_from)) {
            self.foes.joins(i, .drawn);
            const at = scene.mobs.feet(i);
            const over = below.up - scene.statuses.lift.height(.mob(i)) -
                Foes.high(scene.mobs, i);
            angles[i] = @floatCast(trig.atan2(
                over,
                fixed.to_float(at)[0] - below.at[0],
            ));
        };
        self.foes.orders(.drawn, &angles);
    }
    if (stage == 0) return;
    const before = fight_form_alien_plumb.stage_of(tick - 1, gain);
    if (stage != before and before > 0) self.tightens(scene, before);
    const goal = rings[gain][stage - 1];
    self.ring += (goal - self.ring) * ring_ease[gain];
    self.ring_pace += (([_]f32{ 0.05, 0.095, 0.14 })[stage - 1] - self.ring_pace) * 0.08;
    self.air = @min(1.2, self.air + 0.03);
    self.foes.spun += if (player.dir == .left) -self.ring_pace / 2 else self.ring_pace / 2;
    const his = fixed.to_float(player.feet_middle())[1];
    const row = if (@abs(below.at[1] - his) < 12) his else below.at[1];
    var each = self.foes.all.iterator(.{});
    while (each.next()) |i| {
        if (!self.is_held(scene, i)) continue;
        const at_angle = self.foes.angle(i);
        const deep = Foes.sin(at_angle);
        const at = [2]f32{
            below.at[0] + Foes.cos(at_angle) * self.ring,
            row + @as(f32, if (deep > 0.3) 2 else -1),
        };
        const up = below.up - Foes.high(scene.mobs, i) - deep * self.ring * 0.86;
        self.foes.speed[i] = @min(8, self.foes.speed[i] * 1.095 + 0.14);
        _ = self.foes.carries(scene, i, at, up, self.foes.speed[i] / 2);
    }
}
const draws_at = 12;
const ring_from = 44;
const rings = [3][3]f32{ .{ 25, 25, 25 }, .{ 27, 20, 20 }, .{ 30, 24, 18 } };
// so that a stage's ring is there as its strip ends
const ring_ease = [3]f32{ 0.09, 0.16, 0.16 };

// a stage is full: felt in the ground
fn tightens(self: *Plumb, scene: Scene, stage: u2) void {
    self.shines = 8;
    scene.juice.shake = @max(scene.juice.shake, 2 * @as(u8, stage) + 1);
    scene.sounds.insert(.boulder_hoop_clang);
}

// their weight is back, sideways: each its own way out, into whoever stands there
fn flings(self: *Plumb, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const below = self.down(player);
    const from = fixed.from_floats(below.at);
    const stage: u16 = @max(1, fight_form_alien_plumb.stage_of(player.niche.held_ticks, gain));
    const more = harm.stage_more * (stage - 1);
    self.sounds_off(scene, below, .clang3);
    self.squash = 1.3;
    scene.juice.shake = @max(scene.juice.shake, 6 + 2 * @as(u8, @intCast(stage)));
    fight_hit.hit_objects_near(scene, from, flung_near, .heavy);
    const count = self.foes.all.count();
    var nth: usize = 0;
    var each = self.foes.all.iterator(.{});
    while (each.next()) |i| : (nth += 1) {
        const own: Status.Carrier = .mob(i);
        const high = scene.statuses.lift.height(own);
        self.foes.leaves(i);
        if (!scene.mobs.alive(i)) continue;
        scene.statuses.lift.clear(own);
        _ = fight_hit.hit_mob(scene, i, .heavy, harm.flung[gain] + more, 4, from, null);
        if (!scene.mobs.alive(i)) {
            self.dies(scene, i);
            continue;
        }
        const ray = ray_of(nth, count, player);
        const to = from + fixed.from_floats(ray);
        const way = to - scene.mobs.feet(i);
        self.tosses.fling(context, @intCast(i), .{
            .way = fixed.unit_or(way, .{ fixed.one, 0 }),
            .px = fixed.float_of(fixed.len(way)),
            .from = high,
            .up = 5,
            .ticks = flies_for,
            .lies = 36,
            .harm = harm.into[gain] + more,
            .turns = null,
        });
    }
}
const flung_near = 24 * fixed.one;
const flies_for = 20;

// as the picked scene flings them: the first straight on, the rest all round; px from the stone
fn ray_of(nth: usize, count: usize, player: *const Player) [2]f32 {
    const rays = [_][2]f32{ .{ 62, 0 }, .{ -18, 34 }, .{ -14, -34 }, .{ 38, 24 }, .{ 30, -28 } };
    // two go to both sides
    const own = if (count == 2 and nth == 1) 2 else nth;
    const ray = if (own < rays.len) rays[own] else .{
        56 * Foes.cos(2.4 * float(own)),
        36 * Foes.sin(2.4 * float(own)),
    };
    return switch (player.dir) {
        .right => ray,
        .left => .{ -ray[0], ray[1] },
        .down => .{ 1.5 * ray[1], 0.8 * ray[0] },
        .up => .{ 1.5 * ray[1], -0.8 * ray[0] },
    };
}

// once a tick, whatever he does
fn ages(self: *Plumb, scene: Scene) void {
    for (&self.struck) |*left| left.* -|= 1;
    self.falls(scene);
    self.pulls += ((if (self.foes.all.count() > 0) @as(f32, 1) else 0) - self.pulls) * 0.08;
    self.squash += (1 - self.squash) * 0.16;
    if (@abs(self.squash - 1) < 0.01) self.squash = 1;
    self.shines -|= 1;
    var under_way: u8 = 0;
    for (&self.steals) |*steal| {
        if (!steal.live) continue;
        steal.age += 1;
        if (steal.age == sliver_at) {
            self.shines = 6;
            self.squash = 1.18;
        }
        under_way += @intFromBool(steal.age < sliver_at);
        steal.live = steal.age < 2 * plumb_pen.steal_frames;
    }
    var weights: u8 = 0;
    for (0..scene.mobs.n) |i| weights += scene.statuses.lift.count(.mob(i));
    self.slivers = @min(plumb_pen.most_slivers[scene.player.gain], weights -| under_way);
    for (&self.drawn_up) |*drawn| {
        if (!drawn.live) continue;
        drawn.age += 1;
        drawn.live = drawn.age < Drawn.life;
    }
}

fn falls(self: *Plumb, scene: Scene) void {
    const below = self.down(scene.player);
    var each = self.foes.all.iterator(.{});
    while (each.next()) |i| {
        const mode = self.foes.mode[i];
        if (mode != .falls and mode != .sticks) continue;
        if (!self.is_held(scene, i)) continue;
        if (self.foes.falls(scene, i, below)) self.meets(scene, i, below);
    }
}

// the land under it feels that it is there
fn lives(self: *Plumb, scene: Scene) void {
    const gain = scene.player.gain;
    const beat = switch (gain) {
        0 => scene.tick % 26,
        1 => scene.tick % 10,
        else => scene.tick % 22,
    };
    if (beat != 0 or scene.player.mode == .roll) return;
    const below = self.down(scene.player);
    const wide = ([_]f32{ 4, 15, 19 })[gain];
    const roll = scene.parts.rand();
    self.drawn_up[self.next_drawn] = .{
        .live = true,
        .kind = switch (gain) {
            0 => .dust,
            1 => if (roll % 3 == 0) .grit else .blade,
            else => if (roll % 2 == 0) .pebble else .clod,
        },
        .from = .{
            below.at[0] + scene.parts.range(-wide, wide),
            below.at[1] + scene.parts.range(-3, 5),
        },
        .seed = @truncate(roll >> 8),
    };
    self.next_drawn = (self.next_drawn + 1) % most_drawn;
}

fn float(whole: anytype) f32 {
    return @floatFromInt(whole);
}

test {
    _ = Stone;
    _ = Foes;
    _ = @import("test_plumb.zig");
}
