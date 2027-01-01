//! Between Us in the run: who the door pushes, falls on and throws, what it leaves on the ground

const Door = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// ticks he has pushed
pushed: u16 = 0,
/// the stage of bracing his leap comes from
stage: u2 = 0,
/// who this fall of it has met
met: Mobs.Set = .empty,
met_dummy: bool = false,
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
lifts: Lifts = .{},
din: DoorDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const form_pack = @import("form_pack");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const DoorDin = @import("Door/Din.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const combat = @import("../../fight/combat.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const fight_form_zombie_door = @import("../../fight/form/zombie/door.zig");
const zombie_door_places = @import("../../art/form/zombie/door_places.zig");
const door_dents = @import("../../art/form/zombie/door_dents.zig");
const player_form_zombie_door = @import("../../player/form/zombie/door.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const burn = @import("../fight/burn.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");

pub const Fx = zombie_pack.Tables.Of(.doorfx);
pub const marks_most = 12;

/// where it lay or was dragged: pressed grass, rot that slows, fire that burns
pub const Mark = struct {
    move: Fx.Move = .pressed1,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    /// px in the world, y down the ground
    at: [2]i16 = .{ 0, 0 },
    /// px it reaches to the side and up and down the picture
    wide: u8 = 0,
    deep: u8 = 0,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);
    /// ticks from one touch of it to the next
    const bites_every = 45;

    pub fn strip(self: *const Mark) form_pack.Strip {
        return Fx.strip(self.move, self.level, self.facing);
    }

    /// null: nothing of it is left
    pub fn at_frame(self: *const Mark) ?u8 {
        if (self.age >= Fx.ticks(self.move, self.level, self.facing)) return null;
        return zombie_pack.Tables.frame_at(self.strip(), self.age);
    }

    fn holds(self: *const Mark, feet: @Vector(2, i32)) bool {
        const off = feet - @Vector(2, i32){ self.at[0], self.at[1] };
        return @abs(off[0]) <= self.wide and @abs(off[1]) <= self.deep;
    }
};

pub fn reset(self: *Door, context: Context) void {
    if (self.awake) fresh.put(self);
    context.scene.player.zombie.door = .{};
}

/// the fist out of the gap, and what he shoves off the door, on their own ticks
pub fn blade(_: *Door, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .door or player.mode != .attack) return box;
    if (!fight_form_zombie_door.strikes(player.move, player.mode_ticks)) return null;
    const far = if (player.move == fight_form_zombie_door.shoves)
        fight_form_zombie_door.shove_reach(gain_of(player))
    else
        fight_form_zombie_door.punch_reach(gain_of(player));
    return driven.box_of(fixed.px(player.feet_middle()), player.dir, far);
}

/// the blow's own sound
pub fn bite(self: *const Door, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    return .{ .damage = base, .sound = self.din.hit_id(context.scene) };
}

/// over what each foe put for the same sound
pub fn landed(self: *Door, context: Context, _: [4]i32) void {
    self.din.met(context.scene);
}

/// the second level's breath makes them slow, the last one's fist is alight
pub fn cut(self: *Door, context: Context, blow: Blow) void {
    const scene = context.scene;
    if (blow.went_in) self.din.cuts(scene);
    if (!blow.went_in or !scene.mobs.alive(blow.mob)) return;
    self.sickens(scene, blow.mob, 1);
    if (scene.player.move == fight_form_zombie_door.shoves and foe.light(scene.mobs, blow.mob)) {
        self.lifts.up(blow.mob, @truncate(scene.tick), 10, 24);
    }
}

fn sickens(_: *const Door, scene: Scene, i: usize, stacks: u3) void {
    switch (gain_of(scene.player)) {
        0 => {},
        1 => slow(scene, i),
        else => burn.ignite(scene, i, stacks),
    }
}

