//! the wheel's light: out, called home through who stands between, or he is drawn after it

const fixed = @import("engine:fixed.zig");
const fight_form_cyborg_wheel = @import("../../../fight/form/cyborg/wheel.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Wheel = @import("../Wheel.zig");
const course = @import("course.zig");
const blow = @import("blow.zig");
const fight_hit = @import("../../fight/hit.zig");

// the light: out so far, past the foe on its line
const out_px = 80;
const past_px = 24;
const out_ticks = 14;
// the call: whom it meets, how far from one back to the next, how long it saws in each
const call_px = [3]f32{ 14, 22, 26 };
const leap_px = 70;
const saw_ticks = 14;
const behind_px = 9;
const clap_ticks = 10;
const clap_px = 20;
// held: he is drawn along behind it
const tow_pace = 2.6;
const tow_px = 19;
const tow_most = 80;
const hop_ticks = 22;
const hop_px = 13;

// the light: straight ahead, past the first foe on its line, a big one too
pub fn thrown(wheel: *Wheel, scene: Scene) void {
    const player = scene.player;
    const feet = course.feet_of(player);
    wheel.dir = player.dir;
    wheel.turn +%= 1;
    wheel.against = null;
    var far: f32 = out_px;
    if (course.on_line(scene, feet, wheel.dir)) |i| {
        const off = course.ahead_of(feet, fixed.px_float(scene.mobs.feet(i)), wheel.dir);
        far = off + past_px;
    }
    wheel.at = course.along(feet, wheel.dir, 10);
    wheel.to = course.free_ahead(scene, feet, wheel.dir, @max(16, far));
    wheel.long = out_ticks;
    wheel.begins(scene, .rolls);
    wheel.say(scene, "throw", 0);
}

/// home to where he stands now, by the foes that stand between
pub fn called(wheel: *Wheel, context: Context) void {
    const scene = context.scene;
    plan(wheel, scene);
    wheel.stop = 0;
    wheel.nth = 0;
    wheel.struck = .empty;
    wheel.say(scene, "call", 0);
    next_way(wheel, scene);
}

// whom the call saws: the first on the line home, at level 2 one more near it, at 3 two more; a big
// one takes the whole call
fn plan(wheel: *Wheel, scene: Scene) void {
    const level = Wheel.level_of(scene);
    const feet = course.feet_of(scene.player);
    wheel.stops_n = 0;
    var taken: Mobs.Set = .empty;
    if (wheel.against) |big| {
        wheel.against = null;
        if (scene.mobs.alive(big)) {
            wheel.stops[0] = big;
            wheel.stops_n = 1;
        }
        return;
    }
    while (wheel.stops_n <= level) {
        const first = wheel.stops_n == 0;
        const last = wheel.stops[wheel.stops_n -| 1];
        const from = if (first) wheel.at else fixed.px_float(scene.mobs.feet(last));
        var best: ?usize = null;
        var near: f32 = if (first) Wheel.reach_px * 2 else leap_px;
        for (0..scene.mobs.n) |i| {
            if (taken.isSet(i) or !scene.mobs.alive(i)) continue;
            if (!first and !foe.light(scene.mobs, i)) continue;
            const at = fixed.px_float(scene.mobs.feet(i));
            if (first and course.off_line(wheel.at, feet, at) > call_px[level]) continue;
            const far = course.apart(from, at);
            if (far > near) continue;
            near = far;
            best = i;
        }
        const mob = best orelse return;
        taken.set(mob);
        wheel.stops[wheel.stops_n] = @intCast(mob);
        wheel.stops_n += 1;
        if (!foe.light(scene.mobs, mob)) return;
    }
}

// to the next one it saws, or home
pub fn next_way(wheel: *Wheel, scene: Scene) void {
    while (wheel.stop < wheel.stops_n) : (wheel.stop += 1) {
        if (scene.mobs.alive(wheel.stops[wheel.stop])) break;
    }
    if (wheel.stop >= wheel.stops_n) return homeward(wheel, scene);
    const left = wheel.stops_n - wheel.stop;
    // the foe of the other one died: the half sent to the last is the wheel
    if (left == 1) if (wheel.half) |half| {
        wheel.at = half;
        wheel.half = null;
    };
    wheel.begins(scene, .comes);
    wheel.nth = 0;
    // two are left at level 3: a half goes behind each
    const splits = Wheel.level_of(scene) == 2 and left == 2 and wheel.half == null;
    if (splits and scene.mobs.alive(wheel.stops[wheel.stop + 1])) {
        wheel.half = wheel.at;
        wheel.half_from = wheel.at;
        wheel.say(scene, "split", 0);
    } else if (wheel.stop > 0) wheel.say(scene, "leap", 0);
    const to = behind(wheel, scene, wheel.stops[wheel.stop]);
    wheel.long = course.way_ticks(course.apart(wheel.at, to));
}

pub fn homeward(wheel: *Wheel, scene: Scene) void {
    wheel.half = null;
    wheel.stops_n = 0;
    wheel.begins(scene, .returns);
    wheel.long = course.way_ticks(course.apart(wheel.at, course.feet_of(scene.player)));
}

// the side of a foe that looks away from him; a big one it could not pass is sawn from the front
pub fn behind(wheel: *const Wheel, scene: Scene, mob: u8) [2]f32 {
    const at = fixed.px_float(scene.mobs.feet(mob));
    const feet = course.feet_of(scene.player);
    const away = course.unit(at[0] - feet[0], at[1] - feet[1], wheel.dir);
    const past = (wheel.at[0] - at[0]) * away[0] + (wheel.at[1] - at[1]) * away[1] > 0;
    const side: f32 = if (past or foe.light(scene.mobs, mob)) behind_px else -behind_px;
    return .{ at[0] + away[0] * side, at[1] + away[1] * side };
}

// it saws where it is; the last bite throws the foe, then the next one or the two halves meet
pub fn sawing(wheel: *Wheel, context: Context, age: u32) void {
    const scene = context.scene;
    const mob = wheel.stops[wheel.stop];
    const top = Wheel.hottest[Wheel.level_of(scene)];
    wheel.heat = @min(top, wheel.heat + Wheel.sleep_heat);
    const other = if (wheel.half != null) wheel.stops[wheel.stop + 1] else null;
    wheel.at = behind(wheel, scene, mob);
    if (other) |two| wheel.half = behind(wheel, scene, two);
    if (scene.mobs.alive(mob) and age < saw_ticks) {
        hangs(scene, mob);
        if (other) |two| hangs(scene, two);
        if (scene.tick < wheel.next_bite) return;
        wheel.next_bite = scene.tick + Wheel.saw_beat;
        const harm = Wheel.bite_harm[wheel.warm()];
        const cut: blow.Bite = if (wheel.nth == 0) .bite else .gnaw;
        blow.bites(wheel, context, mob, cut, harm);
        if (other) |two| blow.bites(wheel, context, two, cut, harm);
        wheel.nth +|= 1;
        return;
    }
    if (other != null) return wheel.begins(scene, .claps);
    if (scene.mobs.alive(mob)) {
        blow.bites(wheel, context, mob, .last, Wheel.last_harm[wheel.warm()]);
        wheel.struck.set(mob);
        const feet = course.feet_of(scene.player);
        const at = fixed.px_float(scene.mobs.feet(mob));
        const way = course.unit(at[0] - feet[0], at[1] - feet[1], wheel.dir);
        blow.throws(wheel, context, mob, way, wheel.warm());
    }
    wheel.stop += 1;
    next_way(wheel, scene);
}

// a foe under the saw stays where it is
fn hangs(scene: Scene, mob: u8) void {
    if (!scene.mobs.alive(mob) or !foe.light(scene.mobs, mob)) return;
    foe.hold(scene, mob, scene.mobs.middle(mob), 0);
}

pub fn clapping(wheel: *Wheel, context: Context, age: u32) void {
    const scene = context.scene;
    const half = wheel.half orelse return homeward(wheel, scene);
    if (age == 0) {
        wheel.from = wheel.at;
        wheel.half_from = half;
        wheel.to = .{ (wheel.at[0] + half[0]) / 2, (wheel.at[1] + half[1]) / 2 };
    }
    const u = course.share(age, clap_ticks);
    wheel.at = course.mix(wheel.from, wheel.to, u * u);
    wheel.half = course.mix(wheel.half_from, wheel.to, u * u);
    for (wheel.stops[wheel.stop..wheel.stops_n]) |mob| {
        if (!scene.mobs.alive(mob)) continue;
        const middle = scene.mobs.middle(mob) - scene.mobs.feet(mob);
        foe.hold(scene, mob, course.subpixels(wheel.to) + middle, Wheel.drag_step);
    }
    if (age < clap_ticks) return;
    wheel.leave(scene, .{ .kind = .clap, .at = wheel.to, .up = 9 });
    const warmth = wheel.warm();
    if (warmth < 2) {
        wheel.heard(scene, "clap", wheel.to, 0);
    } else wheel.heard(scene, "clap_great", wheel.to, 0);
    scene.juice.shake = @max(scene.juice.shake, 8);
    fight_hit.hit_objects_near(scene, course.subpixels(wheel.to), fixed.sub(clap_px), .big);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        if (course.apart(at, wheel.to) > clap_px) continue;
        const mob: u8 = @intCast(i);
        blow.bites(wheel, context, mob, .last, Wheel.last_harm[warmth] * 5 / 4);
        wheel.struck.set(mob);
        const way = course.unit(at[0] - wheel.to[0], at[1] - wheel.to[1], wheel.dir);
        blow.throws(wheel, context, mob, way, warmth);
    }
    homeward(wheel, scene);
}

