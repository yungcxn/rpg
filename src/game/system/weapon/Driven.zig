//! Driven Through in the run: who hangs on the point, who is thrown off it, the cuts in the turf

const Driven = @This();

// it was in him since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// who hangs on it, the first one nearest to him
hung: [most_hung]?Hung = @splat(null),
/// ticks he has leaned on them
leaned: u16 = 0,
/// the stage of leaning back his fall comes from
stage: u2 = 0,
/// who the fall, or the cut that runs on from it, has met
met: Mobs.Set = .empty,
met_dummy: bool = false,
chasm: ?Chasm = null,
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
barbs: [barbs_most]Barb = @splat(.{}),
lifts: Lifts = .{},
din: DrivenDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const form_pack = @import("form_pack");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const DrivenDin = @import("Driven/Din.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const player_form_zombie = @import("../../player/form/zombie.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");

pub const Fx = zombie_pack.Tables.Of(.swordfx);
const most_hung = driven.takes_along[zombie_pack.levels - 1];
pub const marks_most = 10;
pub const barbs_most = driven.steps_most[zombie_pack.levels - 1];

const Hung = struct { mob: u8, strays: u8 = 0 };

/// a cut in the turf, or where it met a foe
pub const Mark = struct {
    move: Fx.Move = .wound,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    /// px in the world, y down the ground; a wound is `up` px over it
    at: [2]i16 = .{ 0, 0 },
    up: u8 = 0,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: nothing of it is left
    pub fn frame(self: *const Mark) ?*const zombie_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, self.facing)) return null;
        const strip = Fx.strip(self.move, self.level, self.facing);
        return &zombie_pack.Tables.frames[
            strip.first + zombie_pack.Tables.frame_at(strip, self.age)
        ];
    }
};

/// a barb the ground broke off the point: px, y down the ground, and off it
const Barb = struct {
    at: [3]f32 = .{ 0, 0, 0 },
    way: [3]f32 = .{ 0, 0, 0 },
    level: u2 = 1,
    age: u16 = gone,

    const gone = 90;
    const weighs = 0.07;
    const turns_every = 5;

    pub fn shown(self: *const Barb) bool {
        const fades = 16;
        return self.age < gone - fades or self.age < gone and self.age % 4 < 2;
    }

    /// quarter turns it has made, lying it stays as it fell
    pub fn quarter(self: *const Barb) u8 {
        return @intCast(@min(self.age, 60) / turns_every % 4);
    }

    fn step(self: *Barb) void {
        if (self.age >= gone) return;
        self.age += 1;
        if (self.at[2] <= 0 and self.way[2] <= 0) return;
        for (&self.at, self.way) |*axis, way| axis.* += way;
        self.way[2] -= weighs;
        self.at[2] = @max(0, self.at[2]);
    }
};

/// the last level's cut runs on from him over the ground
const Chasm = struct {
    from: @Vector(2, i32),
    dir: SheetStrip.Dir,
    got: i32,
    far: i32,
    damage: u16,
};

pub fn reset(self: *Driven, context: Context) void {
    if (self.awake) fresh.put(self);
    if (context.held != .driven) return;
    const zombie = &context.scene.player.zombie;
    zombie.steps = 0;
    zombie.pushes = false;
}

/// what the drawn blade touches, on its own ticks
pub fn blade(_: *Driven, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .driven or player.mode != .attack) return box;
    if (!driven.strikes(player.move, player.mode_ticks, player.gain)) return null;
    return reaches(player, driven.reach(player.gain, player.zombie.out));
}

fn reaches(player: *const Player, far: i32) [4]i32 {
    return driven.box_of(fixed.px(player.feet_middle()), player.dir, far);
}

/// the blow's own sound
pub fn bite(self: *const Driven, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const sound = self.din.hit_id(context.scene);
    return .{ .damage = base, .sound = sound, .quiet = sound == null };
}

/// over what each foe put for the same sound
pub fn landed(self: *Driven, context: Context, _: [4]i32) void {
    self.din.met(context.scene);
}

