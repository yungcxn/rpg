//! Dreck in play (kb/design/weapons.txt Dreck): what is wiped on a foe, the dig into it, gunk

const std = @import("std");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const Rng = @import("engine:Rng.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const Splash = @import("../../art/weapon/dreck/Splash.zig");
const Gutting = @import("Dreck/Gutting.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Beat = @import("Beat.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const Scene = @import("../Scene.zig");
const Pool = @import("engine:data/pool.zig").Of;

const Dreck = @This();

blade: Blade = .{},
streaks: Pool(Streak, streaks_most) = .{},
splash: Splash = .{},
gutting: Gutting = .{},
tar: Tar = .{},
beat: Beat = .{},
// the mob a dig just gunked full, flashing snow while `full_left` runs (hit stop holds it)
full_mob: u8 = 0,
full_left: u8 = 0,

pub const streaks_most = 6;
const film_ticks = BladeBeat.film_ticks;

/// how the knife looks: filthy, or bright from the wipe
pub const Blade = struct {
    /// 0 to 1: how much of it is filthy
    dirt: f32 = 0.55,
    /// ticks it still shines
    shines: u8 = 0,

    const stabbed = 0.34;
    // what it always comes back to, by level: it was never washed
    const never_washed = [3]f32{ 0.55, 0.8, 1 };
    const creeps = 0.006;
    const bright_ticks = 120;

    /// px of the drip that hangs from its point `ticks` into the hold: three stages, each longer
    pub fn hangs(_: Blade, ticks: u32, level: u2) f64 {
        const stage_ticks = 16;
        const long = [4]f64{ 0, 5, 9, 13 };
        const stage: u32 = @min(2, ticks / stage_ticks);
        const share = @min(1, @as(f64, @floatFromInt(ticks - stage * stage_ticks)) / stage_ticks);
        const eased = share * share * (3 - 2 * share);
        const own = long[stage] + (long[stage + 1] - long[stage]) * eased;
        return own + @as(f64, @floatFromInt(level)) + 1;
    }

    fn step(blade: *Blade, level: u2) void {
        if (blade.shines > 0) {
            blade.shines -= 1;
            return;
        }
        const rests = never_washed[level];
        if (blade.dirt < rests) blade.dirt = @min(rests, blade.dirt + creeps);
    }

    fn fouls(blade: *Blade) void {
        blade.dirt = @min(1, blade.dirt + stabbed);
        blade.shines = 0;
    }

    fn wiped(blade: *Blade) void {
        blade.* = .{ .dirt = 0, .shines = bright_ticks };
    }
};

/// the filth wiped on a foe's own body, corner to corner
pub const Streak = struct {
    mob: u8 = 0,
    level: u2 = 0,
    /// it runs up to the right
    rightward: bool = true,
    /// ticks since the knife was laid on him, and those it stays
    age: u16 = 0,
    life: u16 = 0,

    pub const lasts = 300;
    // a stab went into it: it breaks up
    const breaks_up = 14;
    const wiped_ticks = 6 * film_ticks;
    // slow while it is on him, quick off his edge, as its beats (art/weapon/dreck/beats.zig)
    const slow_ticks = 4 * film_ticks;
    const slow_share = 0.58;

    pub fn live(streak: Streak) bool {
        return streak.age < streak.life;
    }

    /// 0 to 1: how far the knife has come over him
    pub fn drawn(streak: Streak) f64 {
        const age: f64 = @floatFromInt(streak.age + 1);
        if (age < slow_ticks) return slow_share * age / slow_ticks;
        const share = (age - slow_ticks) / (wiped_ticks - slow_ticks);
        return @min(1, slow_share + (1 - slow_share) * share);
    }

    /// 0 to 1: it breaks up and falls off him
    pub fn gone(streak: Streak) f64 {
        const left: f64 = @floatFromInt(streak.life -| streak.age);
        return 1 - @min(1, left / breaks_up);
    }

    // still wet, deep enough to stab into
    fn takes(streak: Streak) bool {
        return streak.live() and streak.life == lasts and streak.age >= wiped_ticks;
    }
};

/// level 3: the wipe went on over the ground; who treads in it sticks a step
const Tar = struct {
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    left: u16 = 0,
    stuck: std.StaticBitSet(entity_mob.max) = .empty,

    pub const long = 95;
    const deep = 5;
    const lasts = 66 * film_ticks;

    fn under(tar: *const Tar, feet: [2]f32) bool {
        return feet[0] >= @min(tar.from[0], tar.to[0]) and
            feet[0] <= @max(tar.from[0], tar.to[0]) and
            feet[1] >= @min(tar.from[1], tar.to[1]) - deep and
            feet[1] <= @max(tar.from[1], tar.to[1]) + deep;
    }
};

pub const full_flash_ticks = 4;
// the gunk a dig throws as it fills him: clots, their speed and lift
const full_clots = 12;
const full_clot_speed = 1.8;
const full_clot_lift = 1.5;

const gunk_salt = 0x400;
// percent a landed cut gunks the mob (the user 2026-12-08: low, never so rare it bores; untuned):
// a stab, each of the wipe's two strokes
const stab_percent = 20;
const wipe_percent = 50;
// stun stacks the plunge lays on the mob it lands in (all the stun holds: ~1.5 s)
const plunge_stun = 3;
// what a stab into the streak adds
const dig_damage = 10;

/// the wet streak on mob i
pub fn streak_on(self: *const Dreck, i: usize) ?*const Streak {
    for (&self.streaks.items) |*streak| if (streak.mob == i and streak.live()) return streak;
    return null;
}

fn digs(self: *const Dreck, move: combat.Move, i: usize) bool {
    if (fight_weapon_dreck.wipes(move) or move == .riposte) return false;
    return (self.streak_on(i) orelse return false).takes();
}

pub fn bite(self: *const Dreck, context: Context, base: u16, mob: ?usize, _: @Vector(2, i32)) Bite {
    const deep = if (mob) |i| self.digs(context.scene.player.move, i) else false;
    return .{ .damage = if (deep) base + dig_damage else base };
}

/// a cut landed on mob i: the wipe leaves its streak, a stab into one goes deep and gunks him
/// full; the plunge stuns, its impact held a tick longer a level up; the clinch holds, the
/// hamstring leaves the next wind up slow
pub fn cut(self: *Dreck, context: Context, blow: Blow) void {
    const scene = context.scene;
    const move = scene.player.move;
    const i = blow.mob;
    const deep = self.digs(move, i);
    if (!fight_weapon_dreck.wipes(move)) self.blade.fouls();
    // a shell or a shield stops the cut, not the filth; who rolls or flies away stays clean
    const under_it = blow.went_in or (scene.mobs.state[i] != .roll and !scene.mobs.aloft(i));
    if (fight_weapon_dreck.wipes(move) and under_it and scene.mobs.alive(i)) {
        self.wipes_on(scene, i);
    }
    if (!blow.went_in) return;
    const at = scene.mobs.middle(i);
    self.bleeds(scene, i, move, deep);
    if (move == .charged) scene.play_at(.dreck_screech, at[0]);
    if (deep) self.ends(i);
    if (!scene.mobs.alive(i)) return;
    if (move == .heavy or move == .heavy2 or move == .charged) self.gutting.finds(scene, i);
    if (move == .charged) {
        const max = Status.max_for(scene.mobs.kind[i], .stun);
        _ = scene.statuses.stun(.mob(i), max, plunge_stun);
        fight_hit.deepen(scene, combat.weight(move), scene.player.gain);
    }
    if (move == .lunge) {
        scene.mobs.grab(i, blow.from, fight_weapon_dreck.clinch_ticks);
        scene.play_at(.dreck_grab, at[0]);
    }
    if (move == .back_cut) {
        const limp = Status.max_for(scene.mobs.kind[i], .hamstrung);
        if (scene.statuses.inflict(i, .hamstrung, limp, 1)) scene.play_at(.dreck_snap, at[0]);
    }
    self.gunks(scene, i, move, deep);
}

// what a blow throws out of the wound: a splash, out of the streak clots and a smear behind him
fn bleeds(self: *Dreck, scene: Scene, i: usize, move: combat.Move, deep: bool) void {
    if (fight_weapon_dreck.wipes(move)) return;
    const level = scene.player.gain;
    const wound = Wound.of(scene, i);
    const ahead = ahead_of(scene.player.dir);
    const charged = move == .charged;
    var lean: f32 = if (charged) 20 else 38;
    if (deep) lean = 28;
    const side: f32 = if (ahead[0] == 0) -30 else lean * ahead[0];
    const way = -90 + side;
    const size: f32 = if (deep or charged) 1.35 else 0.7;
    const near = wound.wide * 0.35;
    const up = if (deep or charged) wound.high else wound.high * 0.6;
    const from = [2]f32{ wound.at[0] - near * ahead[0], wound.at[1] + ahead[1] };
    self.splash.pour(from, up, level, way, size);
    const n: f32 = @floatFromInt(level);
    const under = [2]f32{ wound.at[0], wound.at[1] + 2 };
    if (charged) self.splash.blot(under, 5.5 + 1.5 * n, level, .right, 50);
    if (!deep) return;
    const start = [2]f32{ wound.at[0], wound.at[1] + 3 };
    self.splash.smear(start, past(start, ahead, 21 + 9 * n), level, 3.5 + n, 46);
}

const Wound = struct {
    // the ground under it
    at: [2]f32,
    high: f32,
    wide: f32,

    fn of(scene: Scene, i: usize) Wound {
        const middle = scene.mobs.middle(i);
        const row = scene.mobs.row(i);
        return .{
            .at = fixed.px_float(.{ middle[0], scene.mobs.foot_y(i) }),
            .high = @floatFromInt(@min(24, 2 * row.feet_dy)),
            .wide = @floatFromInt(row.body[2]),
        };
    }
};

fn ahead_of(dir: SheetStrip.Dir) [2]f32 {
    return switch (dir) {
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
}

// `long` px on; up and down the ground is seen shorter
fn past(from: [2]f32, ahead: [2]f32, long: f32) [2]f32 {
    return .{ from[0] + ahead[0] * long, from[1] + ahead[1] * long * 0.6 };
}

// off the foe's edge the last of it flies and lies behind him, at level 3 the whole way on
fn wipes_off(self: *Dreck, scene: Scene) void {
    const level = scene.player.gain;
    const ahead = ahead_of(scene.player.dir);
    var over_one = false;
    for (&self.streaks.items) |*streak| {
        const just = streak.live() and streak.age <= Streak.wiped_ticks + film_ticks;
        if (!just or !scene.mobs.alive(streak.mob)) continue;
        const wound = Wound.of(scene, streak.mob);
        const from = [2]f32{ wound.at[0] + 6 * ahead[0], wound.at[1] + 3 };
        const long = ([3]f32{ 18, 28, Tar.long })[level];
        const wide = ([3]f32{ 2.6, 4, 7.5 })[level];
        const to = past(from, ahead, long);
        if (!over_one) {
            self.splash.smear(from, to, level, wide, if (level == 2) 66 else 56);
            if (level == 2) self.lays_tar(from, to);
        }
        over_one = true;
        self.splash.fling(from, wound.high, level, 2 + @as(usize, level) + 1, .{
            .way = std.math.radiansToDegrees(@as(f32, @floatCast(trig.atan2(ahead[1], ahead[0])))),
            .power = ([3]f32{ 1.1, 1.8, 2.8 })[level],
            .lift = 0.9,
            .radius = ([3]f32{ 1.2, 1.6, 2 })[level],
            .rests = 36,
        });
    }
    if (over_one) return;
    // on his own sleeve
    const feet = fixed.px_float(scene.player.feet_middle());
    self.splash.throw(.{
        .at = .{ feet[0] + 4 * ahead[0], feet[1] },
        .up = 8,
        .going = .{ 0.6 * ahead[0], 0 },
        .rising = 0.8,
        .radius = 1.2 + 0.3 * @as(f32, @floatFromInt(level)),
        .level = level,
        .rests = 30,
    });
}

fn lays_tar(self: *Dreck, from: [2]f32, to: [2]f32) void {
    self.tar = .{ .from = from, .to = to, .left = Tar.lasts };
    self.splash.swell(from, to, 2, &.{ 3, 5, 4, 6, 3 });
}

fn sticks(self: *Dreck, scene: Scene) void {
    if (self.tar.left == 0) return;
    self.tar.left -= 1;
    for (0..scene.mobs.n) |i| {
        if (self.tar.stuck.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const feet = fixed.px_float(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
        if (!self.tar.under(feet)) continue;
        self.tar.stuck.set(i);
        _ = scene.statuses.inflict(i, .slow, Status.max_for(scene.mobs.kind[i], .slow), 1);
    }
}

fn ends(self: *Dreck, i: usize) void {
    for (&self.streaks.items) |*streak| {
        if (streak.mob == i and streak.live()) streak.life = streak.age + Streak.breaks_up;
    }
}

fn wipes_on(self: *Dreck, scene: Scene, i: usize) void {
    for (&self.streaks.items) |*streak| if (streak.mob == i) {
        streak.life = 0;
    };
    self.streaks.take().* = .{
        .mob = @intCast(i),
        .level = scene.player.gain,
        .rightward = scene.player.dir != .left,
        .life = Streak.lasts,
    };
}

fn gunks(self: *Dreck, scene: Scene, i: usize, move: combat.Move, deep: bool) void {
    const level = 1 + @as(u3, scene.player.gain);
    const most = Status.max_of(scene.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const wiped = fight_weapon_dreck.wipes(move);
    const rolls: u32 = if (deep) most else @as(u32, 1) + @intFromBool(wiped);
    var took = false;
    for (0..rolls) |k| {
        const roll = Rng.hash(scene.tick, gunk_salt +% @as(u32, @intCast(i * 7 + k)));
        if (!deep and roll % 100 >= @as(u32, if (wiped) wipe_percent else stab_percent)) continue;
        took = scene.statuses.inflict(i, .gunk, most, 1);
    }
    if (!took) return;
    const at = scene.mobs.middle(i);
    const full = scene.statuses.stacks(Status.Carrier.mob(i), .gunk) == most;
    if (!deep or !full) return scene.play_at(.gunk_take, at[0]);
    scene.play_at(.gunk_full, at[0]);
    self.full_mob = @intCast(i);
    self.full_left = full_flash_ticks;
    const dy = scene.mobs.row(i).feet_dy;
    const feet = @Vector(2, i32){ at[0], at[1] + dy * fixed.one };
    const height: f32 = @floatFromInt(dy);
    scene.parts.burst(.grime, feet, height, full_clots, full_clot_speed, full_clot_lift);
}

/// mob i flashes snow: a dig just gunked it full
pub fn flashes(self: *const Dreck, i: usize) bool {
    return self.full_left > 0 and self.full_mob == i;
}

pub fn step(self: *Dreck, context: Context, _: ?[4]i32) void {
    self.full_left -|= 1;
    const scene = context.scene;
    self.blade.step(scene.player.gain);
    self.stays_on(scene.mobs);
    self.sticks(scene);
    if (scene.tick % film_ticks == 0) self.splash.step();
    const news = self.beat.step(scene.player, context.held == .dreck);
    self.gutting.step(scene, &self.splash, news);
    const ticks = news.runs orelse return;
    if (ticks.move == .heavy or ticks.move == .heavy2) {
        if (ticks.from == 0) self.gutting.seek(scene);
        self.gutting.lines_up(scene);
    }
    if (!fight_weapon_dreck.wipes(ticks.move)) return;
    const spec = scene.player.spec();
    const ends_at = spec.windup + spec.active;
    if (ticks.from > ends_at or ends_at >= ticks.until) return;
    self.blade.wiped();
    self.wipes_off(scene);
}

fn stays_on(self: *Dreck, mobs: *const Mobs) void {
    for (&self.streaks.items) |*streak| {
        if (!streak.live()) continue;
        streak.age += 1;
        if (!mobs.alive(streak.mob)) streak.life = 0;
    }
}
