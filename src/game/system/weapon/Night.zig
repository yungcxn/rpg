//! the werewolf's night in the run: it lies where he smeared it, blinds foes, hides him, closes

const Night = @This();

// a blot was laid since the last reset: only then anything here can be live
awake: bool = false,
blots: [blots_most]Blot = @splat(.{}),
next_blot: u8 = 0,
fist: NightFist = .{},
slashes: [slashes_most]Slash = @splat(.{}),
next_slash: u8 = 0,
motes: [motes_most]Mote = @splat(.{}),
next_mote: u8 = 0,
blinds: Blinds = .{},
/// the level it was last drawn at, from 1
level: u2 = 1,
gather: Gather = .{},
beat: Beat = .{},

const std = @import("std");
const fresh = @import("fresh.zig");
const Rng = @import("engine:Rng.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf_night = @import("../../fight/form/wolf/night.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const entity_mob = @import("../../entity/mob.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Blinds = @import("../../entity/Blinds.zig");
const Player = @import("../../Player.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const night_din = @import("Night/din.zig");
const NightFist = @import("Night/Fist.zig");
const Mote = @import("Night/Mote.zig");

const Fx = wolf_pack.Of(.nightfx);

pub const blots_most = 40;
const slashes_most = 12;
const motes_most = 48;
/// ticks a blot lies there before it draws in by itself
const lies_ticks = 1200;
// a share of itself a blot grows by and draws in by each tick
const grows = 0.163;
const draws_in = 0.894;
const gone_under = 1.5;
/// a circle on the ground is seen this much flatter
pub const flat = 2.1;
/// px a light's night lies ahead of his feet
const smear_ahead = 28;
/// ticks a foe out of the night again gropes on, and one he ran through
const blind_after = 12;
const blind_run = 40;
const gropes_every = 48;
const gropes_px = 14;
/// px round the blot a throw spills, what each level adds, its ticks
const spill_px = 12;
const spill_more = 3;
const spill_ticks = 36;
/// subpixels a tick a foe is drawn into his arms at most
const draws_foe = 4 * fixed.one;

/// one round piece of the night; they run together
pub const Blot = struct {
    /// px on the ground
    at: [2]f32 = .{ 0, 0 },
    /// px round it now and grown
    now: f32 = 0,
    full: f32 = 0,
    age: u16 = 0,
    lasts: u16 = 0,
    /// thrown away with a blow: nobody is lost in it
    spent: bool = false,

    pub fn live(self: *const Blot) bool {
        return self.now > gone_under;
    }

    // within `share` of it from its middle
    fn holds(self: *const Blot, at: [2]f32, share: f32) bool {
        if (!self.live() or self.spent) return false;
        const across = at[0] - self.at[0];
        const down = (at[1] - self.at[1]) * flat;
        const round = self.now * share;
        return across * across + down * down < round * round;
    }

    pub fn step(self: *Blot) void {
        if (self.now == 0) return;
        self.age += 1;
        const more = (self.full - self.now) * grows;
        self.now = if (self.age >= self.lasts) self.now * draws_in else self.now + more;
        if (self.now <= gone_under and self.age > 4) self.now = 0;
    }
};

/// three cuts torn past who was struck, once
const Slash = struct {
    at: @Vector(2, i32) = .{ 0, 0 },
    /// px over the ground
    up: i32 = 0,
    strip: Fx.Move = .slash,
    level: u2 = 1,
    flip: bool = false,
    age: u16 = std.math.maxInt(u16),

    pub fn shown(self: *const Slash) ?wolf_pack.Strip {
        if (self.age >= Fx.ticks(self.strip, self.level, .right)) return null;
        return Fx.strip(self.strip, self.level, .right);
    }
};

// the night as it lay when he opened his arms, and who stood in it
const Gather = struct {
    from: [blots_most]Blot = @splat(.{}),
    held: Mobs.Set = .empty,
    foe_from: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
    /// it had night to gather
    full: bool = false,
};

pub fn reset(self: *Night, _: Context) void {
    if (self.awake) fresh.put(self);
}

/// the point is in the night, px
pub fn holds(self: *const Night, at: [2]f32) bool {
    for (&self.blots) |*blot| if (blot.holds(at, 1)) return true;
    return false;
}

// at its edge he is still seen: a light alone does not hide him, he steps into it
/// mob i stands in his night
pub fn dims(self: *const Night, mobs: *const Mobs, i: usize) bool {
    return self.awake and self.swallows(fixed.to_float(mobs.feet(i)));
}

fn swallows(self: *const Night, at: [2]f32) bool {
    for (&self.blots) |*blot| if (blot.holds(at, 0.75)) return true;
    return false;
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Night, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .night or player.mode != .attack) return box;
    const blow = fight_form_wolf_night.blow_at(player.move, player.mode_ticks, player.gain) orelse
        return null;
    const at = fixed.px(player.feet_middle());
    // a foe stands up from its feet: up and down the field is seen shorter
    const deep = @divTrunc(blow.reach * 3, 4);
    const side = blow.side;
    return switch (player.dir) {
        .right => .{ at[0], at[1] - side - 4, blow.reach, 2 * side },
        .left => .{ at[0] - blow.reach, at[1] - side - 4, blow.reach, 2 * side },
        .down => .{ at[0] - side, at[1], 2 * side, deep },
        .up => .{ at[0] - side, at[1] - deep, 2 * side, deep },
    };
}

/// a throw is as heavy as the stages he gathered
pub fn bite(
    self: *const Night,
    context: Context,
    base: u16,
    _: ?usize,
    _: @Vector(2, i32),
) Bite {
    const player = context.scene.player;
    const thrown = player.move == fight_form_wolf_night.throws and self.gather.full;
    const stages: u16 = if (thrown) player.beast.how.count else 0;
    const more = fight_form_wolf_night.stage_harm * stages;
    return .{ .damage = base + more, .sound = night_din.hit_id(player.move, player.gain) };
}

pub fn cut(self: *Night, context: Context, blow: Blow) void {
    const scene = context.scene;
    const player = scene.player;
    self.awake = true;
    self.level = player.gain + 1;
    if (!blow.went_in) return;
    self.slash(scene, blow.mob, switch (player.dir) {
        .right, .left => .slash,
        .down => .slash_down,
        .up => .slash_up,
    }, player.dir == .left);
    if (player.move == fight_form_wolf_night.drags) self.blinded(scene, blow.mob, blind_run);
}

pub fn step(self: *Night, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .night;
    player.beast.dark = false;
    if (!self.awake and !his) return;
    const news = self.beat.step(player, his);
    if (news.ended) |move| self.ends(scene, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.act(scene, span.move, @intCast(tick));
    };
    if (!self.awake) return;
    // in another hand it draws in
    if (!his) self.fades();
    for (&self.blots) |*blot| blot.step();
    for (&self.slashes) |*one| one.age +|= 1;
    for (&self.motes) |*mote| mote.step();
    self.closes(scene);
    self.smokes(scene);
    self.finds(scene);
    const feet = fixed.to_float(player.feet_middle());
    if (his and self.swallows(feet)) {
        player.beast.dark = true;
        if (self.blinds.hides == null) self.blinds.hides = player.feet_middle();
    } else self.blinds.hides = null;
}

fn ends(self: *Night, scene: Scene, move: combat.Move) void {
    if (move == fight_form_wolf_night.drags) night_din.say(scene, "stops", self.level - 1);
    if (move == fight_form_wolf_night.gathers) {
        // let go or broken off: what was on its way to him is gone
        if (self.gather.full) self.fades();
        self.gather.held = .empty;
    }
    if (move == fight_form_wolf_night.throws) self.gather.full = false;
}

fn act(self: *Night, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    night_din.moves(scene, move, tick);
    switch (fight_form_wolf_night.act_of(move) orelse return) {
        .drags => {
            if (tick % fight_form_wolf_night.drag_every != 0) return;
            const behind = ahead_of(player, -4);
            const round = fight_form_wolf_night.drag_blot[player.gain];
            // no two alike: the band's edge is torn, not ruled
            const uneven = ([_][2]f32{ .{ 1, 1 }, .{ -1, 0.82 }, .{ 3, 1.1 }, .{ 0, 0.9 } })[
                tick / fight_form_wolf_night.drag_every % 4
            ];
            const at = .{ behind[0], behind[1] + uneven[0] };
            self.lay(scene, at, round * uneven[1], lies_ticks);
        },
        .calls => if (tick == fight_form_wolf_night.called_at) self.calls(scene),
        .gathers => self.gathers(scene, tick),
        .first, .second, .third, .throws => {
            const blow = fight_form_wolf_night.blow_at(move, tick, player.gain) orelse return;
            if (blow.at != tick) return;
            night_din.lands(scene, move);
            if (move == fight_form_wolf_night.throws) self.spills(scene) else self.smears(scene);
        },
    }
}

fn ahead_of(player: *const Player, px: f32) [2]f32 {
    const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
    const feet = fixed.to_float(player.feet_middle());
    // up and down the field is seen shorter
    const far: @Vector(2, f32) = .{ px, px * 0.75 };
    return feet + way * far;
}

fn lay(self: *Night, scene: Scene, at: [2]f32, round: f32, lasts: u16) void {
    self.awake = true;
    self.level = scene.player.gain + 1;
    self.blots[self.next_blot] = .{
        .at = at,
        .now = round * 0.3,
        .full = round,
        .lasts = lasts,
    };
    self.next_blot = (self.next_blot + 1) % blots_most;
}

// three blots that run together and a few rags off them
fn smears(self: *Night, scene: Scene) void {
    const player = scene.player;
    const x, const y = ahead_of(player, smear_ahead);
    const side: f32 = if (player.dir == .left) -1 else 1;
    const share = 0.8 + 0.16 * @as(f32, @floatFromInt(player.gain + 1));
    for ([_][3]f32{ .{ 0, 0, 17 }, .{ -13, 3, 12 }, .{ 12, -3, 12 } }) |one| {
        self.lay(scene, .{ x + one[0] * side, y + one[1] }, one[2] * share, lies_ticks);
    }
    const parts = scene.parts;
    for (0..@as(usize, self.level) + 2) |nth| {
        const at = [3]f32{ x + parts.range(-14, 14), y + parts.range(-3, 5), 3 };
        self.rag(scene, at, .{ parts.range(-0.1, 0.1), 0.3 }, nth % 2 == 1);
    }
}

fn spills(self: *Night, scene: Scene) void {
    self.awake = true;
    const player = scene.player;
    const level: f32 = @floatFromInt(player.gain + 1);
    const slot = self.next_blot;
    const x, const y = ahead_of(player, 34);
    self.lay(scene, .{ x, y + 1 }, spill_px + spill_more * level, spill_ticks);
    self.blots[slot].spent = true;
    const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
    for (0..6) |nth| {
        const off = ahead_of(player, 18 + 4 * @as(f32, @floatFromInt(nth)));
        self.rag(scene, .{ off[0], off[1] + 2, 6 }, .{ way[0] * 0.5, 0.4 }, true);
    }
    scene.juice.shake = @max(scene.juice.shake, 6 + 2 * @as(u8, self.level));
}

fn rag(self: *Night, scene: Scene, at: [3]f32, drift: [2]f32, big: bool) void {
    const wisps = [4]Fx.Move{ .wisp0, .wisp1, .wisp2, .wisp3 };
    const rags = [4]Fx.Move{ .rag0, .rag1, .rag2, .rag3 };
    const which = scene.parts.rand() % 4;
    self.motes[self.next_mote] = .{
        .at = at,
        .drift = drift,
        .strip = if (big) rags[which] else wisps[which],
        .level = self.level,
        .age = 0,
    };
    self.next_mote = (self.next_mote + 1) % motes_most;
}

// a rag comes off the night now and then, off the third's more and higher
fn smokes(self: *Night, scene: Scene) void {
    const comes = switch (self.level) {
        1 => scene.tick % 12 == 0,
        2 => scene.tick % 8 == 0,
        else => scene.tick % 4 == 0,
    };
    if (!comes) return;
    const blot = &self.blots[scene.parts.rand() % blots_most];
    if (!blot.live()) return;
    const parts = scene.parts;
    const x = blot.at[0] + parts.range(-0.8, 0.8) * blot.now;
    const y = blot.at[1] + parts.range(-0.7, 0.7) * blot.now / flat;
    const rises = ([3]f32{ 0.13, 0.15, 0.3 })[self.level - 1];
    const big = self.level == 3 and scene.tick % 8 == 0;
    self.rag(scene, .{ x, y, 1 }, .{ parts.range(-0.1, 0.05), rises }, big);
}

fn slash(self: *Night, scene: Scene, i: usize, strip: Fx.Move, flip: bool) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    self.slashes[self.next_slash] = .{
        .at = .{ middle[0], foot },
        .up = @divTrunc(foot - middle[1], fixed.one) - 7,
        .strip = strip,
        .level = self.level,
        .flip = flip,
        .age = 0,
    };
    self.next_slash = (self.next_slash + 1) % slashes_most;
}

fn blinded(self: *Night, scene: Scene, i: usize, ticks: u16) void {
    const blinds = &self.blinds;
    if (blinds.left[i] == 0) blinds.goal[i] = scene.mobs.middle(i);
    blinds.left[i] = @max(blinds.left[i], ticks);
}

// who stands in it sees nothing and gropes about where it is
fn finds(self: *Night, scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        const left = &self.blinds.left[i];
        left.* -|= 1;
        if (!scene.mobs.alive(i)) {
            left.* = 0;
            continue;
        }
        if (self.holds(fixed.to_float(ground(scene, i)))) self.blinded(scene, i, blind_after);
        if (left.* == 0 or (scene.tick + 7 * i) % gropes_every != 0) continue;
        const way = Mobs.way_of(Rng.hash(scene.tick, @intCast(i)));
        self.blinds.goal[i] = scene.mobs.middle(i) + fixed.scale(way, gropes_px * fixed.one);
    }
}