pub fn cut(self: *Driven, context: Context, blow: Blow) void {
    const scene = context.scene;
    if (blow.went_in) self.din.cuts(scene);
    const act = driven.act_of(scene.player.move) orelse return;
    const big = act == .heaves or act == .hauls;
    self.wounds(scene, blow.mob, if (big) .woundbig else .wound);
    if (!blow.went_in or !scene.mobs.alive(blow.mob) or !foe.light(scene.mobs, blow.mob)) return;
    // the rip goes up through it
    const rips = act == .second and scene.player.gain > 0;
    if (rips) self.lifts.up(blow.mob, @truncate(scene.tick), 14, 26);
    if (act == .hauls) self.lifts.up(blow.mob, @truncate(scene.tick), 10, 24);
}

pub fn step(self: *Driven, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .driven;
    if (!self.awake and !his) return;
    self.awake = true;
    for (&self.marks) |*mark| mark.age +|= 1;
    for (&self.barbs) |*barb| barb.step();
    if (his) breathes(scene);
    const news = self.beat.step(player, his);
    if (news.ended) |ended| if (ended == driven.leans and !runs(player, driven.shrugs)) {
        self.lets_go(player);
    };
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        self.din.moves(scene, span.move, @intCast(tick));
    };
    self.din.step(scene, his);
    self.opens_on(scene);
}

fn runs(player: *const Player, move: combat.Move) bool {
    return player.mode == .attack and player.move == move;
}

fn acts(self: *Driven, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const act = driven.act_of(move) orelse return;
    if (tick == 0) self.met = .empty;
    if (tick == 0) self.met_dummy = false;
    switch (act) {
        .thrusts, .second => {},
        .heaves => if (tick == player.spec().windup) {
            const far = driven.reach(gain, player.zombie.out);
            self.scars(scene, 14, 0, far);
            thuds(scene, 4);
        },
        .leans => self.leans_on(scene, tick),
        .shrugs => {
            player.zombie.pushes = false;
            if (tick == driven.throws_at) self.shrugs_off(context);
        },
        // one step longer after
        .hauls => {
            if (tick == driven.hauls_at) hauls_out(scene);
            if (tick == driven.hauled_till(gain)) player.zombie.drive();
        },
        .props => self.props_back(scene, tick),
        .falls => self.falls(scene, tick),
    }
}

fn lets_go(self: *Driven, player: *Player) void {
    self.hung = @splat(null);
    self.leaned = 0;
    player.zombie.pushes = false;
}

// light held: what hangs on the point goes with him, the next one too; a big one goes back
fn leans_on(self: *Driven, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    if (tick == 0) self.lets_go(player);
    self.leaned +|= 1;
    const far = driven.reach(gain, player.zombie.out);
    const hits = self.leaned % driven.drags_every == 0;
    self.keeps_hung(scene, far, hits);
    self.takes_more(scene, far);
    player.zombie.pushes = false;
    fight_hit.hit_objects(scene, reaches(player, far), .graze);
    var seen: Mobs.Set = .empty;
    var ahead = scene.mobs.meet(reaches(player, far), .body, &seen);
    while (ahead.next()) |i| {
        if (foe.light(scene.mobs, i)) continue;
        player.zombie.pushes = true;
        scene.mobs.move(i, player.dir.way() * splat(pushes_by), scene.solid);
        if (!hits) continue;
        const from = player.feet_middle();
        _ = fight_hit.hit_mob(scene, i, .graze, driven.drags_harm, 0, from, null);
        self.wounds(scene, i, .wound);
    }
    // each blow it gives him sinks him deeper in it
    if (player.zombie.pushes and player.zombie.since_struck == 1) player.zombie.drive();
}
const pushes_by = fixed.sub(0.3);

fn splat(value: i32) @Vector(2, i32) {
    return @splat(value);
}

