//! the wheel's heavy: driven before him with foes on its spikes, let go, launched, up a big one

const fixed = @import("engine:fixed.zig");
const fight_form_cyborg_wheel = @import("../../../fight/form/cyborg/wheel.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Wheel = @import("../Wheel.zig");
const course = @import("course.zig");
const recall = @import("recall.zig");
const blow = @import("blow.zig");

// what the rim is seen to touch
const hook_px = [2]f32{ 21, 9 };
// px of the rim with its teeth, and how deep it stands in a big one it can not drag
const rim_px = 11;
const sunk_px = 2;
const drive_heat = 0.003;
const hook_heat = 0.002;
const bite_heat = 0.34;
const beat_most = 18;
const beat_least = 8;
const launch_px = [3]f32{ 60, 76, 90 };
const launch_ticks = 24;
const carried_ticks = 6;

// a step ahead of him, whom it touches hangs on it, a bite in a beat that quickens
pub fn driving(wheel: *Wheel, context: Context, age: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const level = Wheel.level_of(scene);
    const feet = course.feet_of(player);
    const lead = course.free_ahead(scene, feet, wheel.dir, wheel.lead());
    const u = @min(1, @as(f32, @floatFromInt(age + 2)) / (Wheel.drop_ticks + 6));
    const near = course.along(feet, wheel.dir, 8 + (wheel.lead() - 8) * u);
    wheel.at = if (age < Wheel.drop_ticks) near else course.mix(wheel.at, lead, 0.5);
    if (age < Wheel.drop_ticks) return;
    if (age == Wheel.drop_ticks) wheel.say(scene, "drive", 0);
    wheel.trails(scene);
    wheel.against = null;
    var count: usize = 0;
    var loose: ?u8 = null;
    for (&wheel.hooked) |*one| if (one.*) |mob| {
        if (scene.mobs.alive(mob)) count += 1 else one.* = null;
    };
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or hangs_on(wheel, i)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        const light = foe.light(scene.mobs, i);
        const wide = if (light) hook_px[0] else front_px(scene, i, wheel.dir);
        const across = course.ahead_across(wheel.at, at, wheel.dir);
        if (@abs(across[0]) > wide or @abs(across[1]) > hook_px[1] + 3) continue;
        const mob: u8 = @intCast(i);
        if (!light) {
            wheel.against = mob;
            // it stands like a wall: he is held off it
            const back = player.dir.way() * @as(@Vector(2, i32), @splat(-fixed.sub(1.1)));
            if (across[0] < wide - 2) player.move_by(back, scene.solid);
            continue;
        }
        if (count > level) continue;
        // what no grab takes is cut in passing
        if (!foe.takes(scene, i)) {
            loose = mob;
            continue;
        }
        for (&wheel.hooked, &wheel.strays) |*one, *strays| if (one.* == null) {
            one.* = mob;
            strays.* = 0;
            break;
        };
        count += 1;
        wheel.next_bite = scene.tick;
        wheel.say(scene, "hook", 0);
    }
    drags(wheel, scene);
    const weight: f32 = @floatFromInt(count);
    const top = Wheel.hottest[level];
    const was = wheel.heat;
    defer if (was < Wheel.white and wheel.heat >= Wheel.white) lights_up(wheel, scene);
    wheel.heat = @min(top, wheel.heat + drive_heat + hook_heat * weight);
    if (scene.tick < wheel.next_bite) return;
    const stopped = wheel.against != null;
    const things = blow.cuts_things(wheel, scene);
    if (count == 0 and !stopped and !things and loose == null) return;
    const beat = @max(beat_least, beat_most -| wheel.nth -| 2 * @as(u32, level));
    wheel.next_bite = scene.tick + beat;
    if (wheel.against) |big| blow.bites(wheel, context, big, .bite, Wheel.drag_harm[wheel.warm()]);
    if (loose) |mob| blow.bites(wheel, context, mob, .bite, Wheel.drag_harm[wheel.warm()]);
    if (count > 0) {
        // a divide by a constant each, one by a count is slow
        var turn = switch (count) {
            inline 1...Wheel.stops_most => |hung| wheel.nth % hung,
            else => 0,
        };
        for (wheel.hooked) |one| if (one) |mob| {
            if (turn == 0) {
                blow.bites(wheel, context, mob, .bite, Wheel.drag_harm[wheel.warm()]);
                break;
            }
            turn -= 1;
        };
    }
    wheel.nth +|= 1;
    wheel.heat = @min(top, wheel.heat + bite_heat + 0.06 * @as(f32, @floatFromInt(level)));
}

// from a big one's feet to the hub that saws it, as the screen shows both: its side, under its
// feet, over its head
fn front_px(scene: Scene, i: usize, dir: SheetStrip.Dir) f32 {
    const body = scene.mobs.row(i).body;
    return switch (dir) {
        .left, .right => rim_px - sunk_px + @as(f32, @floatFromInt(body[2])) / 2,
        .up => rim_px,
        .down => @floatFromInt(body[3] - sunk_px),
    };
}

// white: from here on its way burns
fn lights_up(wheel: *Wheel, scene: Scene) void {
    wheel.leave(scene, .{ .kind = .fire, .at = wheel.at });
    wheel.say(scene, "fire", 0);
}

pub fn hangs_on(wheel: *const Wheel, i: usize) bool {
    for (wheel.hooked) |one| if (one == @as(u8, @intCast(i))) return true;
    return false;
}

