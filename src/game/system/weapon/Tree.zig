//! the werewolf's tree in the run: earth in its roots, planted it falls, slings lumps, roots hold

const Tree = @This();

// it was in his mouth since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
traces: Traces = .{},
lifts: Lifts = .{},
stood: Stood = .{},
lumps: [lumps_most]Lump = @splat(.{}),
next_lump: u8 = 0,
crows: [Crow.count]Crow = @splat(.{}),
/// ticks the roots hold mob i yet, then they crush it
rooted: [entity_mob.max]u8 = @splat(0),
// the lumps or stages a tick ago
count: u2 = 0,

const std = @import("std");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf_tree = @import("../../fight/form/wolf/tree.zig");
const WolfStand = @import("../../fight/form/wolf/Stand.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const Lifts = @import("Lifts.zig");
const weapon_marks = @import("marks.zig");
const tree_din = @import("Tree/din.zig");
pub const Stood = @import("Tree/Stood.zig");
const Lump = @import("Tree/Lump.zig");
const Crow = @import("Tree/Crow.zig");

const Traces = weapon_marks.Of(.treefx, 32);
const Fx = wolf_pack.Of(.treefx);
const lumps_most = 24;

/// px before his feet it is planted, and round its foot he is at it: across, down
const planted_ahead = 15;
const at_foot = [2]i32{ 24, 13 };
/// px round the planted foot foes are thrown aside, more a lump, and what each level's harm is
const thrust_round = 18;
const thrust_more = 3;
/// ticks the roots hold who stands past the crown before they crush it, and how far past
const roots_hold = 36;
const roots_reach = 40;
/// px a lump flies by the lumps there were, its ticks
const flies_px = 30;
const flies_more = 16;
/// px round where a lump comes down
const lump_round = 13;
/// subpixels a tick the ball pushes a small foe and a big one on, and how far it is from the
/// end of its blow
const push_small = fixed.sub(2.4);
const push_big = fixed.sub(0.6);
const ball_px = 8;
/// px a tick a root pulls who tears at it back
const roots_pull = fixed.one;

/// it falls apart: who still sat in it goes up out of it
pub fn breaks(self: *Tree, player: *const Player) void {
    if (player.gain != 2) return;
    const from = if (self.stood.state != .none) self.stood.at else player.feet_middle();
    const at = fixed.to_float(from);
    for (&self.crows, [_]f32{ -22, 14, -6 }, 0..) |*crow, px, nth| {
        if (crow.up == 0) crow.scare(nth, .{ at[0] + px, at[1], 26 });
    }
}

pub fn reset(self: *Tree, context: Context) void {
    if (self.awake) fresh.put(self);
    const how = &context.scene.player.beast.how;
    how.tree = .held;
    if (context.held == .tree) how.count = 0;
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Tree, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .tree or player.mode != .attack) return box;
    const blow = fight_form_wolf_tree.blow_at(
        player.move,
        player.beast.how.count,
        player.mode_ticks,
        player.gain,
    ) orelse return null;
    const at = fixed.px(ahead_of(player, blow.ahead));
    // up and down the field is seen shorter
    const deep = @divTrunc(blow.reach * 3, 4);
    const side = blow.side;
    return switch (player.dir) {
        .right, .left => .{ at[0] - blow.reach, at[1] - side - 4, 2 * blow.reach, 2 * side },
        .down, .up => .{ at[0] - side, at[1] - deep, 2 * side, 2 * deep },
    };
}

fn ahead_of(player: *const Player, px: i32) @Vector(2, i32) {
    const far: @Vector(2, i32) = .{ px, @divTrunc(px * 3, 4) };
    return player.feet_middle() + fixed.from_px(player.dir.way() * far);
}

pub fn bite(_: *const Tree, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    return .{ .damage = base, .sound = tree_din.hit_id(player.move, player.gain) };
}