fn ground(scene: Scene, i: usize) @Vector(2, i32) {
    return .{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) };
}

/// all of it draws in from now on
fn fades(self: *Night) void {
    for (&self.blots) |*blot| blot.lasts = @min(blot.lasts, blot.age);
}

// the claws stand up round all of it that lies in sight of him
fn calls(self: *Night, scene: Scene) void {
    const box = self.around(scene) orelse return;
    self.fist = .{
        .at = .{ (box[0] + box[1]) / 2, (box[2] + box[3]) / 2 },
        .half = .{ (box[1] - box[0]) / 2, (box[3] - box[2]) / 2 },
        .level = scene.player.gain + 1,
        .age = 0,
    };
    night_din.say(scene, "stands", scene.player.gain);
    for (0..self.fist.count()) |nth| {
        const at = fixed.from_floats(self.fist.foot(nth));
        scene.parts.burst(.clod, at, 1, 2, 0.8, 1.2);
    }
    scene.juice.shake = @max(scene.juice.shake, 5);
}

// px left, right, top, bottom of the night, null: there is none
fn around(self: *const Night, scene: Scene) ?[4]f32 {
    const feet = fixed.to_float(scene.player.feet_middle());
    var out: ?[4]f32 = null;
    for (&self.blots) |*blot| {
        if (!blot.live() or blot.spent) continue;
        if (@abs(blot.at[0] - feet[0]) > in_sight_px) continue;
        const low = blot.now / flat;
        const own = [4]f32{
            blot.at[0] - blot.now, blot.at[0] + blot.now, blot.at[1] - low, blot.at[1] + low,
        };
        const box = out orelse own;
        out = .{
            @min(box[0], own[0]), @max(box[1], own[1]),
            @min(box[2], own[2]), @max(box[3], own[3]),
        };
    }
    return out;
}
const in_sight_px = 160;

