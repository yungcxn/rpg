//! the buster's light on its way: small worlds flying slow, then fast, their blows on a foe

const Worlds = @This();

list: [most]World = @splat(.{}),
// shots let go so far: which take the next one plays
shots: u8 = 0,

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const load = @import("../../../fight/form/cyborg/load.zig");
const Shots = @import("../../../entity/Shots.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Buster = @import("../Buster.zig");
const fight_form_cyborg_buster = @import("../../../fight/form/cyborg/buster.zig");
const point = @import("../point.zig");
const flown = @import("flown.zig");
const turbine = @import("turbine.zig");
const fight_hit = @import("../../fight/hit.zig");

/// taps come 18 ticks apart, each is gone within 60: more never live at once (a test)
const most = 8;
const stages = load.stages + 1;
const all = load.stages;

/// from its middle to its front, by stage, the tap first (as art draws them)
const fronts = [stages]f32{ 2, 3, 4, 7, 6, 8 };
/// half as wide as it strikes across its way
const halves = [stages]i32{ 3, 4, 5, 6, 7, 9 };
/// from his feet to its middle as it leaves the muzzle
pub const from_feet = [stages]f32{ 11, 12, 13, 18, 17, 19 };

/// blows on the foe it ends on: the core as it touches, then its bodies one by one
const blows = [stages]u8{ 1, 2, 2, 2, 3, 4 };
/// px from the shot to the feet of a foe its bodies still find
const bodies_reach = 48;
const first_body = 10;
const between = 8;
/// pressed on the shell so long, the core goes off (landing.zig draws it)
const goes_off = 4;
/// what hums on its way, by stage: the small ones are silent
const hums_as = [stages]?recipe.Id{
    null,
    null,
    .cyborg_buster_shot2_hold,
    .cyborg_buster_shot2_hold,
    .cyborg_buster_shot4_hold,
    .cyborg_buster_shot5_hold,
};
/// what the last blow does to a small foe: px it goes, px it rises, ticks in the air
const throws = [stages]Buster.Throw{
    .{ .px = 3 },
    .{ .px = 4, .up = 4, .ticks = 18 },
    .{ .px = 6, .up = 8, .ticks = 26 },
    .{ .px = 7, .up = 11, .ticks = 30 },
    .{ .px = 9, .up = 15, .ticks = 35 },
    .{ .px = 10, .up = 15, .ticks = 35 },
};
const passed_throw: Buster.Throw = .{ .px = 6, .up = 24, .ticks = 44 };
/// the full one stands in the foe it goes through so long, a blow at each end
const passes = 4;
/// ticks what is left of it is seen after its last blow, on open ground
const seen_after = [stages]u8{ 16, 80, 80, 80, 80, 80 };
const spent_ticks = [stages]u8{ 16, 50, 50, 50, 50, 50 };

/// how a shot of a stage stands: `at` its ground px, `way` flown so far; `clock` runs from the
/// load on, so that its bodies never jump; `landed` the blows done
pub const World = struct {
    phase: Phase = .none,
    stage: u3 = 0,
    dir: SheetStrip.Dir = .right,
    // ticks in the phase
    age: u16 = 0,
    clock: u16 = 0,
    // ticks flown, a foe gone through not counted
    aloft: u16 = 0,
    way: f32 = 0,
    at: [2]f32 = .{ 0, 0 },
    from: [2]f32 = .{ 0, 0 },
    landed: u8 = 0,
    passed: bool = false,
    /// the tick it left the muzzle; of the foe it went through: the tick, its ground px then
    born: u32 = 0,
    through: u32 = 0,
    through_at: [2]f32 = .{ 0, 0 },
    on: ?point.Target = null,
    /// which take its sounds play
    turn: u8 = 0,
    struck: Shots.Struck = .empty,

    /// where the foe it is in stood at the last blow, null: it met none; the one it went through
    foe_at: ?[2]f32 = null,
    foe_through_at: ?[2]f32 = null,

    /// spent at a wall, not at its way's end
    walled: bool = false,

    /// spent: at a wall or its way's end
    pub const Phase = enum { none, flies, passes, lands, spent };

    pub fn speed(self: *const World) f32 {
        return flown.light(self.stage, self.aloft) - flown.light(self.stage, self.aloft -| 1);
    }
};

/// the tick after the touch blow k falls
fn blow_at(k: usize) u16 {
    return if (k == 0) 0 else @intCast(first_body + (k - 1) * between);
}

pub fn shoots(self: *Worlds, buster: *Buster, context: Context, stage: u3, clock: u16) void {
    const player = context.scene.player;
    var at: [2]f32 = fixed.px_float(player.feet_middle());
    // a wall right before him: it leaves the muzzle there
    const out = point.free_way(context.scene, at, player.dir, from_feet[stage]);
    point.go(&at, player.dir, out);
    const world = self.free();
    world.* = .{
        .phase = .flies,
        .stage = stage,
        .dir = player.dir,
        .clock = clock,
        .at = at,
        .from = at,
        .born = context.scene.tick,
        .turn = self.shots,
    };
    self.shots +%= 1;
    turbine.staged(context.scene, .shot, stage, at, world.turn);
    // who stands closer than the muzzle
    meets(world, buster, context, out);
}

// a slot none flies in, else the one that is longest done
fn free(self: *Worlds) *World {
    var best = &self.list[0];
    for (&self.list) |*world| {
        if (world.phase == .none) return world;
        if (world.age > best.age) best = world;
    }
    return best;
}

pub fn any(self: *const Worlds) bool {
    for (&self.list) |*world| if (world.phase != .none) return true;
    return false;
}

pub fn clear(self: *Worlds) void {
    for (&self.list) |*world| world.phase = .none;
}

pub fn step(self: *Worlds, buster: *Buster, context: Context) void {
    for (&self.list) |*world| {
        if (world.phase == .none) continue;
        world.clock +%= 1;
        world.age += 1;
        switch (world.phase) {
            .none => {},
            .flies => flies(world, buster, context),
            .passes => goes_through(world, buster, context),
            .lands => {
                const k = world.landed;
                if (world.age == goes_off) bursts(world, context.scene);
                if (k < blows[world.stage]) {
                    if (world.age != blow_at(k)) continue;
                    lands(world, context.scene, k);
                    strike(world, buster, context, k);
                } else if (world.age > blow_at(k - 1) + seen_after[world.stage]) {
                    world.phase = .none;
                }
            },
            .spent => if (world.age >= spent_ticks[world.stage]) {
                world.phase = .none;
            },
        }
    }
}

fn flies(world: *World, buster: *Buster, context: Context) void {
    world.aloft += 1;
    const wanted = world.speed();
    const far = point.free_way(context.scene, world.at, world.dir, wanted);
    world.way += far;
    point.go(&world.at, world.dir, far);
    meets(world, buster, context, far);
    if (world.phase != .flies) return;
    if (world.way < flown.ranges[world.stage] and far == wanted) return;
    enter(world, .spent);
    world.walled = far < wanted;
    fades(world, context.scene);
}

/// the newest shot in the air
pub fn hums(self: *const Worlds, scene: Scene) void {
    var newest: ?*const World = null;
    for (&self.list) |*world| {
        if (world.phase != .flies or hums_as[world.stage] == null) continue;
        if (newest == null or world.born > newest.?.born) newest = world;
    }
    const world = newest orelse return;
    turbine.hums(scene, .shot, hums_as[world.stage].?, world.at, 1, 0);
}

// the full load of his level goes off as its great one, the only stage of the first is none
fn bursts(world: *const World, scene: Scene) void {
    if (world.stage == 0) return;
    const level = turbine.level_of(scene.player);
    const full = world.stage > 1 and world.stage == load.cap(@intCast(level + 1));
    if (full)
        turbine.say(scene, "burst_great", world.at, level, 0)
    else
        turbine.say(scene, "burst", world.at, level, world.turn);
}

// a body lands; the first stage has none: its crust rains down in glowing crumbs
fn lands(world: *const World, scene: Scene, k: u8) void {
    const level = turbine.level_of(scene.player);
    if (world.stage == 1) return turbine.say(scene, "grit", world.at, level, world.turn);
    const last = world.stage == all and k + 1 == blows[all];
    if (last) return turbine.say(scene, "last", world.at, level, 0);
    turbine.say(scene, "moon", world.at, level, k - 1);
}

// at a wall or its way's end it goes off for itself
fn fades(world: *const World, scene: Scene) void {
    const level = turbine.level_of(scene.player);
    if (world.stage == 0)
        turbine.say(scene, "moon", world.at, level, world.turn)
    else
        turbine.say(scene, "burst", world.at, level, world.turn);
}

fn enter(world: *World, phase: World.Phase) void {
    world.phase = phase;
    world.age = 0;
}

// the first body between where its front was and where it is now
fn meets(world: *World, buster: *Buster, context: Context, behind: f32) void {
    const scene = context.scene;
    const box = flown.lane(world.at, world.dir, behind, fronts[world.stage], halves[world.stage]);
    fight_hit.hit_objects(scene, box, .flown);
    const target = point.nearest(scene, box, world.dir, world.struck) orelse return;
    world.struck.set(point.bit(target));
    world.on = target;
    world.landed = 0;
    const nth = @as(usize, world.turn) + @intFromBool(world.passed);
    turbine.staged(scene, .hit, world.stage, world.at, nth);
    const small = !point.stops(scene, target);
    if (world.stage == all and !world.passed and small and another(world, context)) {
        world.passed = true;
        world.through = scene.tick;
        world.through_at = world.at;
        enter(world, .passes);
    } else enter(world, .lands);
    strike(world, buster, context, 0);
}

// who else stands in what is left of its way
fn another(world: *const World, context: Context) bool {
    const left = flown.ranges[world.stage] - world.way;
    const whole = left + fronts[world.stage];
    const front = point.free_way(context.scene, world.at, world.dir, whole);
    const box = flown.lane(world.at, world.dir, 0, front, halves[world.stage]);
    return point.nearest(context.scene, box, world.dir, world.struck) != null;
}

fn goes_through(world: *World, buster: *Buster, context: Context) void {
    if (world.age < passes) return;
    strike(world, buster, context, 1);
    enter(world, .flies);
}

fn strike(world: *World, buster: *Buster, context: Context, k: u8) void {
    world.landed = k + 1;
    const target = world.on orelse return;
    const through = world.phase == .passes;
    const last = k + 1 == if (through) 2 else blows[world.stage];
    const share = shares[world.stage][@intFromBool(last)];
    // it flew, rolled or fell away: the bodies find nobody
    if (!point.stays(context.scene, target, world.at, bodies_reach)) {
        world.on = null;
        return;
    }
    const stood: [2]f32 = fixed.px_float(point.ground(context.scene, target));
    if (through) world.foe_through_at = stood else world.foe_at = stood;
    const small = !point.stops(context.scene, target);
    const level = turbine.level_of(context.scene.player);
    if (through and last) turbine.say(context.scene, "throw", world.at, level, 0);
    // a small one can not shut its claws between two blows
    if (small and world.stage > 0) {
        const mob = target.mob;
        context.scene.mobs.grab(mob, context.scene.player.feet_middle(), first_body + between);
    }
    point.strike(context, target, .{
        .harm = share.harm,
        .poise = share.poise,
        .weight = .flown,
        .from = fixed.from_floats(point.back_of(world.at, world.dir)),
    });
    if (!last) return;
    const throw = if (through) passed_throw else throws[world.stage];
    buster.throws(context, target, world.dir.way(), throw, share.harm / 2);
}

// what a blow takes by stage: one of the others, the last, worth two of them
const Share = struct { harm: u16, poise: u8 };
const shares = blk: {
    var out: [stages][2]Share = undefined;
    for (&out, 0..) |*pair, stage| {
        const spec = @field(fight_form_cyborg_buster.moves, @tagName(load.release(stage)));
        const others = blows[stage] - 1;
        const harm = spec.damage / (others + 2);
        const poise = if (others == 0) 0 else spec.poise / 2 / others;
        pair.* = .{
            .{ .harm = harm, .poise = poise },
            .{ .harm = spec.damage - harm * others, .poise = spec.poise - poise * others },
        };
    }
    break :blk out;
};