pub fn cut(self: *Tree, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    const struck = fight_form_wolf_tree.struck(player.move);
    const load: usize = if (struck) |one| one.load else 0;
    self.traces.gash(scene, i, if (load > 1) .clap2 else .clap1, false);
    if (scene.mobs.row(i).heft != .small or !scene.mobs.alive(i)) return;
    const one = struck orelse return;
    const more: f32 = @floatFromInt(load);
    const up: f32 = if (one.pound) 9 + 4 * more else 6 + 2 * more;
    self.lifts.up(i, scene.tick, up, @intCast(22 + 3 * load));
}

pub fn step(self: *Tree, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .tree;
    if (!self.awake and !his) return;
    self.awake = true;
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.act(context, span.move, @intCast(tick));
    };
    self.traces.step();
    self.fly(scene);
    self.crush(scene);
    if (self.stood.step()) self.lands(context);
    // in another hand, or another shape, it is with him again
    if (!his) {
        self.stood.state = .none;
        for (&self.crows, 0..) |*crow, nth| crow.flies_off(nth);
    }
    player.beast.how.tree = self.where(player);
    if (!his) return;
    self.counts(scene);
    self.lives(scene);
}

fn where(self: *const Tree, player: *const Player) WolfStand.Tree {
    const stood = &self.stood;
    if (stood.state == .none) return .held;
    const off = @abs(fixed.px(stood.at) - fixed.px(player.feet_middle()));
    if (off[0] > at_foot[0] or off[1] > at_foot[1]) return .away;
    return if (stood.upright()) .stands else .lies;
}

// a lump more in the roots, a stage higher in the crown is heard
fn counts(self: *Tree, scene: Scene) void {
    const player = scene.player;
    const count = player.beast.how.count;
    if (count > self.count and player.mode == .attack) {
        if (player.move == fight_form_wolf_tree.climbs) {
            tree_din.climbs(scene, count);
        } else tree_din.loads(scene, count);
    }
    self.count = count;
}

fn act(self: *Tree, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain: usize = player.gain;
    if (fight_form_wolf_tree.struck(move)) |struck| {
        const count = player.beast.how.count;
        const load: usize = struck.load;
        const ahead = tick + tree_din.swing_ahead;
        if (fight_form_wolf_tree.blow_at(move, count, ahead, gain)) |blow| {
            if (blow.at == ahead) tree_din.say(scene, "swing");
        }
        const blow = fight_form_wolf_tree.blow_at(move, count, tick, gain) orelse return;
        if (blow.at != tick) return;
        tree_din.strikes(scene, move);
        const at = ahead_of(player, if (struck.pound) blow.ahead else 2 * blow.ahead - 14);
        if (struck.pound) return self.slam(scene, at, 1 + load);
        self.traces.lie(scene, trench_of(load), at, player.dir);
        self.traces.lie(scene, trench_of(load), ahead_of(player, blow.ahead), player.dir);
        self.earth(scene, at, 3 + load);
        shake(scene, 5 + 2 * load);
        return;
    }
    switch (fight_form_wolf_tree.act_of(move) orelse return) {
        .rolls => self.rolls(context, tick),
        .rests => {},
        .swipes => {
            const blow = fight_form_wolf_tree.blow_at(move, 0, tick, gain) orelse return;
            if (blow.at == tick) tree_din.strikes(scene, move);
        },
        .takes => {
            if (tick == 0) {
                self.faces(player);
                tree_din.say(scene, "takes");
            }
            if (tick != fight_form_wolf_tree.took_at) return;
            const at = if (self.stood.state != .none and player.beast.how.tree != .away)
                self.stood.at
            else
                ahead_of(player, planted_ahead);
            self.stood.state = .none;
            self.traces.lie(scene, .dents2, at, .right);
            self.earth(scene, at, 4);
        },
        .plants => if (tick == fight_form_wolf_tree.planted_at(gain)) self.plants(context),
        .shoves => {
            if (tick == 0) self.faces(player);
            if (tick != fight_form_wolf_tree.shoved_at(gain) or !self.stood.upright()) return;
            tree_din.say(scene, "shoves");
            tree_din.say_from(scene, "falls", self.stood.level, self.stood.at);
            self.traces.leave(scene, .{ .strip = .clap1, .at = self.stood.at, .up = 14 });
            self.splinters(scene, .{ 0, 14 }, player.dir.way()[0], 3);
            self.stood.falls(.falls, player.dir, self.stood.load);
            shake(scene, 6);
        },
        .climbs => if (tick == 0) {
            self.faces(player);
            if (self.stood.upright()) self.stood.enter(.shakes);
        },
        .rides => if (tick == 0 and self.stood.upright()) {
            tree_din.say_from(scene, "falls", self.stood.level, self.stood.at);
            self.stood.falls(.ridden, player.dir, player.beast.how.count);
        },
    }
}