pub fn begins_tow(wheel: *Wheel, scene: Scene) void {
    const player = scene.player;
    wheel.dir = player.dir;
    wheel.turn +%= 1;
    wheel.at = course.along(course.feet_of(player), wheel.dir, 10);
    wheel.struck = .empty;
    wheel.against = null;
    wheel.begins(scene, .tows);
    wheel.say(scene, "pull", 0);
}

// the wheel runs ahead on the ground, he flies after it, over the small ones it rams aside
pub fn towing(wheel: *Wheel, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const feet = course.feet_of(player);
    const pace = tow_pace * @min(1, 0.4 + course.share(ticks, 10));
    const to = course.free_ahead(scene, feet, wheel.dir, course.before(wheel.dir, tow_px) + pace);
    wheel.at = course.mix(wheel.at, to, 0.5);
    _ = blow.cuts_things(wheel, scene);
    if (wheel.against) |big| if (!scene.mobs.alive(big)) {
        wheel.against = null;
    };
    const stands = course.ahead_of(feet, to, wheel.dir) < course.before(wheel.dir, tow_px) - 2;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !course.touches(scene, i, wheel.at, Wheel.loose_px)) continue;
        const mob: u8 = @intCast(i);
        if (!foe.light(scene.mobs, i)) {
            const beat = ticks % Wheel.saw_beat == 0;
            const first = wheel.against == null;
            wheel.against = mob;
            const cut: blow.Bite = if (first) .bite else .gnaw;
            if (first or beat) blow.bites(wheel, context, mob, cut, Wheel.bite_harm[wheel.warm()]);
            continue;
        }
        if (wheel.struck.isSet(i)) continue;
        wheel.struck.set(i);
        blow.bites(wheel, context, mob, .bite, Wheel.bite_harm[wheel.warm()]);
        wheel.heard(scene, "ram", wheel.at, 0);
        wheel.say(scene, "leap", 0);
        const aside: [2]f32 = if (wheel.dir.ahead()[1] == 0) .{ 0.3, 1 } else .{ 1, 0.3 };
        blow.throws(wheel, context, mob, aside, 0);
        wheel.since = scene.tick;
    }
    const hopped = scene.tick -| wheel.since;
    if (wheel.struck.count() > 0 and hopped == hop_ticks) wheel.say(scene, "land", 0);
    const hop = course.share(hopped, hop_ticks);
    const hops = wheel.struck.count() > 0 and hop < 1;
    player.arms.lift = if (hops) @intFromFloat(hop_px * 4 * hop * (1 - hop) * fixed.one) else 0;
    if (wheel.against != null or stands or ticks > tow_most) {
        if (ticks > tow_most or stands) player.follow(fight_form_cyborg_wheel.calls);
        return;
    }
    const units: i32 = @intFromFloat(pace * fixed.one);
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(units)), scene.solid);
}