fn slow(scene: Scene, i: usize) void {
    const kind = scene.mobs.kind[i];
    const most = Status.max_for(kind, .slow);
    if (most == 0) return;
    const ticks = Status.lasts(kind, .slow, Status.rules.get(.slow).ticks);
    scene.statuses.add(.mob(i), .slow, ticks, most);
}

pub fn step(self: *Door, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .door;
    if (!self.awake and !his) return;
    self.awake = true;
    for (&self.marks) |*mark| self.ages(scene, mark);
    if (his) {
        if (is_threatened(scene)) player.zombie.door.threatened = true;
        const door = &player.zombie.door;
        // mobs strike after the weapons' turn: the blow is a tick old here
        if (door.deep > 0 and door.since_blow == 1) {
            chips(scene, door.dents -| 1, door.deep);
            self.din.struck(scene, door.deep > 1);
        }
        if (player_form_zombie_door.shields(player)) keeps_off(scene);
        breathes(scene);
    }
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        self.din.moves(scene, span.move, @intCast(tick));
    };
    if (his) self.din.step(scene);
}

fn is_threatened(scene: Scene) bool {
    const feet = scene.player.feet_middle();
    for (0..scene.mobs.n) |i| {
        const mobs = scene.mobs;
        if (!mobs.alive(i) or mobs.asleep(i) or mobs.state[i] == .patrol) continue;
        if (fixed.within(mobs.feet(i), feet, fight_form_zombie_door.near * fixed.one)) return true;
    }
    return false;
}

// nobody comes past it from the front: who stands in it goes back, a big one slower
fn keeps_off(scene: Scene) void {
    const player = scene.player;
    const box = stands_in(player);
    const way = player.dir.way();
    var seen: Mobs.Set = .empty;
    var ahead = scene.mobs.meet(box, .base, &seen);
    while (ahead.next()) |i| {
        const small = foe.light(scene.mobs, i);
        if (scene.mobs.aloft(i) or small and foe.slips(scene.mobs, i)) continue;
        const pace = if (small) fixed.sub(1.6) else fixed.sub(0.5);
        scene.mobs.move(i, way * splat(pace), scene.solid);
    }
}

fn stands_in(player: *const Player) [4]i32 {
    const at = fixed.px(player.feet_middle());
    const far = fight_form_zombie_door.gap(gain_of(player)) + 4;
    const near = 8;
    return switch (player.dir) {
        .right => .{ at[0] + near, at[1] - 7, far - near, 14 },
        .left => .{ at[0] - far, at[1] - 7, far - near, 14 },
        .down => .{ at[0] - 8, at[1] + near - 3, 16, far - near },
        .up => .{ at[0] - 8, at[1] - far + 3, 16, far - near },
    };
}

// the door's level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_door.level_of(player) - 1;
}

fn splat(value: i32) @Vector(2, i32) {
    return @splat(value);
}

fn acts(self: *Door, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const act = fight_form_zombie_door.act_of(move) orelse return;
    if (tick == 0) {
        self.met = .empty;
        self.met_dummy = false;
    }
    switch (act) {
        .punches => if (tick == fight_form_zombie_door.punch_at) self.breath_out(scene),
        .pushes => self.pushes_on(scene, tick),
        .shoves => if (tick == fight_form_zombie_door.shove_at) thuds(scene, 3, 6),
        .drops => if (tick == fight_form_zombie_door.drop_at) self.falls_on(context, 0),
        .braces => self.braces(scene, tick),
        .leaps => if (tick == fight_form_zombie_door.leap_at) self.falls_on(context, leapt),
        .topples => if (tick == fight_form_zombie_door.topple_at) {
            thuds(scene, 7, 10);
        },
    }
}
/// px he has gone by the time it is on the ground under him
const leapt = 22;

