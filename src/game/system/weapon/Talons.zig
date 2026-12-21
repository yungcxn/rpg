//! the vampire's talons: the rake's shine, smear and cuts, what bleeds; the bite's leap and cling

// the bitten mob and the tick of the move it was caught on, while the bite clings
bitten: u8 = 0,
clung_at: u32 = 0,
// the stacks this bite may still drink: a wound each on the mob it caught, three at most
bite_share: u8 = 0,
// times this bite sank in again
chewed: u8 = 0,
// the rakes landed lately, drawn as the mockups drew them (view/form/vampire/talons.zig); a new
// one takes the oldest's place
marks: [mark_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the last rake's hand paths, its smear
sweep: Sweep = .{},
// the bite's leap: its feet at the launch and the body's last spots (px, newest first), its ghosts
leap_from: [2]f32 = .{ 0, 0 },
leap_trail: [leap_trail_len][2]f32 = @splat(.{ 0, 0 }),
// the drain: the mob it drinks from (none_drained: no wounded mob in reach), the drops flying
// from its wounds into the palm, the drops caught since it began (a stack every few)
drained: u8 = none_drained,
drops: [drop_most]Drop = @splat(.{}),
next_drop: u8 = 0,
caught: u16 = 0,
// ticks each hand waits for its next drop; the wound the next drop leaves; mana ran dry (its
// flash shown once)
drop_wait: [2]u8 = .{ 0, 0 },
next_source: u8 = 0,
dry: bool = false,
// ticks the drain has pulled on its mob (level 3: past `taut_from` its threads are taut)
pulled: u16 = 0,
// the wounds burst by the grip, or by a mob drained dry
burst: Burst = .{},

const Talons = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Status = @import("../../entity/Status.zig");
const Mobs = @import("../../entity/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../../Player.zig");
const player_look = @import("../../player/look.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fight_form_vampire = @import("../../fight/form/vampire.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const Blow = @import("Blow.zig");
const health = @import("../../player/health.zig");
const Blood = @import("../../player/Blood.zig");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const Bite = @import("Bite.zig");

// the rake frames a smear runs through: wind, cut, follow
pub const wind_frame = 0;
const cut_frame = 1;
const follow_frame = 2;

// a rake that landed on a mob: its body's middle and foot line then (px), the side he struck from
pub const Mark = struct {
    tick: u32 = 0,
    live: bool = false,
    mob: u8 = 0,
    rake: u8 = 0,
    from_left: bool = true,
    x: f32 = 0,
    ground: f32 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
const mark_most = 12;
// a mark is drawn this long (its flecks dry on the ground)
pub const mark_ticks = 120;

// the hands' way through a rake's wind, cut and follow frames (screen px: the height taken off y)
pub const Sweep = struct {
    tick: u32 = 0,
    hands: u8 = 0,
    path: [2][3][2]f32 = @splat(@splat(@splat(0))),
};

// the rakes' motions in chain order: rake 1 the right hand, 2 the left, 3 both
const rake_motions = [_]combat.Motion{ .talon_right, .talon_left, .talon_both };

/// the rake of the player's move, null outside a rake
pub fn rake_of(player: *const Player) ?usize {
    return std.mem.indexOfScalar(combat.Motion, &rake_motions, player.spec().motion);
}

/// a hand of rake `rake` at body frame `frame` in world px, its ground the feet's
pub const Spot = struct { at: @Vector(2, i32), z: f32 };

pub fn hand_spot(player: *const Player, rake: usize, frame: usize, hand: usize) Spot {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const px = art_form_vampire.rake_hands[rake][facing][frame][hand];
    const cell_w = art_form_vampire.cell_px[0];
    const x: f32 = @floatFromInt(if (player.dir == .left) cell_w - 1 - px[0] else px[0]);
    const body = player_look.drawn(player, player_look.sprite(player));
    const feet = player.feet_middle();
    const ground = fixed.float_of(feet[1]);
    const y = body.y + @as(f32, @floatFromInt(px[1]));
    return .{
        .at = .{ fixed.from_float(body.x + x), feet[1] },
        .z = @max(0, ground - y),
    };
}

pub fn hands_of(rake: usize) []const usize {
    return switch (rake) {
        0 => &.{0},
        1 => &.{1},
        else => &.{ 0, 1 },
    };
}

pub const none_drained = std.math.maxInt(u8);

// a drop the drain pulls out of a wound (`source`: which of the mob's wounds) into a hand
pub const Drop = struct {
    born: u32 = 0,
    live: bool = false,
    mob: u8 = 0,
    source: u8 = 0,
    hand: u8 = 0,
};
const drop_most = 16;

// the drain by its level (the talons' gain): its reach (px, feet to the mob's middle), the ticks
// between a hand's drops by the mob's wounds (three: the mockup's pace, fewer slower), the ticks
// one flies (the mockups' set_drain and set_drain2: level 2 both hands, further, straighter)
pub const DrainLevel = struct {
    reach: f32,
    every: [wounds_most + 1]u8,
    flight: u32,
    hands: u8,
    // held `taut_from` ticks the threads pull taut, let go then it ends in the grip
    grips: bool = false,
};
const drain_levels = [3]DrainLevel{
    .{ .reach = 64, .every = paced(6), .flight = 26, .hands = 1 },
    .{ .reach = 80, .every = paced(8), .flight = 20, .hands = 2 },
    .{ .reach = 88, .every = paced(7), .flight = 18, .hands = 2, .grips = true },
};
pub const taut_from = 60;

// the grip on a mob: its wounds burst one after the other from `tick`; the blood of each flies
// home, a blood stack and some hp each (`feeds`; a mob drained dry only bursts). x, ground: the
// mob's middle and foot line while it stood (px)
const Burst = struct {
    tick: u32 = 0,
    live: bool = false,
    feeds: bool = false,
    mob: u8 = 0,
    wounds: u8 = 0,
    x: f32 = 0,
    ground: f32 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
// ticks from one wound's burst to the next, from the first to the first blood home, from one
// home to the next, the whole
pub const burst_every = 6;
pub const home_after = 30;
const home_every = 4;
pub const burst_ticks = 60;
// a wound's burst: hp (a tenth more a level, as a blade), the hp its blood heals
const burst_hp = 12;
const burst_poise = 2;
const burst_heal = 4;

fn paced(comptime at_most: u8) [wounds_most + 1]u8 {
    var out: [wounds_most + 1]u8 = undefined;
    for (&out, 0..) |*ticks, wounds| ticks.* = at_most * wounds_most / @max(1, wounds);
    return out;
}
// a caught drop drains this much hp from the mob and heals as much; a blood stack every few
// caught; a drop born costs a mana point (kb/design/forms.txt: powers cost mana)
const drop_hp = 2;
const drops_a_stack = 4;
const drop_mana = 1;
const wounds_most = 3;
// the drain heard: a slow pull this often, its pitch straying this far (Scene.hit_wander's scale)
pub const pull_every = 54;
const pull_wander = 8;

pub fn drain_level(player: *const Player) DrainLevel {
    return drain_levels[@min(player.gain, drain_levels.len - 1)];
}

/// a respawn: no marks, sweep, bite or drain left over (flags cleared, no copy of the whole)
pub fn reset(self: *Talons, _: Context) void {
    for (&self.marks) |*mark| mark.live = false;
    for (&self.drops) |*drop| drop.live = false;
    self.sweep.hands = 0;
    self.drained = none_drained;
    self.bite_share = 0;
    self.chewed = 0;
    self.drop_wait = .{ 0, 0 };
    self.dry = false;
    self.pulled = 0;
    self.burst.live = false;
}

/// the cut's first tick keeps each raking hand's path from the wind through the cut to the
/// follow: its smear (the wind up's glint the view draws off the hand itself)
pub fn step(self: *Talons, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .talons) return;
    self.land_drops(context);
    self.bursting(context);
    const drains = player.mode == .attack and player.spec().motion == .drain and
        player.move == .charge;
    if (drains) return self.draining(context);
    player.niche.taut = false;
    if (player.mode != .attack) return;
    if (player.move == .finisher and player.mode_ticks == 0) self.snap(context);
    self.drained = none_drained;
    if (player.spec().motion == .bite) return self.biting(context);
    const rake = rake_of(player) orelse return;
    if (player.mode_ticks != player.spec().windup) return;
    const hands = hands_of(rake);
    self.sweep = .{ .tick = scene.tick, .hands = @intCast(hands.len) };
    for (hands, 0..) |hand, k| {
        for ([3]usize{ wind_frame, cut_frame, follow_frame }, 0..) |frame, f| {
            const at = hand_spot(player, rake, frame, hand);
            const px = fixed.to_float(at.at);
            self.sweep.path[k][f] = .{ px[0], px[1] - at.z };
        }
    }
}

/// a rake landed on mob i: its mark (the talons' cuts torn across the body, blood or oil out of
/// them toward the vampire, as the mockup drew it) and a wound (kb/design/forms.txt: look only)
pub fn cut(self: *Talons, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    // felled by his claws or his bite, its wounds burst as it falls
    if (!scene.mobs.alive(blow.mob)) self.open(context, blow.mob, false);
    if (scene.player.spec().motion == .bite) return self.latch(context, blow);
    const rake = rake_of(scene.player) orelse return;
    const i = blow.mob;
    const mobs = scene.mobs;
    self.marks[self.next_mark] = .{
        .tick = scene.tick,
        .live = true,
        .mob = i,
        .rake = @intCast(rake),
        .from_left = blow.from[0] < mobs.middle(i)[0],
        .x = fixed.float_of(mobs.middle(i)[0]),
        .ground = fixed.float_of(mobs.foot_y(i)),
        .bleeds = mobs.row(i).bleeds,
    };
    self.next_mark = (self.next_mark + 1) % mark_most;
    if (!mobs.alive(i)) return;
    _ = scene.statuses.inflict(i, .wound, Status.max_for(mobs.kind[i], .wound), 1);
}

/// the bite crunches in with its own sound
pub fn bite(_: *Talons, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const bites = context.held == .talons and context.scene.player.spec().motion == .bite;
    return .{ .damage = base, .sound = if (bites) .vamp_bite_crunch else null };
}

// the bite's timing past its catch, in ticks: the crunch, a stack fed every `feed_every`
pub const crunch_at = 2;
const feed_every = 6;
// the sounds of the head sinking in again, in turn
const chews = [_]recipe.Id{ .vamp_bite_chew_a, .vamp_bite_chew_b, .vamp_bite_chew_c };
// the bite drinks a stack a wound on its mob, three at most (kb/design/forms.txt blood economy)
const bite_stacks = 3;
// px a tick the kick off throws the bitten mob, out of the cling
const shove_speed = fixed.sub(3.0);
// the leap's ghosts look back this many ticks
const leap_trail_len = 9;

/// the bite caught mob i on its leap: it clings there (no more leap, the kick off after), the
/// mob held until the kick off throws it; the bite wounds as a rake does
fn latch(self: *Talons, context: Context, blow: Blow) void {
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    if (player.niche.clings or !scene.mobs.alive(i)) return;
    const move_spec = player.spec();
    const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
    player.niche.clings = true;
    player.niche.hops_back = true;
    const shell = on_shell(scene.mobs.body_of(i), scene.mobs.foot_y(i), player);
    player.pos += shell - player.feet_middle();
    self.bitten = i;
    self.clung_at = player.mode_ticks;
    scene.mobs.grab(i, blow.from, @intCast(kick_off - player.mode_ticks));
    _ = scene.statuses.inflict(i, .wound, Status.max_for(scene.mobs.kind[i], .wound), 1);
    const wounds = scene.statuses.stacks(Status.Carrier.mob(i), .wound);
    self.bite_share = @min(bite_stacks, wounds);
    self.chewed = 0;
}

/// the bite through its move (its look: view/form/vampire/bite.zig): the leap's start and trail,
/// the leap's whoosh; clinging the gulps and a stack fed as it drinks; the kick off throws the mob
fn biting(self: *Talons, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const move_spec = player.spec();
    const ticks = player.mode_ticks;
    const feet = player.feet_middle();
    const at = fixed.to_float(feet);
    if (ticks < move_spec.windup) return;
    if (ticks == move_spec.windup) {
        scene.play_at(.vamp_bite_leap, feet[0]);
        self.leap_from = at;
        self.leap_trail = @splat(at);
    }
    std.mem.copyBackwards([2]f32, self.leap_trail[1..], self.leap_trail[0 .. leap_trail_len - 1]);
    self.leap_trail[0] = .{ at[0], at[1] - player.hop_lift() };
    if (!player.niche.clings) return;
    const i = self.bitten;
    const age = ticks - self.clung_at;
    const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
    const sips = ticks < kick_off and age > crunch_at;
    if (sips and age % feed_every == 0 and self.bite_share > 0) {
        if (player.blood.feed(Blood.max)) self.bite_share -= 1;
    }
    const sunk = fight_form_vampire.sunk(ticks);
    if (sips and sunk != fight_form_vampire.sunk(ticks - 1)) {
        const sound = if (sunk) chews[self.chewed % chews.len] else .vamp_bite_gulp;
        scene.play_at(sound, feet[0]);
        self.chewed += @intFromBool(sunk);
    }
    if (ticks == kick_off and scene.mobs.alive(i)) {
        context.knocks.hurl(scene, i, facing_way(player), shove_speed, 0);
        scene.play_at(.vamp_bite_shove, feet[0]);
    }
}

/// held, the drain drinks from the nearest wounded mob in reach before him, holding it still:
/// a drop leaves one of its wounds every while (faster the more wounds) for a mana point
fn draining(self: *Talons, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const level = drain_level(player);
    if (!drinkable(scene.mobs, scene.statuses, player, self.drained, level.reach)) {
        player.niche.taut = false;
        self.pulled = 0;
        self.drained = nearest_wounded(scene.mobs, scene.statuses, player, level.reach);
        if (self.drained == none_drained) return;
        scene.mobs.grab(self.drained, player.feet_middle(), hold_ticks);
        self.drop_wait = .{ 0, 2 };
    }
    const i = self.drained;
    scene.mobs.pin(i, hold_ticks);
    if (self.pulled % pull_every == 0) {
        const pitch = scene.wander(pull_wander);
        scene.play_pitched(.vamp_pull_a, player.feet_middle()[0], Mixer.full, pitch);
    }
    self.pulled +|= 1;
    if (level.grips and self.pulled == taut_from) {
        player.niche.taut = true;
        scene.play_at(.vamp_grip_taut, player.feet_middle()[0]);
    }
    const wounds = scene.statuses.stacks(Status.Carrier.mob(i), .wound);
    for (self.drop_wait[0..level.hands], 0..) |*wait, hand| {
        if (wait.* > 0) {
            wait.* -= 1;
            continue;
        }
        wait.* = level.every[@min(wounds, wounds_most)];
        if (scene.vitals.mana < health.in_parts(drop_mana)) {
            if (!self.dry) player.events.no_mana = true;
            self.dry = true;
            return;
        }
        self.dry = false;
        scene.vitals.mana -= health.in_parts(drop_mana);
        self.drops[self.next_drop] = .{
            .born = scene.tick,
            .live = true,
            .mob = i,
            .source = self.next_source,
            .hand = @intCast(hand),
        };
        self.next_source = (self.next_source + 1) % wounds_most;
        self.next_drop = (self.next_drop + 1) % drop_most;
    }
}

// ticks a drained mob is held past each tick of the drain
const hold_ticks = 4;

/// the drain let go taut: both fists shut, the drained mob's wounds close and burst in turn, it
/// is thrown back off the threads
fn snap(self: *Talons, context: Context) void {
    const scene = context.scene;
    const i = self.drained;
    if (i == none_drained or !scene.mobs.alive(i)) return;
    self.open(context, i, true);
    scene.statuses.pin(Status.Carrier.mob(i), .wound, 1);
}

// mob i's wounds burst from this tick on
fn open(self: *Talons, context: Context, i: u8, feeds: bool) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    // the grip's blood still flying home is never cut off by a mob falling meanwhile
    if (!feeds and self.burst.live and self.burst.feeds) return;
    self.burst = .{
        .tick = scene.tick,
        .live = true,
        .feeds = feeds,
        .mob = i,
        .wounds = @max(1, scene.statuses.stacks(Status.Carrier.mob(i), .wound)),
        .x = fixed.float_of(mobs.middle(i)[0]),
        .ground = fixed.float_of(mobs.foot_y(i)),
        .bleeds = mobs.row(i).bleeds,
    };
}

/// the burst through its ticks: a blow a wound (the first heavy, throwing the mob), then the
/// blood of each home: a stack and some hp
fn bursting(self: *Talons, context: Context) void {
    const burst = &self.burst;
    if (!burst.live) return;
    const scene = context.scene;
    const player = scene.player;
    const mobs = scene.mobs;
    const i = burst.mob;
    const age = scene.tick -% burst.tick;
    if (age >= burst_ticks) {
        burst.live = false;
        return;
    }
    if (!burst.feeds) return;
    for (0..burst.wounds) |wound| {
        if (age == 1 + wound * burst_every and mobs.alive(i)) {
            const weight: combat.Weight = if (wound == 0) .big else .light;
            const hp = combat.leveled(burst_hp, player.gain);
            const from = player.feet_middle();
            const sound: recipe.Id = .vamp_grip_burst_a;
            _ = fight_hit.hit_mob(scene, i, weight, hp, burst_poise, from, sound);
            if (wound == 0) context.knocks.hurl(scene, i, facing_way(player), shove_speed, 0);
        }
        if (age == home_after + wound * home_every) {
            _ = player.blood.feed(Blood.max);
            const full = scene.skilltree.max_health;
            scene.vitals.health = health.heal(scene.vitals.health, burst_heal, full);
        }
    }
    if (!mobs.alive(i)) return;
    burst.x = fixed.float_of(mobs.middle(i)[0]);
    burst.ground = fixed.float_of(mobs.foot_y(i));
}

/// the drops that reach the palm: each drains the mob and heals as much, a blood stack every
/// few; a drop whose mob fell meanwhile is gone
fn land_drops(self: *Talons, context: Context) void {
    const scene = context.scene;
    const flight = drain_level(scene.player).flight;
    for (&self.drops) |*drop| {
        if (!drop.live or scene.tick -% drop.born < flight) continue;
        drop.live = false;
        if (!scene.mobs.alive(drop.mob)) continue;
        // drained dry: its wounds burst where it falls
        if (scene.mobs.hp[drop.mob] <= drop_hp) self.open(context, drop.mob, false);
        _ = fight_hit.drain(scene, drop.mob, drop_hp, .blow);
        const full = scene.skilltree.max_health;
        scene.vitals.health = health.heal(scene.vitals.health, drop_hp, full);
        self.caught +%= 1;
        if (self.caught % drops_a_stack == 0) _ = scene.player.blood.feed(Blood.max);
    }
}

fn drinkable(
    mobs: *const Mobs,
    statuses: *const Status,
    player: *const Player,
    i: u8,
    reach: f32,
) bool {
    if (i == none_drained or !mobs.alive(i)) return false;
    if (statuses.stacks(Status.Carrier.mob(i), .wound) == 0) return false;
    return before_within(player, fixed.to_float(mobs.middle(i)), reach);
}

fn nearest_wounded(
    mobs: *const Mobs,
    statuses: *const Status,
    player: *const Player,
    reach: f32,
) u8 {
    var best: u8 = none_drained;
    var best_far: f32 = reach * reach;
    for (0..mobs.n) |i| {
        if (!drinkable(mobs, statuses, player, @intCast(i), reach)) continue;
        const way = fixed.to_float(mobs.middle(i)) - fixed.to_float(player.feet_middle());
        const far = way[0] * way[0] + way[1] * way[1];
        if (far >= best_far) continue;
        best = @intCast(i);
        best_far = far;
    }
    return best;
}

// a point within `reach` of the feet on the side he faces
fn before_within(player: *const Player, at: @Vector(2, f32), reach: f32) bool {
    const way = at - fixed.to_float(player.feet_middle());
    if (way[0] * way[0] + way[1] * way[1] > reach * reach) return false;
    const ahead = switch (player.dir) {
        .right => way[0],
        .left => -way[0],
        .down => way[1],
        .up => -way[1],
    };
    return ahead > 0;
}

// px the clinging feet stand inside the mob's near edge (beside it, or on its shell's top)
const grip_px = 3;

// where the bite's feet cling on mob `body`: on its near side at its ground facing across, on
// its top facing down (the body lifted over the shell), under it facing up
fn on_shell(body: [4]i32, foot: i32, player: *const Player) @Vector(2, i32) {
    const middle = fixed.middle(body);
    const at: @Vector(2, i32) = switch (player.dir) {
        .right => .{ fixed.from_px(.{ body[0] + grip_px, 0 })[0], foot },
        .left => .{ fixed.from_px(.{ body[0] + body[2] - grip_px, 0 })[0], foot },
        .down => .{ middle[0], fixed.from_px(.{ 0, body[1] + grip_px })[1] },
        .up => .{ middle[0], foot + fixed.from_px(.{ 0, grip_px })[1] },
    };
    return at;
}

fn facing_way(player: *const Player) @Vector(2, i32) {
    return switch (player.dir) {
        .right => .{ fixed.one, 0 },
        .left => .{ -fixed.one, 0 },
        .up => .{ 0, -fixed.one },
        .down => .{ 0, fixed.one },
    };
}

// the mouth of the bite's cling in world px over the feet's ground, the body's lift in it
pub fn mouth_spot(player: *const Player) Spot {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const px = art_form_vampire.bite_mouth[facing];
    const cell_w = art_form_vampire.bite_cell_px;
    const x: f32 = @floatFromInt(if (player.dir == .left) cell_w - 1 - px[0] else px[0]);
    const body = player_look.drawn(player, player_look.sprite(player));
    const feet = player.feet_middle();
    const y = body.y + @as(f32, @floatFromInt(px[1])) - player.hop_lift();
    return .{
        .at = .{ fixed.from_float(body.x + x), feet[1] },
        .z = @max(0, fixed.float_of(feet[1]) - y),
    };
}

comptime {
    std.debug.assert(art_form_vampire.rakes.len == rake_motions.len);
}