// shut: who stands in the night is thrown to its middle, a small one broken, the night used up
fn closes(self: *Night, scene: Scene) void {
    if (!self.fist.live()) return;
    self.fist.age += 1;
    if (self.fist.age != fight_form_wolf_night.closes_after) return;
    const level: usize = self.fist.level - 1;
    const middle = fixed.from_floats(self.fist.at);
    night_din.say_from(scene, "closes", level, middle);
    fight_hit.hit_objects_where(scene, .big, @as(*const Night, self), holds);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !self.holds(fixed.to_float(ground(scene, i)))) continue;
        const harm = fight_form_wolf_night.closed_harm(level);
        const small = scene.mobs.row(i).heft == .small;
        const taken = if (small) @max(harm, scene.mobs.hp[i]) else harm;
        self.blinds.left[i] = 0;
        self.slash(scene, i, .slash, scene.mobs.middle(i)[0] > middle[0]);
        // struck from the far side: it goes to the middle
        const from = scene.mobs.middle(i) * @as(@Vector(2, i32), @splat(2)) - middle;
        _ = fight_hit.hit_mob(scene, i, .big, taken, 3, from, null);
    }
    scene.juice.shake = @max(scene.juice.shake, 8 + 2 * @as(u8, self.fist.level));
    self.fades();
}

