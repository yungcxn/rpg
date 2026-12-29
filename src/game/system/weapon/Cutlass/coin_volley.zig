//! the heavy: the blade into the turf, the coin, every whole x shot, the blade back in his hand

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const flip = @import("../../../art/form/pirate/pistol/flip.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const fight_form_pirate_cutlass = @import("../../../fight/form/pirate/cutlass.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Zone = @import("../Gun/Zone.zig");
const foe = @import("../foe.zig");
const Cutlass = @import("../Cutlass.zig");
const BladeInHands = @import("BladeInHands.zig");
const Blade = @import("Blade.zig");
const Brands = @import("Brands.zig");
const CutlassDin = @import("Din.zig");
const Flip = @import("Flip.zig");
const Volley = @import("Volley.zig");
const two_hands = @import("two_hands.zig");
const ball_hits = @import("ball_hits.zig");
const fight_hit = @import("../../fight/hit.zig");

const Throw = fight_form_pirate_cutlass.Throw;
const Pull = fight_form_pirate_cutlass.Pull;
const Catch = fight_form_pirate_cutlass.Catch;
const Beats = fight_form_pirate_cutlass.Beats;
const harm = fight_form_pirate_cutlass.harm;

const coin_salt = 0x3c01;
const honest_line_px = 16;
const coin_over_palm = 8;
// px his coat is open to each side, a strip frame each: torn open, a beat, shut again
const coat_opens = [_]u8{ 0, 0, 19, 18, 24, 23, 21, 20 };
const coat_beat = [_]u8{ 16, 23, 21, 20 };
const coat_empty = 18;
const coat_shuts = [_]u8{ 17, 14, 11, 6, 0 };

/// the blade goes in, the coin goes up, its side is known
pub fn throws(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    switch (player.mode_ticks) {
        Throw.stuck => sticks(state, scene),
        Throw.thrown => goes_up(state, scene),
        Throw.known => knows(state, scene),
        else => {},
    }
}

fn sticks(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const hands = BladeInHands.of(player, state, scene.tick) orelse return;
    const at = Cutlass.spot(&hands, hands.hands[0]);
    const left = player.dir == .left;
    const upright: f32 = if (left) 180 - 99 else 99;
    state.blade = .{
        .where = .stuck,
        .since = scene.tick,
        .at = at.at,
        .up = at.up,
        .degrees = if (hands.cutlass) |held| @floatCast(held.degrees) else upright,
        .left = left,
        .turned = if (hands.cutlass) |held| held.turned else false,
    };
    earth(state, scene, .goes_in);
    state.din.says(scene, .in);
}

fn earth(
    state: *Cutlass,
    scene: Scene,
    moment: @FieldType(@import("Litter.zig").What, "earth"),
) void {
    state.leaves(scene, 0, .{ .what = .{ .earth = moment }, .at = state.blade.foot() });
}

// his sword hand `ticks` into the throw, px right and up of it added
fn thumbs(player: *const Player, ticks: u32, off: [2]f32) Flip.Spot {
    const one = player_form_pirate.posed_to(player, .coin_throw, ticks, player.dir);
    const fist = player_form_pirate.fist(one);
    const across = if (player.dir == .left) -off[0] else off[0];
    const feet = fixed.px_float(player.feet_middle());
    return .{ .at = .{ feet[0] + fist[0] + across, feet[1] }, .up = off[1] - fist[1] };
}

// the coin lies over the middle of the drawn palm, not over his fist
fn palm(player: *const Player) Flip.Spot {
    const over: f32 = switch (player.dir) {
        .right, .left => 5,
        .down => -3,
        .up => 2,
    };
    return thumbs(player, Throw.palm, .{ over, coin_over_palm });
}

fn goes_up(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    state.flip = .{
        .thrown_at = scene.tick,
        .thumb = thumbs(player, Throw.thrown, .{ 2, 5 }),
        .palm = palm(player),
    };
    state.leaves(scene, 0, .{ .what = .gust, .at = fixed.px_float(player.feet_middle()) });
    state.din.says(scene, .up);
}

/// nobody and nothing can say it sooner
pub fn side_of(tick: u32) flip.Side {
    return if (Rng.hash(tick, coin_salt) & 1 == 0) .skull else .bones;
}

fn knows(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const coin = if (state.flip) |*one| one else return;
    const side = side_of(scene.tick);
    coin.side = side;
    coin.known_at = scene.tick;
    state.din.shows(scene, side);
    if (side == .skull) state.leaves(scene, 0, .{
        .what = .{ .gold = .seen },
        .at = coin.palm.at,
        .up = coin.palm.up,
    });
    state.volley = chosen(scene, side);
    const volley = &state.volley.?;
    if (side == .bones and !volley.honest) for (volley.order[0..volley.count]) |i| {
        state.brands.of[i].hot_at = scene.tick;
    };
    const move = if (volley.whirls)
        fight_form_pirate_cutlass.whirl
    else
        fight_form_pirate_cutlass.hip;
    player.follow(move);
    volley.due = scene.tick + beats_of(volley).first();
    runs(state, scene);
}

fn beats_of(volley: *const Volley) Beats {
    return .{ .whirls = volley.whirls, .wild = volley.side == .skull and !volley.honest };
}

/// every whole x on a foe awake, nearest first along his look; one behind him and he whirls:
/// ahead, behind, ahead, as long as there are any on both sides
fn chosen(scene: Scene, side: flip.Side) Volley {
    const mobs = scene.mobs;
    const aim: ball_hits.Aim = .of(scene);
    const gain = scene.player.gain;
    var volley: Volley = .{ .side = side, .since = scene.tick };
    var near: [volley_most]f32 = undefined;
    var ahead: usize = 0;
    for (0..mobs.n) |i| {
        if (!takes_ball(scene, i)) continue;
        const own = aim.own(fixed.px_float(mobs.feet(i)))[0];
        ahead += @intFromBool(own >= 0);
        var place: usize = volley.count;
        while (place > 0 and @abs(near[place - 1]) > @abs(own)) : (place -= 1) {
            near[place] = near[place - 1];
            volley.order[place] = volley.order[place - 1];
        }
        near[place] = own;
        volley.order[place] = @intCast(i);
        volley.count += 1;
    }
    const count: usize = volley.count;
    volley.whirls = ahead < count;
    if (volley.whirls) sides(&volley, near[0..count]);
    volley.honest = count == 0;
    if (volley.honest) {
        const one = ball_hits.lined(scene, aim, 1, honest_line_px, honest_far);
        volley.count = one.count;
        volley.order[0] = one.foes[0];
        volley.rounds = if (side == .skull) 2 else 1;
    } else volley.rounds = @intCast(beats_of(&volley).rounds(gain, count));
    return volley;
}

const volley_most = @typeInfo(@FieldType(Volley, "order")).array.len;
const honest_far = std.math.inf(f32);

fn sides(volley: *Volley, near: []const f32) void {
    const by_near = volley.order;
    var next = [2]usize{ 0, 0 };
    for (volley.order[0..near.len], 0..) |*slot, nth| {
        for ([_]usize{ nth % 2, 1 - nth % 2 }) |side| {
            const at = &next[side];
            while (at.* < near.len and (near[at.*] < 0) != (side == 1)) at.* += 1;
            if (at.* == near.len) continue;
            slot.* = by_near[at.*];
            at.* += 1;
            break;
        }
    }
}

fn takes_ball(scene: Scene, i: usize) bool {
    const mobs = scene.mobs;
    return i < mobs.n and mobs.alive(i) and !mobs.asleep(i) and ball_hits.wears_x(scene, i);
}

/// a tick of the volley, his body with it
pub fn runs(state: *Cutlass, scene: Scene) void {
    const volley = &state.volley.?;
    const beats = beats_of(volley);
    const age = scene.tick - volley.since;
    if (volley.phase != .draws) return;
    if (age == beats.leaves()) coin_leaves(state, scene);
    if (beats.wild and age == beats.kicks()) kicks(state, scene);
    draws(state, scene, age);
}

fn draws(state: *Cutlass, scene: Scene, age: u32) void {
    const volley = &state.volley.?;
    const shows = &scene.player.niche.cutlass;
    if (volley.whirls) {
        if (age == 8) state.din.says(scene, .whirl);
        if (age == 12) state.din.says(scene, .draw);
        if (age < 4) return show(shows, .coin_known, age);
        volley.coat = coat_opens[@min((age - 4) / 2, coat_opens.len - 1)];
        volley.armed = .{ true, true };
        if (age < 12) return show(shows, .whirl_in, age - 4);
        return show(shows, whirl_strip(volley), age - 12);
    }
    if (age < 6) return show(shows, .coin_known, age);
    if (age < 10) return show(shows, .hip_draw, age - 6);
    show(shows, .hip_kick, age - 10);
}

fn show(shows: *fight_form_pirate_cutlass.Shows, body: pirate_pack.Move, tick: u32) void {
    shows.body = body;
    shows.tick = @intCast(tick);
}

fn whirl_strip(volley: *const Volley) pirate_pack.Move {
    return if (volley.side == .skull) .whirl_skull else .whirl_bones;
}

// off his palm: bones drop dull into the grass, the skull bursts and stays as gold in the blade
fn coin_leaves(state: *Cutlass, scene: Scene) void {
    const coin = state.flip orelse return;
    const gold = coin.side == .skull;
    state.blade.golden = gold;
    state.leaves(scene, 0, .{
        .what = if (gold) .{ .gold = .bursts } else .{ .dropped = .bones },
        .at = coin.palm.at,
        .up = coin.palm.up,
    });
    state.flip = null;
}

// it is in the air until his hand is up for it
fn kicks(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const volley = &state.volley.?;
    const beats = beats_of(volley);
    const balls = @as(usize, volley.count) * volley.rounds;
    const shuts: u32 = if (volley.whirls) Beats.empty else 0;
    const lands = beats.all(player.gain, balls) + shuts + Catch.caught;
    const one = player_form_pirate.posed_to(player, .blade_catch, Catch.caught - 2, player.dir);
    const fist = player_form_pirate.fist(one);
    earth(state, scene, .kicked);
    state.blade.where = .loose;
    state.blade.since = scene.tick;
    state.blade.frames = @intCast((lands - beats.kicks()) / 2);
    state.blade.catch_hand = .{ if (player.dir == .left) -fist[0] else fist[0], fist[1] };
    state.din.says(scene, .turns);
}

/// the blows of the volley and what comes after the last
pub fn volleys(state: *Cutlass, context: Context) void {
    const scene = context.scene;
    const volley = &state.volley.?;
    balls_land(state, context);
    switch (volley.phase) {
        .draws => {
            if (scene.tick < volley.due) {
                runs(state, scene);
                stand_stiff(state, scene);
                return;
            }
            runs(state, scene);
            volley.phase = .shoots;
            volley.since = scene.tick;
            _ = shoots(state, context);
        },
        .shoots => if (scene.tick >= volley.due) {
            if (volley.spent or !shoots(state, context)) ends(state, scene);
        } else follows_through(state, scene),
        .ends => smokes(state, scene),
        .pulls, .catches => return,
    }
    if (volley.phase == .shoots or volley.phase == .draws) stand_stiff(state, scene);
}

// who waits for its ball under the bones
fn stand_stiff(state: *Cutlass, scene: Scene) void {
    const volley = &state.volley.?;
    if (volley.side != .bones or volley.honest) return;
    for (volley.order[if (volley.round > 0) volley.count else volley.at..volley.count]) |i| {
        const waits = state.brands.of[i].hot_at != Brands.never;
        if (waits and scene.mobs.alive(i) and !scene.mobs.asleep(i)) _ = foe.takes(scene, i);
    }
}

// the next one still there, null: every ball is out; one gone meanwhile is passed by
fn next_foe(state: *Cutlass, scene: Scene) ?u8 {
    const volley = &state.volley.?;
    while (volley.count > 0 and volley.round < volley.rounds) : (volley.passes()) {
        const i = volley.order[volley.at];
        if (takes_ball(scene, i) and !ball_hits.is_doomed(state, i)) return i;
    }
    return null;
}

/// a ball, or one out of each hand; false: there is nobody left
fn shoots(state: *Cutlass, context: Context) bool {
    const scene = context.scene;
    const player = scene.player;
    const volley = &state.volley.?;
    const beats = beats_of(volley);
    if (volley.honest) return honest(state, context);
    const first = volley.ball;
    var shot: usize = 0;
    var hand: u1 = 1;
    for (0..beats.hands(player.gain)) |nth| {
        const i = next_foe(state, scene) orelse break;
        if (!volley.whirls) turns_to(player, scene, i) else {
            hand = if (nth == 1) 1 - hand else hand_for(volley, scene, i, beats.hands(player.gain));
        }
        if (nth == 0) {
            volley.hand = hand;
            volley.quick = Beats.quick(first);
            volley.since = scene.tick;
            poses(state, scene);
        }
        one_ball(state, scene, i, hand);
        shot += 1;
    }
    if (shot == 0) return false;
    volley.beat += 1;
    volley.spent = next_foe(state, scene) == null;
    const wait = if (volley.spent) beats.settles(first) else beats.after(first);
    volley.due = scene.tick + wait;
    return true;
}

// two pistols: the one on its side; one a beat: they take turns, as the body does, but a lone foe
// under bones takes the hand of its side
fn hand_for(volley: *const Volley, scene: Scene, i: usize, hands: usize) u1 {
    const lone = volley.count == 1 and volley.side == .bones;
    if (hands == 1 and !lone) return if (volley.beat % 2 == 0) 1 else 0;
    return @intFromBool(is_ahead(scene, i));
}

fn is_ahead(scene: Scene, i: usize) bool {
    const aim: ball_hits.Aim = .of(scene);
    return aim.own(fixed.px_float(scene.mobs.feet(i)))[0] >= 0;
}

// it ran past him meanwhile
fn turns_to(player: *Player, scene: Scene, i: usize) void {
    if (!is_ahead(scene, i)) player.dir = player.dir.opposite();
}

fn one_ball(state: *Cutlass, scene: Scene, i: u8, hand: u1) void {
    const gain = scene.player.gain;
    const volley = &state.volley.?;
    const wild = volley.side == .skull;
    const player_dir = scene.player.dir;
    const at = ball_hits.spot_of(state, scene, i);
    const from = fixed.px_float(scene.player.feet_middle());
    const way = [2]f32{ at.at[0] - from[0], at.at[1] - from[1] };
    const aside = [2]f32{ way[0], way[1] + 0.01 };
    const last = volley.round + 1 == volley.rounds;
    const wild_size: f32 = if (last) 1.25 else 0.9;
    const size: f32 = if (wild) wild_size else 1;
    const wide: f32 = if (wild) 2.4 else 2;
    ball_hits.fires(state, scene, hand, .{
        .to = at,
        .takes = 2,
        .size = size,
        .half = if (volley.whirls) wide else null,
        .aims = true,
    });
    state.din.shoots(scene, volley.side);
    if (volley.whirls and wild) {
        volley.armed[hand] = true;
        state.din.later(scene, .thrown, 2, null);
        state.leaves(scene, 2, .{
            .what = .{ .thrown = .{ .hand = hand, .beat = volley.beat } },
            .at = from,
            .look = falls_to(player_dir, hand),
        });
    }
    const digs = gain == 2 and foe.light(scene.mobs, i) and is_last(state, scene);
    const over_water = scene.wetness.is_over_water(fixed.px(scene.mobs.feet(i)));
    volley.passes();
    volley.flying[hand] = .{
        .foe = i,
        .due = scene.tick + Volley.Ball.takes,
        .way = aside,
        .last = last,
        .sheds = !last and volley.round % 2 == 0,
        .grave = digs and !over_water,
        .nth = volley.ball,
    };
}

// the balls whose time has come go in, unless their foe fell to another meanwhile
fn balls_land(state: *Cutlass, context: Context) void {
    const scene = context.scene;
    const volley = &state.volley.?;
    var landed: CutlassDin.Landed = .{};
    for (&volley.flying) |*slot| {
        const ball = slot.* orelse continue;
        const there = takes_ball(scene, ball.foe) and !ball_hits.is_doomed(state, ball.foe);
        if (there and scene.tick < ball.due) {
            if (volley.side == .bones) _ = foe.takes(scene, ball.foe);
            continue;
        }
        slot.* = null;
        if (!there) continue;
        const at = ball_hits.spot_of(state, scene, ball.foe).at;
        if (volley.side == .bones) {
            opens_one(state, context, ball);
            landed.opens = at;
        } else if (!lifts(state, context, ball)) {
            landed.opens = at;
        } else {
            landed.lives = at;
            if (ball.last) landed.keeps = at;
        }
    }
    state.din.balls_land(scene, landed, volley.side == .skull and is_shot_out(state, scene));
}

// no ball is in the air and nobody is left to shoot at
fn is_shot_out(state: *const Cutlass, scene: Scene) bool {
    const volley = &state.volley.?;
    for (volley.flying) |ball| if (ball != null) return false;
    if (volley.spent) return true;
    for (volley.order[0..volley.count]) |i| {
        if (takes_ball(scene, i) and !ball_hits.is_doomed(state, i)) return false;
    }
    return true;
}

fn opens_one(state: *Cutlass, context: Context, ball: Volley.Ball) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const i = ball.foe;
    const at = ball_hits.spot_of(state, scene, i);
    const coins = 2 + @as(u8, gain);
    const lives = ball_hits.shot_into(state, context, i, .{
        .harm = harm.bones[gain],
        .poise = 5,
        .coins = coins,
        .sinks = ball.grave,
    }, .{ .way = ball.way, .px = 6, .lies = 40 });
    // it opens on whoever lives through it too, and is gone
    if (!lives) return;
    ball_hits.sheds(state, scene, i, at, ball.way, 3);
    if (scene.mobs.kind[i] == .banger) state.din.there(scene, .plates, at.at);
    ball_hits.opens(state, scene, i, at, !foe.light(scene.mobs, i), coins);
}

