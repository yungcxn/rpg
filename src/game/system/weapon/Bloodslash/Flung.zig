//! a blade shot out of the held whirl: straight on, stuck in what it hits, then burst

state: State = .none,
level: u2 = 1,
ticks: u8 = 0,
// its spot on the orbit's ground (px), its way, px gone along it and at most
from: [2]f32 = .{ 0, 0 },
way: [2]f32 = .{ 1, 0 },
out: f32 = 0,
reach: f32 = 0,
// the mob it stands in, its middle when it was hit
mob: ?u8 = null,
held_at: [2]f32 = .{ 0, 0 },

const Flung = @This();

const fixed = @import("engine:fixed.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const blades = @import("../../../art/form/vampire/blades.zig");
const trig = @import("engine:trig.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Whirl = @import("Whirl.zig");
const Bloodslash = @import("../Bloodslash.zig");
const fight_hit = @import("../../fight/hit.zig");

const State = enum { none, flying, stuck, burst };
const fly_ticks = 10;
const stuck_ticks = 12;
pub const burst_ticks = 18;

pub fn ground(self: Flung, out: f32) [2]f32 {
    return .{ self.from[0] + self.way[0] * out, self.from[1] + self.way[1] * out };
}

/// the ring of light the blades leave from
pub const Ring = struct {
    ticks: u8 = shown,
    feet: [2]f32 = .{ 0, 0 },

    pub const shown = 10;
};

/// the hold let go full: every blade straight out from where it orbits (level 1's only vanish)
pub fn let_fly(run: *Bloodslash, scene: Scene) void {
    const whirl = &run.whirl;
    const reach = fight_form_vampire_bloodslash.holds[whirl.level - 1].shot;
    if (reach == 0) return Whirl.vanish(run, scene);
    whirl.live = false;
    run.ring = .{ .ticks = 0, .feet = whirl.feet };
    const shape = whirl.shape();
    for (0..shape.blades) |k| {
        const spot = shape.blade_at(k, whirl.frames(), whirl.widen(), .{ 0, 0 });
        const across = spot.at[0];
        const down = (spot.at[1] + orbit_up) / blades.orbit_tilt * shot_squash;
        const len = @max(0.001, trig.hypot(across, down));
        run.shots[k] = .{
            .state = .flying,
            .level = whirl.level,
            .from = .{
                whirl.feet[0] + @as(f32, @floatCast(spot.at[0])),
                whirl.feet[1] + @as(f32, @floatCast(spot.at[1] + orbit_up)),
            },
            .way = .{ @floatCast(across / len), @floatCast(down / len) },
            .reach = reach,
        };
    }
    scene.sounds.insert(.vamp_whirl_shot);
    scene.juice.shake = @max(scene.juice.shake, Bloodslash.throw_shake);
}

/// px the whirl's blades fly over the ground
pub const orbit_up = 13;
// the shot blades fan out flatter than a true circle, as the orbit lies
const shot_squash = 0.6;

/// a tick of every blade shot out
pub fn all_flying(run: *Bloodslash, context: Context) void {
    const scene = context.scene;
    if (run.ring.ticks < Ring.shown) run.ring.ticks += 1;
    for (&run.shots) |*shot| {
        if (shot.state == .none) continue;
        shot.ticks += 1;
        switch (shot.state) {
            .none => unreachable,
            .flying => flying(run, scene, shot),
            .stuck => {
                if (shot.mob) |i| if (scene.mobs.alive(i)) {
                    const at = fixed.to_float(scene.mobs.middle(i));
                    shot.from[0] += at[0] - shot.held_at[0];
                    shot.from[1] += at[1] - shot.held_at[1];
                    shot.held_at = .{ at[0], at[1] };
                };
                if (shot.ticks >= stuck_ticks) burst(shot);
            },
            .burst => if (shot.ticks >= burst_ticks) {
                shot.state = .none;
            },
        }
    }
}

fn burst(shot: *Flung) void {
    shot.state = .burst;
    shot.ticks = 0;
}

// a tick of its flight, px by px a few at a time so nothing is passed: a mob, the dummy or a wall
// stops it, else it bursts at its reach
fn flying(run: *Bloodslash, scene: Scene, shot: *Flung) void {
    const share = @as(f32, @floatFromInt(shot.ticks)) / fly_ticks;
    const goal = shot.reach * share * share;
    const step_px = 5;
    while (shot.out < goal) {
        shot.out = @min(goal, shot.out + step_px);
        const at = shot.ground(shot.out + tip_px);
        const x: i32 = @intFromFloat(at[0]);
        const y: i32 = @intFromFloat(at[1]);
        const box = [4]i32{ x - 4, y - 6, 8, 10 };
        const hurt: Bloodslash.Hurt = .{
            .kind = .shot,
            .damage = combat.leveled(
                fight_form_vampire_bloodslash.shot_damage,
                shot.level - 1,
            ),
            .poise = fight_form_vampire_bloodslash.moves.charged.poise,
            .from = fixed.from_floats(shot.from),
            .sound = .vamp_whirl_stick,
        };
        fight_hit.hit_objects(scene, box, .flown);
        const met: ?usize = for (0..scene.mobs.n) |i| {
            if (scene.mobs.alive(i) and fixed.overlaps(box, scene.mobs.body_of(i))) break i;
        } else null;
        if (met) |i| {
            shot.mob = @intCast(i);
            const middle = fixed.to_float(scene.mobs.middle(i));
            shot.held_at = .{ middle[0], middle[1] };
            run.hit(scene, i, hurt);
            shot.out += sunk_px;
            return stick(shot);
        }
        if (Bloodslash.on_dummy(box)) {
            Bloodslash.hit_dummy(scene, hurt);
            return stick(shot);
        }
        if (Bloodslash.solid_at(scene, .{ x, y })) return stick(shot);
    }
    if (shot.ticks >= fly_ticks) burst(shot);
}

// px from a blade's hilt to its point, px it sinks into a body
const tip_px = 12;
const sunk_px = 7;

fn stick(shot: *Flung) void {
    shot.state = .stuck;
    shot.ticks = 0;
}