/// where the k-th hangs on the wheel, px ahead and across
const hooks = [Wheel.stops_most][2]f32{ .{ 14, 0 }, .{ 10, -10 }, .{ 17, 6 } };

pub fn drags(wheel: *Wheel, scene: Scene) void {
    for (&wheel.hooked, &wheel.strays, hooks) |*one, *strays, hook| if (one.*) |mob| {
        const ahead = wheel.dir.ahead();
        const to: [2]f32 = if (ahead[1] == 0)
            .{ wheel.at[0] + ahead[0] * hook[0], wheel.at[1] + hook[1] }
        else
            .{ wheel.at[0] + hook[1] * 1.4, wheel.at[1] + ahead[1] * hook[0] * 0.7 };
        const middle = scene.mobs.middle(mob) - scene.mobs.feet(mob);
        const at = course.subpixels(to) + middle;
        if (!foe.keeps(scene, mob, at, Wheel.drag_step, strays, foe.strays_most)) {
            one.* = null;
            continue;
        }
        // it looks at who drags it
        scene.mobs.face[mob] = -course.way_of(wheel.dir);
    };
}

// the key is let go: dead without breath, a shove while cold, off on its own when hot
pub fn freed(wheel: *Wheel, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    if (scene.vitals.stamina == 0) {
        drops(wheel, context, 0.3);
        wheel.heat = 0;
        wheel.goes_home();
        wheel.leave(scene, .{ .kind = .dies, .at = wheel.at });
        wheel.say(scene, "stop", 0);
        return player.follow(fight_form_cyborg_wheel.spent);
    }
    if (wheel.heat >= Wheel.hot) {
        wheel.begins(scene, .winds);
        wheel.say(scene, "load2", 0);
        return player.follow(fight_form_cyborg_wheel.launches);
    }
    lets_go(wheel, context);
}

pub fn lets_go(wheel: *Wheel, context: Context) void {
    const scene = context.scene;
    drops(wheel, context, 1);
    wheel.begins(scene, .shoved);
    wheel.leave(scene, .{ .kind = .shove, .at = wheel.at });
    wheel.say(scene, "shove", 0);
}

// off the spikes, unhurt by it
pub fn drops(wheel: *Wheel, context: Context, hard: f32) void {
    for (&wheel.hooked) |*one| if (one.*) |mob| {
        one.* = null;
        const ahead = wheel.dir.ahead();
        blow.flings(wheel, context, mob, .{ .way = ahead, .px = 26 * hard, .up = 6, .ticks = 20 });
    };
}

pub fn launched(wheel: *Wheel, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    if (wheel.phase != .winds) return;
    wheel.struck = .empty;
    wheel.nth = 0;
    scene.juice.shake = @max(scene.juice.shake, 5);
    wheel.leave(scene, .{ .kind = .loose, .at = wheel.at, .up = 7 });
    wheel.say(scene, "loose", 0);
    if (wheel.against) |big| if (scene.mobs.alive(big)) {
        drops(wheel, context, 1);
        return wheel.begins(scene, .climbs);
    };
    const far = wheel.lead() + launch_px[Wheel.level_of(scene)];
    wheel.to = course.free_ahead(scene, course.feet_of(player), wheel.dir, far);
    wheel.long = launch_ticks;
    wheel.begins(scene, .loose);
}

// they ride out on it, then it cuts itself free of one after another
pub fn frees(wheel: *Wheel, context: Context, age: u32) void {
    const scene = context.scene;
    for (&wheel.hooked, 0..) |*one, k| if (one.*) |mob| {
        if (age < carried_ticks + 4 * k) continue;
        one.* = null;
        wheel.struck.set(mob);
        if (!scene.mobs.alive(mob)) continue;
        const great = k == 0;
        const warmth = wheel.warm();
        blow.bites(wheel, context, mob, if (great) .last else .bite, Wheel.last_harm[warmth]);
        const ahead = wheel.dir.ahead();
        const lean = [Wheel.stops_most]f32{ 0.15, -1, 1 };
        const way = course.unit(
            ahead[0] + ahead[1] * lean[k],
            ahead[1] + ahead[0] * lean[k],
            wheel.dir,
        );
        blow.throws(wheel, context, mob, way, warmth);
    };
}

pub fn big_here(wheel: *const Wheel, scene: Scene) ?u8 {
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or foe.light(scene.mobs, i)) continue;
        if (course.touches(scene, i, wheel.at, Wheel.loose_px)) return @intCast(i);
    }
    return null;
}

// up a big one's front, the last bite tears its guard
pub fn climbing(wheel: *Wheel, context: Context, age: u32) void {
    const scene = context.scene;
    const big = wheel.against orelse return recall.homeward(wheel, scene);
    if (!scene.mobs.alive(big)) return recall.homeward(wheel, scene);
    if (age < Wheel.climb_ticks) {
        if (age % 4 == 0) blow.bites(wheel, context, big, .bite, Wheel.bite_harm[wheel.warm()]);
        return;
    }
    wheel.against = null;
    const at = fixed.px_float(scene.mobs.feet(big));
    wheel.leave(scene, .{ .kind = .plate, .at = at, .up = 18 });
    blow.bites(wheel, context, big, .last, Wheel.last_harm[wheel.warm()] * 3 / 2);
    wheel.struck = .empty;
    wheel.struck.set(big);
    recall.homeward(wheel, scene);
}
