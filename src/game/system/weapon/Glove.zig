//! the hands scroll's glove: sent at the mob in reach, its contacts, the clap stacks, the count

// kb/design/combat.txt magic: the glove floats by the shoulder and darts out within a short
// reach (a ring round the mob next to the player); a key with nobody in reach does nothing; each
// hit a clap stack, a full stack pinned for `clap_wait` then clapped by two big gloves; the held
// heavy counts while its mob stays in the ring (walking out lets go), the full count's cut in
// freezes the world and the stomp has landed as it ends
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const Context = @import("Context.zig");
const fight_hit = @import("../fight/hit.zig");
const combat = @import("../../fight/combat.zig");
const weapon_glove = @import("../../fight/weapon/glove.zig");
const Status = @import("../../entity/Status.zig");
const Dummy = @import("../../entity/Dummy.zig");
const entity_mob = @import("../../entity/mob.zig");
const Juice = @import("../../fx/Juice.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const engine_particle = @import("engine:particle.zig");
const game_overworld = @import("../../overworld.zig");
const Mobs = @import("../../entity/Mobs.zig");
const path = @import("Glove/path.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const recipe = @import("recipe");

const Glove = @This();

// the ring round the mob: px across and down from its feet to the player's (the fire circle's
// squash, the fork's reach)
pub const reach_x = 72;
pub const reach_y = 42;
// a full clap stack's wait (the marks blink faster), then the two big gloves' pop to contact
pub const clap_wait = 2 * 60;
pub const clap_contact = 12;
// the glove sent at nobody swings at a crab's size this far ahead of the player
const air_px = 36;
const air_half = 14;
const air_face = 13;
// px the rest sits in front of the player's feet (drawn over them)
const hover_front = 1;
// the full count's cut in: the banner, the hand's fall and stay (view/fight/glove.zig frames);
// the hit stop counts it down from one less, so it shows this many ticks
pub const cut_in_ticks = 74;
// ticks the glove stays out past its contact: the slap pushed through and followed out, the
// flick's knock watched, the stomp lifted off and gone in a puff
const after_contact = std.EnumArray(path.Act, u16).init(.{
    .home = 0,
    .count = 0,
    .slap = path.slap_after,
    .flick = path.flick_after,
    .stomp = path.stomp_after,
});
// the hover's px beside the player's feet (on the side they face) and how fast it follows a turn
const hover_px = 16;
const hover_follow_fifths = 1;
// ticks the stomp's print stays pressed in the ground
const print_ticks = 80;
// a key with nobody in reach: the glove shakes "no" by the shoulder, px across a tick
const no_wag = [_]f32{ 2, 2, 2, -2, -2, -2, 2, 2, 2, -1, -1, -1 };
// the gold rays out of a blow's contact (fx_particle.rays): lines, px out they start (clear of
// the body, whole through the freeze) and px a tick; the stomp's along the ground by the count
// reached, the full count's the most
const Rays = struct { n: u8, start: f32, speed: f32 };
const flick_rays: Rays = .{ .n = 8, .start = 8, .speed = 4.5 };
const clap_rays: Rays = .{ .n = 12, .start = 18, .speed = 5 };
const stomp_rays = [4]Rays{
    .{ .n = 8, .start = 12, .speed = 4 },
    .{ .n = 10, .start = 14, .speed = 4.5 },
    .{ .n = 12, .start = 16, .speed = 5 },
    .{ .n = 16, .start = 20, .speed = 6 },
};
// the sounds by the count: the fingers popping up, the stomp let go, its rubble's gain
const count_pops = [3]recipe.Id{ .glove_count_1, .glove_count_2, .glove_count_3 };
const stomps = [4]recipe.Id{ .glove_stomp_0, .glove_stomp_1, .glove_stomp_2, .glove_stomp_full };
const rubble_gains = [4]u8{ 0, 150, 210, 255 };
// a clap stack's pip, a pitch step higher each stack (a major third, then a fifth)
const stack_pitches = [3]i8{ 0, 66, 127 };

/// the stomp's hand pressed in the ground with cracks run out of it
pub const Print = struct { at: @Vector(2, i32), count: u2, age: u16 = 0 };

/// what the glove does: home by the shoulder, counting over the head, or sent
act: path.Act = .home,
// ticks into the act (saturating at home)
ticks: u16 = 0,
// the act before and the spot the glove left it at (the next one flies, or turns, from there)
was: path.Act = .home,
// px, the path's eased state (Glove/path.zig; no sim position): x, the ground's y, the height
from: @Vector(3, f32) = .{ 0, 0, 0 },
// the rest's subpixels across from the player's feet: eased to the side they face
hover: i32 = hover_px * fixed.one,
print: ?Print = null,
// null: sent at nobody (its mob left before the cast), it swings at the air
target: ?fight_hit.Target = null,
// the side the glove comes from: 1 the target's right, -1 its left
side: i8 = 1,
// the slap swung back from the far side (the backhand)
back: bool = false,
// the count reached: over the head while counting, then the stomp's
count: u2 = 0,
// the count let go this tick (the release's cast reads it), 0 on every other tick
let_go: u2 = 0,
damage: u16 = 0,
poise: u8 = 0,
// the full count's stomp waits out the cut in's freeze, then forms over the mob and falls
cut_in: bool = false,
// ticks into each mob's double clap plus one, 0: none (the contact at `clap_contact`)
claps: [entity_mob.max]u8 = @splat(0),
// ticks left of the "no" shake (a key with nobody in reach)
wag: u8 = 0,

// `feet` in the ring of `reach_x` by `reach_y` px round `from`, both in subpixels
fn in_ring(from: @Vector(2, i32), feet: @Vector(2, i32)) bool {
    const off: @Vector(2, i64) = feet - from;
    const across: i64 = reach_x * fixed.one;
    const down: i64 = reach_y * fixed.one;
    // outside the ring's box: far off the squares below would overflow
    if (@abs(off[0]) > across or @abs(off[1]) > down) return false;
    return off[0] * off[0] * down * down + off[1] * off[1] * across * across <=
        across * across * down * down;
}

fn feet_of(scene: Scene, target: fight_hit.Target) @Vector(2, i32) {
    return switch (target) {
        .mob => |i| scene.mobs.feet(i),
        .dummy => Dummy.feet(game_overworld.built.dummy),
        .object => |i| fight_hit.object_ground(i),
    };
}

fn reached(scene: Scene, target: fight_hit.Target) bool {
    const live = switch (target) {
        .mob => |i| scene.mobs.alive(i),
        .dummy => true,
        .object => |i| !scene.progress.gone.isSet(i),
    };
    return live and in_ring(feet_of(scene, target), scene.player.feet_middle());
}

/// the nearest mob (or the dummy) whose ring holds the player: the one the ring shows round
pub fn nearest(player: *const Player, mobs: *const Mobs) ?fight_hit.Target {
    const feet = player.feet_middle();
    var best: ?fight_hit.Target = null;
    var best_squared: i64 = std.math.maxInt(i64);
    const dummy = Dummy.feet(game_overworld.built.dummy);
    if (in_ring(dummy, feet)) {
        best = .dummy;
        best_squared = fixed.squared(dummy - feet);
    }
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const mob_feet = mobs.feet(i);
        const squared = fixed.squared(mob_feet - feet);
        if (!in_ring(mob_feet, feet) or squared >= best_squared) continue;
        best = .{ .mob = @intCast(i) };
        best_squared = squared;
    }
    return best;
}

fn aim(self: *const Glove, scene: Scene) ?fight_hit.Target {
    return self.foe(scene.player, scene.mobs) orelse nearest_thing(scene);
}

/// the foe the next key sends it at: the one it is on while that stays in reach, else the nearest
pub fn foe(self: *const Glove, player: *const Player, mobs: *const Mobs) ?fight_hit.Target {
    if (self.target) |kept| {
        const stays = switch (kept) {
            .mob => |i| mobs.alive(i) and in_ring(mobs.feet(i), player.feet_middle()),
            .dummy => in_ring(Dummy.feet(game_overworld.built.dummy), player.feet_middle()),
            .object => false,
        };
        if (stays) return kept;
    }
    return nearest(player, mobs);
}

fn nearest_thing(scene: Scene) ?fight_hit.Target {
    const feet = scene.player.feet_middle();
    var best: ?fight_hit.Target = null;
    var best_squared: i64 = std.math.maxInt(i64);
    for (0..game_overworld.built.obj_pos.len) |i| {
        const target: fight_hit.Target = .{ .object = @intCast(i) };
        const squared = fixed.squared(fight_hit.object_ground(i) - feet);
        if (squared >= best_squared or !reached(scene, target)) continue;
        best = target;
        best_squared = squared;
    }
    return best;
}

fn counting(player: *const Player, held: combat.Weapon) bool {
    return player.mode == .attack and player.move == .charge and held == .glove;
}

/// the keys as the glove takes them: a light or heavy with nobody in reach does nothing but the
/// glove's "no", and a count whose mob left the ring is let go
pub fn hands(self: *Glove, scene: Scene, held: combat.Weapon, given: Player.Input) Player.Input {
    if (held != .glove) return given;
    var input = given;
    if (counting(scene.player, held)) {
        const kept = if (self.target) |target| reached(scene, target) else false;
        if (!kept) input.heavy_held = false;
        return input;
    }
    switch (input.press) {
        .light, .heavy => if (self.aim(scene) == null) {
            input.press = .none;
            // one more: this tick's step counts one off before it is drawn
            if (self.act == .home) {
                self.wag = no_wag.len + 1;
                scene.play_at(.glove_no, scene.player.feet_middle()[0]);
            }
        },
        .none, .roll, .parry, .spell => {},
    }
    return input;
}

pub fn step(self: *Glove, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    // the cut in's freeze is over: its stomp plays on in the world (the hand forms, falls)
    if (self.cut_in and scene.juice.hit_stop == 0) {
        self.cut_in = false;
        if (self.target) |target| {
            scene.play_at(.glove_form, feet_of(scene, target)[0]);
        }
    }
    for (&self.claps, 0..) |*clapping, i| {
        if (clapping.* == 0) continue;
        clapping.* += 1;
        if (clapping.* - 1 == clap_contact) clap(scene, i);
        if (clapping.* > path.clap_ticks) clapping.* = 0;
    }
    self.follow(scene.player);
    self.wag -|= 1;
    if (self.print) |*print| {
        print.age += 1;
        if (print.age >= print_ticks) self.print = null;
    }
    self.let_go = 0;
    if (counting(scene.player, context.held)) {
        if (self.act == .count) {
            self.ticks +|= 1;
        } else {
            self.begin(scene, .count);
            self.target = self.aim(scene);
            scene.play_at(.glove_up, scene.player.feet_middle()[0]);
        }
        const was = self.count;
        self.count = weapon_glove.count_of(scene.player.mode_ticks);
        if (self.count > was) {
            scene.play_at(count_pops[self.count - 1], scene.player.feet_middle()[0]);
        }
        return;
    }
    switch (self.act) {
        .home => {
            self.ticks +|= 1;
            return;
        },
        .count => {
            self.let_go = self.count;
            self.begin(scene, .home);
            return;
        },
        .slap, .flick, .stomp => {},
    }
    self.ticks += 1;
    const contact = contact_of(self.act);
    if (self.ticks == contact) self.land(scene);
    if (self.ticks >= contact + after_contact.get(self.act)) self.begin(scene, .home);
}

// the rest eased to the side the player faces (kept while they face up or down)
fn follow(self: *Glove, player: *const Player) void {
    const most = hover_px * fixed.one;
    const goal: i32 = switch (player.dir) {
        .left => -most,
        .right => most,
        .up, .down => if (self.hover < 0) -most else most,
    };
    self.hover += @divTrunc((goal - self.hover) * hover_follow_fifths, 5);
}

// a new act from where the glove is now
fn begin(self: *Glove, scene: Scene, act: path.Act) void {
    self.from = self.place(around_of(scene)).at;
    self.was = self.act;
    self.act = act;
    self.ticks = 0;
}

/// what the glove's place reads besides itself
pub const Around = struct {
    player: *const Player,
    mobs: *const Mobs,
    statuses: *const Status,
    tick: u32,
};

/// the glove's place this tick: the view draws it, a new act starts from it
pub fn place(self: *const Glove, around: Around) path.Place {
    const player = around.player;
    const feet = fixed.to_float(fixed.middle(player.feet()));
    const wagged = if (self.wag == 0) 0 else no_wag[no_wag.len -| self.wag];
    const across = fixed.float_of(self.hover) + wagged;
    const hover = feet + @Vector(2, f32){ across, hover_front };
    const state: path.State = .{
        .act = self.act,
        .ticks = self.ticks,
        .side = @floatFromInt(self.side),
        .count = self.count,
        .from = self.from,
        .was = self.was,
        .cut_in = self.cut_in,
    };
    const waiting = if (self.target) |target| switch (target) {
        .mob => |i| armed(around.mobs, around.statuses, i),
        .dummy, .object => false,
    } else false;
    return path.place(state, .{
        .body = body_of(around.mobs, player, self.target),
        .hover = .{ hover[0], hover[1], path.hover_height },
        .head = .{ feet[0], feet[1], path.head_height },
        .held = player.mode_ticks,
        .tick = around.tick,
        .waiting = waiting,
    });
}

fn around_of(scene: Scene) Around {
    return .{
        .player = scene.player,
        .mobs = scene.mobs,
        .statuses = scene.statuses,
        .tick = scene.tick,
    };
}

/// the target as the glove measures it; sent at nobody, a crab's size ahead of the player
pub fn body_of(
    mobs: *const Mobs,
    player: *const Player,
    target: ?fight_hit.Target,
) path.Body {
    const aimed = target orelse {
        const ahead = player.dir.ahead() * @as(@Vector(2, f32), @splat(air_px));
        const feet = fixed.to_float(fixed.middle(player.feet()));
        return .{ .feet = feet + ahead, .half = air_half, .face = air_face };
    };
    const dummy = game_overworld.built.dummy;
    return switch (aimed) {
        .mob => |i| .of(mobs.body_of(i), fixed.to_float(mobs.feet(i))),
        .dummy => .of(Dummy.body(dummy), fixed.to_float(Dummy.feet(dummy))),
        .object => |i| .of(
            fight_hit.object_box(game_overworld.built.obj_pos[i]),
            fixed.to_float(fight_hit.object_ground(i)),
        ),
    };
}

fn contact_of(act: path.Act) u16 {
    return switch (act) {
        .home, .count => 0,
        .slap => weapon_glove.slap_contact,
        .flick => weapon_glove.flick_contact,
        .stomp => weapon_glove.stomp_contact,
    };
}

/// the cast: the glove sent at the mob in reach (its hit stored, the reader may chain on); `full`
/// the full count's stomp behind the cut in
pub fn send(self: *Glove, scene: Scene, act: path.Act, full: bool) void {
    const spec = scene.player.spec();
    const target = self.aim(scene);
    const feet_x = scene.player.feet_middle()[0];
    const right_of = if (target) |aimed| feet_x >= feet_of(scene, aimed)[0] else true;
    const near: i8 = if (right_of) 1 else -1;
    const far = act == .slap and scene.player.move == .light2;
    const count: u2 = switch (act) {
        .home, .count, .slap, .flick => 0,
        .stomp => if (full) 3 else self.let_go,
    };
    // read before the struct is overwritten in place
    const was = self.act;
    const from = self.place(around_of(scene)).at;
    self.* = .{
        .act = act,
        .target = target,
        .side = if (far) -near else near,
        .back = far,
        .count = count,
        .damage = spec.damage,
        .poise = spec.poise,
        .was = was,
        .from = from,
        .hover = self.hover,
        .print = self.print,
        .claps = self.claps,
    };
    const sent_sound: recipe.Id = switch (act) {
        .home, .count => unreachable,
        .slap => .glove_dart,
        .flick => .glove_load,
        .stomp => if (full) .glove_cut_in else .glove_lift,
    };
    scene.play_at(sent_sound, scene.player.feet_middle()[0]);
    if (!full) return;
    self.cut_in = true;
    scene.juice.hit_stop = cut_in_ticks - 1;
}

fn land(self: *Glove, scene: Scene) void {
    self.cut_in = false;
    const target = self.target orelse return;
    const spot = feet_of(scene, target);
    const from = spot + fixed.from_px(.{ @as(i32, self.side) * 8, 0 });
    const palm = 9 * fixed.one;
    if (self.act != .stomp) fight_hit.hit_objects_near(scene, spot, palm, .light);
    switch (self.act) {
        .home, .count => unreachable,
        .slap, .flick => switch (target) {
            .mob => |i| {
                if (!scene.mobs.alive(i)) return;
                const weight: combat.Weight = if (self.act == .flick) .heavy else .light;
                const slap: recipe.Id = if (self.back) .glove_slap_back else .glove_slap;
                const sound: recipe.Id = if (self.act == .flick) .glove_flick else slap;
                _ = fight_hit.hit_mob(scene, i, weight, self.damage, self.poise, from, sound);
                stack(scene, i);
                if (self.act == .flick) {
                    const body = body_of(scene.mobs, scene.player, target);
                    const side: f32 = @floatFromInt(self.side);
                    const flank = spot + fixed.from_floats(.{ side * body.half, 0 });
                    burst_rays(scene, flank, body.face, flick_rays, .screen);
                }
            },
            .dummy => {
                const side: i8 = if (self.side > 0) -1 else 1;
                fight_hit.hit_dummy(scene, side, self.damage, .light);
            },
            .object => {},
        },
        .stomp => {
            const full = self.count == 3;
            const scale: f32 = if (full) 1 else weapon_glove.stomp_scale[self.count];
            const base: f32 = @floatFromInt(self.damage);
            const damage: u16 = @intFromFloat(@round(base * scale));
            const radius = weapon_glove.stomp_radius[self.count];
            const stomped = stomps[self.count];
            scene.play_at(stomped, spot[0]);
            const rubble = rubble_gains[self.count];
            if (rubble > 0) scene.play_pitched(.glove_rubble, spot[0], rubble, 0);
            const reach = radius * fixed.one;
            _ = fight_hit.burst_at(scene, spot, reach, damage, self.poise, stomped);
            self.print = .{ .at = spot, .count = self.count };
            if (target == .mob) stack(scene, target.mob);
            burst_rays(scene, spot, 0, stomp_rays[self.count], .ground);
            const jolt: u8 = if (full) Juice.leap_shake_charged else Juice.leap_shake;
            scene.juice.shake = @max(scene.juice.shake, jolt);
        },
    }
    if (self.act != .slap) scene.juice.impact = fight_hit.impact_ticks;
}

/// a clap stack on mob i; the stack that fills it pins them all for the clap's wait, and a
/// pinned stack takes no more
fn stack(scene: Scene, i: usize) void {
    if (!scene.mobs.alive(i)) return;
    const carrier = Status.Carrier.mob(i);
    const most = Status.max_for(scene.mobs.kind[i], .clap);
    if (most == 0 or scene.statuses.stacks(carrier, .clap) >= most) return;
    scene.statuses.add(carrier, .clap, Status.rules.get(.clap).ticks, most);
    const stacks = scene.statuses.stacks(carrier, .clap);
    const x = scene.mobs.middle(i)[0];
    if (stacks == most) {
        scene.statuses.pin(carrier, .clap, clap_wait);
        scene.play_at(.glove_armed, x);
        return;
    }
    const pitch = stack_pitches[@min(stacks, stack_pitches.len) - 1];
    scene.play_pitched(.glove_stack, x, Mixer.full, pitch);
}

/// a mob's full clap stack: its pinned stacks drop together and two big gloves pop in
pub fn armed(mobs: *const Mobs, statuses: *const Status, i: usize) bool {
    const most = Status.max_for(mobs.kind[i], .clap);
    return most > 0 and statuses.stacks(Status.Carrier.mob(i), .clap) == most;
}

/// stacks run out: a full stack's pinned ones, dropping together, bring the double clap
pub fn dropped(self: *Glove, scene: Scene, drop: Status.Drop) void {
    if (drop.kind != .clap or drop.carrier == .player) return;
    const i = @backingInt(drop.carrier) - 1;
    if (drop.n != Status.max_for(scene.mobs.kind[i], .clap)) return;
    self.claps[i] = 1;
    scene.play_at(.glove_clap_in, scene.mobs.middle(i)[0]);
}

fn clap(scene: Scene, i: usize) void {
    if (!scene.mobs.alive(i)) return;
    const middle = scene.mobs.middle(i);
    const damage = weapon_glove.clap_damage;
    const poise = weapon_glove.clap_poise;
    _ = fight_hit.hit_mob(scene, i, .big, damage, poise, middle, .glove_clap);
    scene.juice.impact = fight_hit.impact_ticks;
    const body = body_of(scene.mobs, scene.player, .{ .mob = @intCast(i) });
    burst_rays(scene, scene.mobs.feet(i), body.face, clap_rays, .screen);
}

fn burst_rays(
    scene: Scene,
    at: @Vector(2, i32),
    height: f32,
    rays: Rays,
    plane: engine_particle.Plane,
) void {
    game_fx_particle.rays(scene.parts, at, height, rays.n, rays.start, rays.speed, plane);
    scene.play_at(.glove_glint, at[0]);
}

/// a respawn: the glove home, no clap coming
pub fn reset(self: *Glove, _: Context) void {
    self.* = .{};
}
