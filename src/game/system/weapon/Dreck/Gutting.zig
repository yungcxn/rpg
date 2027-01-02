//! the haul in play: who is hooked, dragged, torn open and lashed, and the rope that comes out

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const fight_weapon_dreck = @import("../../../fight/weapon/dreck.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const BladeBeat = @import("../../../art/weapon/BladeBeat.zig");
const Innards = @import("../../../art/weapon/dreck/Innards.zig");
const Splash = @import("../../../art/weapon/dreck/Splash.zig");
const dreckknife = @import("../../../art/weapon/dreckknife.zig");
const haul = @import("../../../art/weapon/dreck/haul.zig");
const wield = @import("../../../player/wield.zig");
const fight_hit = @import("../../fight/hit.zig");
const foe = @import("../foe.zig");
const dreck_din = @import("din.zig");
const Beat = @import("../Beat.zig");
const Scene = @import("../../Scene.zig");
const Player = @import("../../../Player.zig");

const Gutting = @This();

/// the one on his hook, and those before it that still lie there; the oldest goes for a new one
ropes: [2]Innards = @splat(.{}),
// the one of them he holds
on_hook: ?u1 = null,
// whom the stab found, null: it found none it can haul at
found: ?u8 = null,
mob: u8 = 0,
// whom the heavy turned to, and the px a tick he sidesteps onto its line
sought: ?u8 = null,

const film_ticks = BladeBeat.film_ticks;
/// px from his feet to the near side of a foe the heavy turns to, by level
const seeks = [3]i32{ 30, 34, 38 };
const sidestep_most = fixed.sub(1.4);
// from his feet to its near side as the stab goes in
const arms_length = 14 * fixed.one;
// what tearing it out hurts: one he drags, a big one
const tear_damage = [2]u16{ 10, 20 };
const tear_poise = 2;
const tear_kick = 3.4;
// level 3: the torn end comes down on all it meets
const lash_damage = 20;
const lash_poise = 3;
const lash_long = 66;
const lash_half = 12;
// up and down the ground is seen shorter
const seen_short = 0.62;

/// the heavy begins: he turns to the nearest foe in short range, none there: he stabs as he stands
pub fn seek(self: *Gutting, scene: Scene) void {
    self.sought = null;
    const from = scene.player.feet_middle();
    var nearest = seeks[scene.player.gain] * fixed.one;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const off = fixed.len(stands(scene.mobs, i) - from) - half_of(scene.mobs, i);
        if (off > nearest) continue;
        nearest = off;
        self.sought = @intCast(i);
    }
    const i = self.sought orelse return;
    scene.player.dir = toward(stands(scene.mobs, i) - from);
}

fn stands(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    return .{ mobs.middle(i)[0], mobs.foot_y(i) };
}

fn half_of(mobs: *const Mobs, i: usize) i32 {
    return @divTrunc(mobs.row(i).body[2] * fixed.one, 2);
}

fn toward(way: @Vector(2, i32)) SheetStrip.Dir {
    if (@abs(way[0]) >= @abs(way[1])) return if (way[0] < 0) .left else .right;
    return if (way[1] < 0) .up else .down;
}

/// while he draws the knife back he steps onto the line of whom he turned to, and near enough
pub fn lines_up(self: *const Gutting, scene: Scene) void {
    const i = self.sought orelse return;
    const player = scene.player;
    if (!scene.mobs.alive(i) or player.mode_ticks >= player.spec().windup) return;
    const off = stands(scene.mobs, i) - player.feet_middle();
    const way = player.dir.way();
    const along = @reduce(.Add, off * way);
    const short = std.math.clamp(along - half_of(scene.mobs, i) - arms_length, 0, sidestep_most);
    const across = off - way * @as(@Vector(2, i32), @splat(along));
    const most: @Vector(2, i32) = @splat(sidestep_most);
    const aside = std.math.clamp(across, -most, most);
    player.move_by(aside + way * @as(@Vector(2, i32), @splat(short)), scene.solid);
}

/// the stab or the plunge went into mob i
pub fn finds(self: *Gutting, scene: Scene, i: usize) void {
    self.found = if (scene.mobs.alive(i)) @intCast(i) else null;
}

/// what runs each tick he has Dreck in hand
pub fn step(self: *Gutting, scene: Scene, splash: *Splash, news: Beat.News) void {
    if (news.ended) |move| if (fight_weapon_dreck.hauls(move) != null) self.lets_go();
    if (news.runs) |ticks| self.runs(scene, splash, ticks);
    self.pays(scene);
    if (scene.tick % film_ticks != 0) return;
    const led = self.leads(scene);
    for (&self.ropes, 0..) |*rope, nth| {
        if (!rope.live) continue;
        const lay = rope.slapped;
        rope.step(if (self.holds(nth)) led else null);
        dreck_din.lies(scene, rope, lay);
    }
}