fn breath_out(_: *const Door, scene: Scene) void {
    const player = scene.player;
    const at = player.feet_middle() + player.dir.way() * splat(17 * fixed.one);
    switch (gain_of(player)) {
        0 => scene.parts.burst(.dust, at, 8, 4, 0.7, 0.3),
        1 => scene.parts.burst(.gloom, at, 9, 9, 0.9, 0.5),
        else => scene.parts.burst(.ember_flake, at, 9, 9, 1.3, 1),
    }
}

// light held: who stands before the door goes with it, and who stands behind that one
fn pushes_on(self: *Door, scene: Scene, tick: u32) void {
    const player = scene.player;
    if (tick == 0) self.pushed = 0;
    self.pushed +|= 1;
    const gain = gain_of(player);
    const hits = self.pushed % fight_form_zombie_door.drags_every == 0;
    const from = player.feet_middle();
    const far = fight_form_zombie_door.shove_reach(gain);
    const box = driven.box_of(fixed.px(from), player.dir, far);
    fight_hit.hit_objects(scene, box, .graze);
    var seen: Mobs.Set = .empty;
    var ahead = scene.mobs.meet(box, .body, &seen);
    player.zombie.pushes = false;
    while (ahead.next()) |i| {
        if (scene.mobs.aloft(i)) continue;
        if (foe.light(scene.mobs, i)) {
            const behind = far * fixed.one;
            const to = from + player.dir.way() * splat(behind);
            const lifted = scene.mobs.middle(i) - scene.mobs.feet(i);
            foe.hold(scene, i, to + lifted, fixed.sub(1.4));
        } else {
            player.zombie.pushes = true;
            scene.mobs.move(i, player.dir.way() * splat(fixed.sub(0.5)), scene.solid);
        }
        if (!hits) continue;
        const harm = fight_form_zombie_door.drags_harm;
        _ = fight_hit.hit_mob(scene, i, .graze, harm, 0, from, null);
        if (scene.mobs.alive(i)) self.sickens(scene, i, 1);
    }
    const drags = 12;
    if (self.pushed % drags != 0) return;
    const at = from + player.dir.way() * splat((fight_form_zombie_door.gap(gain) - 4) * fixed.one);
    scene.parts.burst(.clod, at, 1, 2, 0.6, 0.5);
    if (gain == 0 or self.pushed % (2 * drags) != 0) return;
    // never one like the next in a row
    const salt = 0xd0;
    const roll = Rng.hash(@truncate(scene.tick), salt);
    const aside = fixed.from_px(.{ @intCast(roll % 9), @intCast(roll / 9 % 7) });
    self.leaves(scene, 0, at + aside - fixed.from_px(.{ 4, 3 }));
}

fn braces(self: *Door, scene: Scene, tick: u32) void {
    const player = scene.player;
    const reached = fight_form_zombie_door.stage_of(tick, gain_of(player));
    if (tick == 0) self.stage = 0;
    if (reached == self.stage) return;
    self.stage = reached;
    chips(scene, @min(reached, fight_form_zombie_door.dents_most[gain_of(player)]) - 1, 1);
    DoorDin.braces(scene, reached);
}

// it lies: who is under it is flat, of a leap every dent jumps out at those around
fn falls_on(self: *Door, context: Context, gone: i32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const leaping = gone > 0;
    const dents = player.zombie.door.dents;
    const feet = fixed.px(player.feet_middle());
    const damage = if (leaping)
        fight_form_zombie_door.leap_damage(gain, self.stage, dents)
    else
        player.spec().damage;
    const weight: combat.Weight = if (leaping) .big else .heavy;
    self.strikes(scene, fight_form_zombie_door.under(feet, player.dir, gain, gone), damage, weight);
    const ahead = fight_form_zombie_door.middle(player.dir, gain, gone);
    const middle = player.feet_middle() + player.dir.way() * splat(ahead * fixed.one);
    self.leaves(scene, if (leaping) 2 else 1, middle);
    const more: u8 = if (leaping) 3 else 0;
    thuds(scene, 5 + @as(u8, gain) + more, 10);
    rolls_off(scene, middle, if (leaping) 16 else 8);
    self.din.falls(scene, leaping);
    if (!leaping) return;
    self.jump_out(context, middle, dents, damage);
    player.zombie.door.dents = 0;
}

