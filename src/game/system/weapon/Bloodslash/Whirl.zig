//! the whirl of thin blades round him: pressed, held on, bursting or let fly

live: bool = false,
// one ring, a blade joining every few ticks; else the level's tiers as pressed
held: bool = false,
level: u2 = 1,
// ticks it has turned
k: u16 = 0,
// ticks until it cuts mob i again, the dummy last
cool: [entity_mob.max + 1]u8 = @splat(0),
// ticks since it burst, where he stood (px)
gone: u8 = gone_ticks,
feet: [2]f32 = .{ 0, 0 },

const Whirl = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_vampire_bloodslash = @import("../../../fight/form/vampire/bloodslash.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const Shots = @import("../../../entity/Shots.zig");
const entity_mob = @import("../../../entity/mob.zig");
const game_overworld = @import("../../../overworld.zig");
const blades = @import("../../../art/form/vampire/blades.zig");
const trig = @import("../../../art/form/vampire/trig.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Flung = @import("Flung.zig");
const Bloodslash = @import("../Bloodslash.zig");

const float = vampire_ink.float;

pub const gone_ticks = 18;
const first_blades = 3;
const join_every = 9;
const part_ticks = 8;
// ticks he settles after a pressed whirl
const settle_ticks = 12;

pub fn frames(self: Whirl) f64 {
    return float(self.k) / Bloodslash.tick_frames;
}

/// how full the hold is, 0 to 1
pub fn charge(self: Whirl) f64 {
    return @min(1, float(self.k) / full);
}

pub fn widen(self: Whirl) f64 {
    if (!self.held) return 0;
    const hold = fight_form_vampire_bloodslash.holds[self.level - 1];
    return 4 + self.charge() * hold.widen;
}

fn joined(self: Whirl) u8 {
    const most = fight_form_vampire_bloodslash.holds[self.level - 1].blades;
    return @intCast(@min(most, first_blades + self.k / join_every));
}

/// the ticks blade `k` has been in the ring
pub fn blade_age(self: Whirl, k: usize) u16 {
    if (!self.held or k < first_blades) return self.k;
    return self.k - @as(u16, @intCast(k + 1 - first_blades)) * join_every;
}

/// the drawn whirl it is now
pub fn shape(self: Whirl) blades.Whirl {
    var out = blades.whirl_of(self.level);
    if (!self.held) return out;
    out.blades = self.joined();
    out.ghosts = 0;
    // the ring parts for the newest blade as it joins
    const since = float(self.k) - float(out.blades - first_blades) * join_every;
    const parting = if (out.blades == first_blades) 1 else since / part_ticks;
    out.parted = float(out.blades - 1) + vampire_ink.ease_in_out(parting);
    return out;
}

/// the ticks of its own turning that make a hold full
pub const full = fight_form_vampire_bloodslash.full -
    fight_form_vampire_bloodslash.heavy_windup;

/// his heavy turns it, a stack a pressed one, a stack a second held
pub fn whirling(run: *Bloodslash, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const whirl = &run.whirl;
    if (whirl.gone < gone_ticks) whirl.gone += 1;
    const pressed = motion == .whirl_blades;
    const holding = motion == .whirl_hold;
    if (pressed and player.mode_ticks == 0) {
        run.paid = 0;
        const price = fight_form_vampire_bloodslash.whirl_stacks;
        if (!run.pay(scene, price)) return run.refuse(scene);
    }
    if (motion == .whirl_shot and whirl.live) return Flung.let_fly(run, scene);
    if (!pressed and !holding) return vanish(run, scene);

    const windup = fight_form_vampire_bloodslash.heavy_windup;
    if (player.mode_ticks < windup) return;
    if (whirl.live) {
        whirl.k += 1;
    } else {
        if (player.mode_ticks != windup) return;
        whirl.* = .{ .live = true, .held = holding, .level = Bloodslash.level_of(player) };
        scene.sounds.insert(.vamp_whirl_open);
    }
    const feet = fixed.to_float(player.feet_middle());
    whirl.feet = .{ feet[0], feet[1] };
    // a hold let go short of full goes on as the pressed whirl, from where it is
    if (pressed) player.mode_ticks = @max(player.mode_ticks, windup + whirl.k);
    if (pressed and whirl.k >= blades.whirl_of(whirl.level).spin_for * Bloodslash.tick_frames) {
        vanish(run, scene);
        // the lower levels' shorter spin leaves him no longer standing after it
        player.mode_ticks = @max(player.mode_ticks, player.spec().total() - settle_ticks);
        return;
    }
    turn(run, scene);
    if (!holding) return;
    if (whirl.k == full) {
        scene.sounds.insert(.vamp_whirl_full);
        scene.juice.shake = @max(scene.juice.shake, Bloodslash.full_shake);
    }
    if (whirl.level == 3) run.darken(scene, whirl.charge(), whirl_clear, 0);
    const spent = whirl.k >= fight_form_vampire_bloodslash.whirl_most[whirl.level - 1];
    const due = whirl.k > 0 and whirl.k % fight_form_vampire_bloodslash.whirl_paid_every == 0;
    if (!spent and (!due or run.pay(scene, fight_form_vampire_bloodslash.whirl_stacks))) return;
    if (!spent) scene.cue(.tired, scene.kit().tired, 0);
    // it ends by itself: nothing left to pay with, or turned its longest
    if (whirl.k < full) {
        vanish(run, scene);
        return player.set_mode(.idle);
    }
    player.follow(.charged);
    Flung.let_fly(run, scene);
}

// the turn's cuts and its swish: each outer blade that sweeps past a body in the orbit cuts it,
// once a turn
fn turn(run: *Bloodslash, scene: Scene) void {
    const whirl = &run.whirl;
    const ring = whirl.shape();
    for (&whirl.cool) |*left| left.* -|= 1;
    const s = whirl.frames();
    const swept = blades.eased_turn(s, ring.top_spin) -
        blades.eased_turn(s - 1.0 / @as(f64, Bloodslash.tick_frames), ring.top_spin);
    const turned = blades.eased_turn(s, ring.top_spin);
    const outer = if (ring.level == 3 and !whirl.held) 3 else ring.blades;
    const part = std.math.tau / float(outer);
    const third = std.math.tau / 3.0;
    if (@floor(turned / third) != @floor((turned - swept) / third) or whirl.k == 4) {
        const pitch: i8 = @intFromFloat(@min(1, s / blades.spin_up) * 40 - 20);
        scene.play_pitched(.vamp_whirl_turn, scene.player.feet_middle()[0], Mixer.full, pitch);
    }

    const spot = ring.blade_at(0, s, whirl.widen(), .{ 0, 0 });
    const reach = spot.r + blades.whirl_blade(whirl.level).length * 0.7;
    if (s < opened) return;
    const turn_ticks: u8 = @intFromFloat(std.math.tau / ring.top_spin * Bloodslash.tick_frames);
    const spec = scene.player.spec();
    const damage = if (whirl.held) fight_form_vampire_bloodslash.hold_cut else spec.damage;
    const hurt: Bloodslash.Hurt = .{
        .kind = .whirl,
        .damage = combat.leveled(damage, whirl.level - 1),
        .poise = if (whirl.held) 1 else fight_form_vampire_bloodslash.moves.heavy.poise,
        .from = scene.player.feet_middle(),
        .sound = .vamp_whirl_cut,
    };
    const feet = whirl.feet;
    if (whirl.k == opened * Bloodslash.tick_frames) {
        const half: i32 = @intFromFloat(reach);
        const flat: i32 = @intFromFloat(reach * swept_squash);
        const at = [2]i32{ @intFromFloat(feet[0]), @intFromFloat(feet[1]) };
        Bloodslash.cut_things(scene, .{ at[0] - half, at[1] - flat, 2 * half, 2 * flat });
    }
    const area: Area = .{
        .feet = feet,
        .reach = reach,
        .turned = turned,
        .swept = swept,
        .part = part,
    };
    const dummy = &whirl.cool[Shots.dummy_bit];
    if (dummy.* == 0 and area.sweeps(Dummy.body(game_overworld.built.dummy))) {
        dummy.* = turn_ticks;
        Bloodslash.hit_dummy(scene, hurt);
    }
    for (0..scene.mobs.n) |i| {
        if (whirl.cool[i] > 0 or !scene.mobs.alive(i)) continue;
        if (!area.sweeps(scene.mobs.body_of(i))) continue;
        whirl.cool[i] = turn_ticks;
        run.hit(scene, i, hurt);
    }
}

// frames into the spin the blades have swung out far enough to cut
const opened = 6;
// the whirl's ground reach up and down the screen, a share of its reach aside
const swept_squash = 0.5;
// px round him the red dark leaves clear
const whirl_clear = 46;

const Area = struct {
    feet: [2]f32,
    reach: f64,
    turned: f64,
    swept: f64,
    part: f64,

    // whether a blade's angle passed the body's (px box) this tick, the body in the orbit's reach
    fn sweeps(area: Area, body: [4]i32) bool {
        const size = [2]f64{ @floatFromInt(body[2]), @floatFromInt(body[3]) };
        const middle = fixed.to_float(fixed.middle(body));
        const dx = middle[0] - area.feet[0];
        const dy = middle[1] - area.feet[1];
        const wide = area.reach + size[0] / 2;
        const flat = area.reach * swept_squash + size[1] / 2;
        const share = [2]f64{ dx / wide, dy / flat };
        if (share[0] * share[0] + share[1] * share[1] > 1) return false;
        const at = trig.atan2(dy / swept_squash, dx);
        const now = (area.turned - at) / area.part;
        const past = now - @floor(now);
        return past * area.part <= area.swept + slack;
    }

    const slack = 0.12;
};

/// it bursts into drops where it is
pub fn vanish(run: *Bloodslash, scene: Scene) void {
    if (!run.whirl.live) return;
    run.whirl.live = false;
    run.whirl.gone = 0;
    scene.sounds.insert(.vamp_whirl_gone);
}