fn trench_of(load: usize) Fx.Move {
    return ([_]Fx.Move{ .trench0, .trench1, .trench2, .trench3 })[load];
}

// he turns to the tree unless he looks past it already
fn faces(self: *const Tree, player: *Player) void {
    if (self.stood.state == .none or player.beast.how.tree == .away) return;
    const off = fixed.px(self.stood.at) - fixed.px(player.feet_middle());
    if (@reduce(.Add, off * player.dir.way()) >= 0) return;
    player.dir = switch (player.dir) {
        .right => .left,
        .left => .right,
        .up => .down,
        .down => .up,
    };
}

// the ball goes round before him, the turf opens behind it
fn rolls(self: *Tree, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const count = player.beast.how.count;
    const blow = fight_form_wolf_tree.blow_at(
        fight_form_wolf_tree.rolls,
        count,
        tick,
        player.gain,
    ) orelse return;
    const rolled = tick - blow.at;
    if (rolled % tree_din.rolls_again == 0) tree_din.say(scene, "rolls");
    // who is still before it is pushed on
    if (rolled % fight_form_wolf_tree.roll_again == 0) scene.swing.* = .{};
    const at = ahead_of(player, 2 * blow.ahead - ball_px);
    self.pushes(context, ahead_of(player, 2 * blow.ahead));
    if (rolled % 6 == 0) self.traces.lie(scene, trench_of(count), at, player.dir);
    if (rolled % 5 == 0) self.earth(scene, at, 1);
}

// who is before the ball goes along, a big one is slower and left behind
fn pushes(self: *Tree, context: Context, to: @Vector(2, i32)) void {
    const box = self.blade(context, null) orelse return;
    const scene = context.scene;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !within(box, ground(scene, i))) continue;
        const pace: i32 = if (foe.light(scene.mobs, i)) push_small else push_big;
        foe.hold(scene, i, to + scene.mobs.middle(i) - scene.mobs.feet(i), pace);
    }
}

/// thrown up earth where wood met the ground
fn earth(_: *Tree, scene: Scene, at: @Vector(2, i32), count: usize) void {
    if (!scene.wetness.is_water(fixed.px(at))) scene.parts.burst(.clod, at, 1, count, 1.2, 1.7);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.wetness,
        at,
        0,
        std.math.pi,
        1 + count,
    );
}

// wood on the ground; `size` 1 to 4
fn slam(self: *Tree, scene: Scene, at: @Vector(2, i32), size: usize) void {
    const nth: usize = @min(size, 4) - 1;
    self.traces.lie(scene, ([_]Fx.Move{ .dents0, .dents1, .dents2, .dents3 })[nth], at, .right);
    self.traces.leave(scene, .{
        .strip = ([_]Fx.Move{ .clap0, .clap1, .clap2, .clap2 })[nth],
        .at = at,
        .up = 4,
    });
    self.earth(scene, at, 3 + 2 * nth);
    self.scares(scene);
    shake(scene, 5 + 3 * nth);
}

fn shake(scene: Scene, amount: usize) void {
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(amount)));
}