fn strikes(self: *Door, scene: Scene, box: [4]i32, damage: u16, weight: combat.Weight) void {
    const player = scene.player;
    const from = player.feet_middle();
    if (!self.met_dummy and fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        self.met_dummy = true;
        fight_hit.hit_dummy(scene, if (player.dir == .left) -1 else 1, damage, .heavy);
    }
    fight_hit.hit_objects(scene, box, weight);
    var met = scene.mobs.meet(box, .base, &self.met);
    while (met.next()) |i| {
        const poise = scene.mobs.row(i).poise;
        const went_in = fight_hit.hit_mob(scene, i, weight, damage, poise, from, null);
        if (!went_in or !scene.mobs.alive(i)) continue;
        // it lies on them till he has it up again
        scene.mobs.pin(i, 30);
        if (gain_of(player) == 2) burn.ignite(scene, i, if (weight == .big) 3 else 2);
    }
}

fn jump_out(self: *Door, context: Context, at: @Vector(2, i32), dents: u8, damage: u16) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const reach = fight_form_zombie_door.burst_reach(gain, dents) * fixed.one;
    const kind = burst_kinds[gain];
    fight_hit.hit_objects_near(scene, at, reach, .heavy);
    for (0..dents) |nth| {
        const place = door_dents.place(@intCast(gain + 1), nth);
        const along: f32 = @floatCast(place[0]);
        const across: f32 = @floatCast(place[1]);
        const way: [2]f32 = @as(@Vector(2, f32), @floatFromInt(player.dir.way()));
        const off = fixed.from_floats(.{
            way[0] * along + way[1] * across,
            (way[1] * along + way[0] * across) * 0.6,
        });
        scene.parts.burst(kind, at + off, 4, 6, 1.6, 2);
    }
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or self.met.isSet(i)) continue;
        const off = scene.mobs.feet(i) - at;
        // the ground is seen from above at a slant
        const lain = @Vector(2, i32){ off[0], @divTrunc(off[1] * 3, 2) };
        if (!fixed.within(lain, .{ 0, 0 }, reach)) continue;
        self.met.set(i);
        const poise = scene.mobs.row(i).poise;
        const less = damage - @divTrunc(damage, 3);
        if (!fight_hit.hit_mob(scene, i, .heavy, less, poise, at, null)) continue;
        if (!scene.mobs.alive(i)) continue;
        const out = fixed.unit_or(off, .{ fixed.one, 0 });
        context.knocks.hurl(scene, i, out, fixed.sub(3.2), Knocks.slam_harm(less));
        if (foe.light(scene.mobs, i)) self.lifts.up(i, @truncate(scene.tick), 14, 28);
        self.sickens(scene, i, 1);
    }
}
const burst_kinds = [zombie_pack.levels]particle_kind.Id{ .rust_flake, .gloom, .ember_flake };

// dust that rolls off low over the grass from under it
fn rolls_off(scene: Scene, at: @Vector(2, i32), count: usize) void {
    scene.parts.burst(.dust, at, 1, count, 1.4, 0.3);
    if (gain_of(scene.player) > 0) {
        scene.parts.burst(burst_kinds[gain_of(scene.player)], at, 2, count / 2, 1.2, 0.8);
    }
}

// chips off the dent the blow left
fn chips(scene: Scene, nth: usize, deep: u2) void {
    const player = scene.player;
    const place = door_dents.place(player_form_zombie_door.level_of(player), nth);
    const ahead = player.dir.way() * splat(fight_form_zombie_door.gap(gain_of(player)) * fixed.one);
    const half = @divTrunc(fight_form_zombie_door.size[gain_of(player)][0], 2);
    const high: f32 = @floatCast(place[0]);
    const up = @as(f32, @floatFromInt(half)) + high;
    const count = 4 + 3 * @as(usize, deep);
    scene.parts.burst(.rust_flake, player.feet_middle() + ahead, up, count, 1, 0.8);
}