// false: it is felled
fn lifts(state: *Cutlass, context: Context, ball: Volley.Ball) bool {
    const scene = context.scene;
    const gain = scene.player.gain;
    const i = ball.foe;
    const at = ball_hits.spot_of(state, scene, i);
    const high = state.tosses.height(i, scene.tick) > 5;
    const nudge = 1 + @as(f32, @floatFromInt(Rng.hash(scene.tick, i) % 8)) / 2;
    const digs = ball.grave and !state.volley.?.dug;
    const lives = ball_hits.shot_into(state, context, i, .{
        .harm = harm.skull[gain],
        .poise = 4,
        .coins = 4 + @as(u8, gain),
        .sinks = digs,
    }, if (ball.last) .{ .way = ball.way, .px = 6, .lies = 60 } else .{
        .way = ball.way,
        .px = nudge,
        .up = if (high) 6 else 12,
        .ticks = if (high) 20 else 29,
        .lies = 22,
    });
    if (!lives) {
        state.volley.?.dug = state.volley.?.dug or digs;
        return false;
    }
    if (ball.last or ball.sheds)
        ball_hits.sheds(state, scene, i, at, ball.way, if (ball.last) 2 else 1);
    if (ball.last) state.brands.of[i].kept_at = scene.tick else {
        ball_hits.rips(state, scene, at.at, ball.nth);
    }
    return true;
}

