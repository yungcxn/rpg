//! the great sword let fly: through all in its lane, apart in the air or at a wall

live: bool = false,
// a wall ended it: it stays where it broke
walled: bool = false,
level: u2 = 1,
dir: SheetStrip.Dir = .right,
age: u16 = 0,
// the tick it comes apart on
apart: u16 = 0,
// px free of walls in front of `feet`, where he stood (px)
room: f32 = 0,
feet: [2]f32 = .{ 0, 0 },
struck: Shots.Struck = .empty,

const Great = @This();

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const Player = @import("../../../Player.zig");
const Shots = @import("../../../entity/Shots.zig");
const blades = @import("../../../art/form/vampire/blades.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Forge = @import("Forge.zig");
const Bloodslash = @import("../Bloodslash.zig");
const fight_hit = @import("../../fight/hit.zig");

const float = vampire_ink.float;

// the ticks its last drops fly on
const after = 38;

pub fn shape(self: Great) fight_form_vampire_bloodslash.Forge {
    return fight_form_vampire_bloodslash.forges[self.level - 1];
}

/// where its flight is `ticks` in, a wall holding it where it broke
pub fn thrown(self: Great, ticks: u16) blades.Thrown {
    const at = if (self.walled) @min(ticks, self.apart) else ticks;
    const age_frames = float(at) / Bloodslash.tick_frames;
    return blades.forge_thrown(age_frames, Forge.circle_ahead, self.shape().far);
}

pub fn length(self: Great) f64 {
    return blades.great_blade.length * self.shape().size;
}

/// off along his facing out of the circle; false: not paid
pub fn throw(run: *Bloodslash, scene: Scene) bool {
    const player = scene.player;
    const owed = fight_form_vampire_bloodslash.forge_stacks - run.paid;
    if (!run.pay(scene, owed)) return false;
    const feet = fixed.to_float(player.feet_middle());
    run.great = .{
        .live = true,
        .level = run.forge.level,
        .dir = player.dir,
        .apart = blades.forge_apart * Bloodslash.tick_frames,
        .feet = .{ feet[0], feet[1] },
    };
    const far = run.great.shape().far + run.great.length();
    run.great.room = room_ahead(scene, player, @floatCast(far));
    scene.play_at(.vamp_forge_shot, player.feet_middle()[0]);
    scene.juice.shake = @max(scene.juice.shake, Bloodslash.throw_shake);
    return true;
}

// px free of walls in front of his feet, `far` at most
fn room_ahead(scene: Scene, player: *const Player, far: f32) f32 {
    const step_px = 4;
    const from = fixed.px(player.feet_middle());
    var out: i32 = 0;
    const most: i32 = @intFromFloat(far);
    while (out < most) : (out += step_px) {
        const at = from + player.dir.way() * @as(@Vector(2, i32), @splat(out));
        if (Bloodslash.solid_at(scene, at)) break;
    }
    return @floatFromInt(out);
}

/// a tick of its flight
pub fn flying(run: *Bloodslash, context: Context) void {
    const great = &run.great;
    if (!great.live) return;
    const scene = context.scene;
    const was = great.thrown(great.age);
    great.age += 1;
    if (great.age > great.apart) {
        if (great.age >= great.apart + after) great.live = false;
        return;
    }
    const now = great.thrown(great.age);
    const tip = now.out + great.length();
    const x = fixed.from_float(great.feet[0] + @as(f32, @floatCast(tip)) * way_px(great.dir)[0]);
    if (tip >= great.room) {
        great.walled = true;
        great.apart = great.age;
    }
    // the dark opens ahead of the sword: what it goes through is seen
    const opening = @as(f32, @floatFromInt(great.age)) * open_speed;
    if (great.level == 3) run.darken(scene, 1, Forge.clear + opening, Forge.circle_ahead);
    const damage = fight_form_vampire_bloodslash.moves.channeled.damage;
    const poise = fight_form_vampire_bloodslash.moves.channeled.poise;
    const from = fixed.from_floats(great.feet);
    const box = lane(great.feet, great.dir, was.out, @min(tip, great.room));
    if (great.age == 1) Bloodslash.cut_things(scene, lane(great.feet, great.dir, 0, @min(
        great.room,
        great.shape().far + great.length(),
    )));
    const before = great.struck;
    run.strike(scene, box, &great.struck, .{
        .kind = .great,
        .damage = combat.leveled(damage, great.level - 1),
        .poise = poise,
        .from = from,
        .sound = .vamp_forge_hit,
    });
    if (before.count() == 0 and great.struck.count() > 0) fight_hit.jar(scene, .big);
    for (0..scene.mobs.n) |i| if (great.struck.isSet(i) and !before.isSet(i)) {
        context.knocks.hurl(scene, i, great.dir.way() * fixed_one, great_shove, 0);
    };
    if (great.age == great.apart) scene.play_at(.vamp_forge_apart, x);
}

const fixed_one: @Vector(2, i32) = @splat(fixed.one);
// px a tick what it goes through is thrown on
const great_shove = fixed.sub(1.8);
// px a tick the dark opens again
const open_speed = 14;

fn way_px(dir: SheetStrip.Dir) [2]f32 {
    const way = dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

// the px box along `dir` from `near` to `far` px in front of `feet`, as wide as the great sword
fn lane(feet: [2]f32, dir: SheetStrip.Dir, near: f64, far: f64) [4]i32 {
    const half = 11;
    const at = [2]i32{ @intFromFloat(feet[0]), @intFromFloat(feet[1]) };
    const a: i32 = @intFromFloat(near);
    const b: i32 = @intFromFloat(@max(near + 1, far));
    return switch (dir) {
        .right => .{ at[0] + a, at[1] - half, b - a, 2 * half },
        .left => .{ at[0] - b, at[1] - half, b - a, 2 * half },
        .down => .{ at[0] - half, at[1] + a, 2 * half, b - a },
        .up => .{ at[0] - half, at[1] - b, 2 * half, b - a },
    };
}