fn keeps_hung(self: *Driven, scene: Scene, far: i32, hits: bool) void {
    const player = scene.player;
    for (&self.hung, 0..) |*place, nth| {
        const hung = if (place.*) |*hung| hung else continue;
        const i: usize = hung.mob;
        const to = hangs_at(scene, i, far, driven.apart * @as(i32, @intCast(nth)));
        const pace = fixed.sub(2);
        if (!foe.keeps(scene, i, to, pace, &hung.strays, foe.strays_most)) {
            place.* = null;
            continue;
        }
        if (!hits) continue;
        const from = player.feet_middle();
        _ = fight_hit.hit_mob(scene, i, .graze, driven.drags_harm, 0, from, null);
    }
}

// where the middle of mob i is as it hangs on the point, `behind` px of others before it: seen
// from the front and behind the blade goes past him to one side, and is seen shorter
fn hangs_at(scene: Scene, i: usize, far: i32, behind: i32) @Vector(2, i32) {
    const player = scene.player;
    const feet = player.feet_middle();
    const way = player.dir.way();
    if (way[0] != 0) {
        const stands = feet + way * splat((far - 1 + behind) * fixed.one);
        return stands + scene.mobs.middle(i) - scene.mobs.feet(i);
    }
    const now = player_form_zombie.shown(player);
    const point = player_form_zombie.blade(player, now, scene.tick).point();
    const over: f32 = @floatFromInt((3 + behind) * way[1]);
    const across: f32 = @floatCast(point[0]);
    const down: f32 = @floatCast(point[1]);
    return feet + fixed.from_floats(.{ across * 0.6, down + over });
}

fn takes_more(self: *Driven, scene: Scene, far: i32) void {
    const player = scene.player;
    var on_it: Mobs.Set = .empty;
    var count: u8 = 0;
    for (self.hung) |place| if (place) |hung| {
        on_it.set(hung.mob);
        count += 1;
    };
    const most = driven.takes_along[player.gain];
    if (count >= most) return;
    const row = driven.apart * @as(i32, count);
    var ahead = scene.mobs.meet(reaches(player, far + row), .body, &on_it);
    while (ahead.next()) |i| {
        if (!foe.light(scene.mobs, i) or foe.slips(scene.mobs, i)) continue;
        if (!foe.takes(scene, i)) continue;
        const free = for (self.hung[0..most]) |*place| {
            if (place.* == null) break place;
        } else return;
        free.* = .{ .mob = @intCast(i) };
        self.wounds(scene, i, .wound);
        const from = player.feet_middle();
        _ = fight_hit.hit_mob(scene, i, .light, driven.drags_harm, 0, from, null);
        self.din.hangs(scene);
        return;
    }
}

// he heaves them off: thrown on ahead, one a little less than the one before
fn shrugs_off(self: *Driven, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const spec = player.spec();
    const from = player.feet_middle();
    for (self.hung, 0..) |place, nth| {
        const i = (place orelse continue).mob;
        if (!scene.mobs.alive(i)) continue;
        self.wounds(scene, i, .woundbig);
        const went_in = fight_hit.hit_mob(
            scene,
            i,
            .heavy,
            spec.damage,
            spec.poise,
            from,
            null,
        );
        if (!went_in or !scene.mobs.alive(i)) continue;
        const way = player.dir.way() * splat(fixed.one);
        const speed = fixed.sub(3) - @as(i32, @intCast(nth)) * fixed.sub(0.4);
        context.knocks.hurl(scene, i, way, speed, Knocks.slam_harm(spec.damage));
        self.lifts.up(i, @truncate(scene.tick), 16, 28);
    }
    self.lets_go(player);
}

fn hauls_out(scene: Scene) void {
    const player = scene.player;
    const far = driven.reach(player.gain, player.zombie.out);
    const at = player.feet_middle() + player.dir.way() * splat(far * fixed.one);
    scene.parts.burst(.gloom, at, 7, 4 + 2 * @as(usize, player.gain), 1.2, 0.6);
    scene.juice.shake = @max(scene.juice.shake, 3 + @as(u8, player.gain));
}