// where that arm is spread to in the whirl as it lets go: always to a side
fn falls_to(dir: SheetStrip.Dir, hand: u1) SheetStrip.Dir {
    const other_is_right = dir == .right or dir == .down;
    return if ((hand == 1) == other_is_right) .right else .left;
}

// no other is still to be shot after this ball; a skull goes round again: no small one
fn is_last(state: *const Cutlass, scene: Scene) bool {
    const volley = &state.volley.?;
    for (volley.order[volley.at + 1 .. volley.count]) |i| {
        if (volley.side == .skull and !foe.light(scene.mobs, i)) continue;
        if (takes_ball(scene, i) and !ball_hits.is_doomed(state, i)) return false;
    }
    return true;
}

// nobody wears the whole x: a part a ball on the first ahead, a wall or a rock stops it
fn honest(state: *Cutlass, context: Context) bool {
    const scene = context.scene;
    const gain = scene.player.gain;
    const volley = &state.volley.?;
    const all: u16 = if (volley.side == .skull) 2 else 1;
    if (volley.ball >= all) return false;
    const aim: ball_hits.Aim = .of(scene);
    const found = ball_hits.lined(scene, aim, 1, honest_line_px, honest_far);
    volley.count = found.count;
    volley.order[0] = found.foes[0];
    volley.since = scene.tick;
    volley.ball += 1;
    volley.beat += 1;
    volley.due = scene.tick + beats_of(volley).after(0);
    volley.spent = volley.ball == all;
    poses(state, scene);
    state.din.shoots(scene, volley.side);
    if (found.count == 0) {
        const free = aim.field(fight_form_pirate_cutlass.honest_misses_px);
        const to = ball_hits.wall_between(scene, aim.feet, free) orelse free;
        ball_hits.fires(state, scene, 1, .{ .to = .{ .at = to, .up = 1 }, .takes = 2 });
        state.leaves(scene, 4, .{ .what = .{ .scar = .ball }, .at = to });
        const far = fight_form_pirate_cutlass.honest_misses_px;
        const lane: Zone = .lane(aim.ahead, 0, far, honest_line_px);
        fight_hit.hit_objects(scene, lane.box(aim.feet), .flown);
        _ = ball_hits.strikes_dummy(scene, aim, lane, harm.honest[gain]);
        return true;
    }
    const i = found.foes[0];
    const at = ball_hits.spot_of(state, scene, i);
    ball_hits.fires(state, scene, 1, .{ .to = at, .takes = 2, .aims = true });
    state.leaves(scene, 0, .{
        .what = .{ .bite = .{ .marked = false } },
        .at = at.at,
        .up = at.up,
    });
    const lives = ball_hits.strikes(state, context, i, harm.honest[gain], 3, .{
        .way = scene.player.dir.ahead(),
        .px = 12,
        .up = 1.6,
        .ticks = 11,
        .lies = 41,
    });
    if (lives or !scene.mobs.alive(i)) state.din.later(scene, .hit, Volley.Ball.takes, at.at);
    if (lives) ball_hits.takes_part(state, scene, i);
    return true;
}