// stage by stage the night runs into his arms and brings who stands in it, a big one half the way
fn gathers(self: *Night, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain: usize = player.gain;
    const opens = fight_form_wolf_night.opens(gain);
    const held = &self.gather;
    if (tick == 0) {
        held.full = self.around(scene) != null;
        for (&held.from, &self.blots) |*from, *blot| {
            from.at = blot.at;
            from.now = blot.now;
            from.spent = blot.spent;
        }
        held.held = .empty;
        for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or !self.holds(fixed.to_float(ground(scene, i)))) continue;
            held.held.set(i);
            held.foe_from[i] = scene.mobs.middle(i);
        }
    }
    if (!held.full or tick < opens) return;
    const stages = gain + 1;
    const stage_ticks = fight_form_wolf_night.stage_ticks;
    const into: f32 = @floatFromInt(tick - opens);
    const whole: f32 = @floatFromInt(stages * stage_ticks);
    for (0..stages) |stage| {
        if (tick == opens + stage * stage_ticks) night_din.gathers(scene, stage + 1);
    }
    const share = @min(1, into / whole);
    if (into > 0 and into < whole and tick % 4 == 0) {
        const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
        const off = ahead_of(player, scene.parts.range(14, 34));
        const at = [3]f32{ off[0], off[1] + 2, scene.parts.range(2, 8) };
        self.rag(scene, at, .{ -way[0] * 0.8, 0.25 }, tick % 8 == 0);
    }
    const arms = ahead_of(player, 8);
    for (&self.blots, &held.from) |*blot, *from| {
        if (!from.live() or from.spent) continue;
        blot.at[0] = std.math.lerp(from.at[0], arms[0], share);
        blot.at[1] = std.math.lerp(from.at[1], arms[1], share);
        blot.now = from.now * (1 - share * 0.82);
        blot.full = blot.now;
    }
    var pulled = held.held.iterator(.{});
    while (pulled.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        const big = scene.mobs.row(i).heft != .small;
        const reach: f32 = if (big) 34 else 30 + 5 * @as(f32, @floatFromInt(stages));
        const to = fixed.from_floats(ahead_of(player, reach));
        const along = if (big) share * 0.5 else share;
        const amount: i32 = @intFromFloat(along * @as(f32, fixed.one));
        const at = held.foe_from[i] + fixed.scale(to - held.foe_from[i], amount);
        foe.hold(scene, i, at, draws_foe);
    }
}

test {
    _ = @import("test_night.zig");
}
