//! the cursed swordsman in play: the hungry blade smokes and scars the turf, drinks, has him last

const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_cursed = @import("../../../entity/mob/cursed.zig");
const Scene = @import("../../Scene.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const agility = Status.rules.get(.agility);
const step_ticks = 14;
const foot_px = 8;
const thirst = entity_mob_cursed.thirst;

// by the misses in the blade, the fuller the narrower; then by his level, a quicker one tells less
pub const winds = [thirst][entity_mob_cursed.levels]recipe.Id{
    .{ .cursed_winds_1, .cursed_winds_1_second, .cursed_winds_1_third },
    .{ .cursed_winds_2, .cursed_winds_2_second, .cursed_winds_2_third },
    .{ .cursed_winds_3, .cursed_winds_3_second, .cursed_winds_3_third },
};
const goes = [thirst][2]recipe.Id{
    .{ .cursed_cuts_1, .cursed_cuts_1_b },
    .{ .cursed_cuts_2, .cursed_cuts_2_b },
    .{ .cursed_cuts_3, .cursed_cuts_3_b },
};
const hungry = [thirst]recipe.Id{ .cursed_hungry_1, .cursed_hungry_2, .cursed_hungry_3 };
// by how often it has had him
const drinks = [_]recipe.Id{ .cursed_drinks_1, .cursed_drinks_2, .cursed_drinks_3 };
const fills = [_]recipe.Id{ .cursed_fed, .cursed_fed_b };
const steps = [_]recipe.Id{ .cursed_step, .cursed_step_b };

/// after his turn: what the cut met, and what the blade does about it
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (mobs.own.of(i).level == 0) {
        const place: @Vector(2, u32) = @bitCast(mobs.home[i]);
        entity_mob_cursed.comes_as(mobs, i, Rng.hash(scene.tick, place[0] ^ place[1]));
    }
    if (!mobs.alive(i)) return ends(scene, i);
    if (event == .alert) mob_voice.say(scene, i, .cursed_notice);
    if (event == .windup) {
        const level = entity_mob_cursed.level_of(mobs, i);
        mob_voice.say(scene, i, winds[entity_mob_cursed.hunger(mobs, i)][level - 1]);
    }
    if (event == .lunge) cuts(scene, i);
    if (entity_mob_cursed.missed_now(mobs, i)) goes_hungry(scene, i);
    if (event == .slam) goes_in(scene, i);
    // it drinks as long as he kneels
    if (entity_mob_cursed.phase_of(mobs, i) == .knees and mobs.state[i] == .own)
        mob_voice.hold(scene, i, drinks[mobs.shield[i].cracks - 1], .once);
    const fed = mobs.own.of(i).clock;
    if (fed > 0) {
        scene.statuses.pin(.mob(i), .agility, 1);
        if (fed % drip_every == 0) at_blade(scene, i, .blood, 0, 3, 0.7);
    }
    smokes(scene, i);
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const left = scene.tick / step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, mobs.feet(i) + fixed.from_px(.{ side, 0 }), 1, 3, 0.5, 0.15);
        mob_voice.say(scene, i, steps[@intFromBool(left)]);
    }
}

/// it is in the player: blood at last
pub fn feeds(scene: Scene, i: usize) void {
    mob_voice.say_one(scene, i, &fills);
}

/// a blow on him is steel, as good as blood to it, if it wanted any
pub fn struck(scene: Scene, i: usize) void {
    if (scene.mobs.own.of(i).clock > 0) mob_voice.say(scene, i, .cursed_sips);
}

const drip_every = 3;

// px right of his feet and over them
const Point = struct { x: i32, up: i32 };
const Blade = struct { guard: Point, tip: Point };

// where the drawn blade is, by what he does (draw.py's own numbers), facing right, down, up
const Held = enum { low, back, out, far };
const held_right = [_]Blade{
    .{ .guard = .{ .x = -13, .up = 13 }, .tip = .{ .x = -38, .up = 7 } },
    .{ .guard = .{ .x = -21, .up = 13 }, .tip = .{ .x = -47, .up = 17 } },
    .{ .guard = .{ .x = 28, .up = 20 }, .tip = .{ .x = 56, .up = 18 } },
    .{ .guard = .{ .x = 37, .up = 20 }, .tip = .{ .x = 68, .up = 21 } },
};
const held_down = [_]Blade{
    .{ .guard = .{ .x = -17, .up = 13 }, .tip = .{ .x = -39, .up = 5 } },
    .{ .guard = .{ .x = -22, .up = 22 }, .tip = .{ .x = -47, .up = 28 } },
    .{ .guard = .{ .x = -1, .up = 3 }, .tip = .{ .x = 1, .up = -22 } },
    .{ .guard = .{ .x = -3, .up = -4 }, .tip = .{ .x = -1, .up = -34 } },
};
const held_up = [_]Blade{
    .{ .guard = .{ .x = 17, .up = 13 }, .tip = .{ .x = 39, .up = 5 } },
    .{ .guard = .{ .x = 22, .up = 22 }, .tip = .{ .x = 47, .up = 28 } },
    .{ .guard = .{ .x = 14, .up = 39 }, .tip = .{ .x = 20, .up = 62 } },
    .{ .guard = .{ .x = 8, .up = 45 }, .tip = .{ .x = 11, .up = 74 } },
};