fn follows_through(state: *Cutlass, scene: Scene) void {
    poses(state, scene);
    const volley = &state.volley.?;
    if (!volley.whirls) return;
    const since = scene.tick - volley.since;
    if (volley.side == .skull and since >= 2) {
        volley.armed[volley.hand] = false;
        if (scene.player.gain > 0) volley.armed = .{ false, false };
    }
    // the next pair comes out of the coat as his hands cross at the belt
    if (since < 6 or volley.spent) return;
    volley.armed = .{ true, true };
    if (since == 6) state.din.says(scene, .draw);
}

// the body `since` ticks after the last shot: in a short beat its last frame is left out
fn poses(state: *Cutlass, scene: Scene) void {
    const volley = &state.volley.?;
    const shows = &scene.player.niche.cutlass;
    const since = scene.tick - volley.since;
    if (!volley.whirls) {
        if (!beats_of(volley).wild) return show(shows, .hip_bones, @min(since, 7));
        const shot: u32 = (volley.beat -| @intFromBool(since > 0)) % 4;
        return show(shows, .hip_skull, 6 * shot + @min(since, 5));
    }
    // its shot is the third tick of eight, the hands cross before it
    const crosses = since >= 6;
    const tick = if (crosses) since - 6 else since + 2;
    const other = scene.player.gain == 0 and (volley.hand == 0) != (crosses and !volley.spent);
    show(shows, whirl_strip(volley), @min(tick, 7) + 8 * @as(u32, @intFromBool(other)));
    const empty = volley.side == .skull and since >= 2 and !crosses;
    const frame = coat_beat[@min(tick / 2, coat_beat.len - 1)];
    volley.coat = if (empty) coat_empty else frame;
}