fn thuds(scene: Scene, shake: u8, count: usize) void {
    const player = scene.player;
    const ahead = player.feet_middle() + player.dir.way() * splat(16 * fixed.one);
    scene.parts.burst(.dust, ahead, 1, count, 0.9, 0.4);
    scene.juice.shake = @max(scene.juice.shake, shake);
}

// where it was: 0 dragged, 1 fell, 2 leapt with
fn leaves(self: *Door, scene: Scene, how: u2, at: @Vector(2, i32)) void {
    const player = scene.player;
    const ground = fixed.px(at);
    // wood does not tear, water closes
    const surface = game_overworld.grids.surface[game_overworld.tile_index(ground)];
    if (surface == .wood or scene.wetness.is_water(ground)) return;
    const moves = [zombie_pack.levels][3]Fx.Move{
        .{ .pressed1, .pressed1, .pressed1 },
        .{ .rot0, .rot1, .rot2 },
        .{ .burnt0, .burnt1, .burnt2 },
    };
    const radius = ([zombie_pack.levels][3]f32{
        .{ 0, 0, 0 },
        .{ 8, 18, 26 },
        .{ 6, 22, 32 },
    })[gain_of(player)][how];
    const facing: form_pack.Facing = if (how == 0) .right else switch (player.dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
    const share: [2]f32 = if (facing == .right) .{ 1, 0.43 } else .{ 0.68, 0.56 };
    self.marks[self.next_mark] = .{
        .move = moves[gain_of(player)][how],
        .level = player_form_zombie_door.level_of(player),
        .facing = facing,
        .flip = if (how == 0) self.next_mark % 2 == 0 else player.dir == .left,
        .at = .{ @intCast(ground[0]), @intCast(ground[1]) },
        .wide = @intFromFloat(radius * share[0]),
        .deep = @intFromFloat(radius * share[1]),
        .age = 0,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

fn ages(_: *const Door, scene: Scene, mark: *Mark) void {
    mark.age +|= 1;
    if (mark.level == 1 or mark.age % Mark.bites_every != 1) return;
    if (mark.age >= Fx.ticks(mark.move, mark.level, mark.facing)) return;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (!mark.holds(fixed.px(scene.mobs.feet(i)))) continue;
        if (mark.level == 2) slow(scene, i) else burn.ignite(scene, i, 1);
    }
}

// what it does by itself: flakes off the first, spores out of the second, embers off the last
fn breathes(scene: Scene) void {
    const player = scene.player;
    const every = [zombie_pack.levels]u16{ 46, 22, 7 };
    const is_due = switch (gain_of(player)) {
        inline 0...zombie_pack.levels - 1 => |own| scene.tick % every[own] == 0,
        else => unreachable,
    };
    if (!is_due or player.zombie.borne) return;
    const leaf = player_form_zombie_door.leaf(player);
    const slab = zombie_door_places.slab(leaf.level, leaf.nth());
    const middle = zombie_door_places.in_px(slab.at);
    const side: f32 = if (leaf.flip) -1 else 1;
    const half: f32 = @floatFromInt(@divTrunc(fight_form_zombie_door.size[gain_of(player)][1], 2));
    const across: f32 = @floatCast(middle[0]);
    const up: f32 = @floatCast(@max(2, -middle[1]));
    const off = fixed.from_floats(.{ side * across + scene.parts.range(-half, half), 1 });
    const at = player.feet_middle() + off;
    scene.parts.emit(burst_kinds[gain_of(player)], at, up + 4, .{ 0, 0, 0 });
}

test {
    _ = @import("test_door.zig");
    _ = @import("test_door_heard.zig");
}