/// ticks he stays in what he cut with before he straightens up
pub const holds_ticks = 18;

/// his last cut is still seen: the blade is where it took it
pub fn holds(mobs: *const Mobs, i: usize) bool {
    return mobs.state[i] == .recover and mobs.timer[i] + holds_ticks > mobs.strike(i).recover;
}

// how he holds it now, null: it is not in his hands as he walks and cuts
fn held(mobs: *const Mobs, i: usize) ?Held {
    const out: Held = if (is_far(mobs.pick[i])) .far else .out;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase, .stagger, .open => .low,
        .windup => .back,
        .lunge => out,
        .recover => if (holds(mobs, i)) out else .low,
        .own, .down, .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent => null,
        .turn, .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => null,
    };
}

/// the last cut of a count pulls him off his feet
pub fn is_far(pick: u8) bool {
    return pick % thirst == thirst - 1;
}

// particles off the blade `along` hundredths of the way from its guard to its tip
fn at_blade(
    scene: Scene,
    i: usize,
    kind: particle_kind.Id,
    along: i32,
    n: usize,
    speed: f32,
) void {
    const mobs = scene.mobs;
    const how = @backingInt(held(mobs, i) orelse return);
    const facing = SheetStrip.facing(mobs.face[i]);
    const blade = switch (facing) {
        .right, .left => held_right[how],
        .down => held_down[how],
        .up => held_up[how],
    };
    const x = blade.guard.x + @divTrunc((blade.tip.x - blade.guard.x) * along, 100);
    const up = blade.guard.up + @divTrunc((blade.tip.up - blade.guard.up) * along, 100);
    const over = @max(up, 2);
    const at = mobs.feet(i) + fixed.from_px(.{ if (facing == .left) -x else x, over - up + 1 });
    scene.parts.burst(kind, at, @floatFromInt(over), n, speed, 0.4);
}

const smokes_every = [thirst + 1]u32{ 0, 9, 5, 3 };

// it smokes red while it wants, the more the hungrier, out of the red part alone
fn smokes(scene: Scene, i: usize) void {
    switch (entity_mob_cursed.hunger(scene.mobs, i)) {
        inline 1, 2, 3 => |hunger| {
            if (scene.tick % smokes_every[hunger] != 0) return;
            const red = 100 * @as(u32, hunger) / thirst;
            const along = Rng.hash(scene.tick, blade_salt) % red;
            at_blade(scene, i, .ember_flake, @intCast(along), 1, 0.25);
        },
        else => {},
    }
}

const blade_salt = 0x2c0;

fn cuts(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const far = is_far(mobs.pick[i]);
    const back = mobs.feet(i) - fixed.scale(mobs.aim[i], fixed.sub(12));
    scene.parts.burst(.dust, back, 1, if (far) 9 else 5, 1.1, 0.25);
    mob_voice.say_one(scene, i, &goes[mobs.pick[i] % thirst]);
}

// from where a cut ends to the turf it opens: out of his body's box, down it, up it
const past_side = 7;
const past_down = 5;
const past_up = 24;
const clods = [thirst]usize{ 4, 7, 11 };

// into the air: the mark in the turf, the red climbs, he is the quicker for it
fn goes_hungry(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const count = entity_mob_cursed.hunger(mobs, i);
    const facing = SheetStrip.facing(mobs.face[i]);
    const way = mobs.face[i];
    const reach = fixed.scale(way, mobs.strike(i).claw);
    const past: @Vector(2, i32) = switch (facing) {
        .right => .{ past_side, 0 },
        .left => .{ -past_side, 0 },
        .down => .{ 0, past_down },
        .up => .{ 0, -past_up },
    };
    const at = mobs.feet(i) + @Vector(2, i32){ reach[0], @divTrunc(reach[1], 2) } +
        fixed.from_px(past);
    scene.loose.add(.{ .kind = .gash, .at = at, .by = i, .look = Gash.look(count, facing) });
    scene.parts.burst(.clod, at, 1, clods[count - 1], 1.2, 1.3);
    scene.parts.burst(.blade, at, 1, clods[count - 1], 1.1, 1.2);
    mob_voice.say(scene, i, hungry[count - 1]);
    if (count == thirst) {
        scene.statuses.pin(.mob(i), .agility, 1);
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, .cursed_turns);
        return;
    }
    at_blade(scene, i, .ember_flake, 33 * @as(i32, count), 5 + 4 * @as(usize, count), 1.1);
    scene.statuses.add(.mob(i), .agility, agility.ticks, agility.max);
}