fn ends(state: *Cutlass, scene: Scene) void {
    const volley = &state.volley.?;
    volley.phase = .ends;
    volley.since = scene.tick;
    smokes(state, scene);
}

// the last smoke, his coat falls shut; then the blade
fn smokes(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const volley = &state.volley.?;
    const shows = &player.niche.cutlass;
    const since = scene.tick - volley.since;
    const loose = state.blade.where == .loose;
    // under a skull his coat falls shut as he catches; from the hip there is no smoke to it
    const hands: u32 = if (volley.whirls) Beats.empty else 0;
    const smoke = if (loose) hands else Beats.smoke;
    const waits = if (volley.whirls and !loose) smoke + Beats.shuts else smoke;
    if (since >= waits and (!loose or scene.tick + Catch.caught >= lands_at(&state.blade))) {
        state.aims = @splat(null);
        volley.armed = .{ false, true };
        volley.phase = if (loose) .catches else .pulls;
        volley.since = scene.tick;
        const back = if (loose)
            fight_form_pirate_cutlass.catches
        else
            fight_form_pirate_cutlass.pull;
        player.follow(back);
        return;
    }
    if (!volley.whirls) return;
    state.aims = @splat(null);
    volley.armed = .{ false, false };
    volley.coat = coat_shuts[@min(since / 2, coat_shuts.len - 1)];
    if (loose) return show(shows, .whirl_out, Beats.smoke - 1);
    if (since < Beats.smoke) return show(shows, .whirl_out, since);
    show(shows, .whirl_home, since - Beats.smoke);
}