fn plants(self: *Tree, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    self.stood = .{
        .at = ahead_of(player, planted_ahead),
        .load = player.beast.how.count,
        .level = gain + 1,
        .dir = player.dir,
    };
    self.stood.enter(.shakes);
    tree_din.say(scene, "plants");
    self.slam(scene, self.stood.at, 2 + @as(usize, self.stood.load));
    const round = thrust_round + thrust_more * @as(i32, self.stood.load);
    const at = fixed.px(self.stood.at);
    const harm = fight_form_wolf_tree.fall_harm(0, gain) / 2;
    self.strike(context, .{ at[0] - round, at[1] - 13, 2 * round, 26 }, harm, 12);
}

// all foes in the box are hurt and thrown away from the tree's foot, `up` px high
fn strike(self: *Tree, context: Context, box: [4]i32, harm: u16, up: f32) void {
    const scene = context.scene;
    fight_hit.hit_objects(scene, box, .big);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !within(box, ground(scene, i))) continue;
        self.traces.gash(scene, i, .clap1, false);
        if (!fight_hit.hit_mob(scene, i, .big, harm, 3, self.stood.at, null)) continue;
        if (!scene.mobs.alive(i) or scene.mobs.row(i).heft != .small) continue;
        self.lifts.up(i, scene.tick, up, 26);
        const way = fixed.unit_or(scene.mobs.middle(i) - self.stood.at, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, way, fixed.sub(2.4), harm / 2);
    }
}

fn ground(scene: Scene, i: usize) @Vector(2, i32) {
    return fixed.px(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
}

fn within(box: [4]i32, at: @Vector(2, i32)) bool {
    return at[0] >= box[0] and at[0] < box[0] + box[2] and
        at[1] >= box[1] and at[1] < box[1] + box[3];
}

// the ground from `from` to `to` px off its foot, the way it fell
fn along(stood: *const Stood, from: i32, to: i32) [4]i32 {
    const at = fixed.px(stood.at);
    const wide = Stood.half_wide;
    // up and down the field is seen shorter
    const near = @divTrunc(from * 3, 4);
    const far = @divTrunc(to * 3, 4);
    return switch (stood.dir) {
        .right => .{ at[0] + from, at[1] - wide, to - from, 2 * wide },
        .left => .{ at[0] - to, at[1] - wide, to - from, 2 * wide },
        .down => .{ at[0] - wide, at[1] + near, 2 * wide, far - near },
        .up => .{ at[0] - wide, at[1] - far, 2 * wide, far - near },
    };
}

// it is down: all along it, then its foot slings what it held back over him
fn lands(self: *Tree, context: Context) void {
    const scene = context.scene;
    const stood = &self.stood;
    const gain: usize = stood.level - 1;
    const load: usize = stood.fell_with;
    const long = Stood.lengths[gain];
    tree_din.say_from(scene, "lands", stood.level, stood.at);
    const way = stood.dir.way();
    for ([_]i32{ 45, 95 }) |share| {
        const off = @divTrunc(long * share, 100);
        const far: @Vector(2, i32) = .{ off, @divTrunc(off * 3, 4) };
        self.slam(scene, stood.at + fixed.from_px(way * far), 2 + load);
    }
    shake(scene, 12 + 3 * load);
    self.splinters(scene, .{ long - 10, 6 }, way[0], 3 + gain);
    const harm = fight_form_wolf_tree.fall_harm(load, gain);
    const box = along(stood, 0, long);
    if (load < fight_form_wolf_tree.crushes_from) {
        self.strike(context, box, harm, 14);
    } else {
        fight_hit.hit_objects(scene, box, .big);
        for (0..scene.mobs.n) |i| {
            if (scene.mobs.alive(i) and within(box, ground(scene, i))) self.crushed(scene, i, harm);
        }
    }
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !within(box, ground(scene, i))) continue;
        if (scene.mobs.row(i).heft == .small) continue;
        const max = Status.max_for(scene.mobs.kind[i], .stun);
        _ = scene.statuses.stun(.mob(i), max, 1);
    }
    if (load == 3) {
        const past = along(stood, long, long + roots_reach);
        for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or scene.mobs.row(i).heft != .small) continue;
            if (!within(past, ground(scene, i))) continue;
            self.rooted[i] = roots_hold;
            self.traces.leave(scene, .{
                .strip = .hand,
                .at = .{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) + fixed.one },
                .up = 0,
            });
        }
    }
    if (stood.state != .ridden and load > 0) self.slings(scene, load);
    stood.load = 0;
}