fn props_back(self: *Driven, scene: Scene, tick: u32) void {
    const player = scene.player;
    const reached = driven.stage_of(tick, player.gain);
    if (tick == 0) self.stage = 0;
    if (reached == self.stage) return;
    self.stage = reached;
    // the hilt's end takes his weight
    const back = player.feet_middle() - player.dir.way() * splat(fixed.from_px(.{ 12, 0 })[0]);
    scene.parts.burst(.dust, back, 1, 3, 0.5, 0.3);
    scene.parts.burst(.glint, player.feet_middle(), 24, 2 * @as(usize, reached), 1, 1.2);
    player.zombie.gleams = driven.gleams;
}

fn falls(self: *Driven, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    const zombie = &player.zombie;
    if (tick == driven.falls_at) {
        const barbs = zombie.steps -| 1;
        const damage = driven.fall_damage(gain, self.stage, barbs);
        const far = driven.reach(gain, zombie.out) + driven.cut_past;
        self.strikes(scene, reaches(player, far), damage);
        self.scars(scene, 6, 0, far);
        if (gain == 1) for ([_]i32{ -4, 4 }) |aside| self.scars(scene, 14, aside, far - 12);
        if (gain == 2) {
            self.chasm = .{
                .from = player.feet_middle(),
                .dir = player.dir,
                .got = far,
                .far = far + driven.chasm_past,
                .damage = damage,
            };
            const long = far + driven.chasm_past > 75;
            self.leaves(scene, if (long) .chasm2 else .chasm1, 6, 2);
        }
        self.breaks(scene, barbs);
        thuds(scene, 6 + 2 * @as(u8, gain));
    }
    if (tick == driven.spent_at) {
        zombie.spent();
        thuds(scene, 5);
    }
}

