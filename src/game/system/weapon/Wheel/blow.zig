//! the wheel's teeth: a bite and its sound, whom it throws, what else it cuts

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const game_overworld = @import("../../../overworld.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../../fight/hit.zig");
const Context = @import("../Context.zig");
const arm_sound = @import("../arm_sound.zig");
const foe = @import("../foe.zig");
const Wheel = @import("../Wheel.zig");
const course = @import("course.zig");
const drive = @import("drive.zig");

const last_poise = [4]u8{ 2, 3, 4, 6 };
const thrown_px = [4]i32{ 18, 28, 38, 48 };
const thrown_up = [4]f32{ 8, 14, 20, 26 };
const thrown_ticks = [4]u16{ 24, 30, 36, 42 };
const climb_poise = 12;
// the rim with its teeth, as drawn
const rim_px = 10;

// what the loose wheel runs through, each once a way
pub fn passes(wheel: *Wheel, context: Context, way: f32) void {
    const scene = context.scene;
    for (0..scene.mobs.n) |i| {
        if (wheel.struck.isSet(i) or !scene.mobs.alive(i) or drive.hangs_on(wheel, i)) continue;
        if (!course.touches(scene, i, wheel.at, Wheel.loose_px)) continue;
        wheel.struck.set(i);
        const mob: u8 = @intCast(i);
        const warmth = wheel.warm();
        bites(wheel, context, mob, .bite, Wheel.bite_harm[warmth] * 2);
        const ahead = wheel.dir.ahead();
        throws(wheel, context, mob, .{ ahead[0] * way, ahead[1] * way }, @min(1, warmth));
    }
    _ = cuts_things(wheel, scene);
}

pub const Bite = enum { bite, gnaw, last };

pub fn bites(wheel: *Wheel, context: Context, mob: u8, kind: Bite, harm: u16) void {
    const scene = context.scene;
    if (mob >= scene.mobs.n or !scene.mobs.alive(mob)) return;
    const warmth = wheel.warm();
    const great = kind == .last;
    const at = fixed.px_float(scene.mobs.feet(mob));
    wheel.turn +%= 1;
    wheel.leave(scene, .{
        .kind = switch (kind) {
            .bite => .bite,
            .gnaw => .gnaw,
            .last => .last,
        },
        .nth = wheel.nth,
        .mob = mob,
        .at = .{ (wheel.at[0] + at[0]) / 2, @max(wheel.at[1], at[1]) },
        .up = 8,
    });
    const sound = sound_of(wheel, scene, kind);
    const hard: combat.Weight = if (warmth >= 2) .big else .heavy;
    const weight: combat.Weight = if (great) hard else .flown;
    // up a big one's front it tears the guard
    const chips: u8 = if (wheel.phase == .climbs) climb_poise else last_poise[warmth];
    const poise: u8 = if (great) chips else 1;
    _ = fight_hit.hit_mob(scene, mob, weight, harm, poise, course.subpixels(wheel.at), sound);
    arm_sound.heard(scene, sound, at, 0);
}

fn sound_of(wheel: *const Wheel, scene: Scene, kind: Bite) recipe.Id {
    const level = Wheel.level_of(scene);
    const warmth = wheel.warm();
    if (kind == .last) {
        if (warmth < 2) return arm_sound.id("cyborg_wheel_last", level, 0);
        return arm_sound.id("cyborg_wheel_last_great", level, 0);
    }
    return switch (warmth) {
        0 => arm_sound.id("cyborg_wheel_hit1", level, wheel.turn),
        1 => arm_sound.id("cyborg_wheel_hit2", level, wheel.turn),
        2 => arm_sound.id("cyborg_wheel_hit3", level, wheel.turn),
        3 => arm_sound.id("cyborg_wheel_hit4", level, wheel.turn),
    };
}

pub fn throws(wheel: *Wheel, context: Context, mob: u8, way: [2]f32, warmth: u2) void {
    flings(wheel, context, mob, .{
        .way = way,
        .px = @floatFromInt(thrown_px[warmth]),
        .up = thrown_up[warmth],
        .ticks = thrown_ticks[warmth],
        .harm = Wheel.last_harm[warmth] / 2,
    });
}

const Fling = struct { way: [2]f32, px: f32, up: f32, ticks: u16, harm: u16 = 0 };

// a small one flies, a big one only slides
pub fn flings(wheel: *Wheel, context: Context, mob: u8, how: Fling) void {
    const scene = context.scene;
    if (!scene.mobs.alive(mob)) return;
    const light = foe.light(scene.mobs, mob);
    const far: i32 = @intFromFloat((if (light) how.px else how.px / 4) * fixed.one);
    if (light) scene.mobs.grab(mob, scene.player.feet_middle(), how.ticks);
    const way = fixed.unit_or(course.subpixels(how.way), course.way_of(wheel.dir));
    context.knocks.hurl(scene, mob, way, Mobs.push_for(far), how.harm);
    if (!light) return;
    for (&wheel.flights) |*toss| if (toss.mob == mob) {
        toss.live = false;
    };
    wheel.flights[wheel.next_flight] = .{
        .live = true,
        .mob = mob,
        .tick = scene.tick,
        .up = how.up,
        .ticks = how.ticks,
    };
    wheel.next_flight = (wheel.next_flight + 1) % Wheel.flights_most;
}

// thrown high it turns by its four sides; down again it lands and faces him
pub fn tumbles(wheel: *Wheel, scene: Scene) void {
    for (&wheel.flights) |*toss| {
        if (!toss.live) continue;
        const mob = toss.mob;
        const age = scene.tick -| toss.tick;
        if (mob >= scene.mobs.n or age > toss.ticks) {
            toss.live = false;
            continue;
        }
        if (!scene.mobs.alive(mob)) continue;
        const at = fixed.px_float(scene.mobs.feet(mob));
        if (age == toss.ticks) wheel.heard(scene, "falls", at, 0);
        if (toss.up < 10 or age < 4) continue;
        const off = scene.player.feet_middle() - scene.mobs.feet(mob);
        const sides = [4]SheetStrip.Dir{ .left, .up, .right, .down };
        const side = if (age == toss.ticks) SheetStrip.facing(off) else sides[(age - 4) / 5 % 4];
        scene.mobs.face[mob] = course.way_of(side);
    }
}

// pots, bushes and the dummy under the saw; true: something held it up
pub fn cuts_things(wheel: *Wheel, scene: Scene) bool {
    const x: i32 = @intFromFloat(wheel.at[0]);
    const y: i32 = @intFromFloat(wheel.at[1]);
    const box = [4]i32{ x - rim_px, y - rim_px, 2 * rim_px, rim_px + 2 };
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
    if (!fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) return false;
    if (wheel.phase != .drives and scene.tick % Wheel.saw_beat != 0) return false;
    const middle = Dummy.feet(game_overworld.built.dummy)[0];
    const side: i8 = if (middle < scene.player.feet_middle()[0]) -1 else 1;
    fight_hit.hit_dummy(scene, side, Wheel.drag_harm[wheel.warm()], .light);
    const opens = wheel.phase == .drives or scene.tick -| wheel.since < Wheel.saw_beat;
    wheel.leave(scene, .{
        .kind = if (opens) .bite else .gnaw,
        .nth = wheel.nth,
        .at = wheel.at,
        .up = 8,
    });
    wheel.heard(scene, "hit1", wheel.at, wheel.turn);
    wheel.turn +%= 1;
    return true;
}