// as it comes down into his hand, before it goes on into the cut
const caught_degrees = -55;

fn lands_at(blade: *const Blade) u32 {
    return blade.since + 2 * @as(u32, blade.frames);
}

/// his hand on the hilt, or up for it as it comes down
pub fn takes_back(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const ticks = player.mode_ticks;
    const pulls = player.move == fight_form_pirate_cutlass.pull;
    if (!pulls) if (state.volley) |*volley| {
        const shut = coat_shuts[@min(2 + ticks / 2, coat_shuts.len - 1)];
        volley.coat = if (volley.whirls) shut else 0;
    };
    if (!pulls and ticks > Catch.caught) return two_hands.sweeps_on(state, scene, Catch.cut);
    if (ticks != @as(u32, if (pulls) Pull.out else Catch.caught)) return;
    if (pulls) {
        earth(state, scene, .pulled);
        state.din.says(scene, .out);
    } else state.din.says(scene, .caught);
    state.blade = .{};
    state.volley = null;
    if (!pulls) two_hands.sweeps_from(state, scene, caught_degrees);
}

/// struck while the coin is up: it is lost, every x stays where it is
pub fn loses_coin(state: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const coin = state.flip.?;
    state.flip = null;
    state.din.loses(scene);
    const way: flip.Way = .{
        .thumb = .{ .at = .{ coin.thumb.at[0], coin.thumb.at[1] }, .up = coin.thumb.up },
        .palm = .{ .at = .{ coin.palm.at[0], coin.palm.at[1] }, .up = coin.palm.up },
    };
    const at = way.spot((scene.tick - coin.thrown_at) / 2);
    const still = @reduce(.And, player.knock == @as(@Vector(2, i32), .{ 0, 0 }));
    state.leaves(scene, 0, .{
        .what = .{ .dropped = .struck },
        .at = .{ @floatCast(at.at[0]), @floatCast(at.at[1]) },
        .up = @floatCast(at.up),
        .look = if (still) player.dir.opposite() else SheetStrip.facing(player.knock),
    });
}

test "sides: ahead, behind, ahead while there are both, the nearest left of each" {
    const t = std.testing;
    var volley: Volley = .{ .side = .bones, .count = 5 };
    for (volley.order[0..5], 0..) |*slot, i| slot.* = @intCast(i);
    sides(&volley, &.{ 10, 20, -30, 40, -50 });
    try t.expectEqualSlices(u8, &.{ 0, 2, 1, 4, 3 }, volley.order[0..5]);
    for (volley.order[0..3], 0..) |*slot, i| slot.* = @intCast(i);
    sides(&volley, &.{ -10, -20, -30 });
    try t.expectEqualSlices(u8, &.{ 0, 1, 2 }, volley.order[0..3]);
}

test "coin: heads as often as bones over a thousand throws" {
    var heads: u32 = 0;
    for (0..1000) |throw| heads += @intFromBool(side_of(@intCast(throw * 97)) == .skull);
    try std.testing.expect(heads > 450 and heads < 550);
}