// whoever stands where it came down
fn strikes(self: *Driven, scene: Scene, box: [4]i32, damage: u16) void {
    const player = scene.player;
    const from = player.feet_middle();
    if (!self.met_dummy and fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        self.met_dummy = true;
        fight_hit.hit_dummy(scene, if (player.dir == .left) -1 else 1, damage, .heavy);
    }
    fight_hit.hit_objects(scene, box, .big);
    var met = scene.mobs.meet(box, .body, &self.met);
    while (met.next()) |i| {
        const poise = scene.mobs.row(i).poise;
        self.wounds(scene, i, .woundbig);
        const went_in = fight_hit.hit_mob(scene, i, .big, damage, poise, from, null);
        if (!went_in or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        self.lifts.up(i, @truncate(scene.tick), 12, 26);
    }
}

// the last level's ground breaks open ahead of the fall, whoever stands there is struck in turn
fn opens_on(self: *Driven, scene: Scene) void {
    const on = if (self.chasm) |*on| on else return;
    on.got = @min(on.got + driven.chasm_speed, on.far);
    const box = driven.box_of(fixed.px(on.from), on.dir, on.got);
    self.strikes(scene, box, on.damage);
    const at = on.from + on.dir.way() * splat(on.got * fixed.one);
    scene.parts.burst(.clod, at, 1, 2, 1, 1.4);
    scene.parts.burst(.glint, at, 2, 1, 0.6, 1);
    if (on.got == on.far) self.chasm = null;
}

// the barbs that were set on the point fly up, one for each
fn breaks(self: *Driven, scene: Scene, count: u8) void {
    const player = scene.player;
    const point = driven.reach(player.gain, player.zombie.out);
    const feet = fixed.to_float(player.feet_middle());
    const way: [2]f32 = @as(@Vector(2, f32), @floatFromInt(player.dir.way()));
    for (&self.barbs, 0..) |*barb, nth| {
        if (nth >= count) break;
        const back: f32 = @floatFromInt(point - 5 * @as(i32, @intCast(nth)));
        const speed = scene.parts.range(0.25, 0.5);
        const aside: f32 = if (nth % 2 == 0) -0.15 else 0.15;
        barb.* = .{
            .at = .{ feet[0] + way[0] * back, feet[1] + way[1] * back, 3 },
            .way = .{
                way[0] * speed + way[1] * aside,
                way[1] * speed + way[0] * aside,
                1.1 + 0.15 * @as(f32, @floatFromInt(nth)),
            },
            .level = player.gain + 1,
            .age = 0,
        };
    }
}

fn thuds(scene: Scene, shake: u8) void {
    const player = scene.player;
    const ahead = player.feet_middle() + player.dir.way() * splat(fixed.from_px(.{ 12, 0 })[0]);
    scene.parts.burst(.dust, ahead, 1, 5, 0.8, 0.4);
    scene.juice.shake = @max(scene.juice.shake, shake);
}

// a cut `far` px long from `ahead` of his feet, `aside` px down the picture
fn scars(self: *Driven, scene: Scene, ahead: i32, aside: i32, far: i32) void {
    const longs = [_]Fx.Move{ .scar1, .scar2, .scar3 };
    const shortest = [zombie_pack.levels][2]i32{ .{ 22, 30 }, .{ 31, 41 }, .{ 37, 48 } };
    const steps = shortest[scene.player.gain];
    const nth = @as(usize, @intFromBool(far > steps[0])) + @intFromBool(far > steps[1]);
    self.leaves(scene, longs[nth], ahead, aside);
}

fn leaves(self: *Driven, scene: Scene, move: Fx.Move, ahead: i32, aside: i32) void {
    const player = scene.player;
    const way = player.dir.way();
    const at = fixed.px(player.feet_middle()) + way * splat(ahead) +
        if (way[0] == 0) @Vector(2, i32){ aside, 0 } else @Vector(2, i32){ 0, aside + 1 };
    // wood does not tear, water closes
    const surface = game_overworld.grids.surface[game_overworld.tile_index(at)];
    if (surface == .wood or scene.wetness.is_water(at)) return;
    self.lay(player, move, at, 0);
}

fn wounds(self: *Driven, scene: Scene, i: usize, move: Fx.Move) void {
    const foot = fixed.px(.{ scene.mobs.feet(i)[0], scene.mobs.foot_y(i) });
    const middle = fixed.px(scene.mobs.middle(i));
    const back = scene.player.dir.way() * splat(3);
    const up: u8 = @intCast(std.math.clamp(foot[1] - middle[1], 0, 60));
    self.lay(scene.player, move, .{ middle[0] - back[0], foot[1] - back[1] }, up);
}

fn lay(self: *Driven, player: *const Player, move: Fx.Move, at: @Vector(2, i32), up: u8) void {
    self.marks[self.next_mark] = .{
        .move = move,
        .level = player.gain + 1,
        .facing = switch (player.dir) {
            .down => .down,
            .up => .up,
            .right, .left => .right,
        },
        .flip = player.dir == .left,
        .at = .{ @intCast(at[0]), @intCast(at[1]) },
        .up = up,
        .age = 0,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

// what it does by itself: rust off the first, wine out of the second's groove, the black of him
// off the third; more of it the further it is out
fn breathes(scene: Scene) void {
    const player = scene.player;
    // his last blow may have been with another weapon
    const gain: usize = player_form_zombie.sword_level(player) - 1;
    const is_out = player.zombie.out > 0.5;
    const is_due = switch (gain) {
        inline 0...zombie_pack.levels - 1 => |own| if (is_out)
            scene.tick % breaths[own].out == 0
        else
            scene.tick % breaths[own].in == 0,
        else => unreachable,
    };
    if (!is_due) return;
    const reach: f32 = @floatFromInt(driven.reach(gain, player.zombie.out));
    const along = if (is_out) scene.parts.range(4, reach) else -scene.parts.range(7, 13);
    const way: [2]f32 = @as(@Vector(2, f32), @floatFromInt(player.dir.way()));
    const at = player.feet_middle() + fixed.from_floats(.{ way[0] * along, way[1] * along + 1 });
    scene.parts.emit(breaths[gain].kind, at, if (is_out) 7 else 11, .{ 0, 0, 0 });
}
const Breath = struct { kind: particle_kind.Id, out: u16, in: u16 };
const breaths = [zombie_pack.levels]Breath{
    .{ .kind = .rust_flake, .out = 18, .in = 44 },
    .{ .kind = .groove_drip, .out = 16, .in = 40 },
    .{ .kind = .gloom, .out = 8, .in = 18 },
};

test {
    _ = @import("test_driven.zig");
    _ = @import("test_driven_heard.zig");
}