fn crushed(self: *Tree, scene: Scene, i: usize, harm: u16) void {
    const small = scene.mobs.row(i).heft == .small;
    const taken = if (small) @max(harm, scene.mobs.hp[i]) else harm;
    self.traces.gash(scene, i, .clap2, false);
    _ = fight_hit.hit_mob(scene, i, .big, taken, 4, self.stood.at, null);
}

fn slings(self: *Tree, scene: Scene, load: usize) void {
    const stood = &self.stood;
    const x, const y = fixed.to_float(stood.at);
    const way = stood.dir.way();
    const count = 1 + 2 * load;
    tree_din.say_from(scene, "clods", stood.level, stood.at);
    const far: f32 = @floatFromInt(flies_px + flies_more * load);
    for (0..count) |nth| {
        const share = (@as(f32, @floatFromInt(nth)) + 0.5) / @as(f32, @floatFromInt(count));
        const off = 12 + far * share;
        const back = [2]f32{
            -@as(f32, @floatFromInt(way[0])) * off,
            -@as(f32, @floatFromInt(way[1])) * off * 0.75,
        };
        const aside = scene.parts.range(-9, 9);
        const to = if (way[0] != 0) [2]f32{ back[0], aside } else [2]f32{ aside, back[1] };
        const ticks: f32 = @floatFromInt(30 + 4 * (nth & 3));
        var lump = Lump.thrown(.{ x, y, 10 }, to, ticks);
        lump.size = @intCast(@min(2, nth & 3));
        self.throw(lump);
    }
}

fn throw(self: *Tree, lump: Lump) void {
    const slot = &self.lumps[self.next_lump];
    slot.* = lump;
    slot.level = self.stood.level;
    self.next_lump = (self.next_lump + 1) % lumps_most;
}

// torn off the trunk, `spot`: px along it and up
fn splinters(self: *Tree, scene: Scene, spot: [2]i32, side: i32, count: usize) void {
    const x, const y = fixed.to_float(self.stood.at);
    const along_x: f32 = @floatFromInt(spot[0] * side);
    for (0..count) |nth| {
        const off = [2]f32{ scene.parts.range(-26, 26), scene.parts.range(-6, 6) };
        const from = [3]f32{ x + along_x, y, @floatFromInt(spot[1]) };
        var lump = Lump.thrown(from, off, scene.parts.range(22, 34));
        lump.kind = .chip;
        lump.size = @intCast(@min(2, nth & 3));
        lump.flip = nth & 1 == 1;
        self.throw(lump);
    }
}

fn fly(self: *Tree, scene: Scene) void {
    for (&self.lumps) |*lump| {
        if (!lump.step() or lump.kind == .chip) continue;
        const at = fixed.from_floats(.{ lump.at[0], lump.at[1] });
        self.traces.lie(scene, .dents0, at, .right);
        self.traces.leave(scene, .{ .strip = .clap0, .at = at, .up = 3 });
        self.earth(scene, at, 2);
        const px = fixed.px(at);
        const box = [4]i32{ px[0] - lump_round, px[1] - 11, 2 * lump_round, 22 };
        const harm = fight_form_wolf_tree.lump_harm[@min(lump.size, 2)];
        fight_hit.hit_objects(scene, box, .flown);
        for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or !within(box, ground(scene, i))) continue;
            const from = scene.player.feet_middle();
            _ = fight_hit.hit_mob(scene, i, .flown, harm, 1, from, null);
        }
    }
}