fn runs(self: *Gutting, scene: Scene, splash: *Splash, ticks: Beat.Span) void {
    const player = scene.player;
    if (wield.hauling(player)) |film| {
        for (ticks.from..ticks.until) |tick| self.hauls(scene, splash, &film, @intCast(tick));
        return;
    }
    const i = self.found orelse return;
    const stab = ticks.move == .heavy or ticks.move == .heavy2 or ticks.move == .charged;
    if (!stab) {
        self.found = null;
        return;
    }
    const spec = player.spec();
    if (player.mode_ticks < spec.windup + spec.active) return;
    self.found = null;
    if (!scene.mobs.alive(i)) return;
    self.hooks(scene, i, ticks.move == .charged);
}

fn hooks(self: *Gutting, scene: Scene, i: u8, deep: bool) void {
    const big = !foe.light(scene.mobs, i);
    // about something no hand stops: the stab was all
    if (!big and !foe.takes(scene, i)) return;
    self.mob = i;
    const kind: haul.Kind = .{ .big = big, .deep = deep };
    scene.player.follow(fight_weapon_dreck.hauling(kind));
    const older = self.ropes[1].age > self.ropes[0].age or !self.ropes[1].live;
    const nth: u1 = @intFromBool(older and self.ropes[0].live);
    const size: f64 = (if (big) @as(f64, 1.35) else 1) * (if (deep) @as(f64, 1.12) else 1);
    self.on_hook = nth;
    self.ropes[nth].hooks(
        if (scene.mobs.row(i).bleeds == .oil) .cables else .guts,
        scene.player.gain,
        size,
        hook_at(scene.player),
        self.wound_at(scene),
    );
}

fn hauls(self: *Gutting, scene: Scene, splash: *Splash, film: *const haul.Film, tick: u16) void {
    const player = scene.player;
    const frame = tick / film_ticks;
    const starts = tick % film_ticks == 0;
    if (tick == 0) self.opens(scene, splash);
    if (self.hauled(scene)) |what| dreck_din.hauls(scene, what, film, tick);
    if (starts and frame == film.turns) player.dir = player.dir.opposite();
    const gives = starts and frame == film.gives;
    if (frame < film.gives and !self.keeps(scene, film.at(tick))) return self.slips(scene);
    if (gives and !scene.mobs.alive(self.mob)) return self.slips(scene);
    if (gives) self.tears(scene, splash);
    if (starts and film.lashes == frame) self.lashes(scene);
    if (starts and frame == film.lets_go) self.lets_go();
}

// null: nothing hangs on his hook
fn hauled(self: *const Gutting, scene: Scene) ?dreck_din.Hauled {
    const nth = self.on_hook orelse return null;
    return .{
        .level = scene.player.gain,
        .big = !foe.light(scene.mobs, self.mob),
        .kind = self.ropes[nth].kind,
    };
}

// the hook bites: the first of it comes out with a splash
fn opens(self: *const Gutting, scene: Scene, splash: *Splash) void {
    self.pours(scene, splash, 0.7);
}

fn pours(self: *const Gutting, scene: Scene, splash: *Splash, size: f32) void {
    const wound = self.wound_at(scene);
    const way: f32 = switch (toward(scene.player.feet_middle() - scene.mobs.middle(self.mob))) {
        .right => -40,
        .left => -140,
        .up, .down => -90,
    };
    const at = [2]f32{ @floatCast(wound[0]), @floatCast(wound[1]) };
    splash.pour(at, @floatCast(wound[2]), scene.player.gain, way, size);
}

// he still has it: a small one comes after him, a big one stands and cannot strike
fn keeps(self: *const Gutting, scene: Scene, frame: *const haul.Frame) bool {
    const i = self.mob;
    if (!scene.mobs.alive(i)) return false;
    if (!foe.light(scene.mobs, i)) {
        foe.wind(scene, i, film_ticks + 1);
        scene.mobs.grab(i, scene.player.feet_middle(), film_ticks + 1);
        return true;
    }
    const step_px: f32 = @floatCast(frame.drags / film_ticks);
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.from_float(step_px)));
    foe.hold(scene, i, scene.mobs.middle(i) + way, fixed.from_float(step_px));
    return foe.gripped(scene.mobs, i);
}

// it is dead, or got away: the rope falls between them and he stands
fn slips(self: *Gutting, scene: Scene) void {
    self.lets_go();
    scene.player.set_mode(.idle);
}

fn tears(self: *Gutting, scene: Scene, splash: *Splash) void {
    const i = self.mob;
    self.pours(scene, splash, 1.35);
    if (self.on_hook) |nth| self.ropes[nth].gives(tear_kick);
    const big = !foe.light(scene.mobs, i);
    const harm = combat.leveled(tear_damage[@intFromBool(big)], scene.player.gain);
    const from = scene.player.feet_middle();
    _ = fight_hit.hit_mob(scene, i, .heavy, harm, tear_poise, from, null);
    fight_hit.deepen(scene, .heavy, scene.player.gain);
}