/// a mark in the turf: the how many-eth cut of its count, the way he faced
pub const Gash = struct {
    count: u8,
    facing: SheetStrip.Dir,

    fn look(count: u8, facing: SheetStrip.Dir) u8 {
        return (count - 1) * 4 + @backingInt(facing);
    }

    pub fn of(its: u8) Gash {
        return .{ .count = its / 4 + 1, .facing = @fromBackingInt(@intCast(its % 4)) };
    }
};

const belly = 14;

// nothing else left to drink: through him and out of his back
fn goes_in(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    scene.loose.add(.{ .kind = .gore, .at = feet + fixed.from_px(.{ 0, 3 }), .by = i });
    scene.parts.burst(.blood, feet, belly, 22, 1.9, 1.6);
    scene.parts.burst(.dust, feet, 1, 12, 1.5, 0.2);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
}

/// ticks of his end: the blade out of his hands and up, over him, down through him; it drinks, he
/// is dry, comes down in lumps, the red leaves it, his hat comes down on it
pub const End = struct {
    pub const hangs = 33;
    pub const drops = 57;
    pub const pierces = 66;
    // it pulls at him, each time slower
    const draws = [_]u16{ 72, 84, 99 };
    pub const pales = 98;
    pub const dries = 116;
    pub const breaks = 134;
    pub const lies = 142;
    pub const cools = 150;
    pub const cool_ticks = 11;
    pub const hat = 210;

    pub fn gone(left: u16) u16 {
        return entity_mob_cursed.row.death - left;
    }
};

const drinks_every = 3;
const relics = 3;
const relic_ways = [relics]@Vector(2, i32){
    .{ fixed.sub(0.9), fixed.sub(-0.25) },
    .{ fixed.sub(0.6), fixed.sub(0.1) },
    .{ fixed.sub(-0.75), fixed.sub(-0.3) },
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    switch (gone) {
        1 => {
            // how it has him is drawn from the side alone
            mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
            scene.parts.burst(.ember_flake, feet, 26, 12, 1.4, 1);
        },
        End.pierces => {
            goes_in(scene, i);
            scene.juice.impact = fight_hit.impact_ticks;
        },
        End.dries => mob_voice.say(scene, i, .cursed_dry),
        End.breaks => {
            scene.parts.burst(.dust, feet, 8, 20, 1.3, 0.9);
            scene.parts.burst(.grain, feet, 10, 16, 1.2, 1);
            mob_voice.say(scene, i, .cursed_crumbles);
            leaves(scene, i);
        },
        End.hat => {
            scene.parts.burst(.dust, feet, 1, 3, 0.6, 0.15);
            mob_voice.say(scene, i, .cursed_hat);
        },
        End.draws[0] => mob_voice.say(scene, i, .cursed_draws_1),
        End.draws[1] => mob_voice.say(scene, i, .cursed_draws_2),
        End.draws[2] => mob_voice.say(scene, i, .cursed_draws_3),
        else => {},
    }
    if (gone <= End.pierces or gone >= End.dries) return;
    // all he has goes up the blade
    if (gone % drinks_every != 0) return;
    const off: i32 = @as(i32, @intCast(Rng.hash(scene.tick, blade_salt) % 21)) - 10;
    const pull = -@as(f32, @floatFromInt(off)) / 16;
    scene.parts.emit(.blood, feet + fixed.from_px(.{ off, 1 }), 8, .{ pull, 0, 1.7 });
}

/// what he had on him: the blades that killed him before, the seals; the eaten arm leaves nothing
fn leaves(scene: Scene, i: usize) void {
    const level = entity_mob_cursed.level_of(scene.mobs, i);
    if (level == 2) return;
    for (relic_ways, 0..) |way, which| scene.loose.add(.{
        .kind = .relic,
        .at = scene.mobs.feet(i),
        .step = way,
        .by = i,
        .look = @intCast(which + if (level == 1) @as(usize, 0) else relics),
    });
}

/// ticks a thing he leaves is in the air
pub const relic_flight = 26;

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Cursed, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .gash, .gore => {},
        .relic => if (things.age[k] == relic_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 3, 0.6, 0.2);
        },
    }
    return lives;
}