// who the roots took stays where it is, then they shut
fn crush(self: *Tree, scene: Scene) void {
    for (&self.rooted, 0..) |*left, i| {
        if (left.* == 0) continue;
        if (!scene.mobs.alive(i)) {
            left.* = 0;
            continue;
        }
        left.* -= 1;
        foe.hold(scene, i, scene.mobs.middle(i), roots_pull);
        if (left.* == 0) self.crushed(scene, i, fight_form_wolf_tree.fall_harm(3, 2));
    }
}

/// the twig crow `nth` sits on: on the planted tree, or on the one he carries; null: it lies
fn seat(self: *const Tree, player: *const Player, nth: usize) ?[3]f32 {
    const stands = self.stood.state != .none;
    const look = if (stands) self.stood.frame().look() else player_form_wolf.shown(player).look();
    const names = if (stands) stood_crows else carried_crows;
    const feet = fixed.to_float(if (stands) self.stood.at else player.feet_middle());
    const flip = if (stands) self.stood.mirrored() else player_form_wolf.mirrored(player);
    for (look.all()) |piece| {
        if (piece.layer != names[nth]) continue;
        const x: f32 = @floatFromInt(piece.foot[0]);
        const up: f32 = @floatFromInt(piece.foot[1]);
        return .{ feet[0] + if (flip) x else -x, feet[1], -up };
    }
    return null;
}
pub const carried_crows = crow_layers(.tree);
pub const stood_crows = crow_layers(.stand);
fn crow_layers(comptime sheet: wolf_pack.Sheet) [Crow.count]u8 {
    return .{
        wolf_pack.layer_named(sheet, "crow0").?,
        wolf_pack.layer_named(sheet, "crow1").?,
        wolf_pack.layer_named(sheet, "crow2").?,
    };
}

fn scares(self: *Tree, scene: Scene) void {
    if (scene.player.gain != 2) return;
    const him = fixed.to_float(scene.player.feet_middle());
    for (&self.crows, 0..) |*crow, nth| {
        crow.scare(nth, self.seat(scene.player, nth) orelse .{ him[0], him[1], 40 });
    }
}

// the crows, and what falls off it while he just stands
fn lives(self: *Tree, scene: Scene) void {
    const player = scene.player;
    const him = fixed.to_float(player.feet_middle());
    if (player.gain == 2) for (&self.crows, 0..) |*crow, nth| {
        const twig = self.seat(player, nth);
        // it lies: they stay up
        if (twig == null and crow.up == 0) crow.scare(nth, .{ him[0], him[1], 30 });
        // the tree is new: they come to it from afar
        if (player.mode == .swap and crow.up == 1) {
            crow.at = .{ him[0] + if (nth == 1) @as(f32, 110) else -110, him[1], 100 };
        }
        if (twig == null) crow.stays = crow.up + 2;
        crow.step(nth, twig orelse .{ him[0], him[1], 45 }, him);
    };
    const stands = self.stood.state != .none;
    const at = if (stands) self.stood.at else player.feet_middle();
    const behind: f32 = if (player.dir == .left) 18 else -18;
    const side = if (stands) 0 else behind;
    const crown = at + fixed.from_floats(.{ side + scene.parts.range(-7, 7), 0 });
    const up: f32 = if (stands) 34 else 24;
    switch (player.gain) {
        0 => if (scene.tick % 52 == 10) scene.parts.burst(.leaf_orange, crown, up, 1, 0.2, 0.1),
        1 => if (scene.tick % 26 == 6) scene.parts.burst(.clod, crown, 5, 1, 0.3, 0.2),
        2 => if (scene.tick % 30 == 8) scene.parts.burst(.leaf_rust, crown, up, 1, 0.2, 0.1),
        3 => unreachable,
    }
}

test {
    _ = @import("test_tree.zig");
}