fn lashes(self: *const Gutting, scene: Scene) void {
    const player = scene.player;
    const harm = combat.leveled(lash_damage, player.gain);
    const from = player.feet_middle();
    const sideways = player.dir == .left or player.dir == .right;
    const short: f32 = if (sideways) 1 else seen_short;
    const long: i32 = @intFromFloat(lash_long * short);
    const feet = fixed.px(from);
    const box: [4]i32 = switch (player.dir) {
        .right => .{ feet[0] + 6, feet[1] - lash_half, long, 2 * lash_half },
        .left => .{ feet[0] - 6 - long, feet[1] - lash_half, long, 2 * lash_half },
        .down => .{ feet[0] - lash_half, feet[1] + 4, 2 * lash_half, long },
        .up => .{ feet[0] - lash_half, feet[1] - 4 - long, 2 * lash_half, long },
    };
    var struck: Mobs.Set = .empty;
    if (scene.mobs.alive(self.mob)) struck.set(self.mob);
    var meets = scene.mobs.meet(box, .base, &struck);
    var landed = false;
    while (meets.next()) |i| {
        if (fight_hit.hit_mob(scene, i, .heavy, harm, lash_poise, from, null)) landed = true;
    }
    if (landed) if (self.hauled(scene)) |what| dreck_din.cracks(scene, what);
    fight_hit.hit_objects(scene, box, .heavy);
    fight_hit.jar(scene, .heavy);
}

/// the rope leaves the knife and comes to lie: between the two, lashed on ahead of him
fn lets_go(self: *Gutting) void {
    self.found = null;
    const nth = self.on_hook orelse return;
    self.on_hook = null;
    const rope = &self.ropes[nth];
    const first = rope.strand(0);
    const near = first[0].at;
    const far = first[first.len - 1].at;
    rope.drops(.{ (near[0] + far[0]) / 2, (near[1] + far[1]) / 2 + 3 });
}

fn leads(self: *const Gutting, scene: Scene) ?Innards.Led {
    _ = self.on_hook orelse return null;
    const film = wield.hauling(scene.player) orelse return null;
    const frame = film.at(scene.player.mode_ticks);
    const way = scene.player.dir.way();
    const short: f64 = if (way[0] == 0) seen_short else 1;
    return .{
        .hook = hook_at(scene.player),
        .wound = self.wound_at(scene),
        .whip = if (frame.rope == .whips) .{
            .turned = frame.whips,
            .ahead = .{ @floatFromInt(way[0]), @as(f64, @floatFromInt(way[1])) * short },
        } else null,
    };
}

// how much of it is out now
fn pays(self: *Gutting, scene: Scene) void {
    const nth = self.on_hook orelse return;
    const film = wield.hauling(scene.player) orelse return;
    const rope = &self.ropes[nth];
    const far = Innards.distance(hook_at(scene.player), self.wound_at(scene));
    rope.out = switch (film.at(scene.player.mode_ticks).rope) {
        .none => rope.out,
        .pays => @min(rope.long, @max(9, @max(rope.out, far * 1.15))),
        .taut => far,
        .trails, .whips, .lies => @min(rope.long, rope.out + 4.0 / @as(f64, film_ticks)),
    };
}

/// where the rope leaves him, the knife's point or his shoulder
pub fn hook_at(player: *const Player) [3]f64 {
    const feet = fixed.px_float(player.feet_middle());
    const film = wield.hauling(player) orelse return .{ feet[0], feet[1], 9 };
    const view = wield.hooked_view(player);
    const off = haul.leaves(film.at(player.mode_ticks), view, dreckknife.reach[player.gain]);
    const way: f64 = if (player.dir == .left) -1 else 1;
    return .{ feet[0] + way * off[0], feet[1], off[1] };
}

/// its chest or belly, on the side he stands on
pub fn wound_at(self: *const Gutting, scene: Scene) [3]f64 {
    const mobs = scene.mobs;
    const row = mobs.row(self.mob);
    const at = fixed.px_float(stands(mobs, self.mob));
    const high: f64 = @floatFromInt(@min(24, 2 * row.feet_dy));
    const off = scene.player.feet_middle() - stands(mobs, self.mob);
    const wide: f64 = @floatFromInt(row.body[2]);
    const aside: f64 = switch (toward(off)) {
        .right => 0.3 * wide,
        .left => -0.3 * wide,
        .up, .down => 0,
    };
    return .{ at[0] + aside, at[1] + 0.5, 0.5 * high };
}

/// whether any of it is in the air or lies there
pub fn clean(self: *const Gutting) bool {
    return !self.ropes[0].live and !self.ropes[1].live;
}

/// it is the one on his hook
pub fn holds(self: *const Gutting, nth: usize) bool {
    return self.on_hook != null and self.on_hook.? == nth;
}
