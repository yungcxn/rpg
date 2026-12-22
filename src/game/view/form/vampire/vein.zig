//! the vampire's Veinleash as its mockups drew it: whip, veins, haul, tear, the crimson reel

const std = @import("std");
const palette = @import("palette");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Status = @import("../../../entity/Status.zig");
const Vein = @import("../../../system/weapon/Vein.zig");
const fight_form_vampire_vein = @import("../../../fight/form/vampire/vein.zig");
const player_look = @import("../../../player/look.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const art_form_vampire_vein = @import("../../../art/form/vampire/vein.zig");
const strips = @import("../../../art/form/vampire/strips.zig");
const Layer = @import("../../fight/Layer.zig");
const DotPen = @import("../../fight/DotPen.zig");
const Stage = @import("Stage.zig");
const eyes = @import("eyes.zig");
const view_mob = @import("../../mob.zig");
const entity_mob = @import("../../../entity/mob.zig");

const float = vampire_ink.float;

// the mockups' frames are two ticks
const tick_frames = 2;
const over: f32 = 0.5;
// under every standing sprite, over the ground
const on_ground: f32 = -1e5;
// px the drawn feet stand over the body sprite's bottom row
const feet_up = 2;

// the most sprites a frame: four prints, four veins pumping, a slam on each
pub const max_sprites = 1200;

const Seen = struct {
    game: *const Game,
    stage: Stage,
    // the strips' frame now, the whip hand, the px of his ground
    t: usize,
    hand: [2]f64,
    ground: f64,
    side: f64,

    fn age(seen: Seen, tick: u32) usize {
        return (seen.game.tick -% tick) / tick_frames;
    }
};

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const vein = &game.runs.vein;
    const cam = [2]f32{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) };
    const player = &game.player;
    const seen: Seen = .{
        .game = game,
        .stage = .of(player),
        .t = game.tick / tick_frames,
        .hand = hand_at(player, body),
        .ground = cull.bottom(body) - feet_up,
        .side = if (player.dir == .left) -1 else 1,
    };
    prints(seen, layer);
    layer.put(sorted, on_ground);

    layer.begin(cam);
    ring(seen, layer, .back);
    for (&vein.roots) |*root| if (root.live and behind(seen, root.mob, feet_key)) {
        rooted(seen, layer, root);
    };
    layer.put(sorted, feet_key - over);

    layer.begin(cam);
    var key = feet_key;
    for (&vein.roots) |*root| if (root.live) {
        key = @max(key, cull.feet(view_mob.sprite(game, root.mob)));
        if (!behind(seen, root.mob, feet_key)) rooted(seen, layer, root);
    };
    for (vein.breaks.items) |broken| if (broken.at.live) ended(seen, layer, broken);
    for (vein.prints.items) |mark| if (mark.live) {
        const age = seen.age(mark.tick);
        if (age < slam_frames) key = @max(key, mark.ground);
        const blood = layer.bleeding(mark.bleeds);
        art_form_vampire_vein.slam_burst(layer.pen(), blood, mark.x, mark.ground, age, 71);
    };
    airborne(seen, layer);
    for (vein.strikes.items, 0..) |mark, k| if (mark.live and seen.age(mark.tick) < spray_frames) {
        const at = chest_of(seen, mark);
        const ground: f64 = mark.ground;
        const age = seen.age(mark.tick);
        const pen = layer.pen();
        const blood = layer.bleeding(mark.bleeds);
        const x = at[0] - 2 * at_side(seen, mark.x);
        art_form_vampire_vein.crack(pen, blood, x, at[1] - 1, ground, age, k + 30);
    };
    ring(seen, layer, .front);
    if (player.mode == .attack and player.fighter() == .vein) moving(seen, layer, body);
    cracked(seen, layer);
    homes(seen, layer);
    layer.put(sorted, key + over);
}

const slam_frames = 18;
const spray_frames = 30;
const print_frames = 180;
const print_fades = 40;

/// a hauled mob drawn off the ground, its shadow left on it
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const haul = game.runs.vein.hauled(i) orelse return;
    const up = @max(0, @round(haul.lift));
    const size: layout.Size = @bitCast(sprite.size);
    const stands = @as(f32, @floatFromInt(size.feet_up)) - up;
    sprite.y -= up;
    sprite.* = cell.feet_up(sprite.*, @intFromFloat(std.math.clamp(stands, -32, 31)));
}

// the strips' marks by facing: down, up, from the side
fn facing_of(player: *const Player) usize {
    return switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
}

// the whip hand in world px: the strip's mark in a move of the set, else the ready hand's
fn hand_at(player: *const Player, body: layout.Sprite) [2]f64 {
    const facing = facing_of(player);
    const frame = player_look.frame(player);
    const ready = strips.vein.lash_hands[facing][3];
    const moves = player.mode == .attack and player.fighter() == .vein and !player.flinching();
    const hands = if (!moves) ready else hands: {
        const motion = player.spec().motion;
        if (motion == .haul) break :hands strips.vein.haul_hands[facing][frame];
        if (motion == .tear) break :hands strips.vein.tear_hands[facing][frame];
        const reels = motion == .reel or motion == .reel_hold;
        if (reels) break :hands strips.vein.reel_hands[facing][frame];
        break :hands strips.vein.lash_hands[facing][frame];
    };
    const lead: f64 = switch (player.dir) {
        .right => 1,
        .left => -1,
        .up, .down => 0,
    };
    const at = spot(player, body, hands[0]);
    // out of a move the coat hangs closed over the ready hand
    return .{ at[0] + if (moves) lead else -lead * coat_px, at[1] };
}

const coat_px = 2;

// the hand that holds a vein to `at`: walking away from its mob the other one, behind him
fn holding_hand(seen: Seen, at: [2]f64) [2]f64 {
    const across = seen.stage.dir == .left or seen.stage.dir == .right;
    const moves = seen.game.player.mode == .attack;
    if (moves or !across or at_side(seen, at[0]) == seen.side) return seen.hand;
    return .{ 2 * seen.stage.feet[0] - seen.hand[0], seen.hand[1] };
}

// a strip cell's px on the world, the cell's bottom on the body's
fn spot(player: *const Player, body: layout.Sprite, px: [2]u8) [2]f64 {
    const size: layout.Size = @bitCast(body.size);
    const half = @as(f64, @floatFromInt(size.w)) * layout.tile_px / 2;
    const cell_px = strips.cell_px;
    const x = float(if (player.dir == .left) cell_px - 1 - px[0] else px[0]);
    return .{
        body.x + half - cell_px / 2 + x,
        cull.bottom(body) - cell_px + float(px[1]),
    };
}

// the vein's end in mob i: its heart, the middle of its body, off the ground with it
fn chest(seen: Seen, i: usize) [2]f64 {
    const game = seen.game;
    const drawn = view_mob.sprite(game, i);
    const ground = cull.feet(drawn);
    const size: layout.Size = @bitCast(drawn.size);
    const middle = drawn.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
    const up = if (game.runs.vein.hauled(i)) |haul| haul.lift else 0;
    return .{ middle, ground - up - heart_up.get(game.mobs.kind[i]) };
}

// px over its ground each kind's heart beats: the middle of its shell, chest or housing
const heart_up = std.EnumArray(entity_mob.Kind, f64).init(.{
    .grazer = 6,
    .crab = 6,
    .collie = 7,
    .banger = 9,
    .tripod = 32,
    .kite = 7,
    .pigeonhole = 10,
});

// the chest of the mob a mark is on, where it stood once it is gone
fn chest_of(seen: Seen, mark: Vein.Mark) [2]f64 {
    const mobs = &seen.game.mobs;
    if (mark.mob < mobs.n and mobs.alive(mark.mob)) return chest(seen, mark.mob);
    return .{ mark.x, mark.ground - fallen_up };
}

const fallen_up = 9;

// 1 a point to the right of him, -1 to the left
fn at_side(seen: Seen, x: f64) f64 {
    return if (x < seen.stage.feet[0]) -1 else 1;
}

// a vein he turns his back on, or whose mob stands well up the screen, runs behind him
fn behind(seen: Seen, i: usize, feet_key: f32) bool {
    const mob_feet = cull.feet(view_mob.sprite(seen.game, i));
    if (mob_feet > feet_key) return false;
    return seen.stage.dir == .up or mob_feet < feet_key - up_screen;
}

const up_screen = 14;

fn prints(seen: Seen, layer: *Layer) void {
    for (seen.game.runs.vein.prints.items, 0..) |mark, k| {
        const age = seen.age(mark.tick);
        if (!mark.live or age >= print_frames) continue;
        const left = float(print_frames - age) / print_fades;
        const pen: Fading = .{ .pen = layer.bleeding(mark.bleeds), .share = @min(1, left) };
        art_form_vampire_vein.blood_print(pen, mark.x, mark.ground, age, k);
    }
}

// a pen whose px go one by one
const Fading = struct {
    pen: Layer.Pen,
    share: f64,

    pub fn put(self: Fading, x: f64, y: f64, color: palette.Color) void {
        if (self.share < 1 and !self.pen.kept(@abs(x), @abs(y), self.share)) return;
        self.pen.put(x, y, color);
    }

    pub fn kept(self: Fading, x: f64, y: f64, share: f64) bool {
        return self.pen.kept(x, y, share);
    }
};

// a vein from its mob to the hand: grown out of the cracked whip, writhing till it hangs, taut
// while it is pulled on; cold and blue till its mob has a wound, then the red floods it from there
fn rooted(seen: Seen, layer: *Layer, root: *const Vein.Root) void {
    const game = seen.game;
    const player = &game.player;
    const i = root.mob;
    const from = chest(seen, i);
    const to = holding_hand(seen, from);
    const age = seen.age(root.born);
    const blood = layer.bleeding(game.mobs.row(i).bleeds);
    const wounds = game.statuses.stacks(Status.Carrier.mob(i), .wound);
    const pull = pull_on(game, i);
    // a bulge leaves the heart on its beat, a third of the way ahead of the next, and is drunk as
    // it reaches the hand
    const every: f64 = @floatFromInt(Vein.pulse_every(wounds, player.gain));
    const beat = 1 - @min(1, float(root.wait) / every);
    const calm = art_form_vampire_vein.calm_at(age -| grow_frames);
    const apart = @sqrt(square(from[0] - to[0]) + square(from[1] - to[1]));
    const lashed = game.runs.vein.ring.tick != root.born;
    const grown = if (lashed) @min(1, float(age + 1) / grow_frames) else 1;
    const strained = std.math.clamp((apart - stretch_from) / (Vein.snap_px - stretch_from), 0, 1);
    var look: art_form_vampire_vein.Look = .{
        .sag = (sag_px + @max(0, 40 - apart) * 0.12) * calm * (1 - strained),
        .grown = grown,
        .wave = art_form_vampire_vein.writhe_most * (1 - calm) + strained * 0.6,
        .seed = @as(usize, i) * 7 + root.born % 97,
        .drip = @as(usize, i) * 5,
        .shade = art_form_vampire_vein.shade_of(to, from),
        .flow = beat,
    };
    if (pull) |thrum| {
        look.sag = thrum;
        look.wave = if (game.runs.vein.hauled(i) != null) 0.6 else 0;
    }
    const pen = layer.pen();
    const flooded = @min(1, float(seen.age(root.woke) + 1) / flood_frames);
    const floods = root.pumps and root.woke != root.born and flooded < 1;
    if (!root.pumps or floods) {
        var dead = look;
        dead.flow = null;
        const chilled: Layer.Pen = .{ .layer = layer, .remap = &DotPen.cold };
        art_form_vampire_vein.cord(chilled, chilled, from, to, seen.t, dead);
        if (!root.pumps) art_form_vampire_vein.heart(chilled, from, null);
    }
    if (root.pumps) {
        if (floods) look.grown = flooded;
        art_form_vampire_vein.cord(pen, blood, from, to, seen.t, look);
        art_form_vampire_vein.heart(pen, from, beat);
        if (root.wait < drop_ticks and pull == null) {
            const u = 1 - float(root.wait) / drop_ticks;
            vampire_ink.drop_home(blood, from, to, vampire_ink.ease_in(u), 3);
        }
    }
    if (pull == null or player.move != .leap) return;
    const plants = player.mode_ticks >= fight_form_vampire_vein.tear_brace;
    if (Vein.lifts(&game.mobs, i) or !plants) return;
    const braced = float(player.mode_ticks - fight_form_vampire_vein.tear_brace);
    const glow = braced / (fight_form_vampire_vein.tear_rip - fight_form_vampire_vein.tear_brace);
    art_form_vampire_vein.taut_glow(pen, to, from, look.sag, glow);
    art_form_vampire_vein.root_beads(blood, from, at_side(seen, from[0]), seen.t);
}

const grow_frames = 4;
const flood_frames = 12;
const drop_ticks = 28;
const sag_px = 3;
const stretch_from = 64;

fn square(v: f64) f64 {
    return v * v;
}

// a vein pulled on hangs no more: its thrum, null while nobody pulls
fn pull_on(game: *const Game, i: usize) ?f64 {
    const player = &game.player;
    if (game.runs.vein.hauled(i) != null) return 0;
    if (player.mode != .attack or player.fighter() != .vein) return null;
    const ticks = player.mode_ticks;
    const t = game.tick / tick_frames;
    const tears = player.move == .leap and !Vein.lifts(&game.mobs, i);
    if (tears and ticks < fight_form_vampire_vein.tear_rip) {
        const braced = ticks >= fight_form_vampire_vein.tear_brace;
        return if (ticks < taut_from) null else art_form_vampire_vein.thrum_at(t, braced);
    }
    const answers = player.move == .leap or player.move == .reel;
    const pulls = ticks >= taut_from and ticks < fight_form_vampire_vein.haul_up;
    return if (answers and pulls) 0 else null;
}

const taut_from = 2;

fn ended(seen: Seen, layer: *Layer, broken: Vein.Break) void {
    const age = seen.age(broken.at.tick);
    if (age >= wound_frames) return;
    const from = chest_of(seen, broken.at);
    const to = holding_hand(seen, from);
    const side = at_side(seen, from[0]);
    const ground: f64 = broken.at.ground;
    const blood = layer.bleeding(broken.at.bleeds);
    var cord = layer.pen();
    if (broken.dead) cord.remap = &DotPen.cold;
    const limp = broken.how != .far;
    switch (broken.how) {
        .far, .dry, .fell => {
            art_form_vampire_vein.snapped(cord, blood, from, to, ground, age, seen.t, limp);
        },
        .torn => {
            art_form_vampire_vein.torn(layer.pen(), seen.hand, from, side, age, seen.t);
            art_form_vampire_vein.rip(layer.pen(), blood, from, side, ground, age, seen.t);
        },
        .felled => {},
    }
    if (broken.how != .fell and broken.how != .felled) return;
    // felled, its wounds burst as it falls
    if (age < 12) vampire_ink.gout(blood, from[0], from[1], ground, age, broken.at.mob, 1.5);
    if (age < 26) vampire_ink.spray(blood, from[0], from[1], ground, age, 47, 12, -1.57, 2.2);
}

const wound_frames = 28;

fn airborne(seen: Seen, layer: *Layer) void {
    const game = seen.game;
    for (&game.runs.vein.hauls) |*haul| {
        if (!haul.live or !game.mobs.alive(haul.mob)) continue;
        const x = fixed.float_of(game.mobs.middle(haul.mob)[0]);
        const feet = cull.feet(view_mob.sprite(game, haul.mob)) - haul.lift;
        const ticks = game.player.mode_ticks;
        art_form_vampire_vein.clods(layer.pen(), x, feet, ticks / tick_frames);
        const falls = !haul.cut and ticks >= fight_form_vampire_vein.haul_slam;
        if (falls) art_form_vampire_vein.streaks(layer.pen(), x, feet);
    }
}

// the first lash comes over his whip shoulder, the second flat round him: how the swing drawn from
// the side lies on the screen for each facing
fn lay_of(dir: @FieldType(Player, "dir"), across: bool) art_form_vampire_vein.Lay {
    if (across) return switch (dir) {
        .right => .side,
        .left => .{ .ahead = .{ -1, 0 } },
        .down => .{ .ahead = .{ 0, 1 }, .down = .{ -1, 0 }, .shade = .{ 1, 0 } },
        .up => .{ .ahead = .{ 0, -1 }, .down = .{ 1, 0 }, .shade = .{ 1, 0 } },
    };
    return switch (dir) {
        .right => .side,
        .left => .{ .ahead = .{ -1, 0 } },
        .down => .{ .ahead = .{ 0, 1 }, .down = .{ 0.6, 0.7 }, .shade = .{ 1, 0 } },
        .up => .{ .ahead = .{ 0, -1 }, .down = .{ -0.7, 0.4 }, .shade = .{ 1, 0 } },
    };
}

fn whip(
    seen: Seen,
    pen: Layer.Pen,
    lay: art_form_vampire_vein.Lay,
    rope: art_form_vampire_vein.Rope,
) void {
    const gain = seen.game.player.gain;
    if (gain >= 1) art_form_vampire_vein.strand(pen, lay, seen.hand, rope, .wine);
    art_form_vampire_vein.whip(pen, lay, seen.hand, rope);
    if (gain < 2) return;
    var wider = rope;
    wider.phase += 2;
    art_form_vampire_vein.strand(pen, lay, seen.hand, wider, .pink);
}

fn reach_of(player: *const Player) f64 {
    return art_form_vampire_vein.lash_reach + float(Vein.lash_gains[player.gain]);
}

/// what he does now: the lash's swing, the strain of the tear, the loop overhead
fn moving(seen: Seen, layer: *Layer, body: layout.Sprite) void {
    const motion = seen.game.player.spec().motion;
    if (motion == .lash or motion == .lash_across) return swing(seen, layer.pen());
    if (motion == .tear) return strains(seen, layer.pen(), body);
    if (motion == .reel or motion == .reel_hold) loop(seen, layer, body);
}

fn swing(seen: Seen, pen: Layer.Pen) void {
    const player = &seen.game.player;
    const spec = player.spec();
    const crack = art_form_vampire_vein.crack_frame;
    const into = player.mode_ticks + crack * tick_frames;
    if (into < spec.windup) return;
    const age = (into - spec.windup) / tick_frames;
    if (age > crack + 1) return;
    const across = spec.motion == .lash_across;
    const pose_at = if (across)
        &art_form_vampire_vein.across_pose
    else
        &art_form_vampire_vein.swing_pose;
    const lay = lay_of(player.dir, across);
    const reach = reach_of(player);
    if (age >= crack) {
        const from: f64 = if (across) 1.6 else -1.0;
        const lead = pose_at(crack, reach).angle;
        const past = age - crack;
        art_form_vampire_vein.lash_smear(pen, lay, seen.hand, from, lead, reach, past);
    }
    const pose = pose_at(age, reach);
    if (age <= crack) whip(seen, pen, lay, .{
        .angle = pose.angle,
        .length = pose.length,
        .amp = if (age < 4) 2.5 else 1.2,
        .phase = float(seen.t) * 1.4,
        .sag = if (age < 4) -2 else 1,
        .crack = age == crack,
    });
}

// his feet slip in the tear's pull, then he strains till the vein comes out
fn strains(seen: Seen, pen: Layer.Pen, body: layout.Sprite) void {
    const player = &seen.game.player;
    const ticks = player.mode_ticks;
    const slipped = ticks -% fight_form_vampire_vein.tear_slip;
    const x = seen.stage.feet[0];
    if (slipped < 12) vampire_ink.dust(pen, x, seen.ground, slipped / tick_frames, 7);
    if (ticks >= fight_form_vampire_vein.tear_rip) return;
    const faces = strips.vein.tear_faces[facing_of(player)];
    const face = spot(player, body, faces[player_look.frame(player)]);
    art_form_vampire_vein.strain(pen, face, .{ x, seen.ground }, seen.side, seen.t);
}

/// the loop overhead while the reel is pressed or held, each stage's flash, its slack end
fn loop(seen: Seen, layer: *Layer, body: layout.Sprite) void {
    const player = &seen.game.player;
    const pen = layer.pen();
    const ticks = player.mode_ticks;
    const stages = Vein.open_stages(player.gain);
    const full = fight_form_vampire_vein.stage_ticks[fight_form_vampire_vein.stage_ticks.len - 1];
    if (player.move == .finisher) {
        const slack = seen.game.runs.vein.slack;
        const charge = float(slack.held) / float(full);
        const age = seen.age(slack.tick);
        return art_form_vampire_vein.slack(pen, seen.hand, seen.ground, charge, age, seen.t);
    }
    const thrown = player.move != .charge and ticks >= player.spec().windup;
    if (thrown or ticks < loop_from) return;
    const charge = float(@min(ticks, stages[stages.len - 1])) / float(full);
    art_form_vampire_vein.lasso(pen, seen.hand, charge, seen.t);
    if (charge > 0.3) eyes.flare(pen, body);
    art_form_vampire_vein.rising(pen, .{ seen.stage.feet[0], seen.ground }, seen.t);
    for (stages) |at| if (ticks >= at) {
        art_form_vampire_vein.full_flash(pen, seen.hand, (ticks - at) / tick_frames);
    };
}

const loop_from = 4;

// the last lash's crack: in the air a star and a puff; the whip coils back unless it became a vein
fn cracked(seen: Seen, layer: *Layer) void {
    const vein = &seen.game.runs.vein;
    const crack = vein.crack;
    const age = seen.age(crack.tick);
    if (!crack.live or age >= air_frames) return;
    const lay = lay_of(seen.stage.dir, crack.across);
    const reach = reach_of(&seen.game.player);
    const pen = layer.pen();
    for (vein.roots) |root| if (root.live and root.born == crack.tick) return;
    art_form_vampire_vein.recoil(pen, lay, seen.hand, reach, age, seen.t);
    if (crack.hit) return;
    const tip = lay.at(seen.hand, reach * 0.99, -2);
    const lands = @max(tip[1] + 2, tip_ground(seen, tip));
    art_form_vampire_vein.air_crack(pen, tip, seen.side, lands, age);
    art_form_vampire_vein.crack_ticks(pen, tip, seen.side, age);
}

const air_frames = 16;

// the ground under the whip's tip: his own from the side, along his way facing up or down
fn tip_ground(seen: Seen, tip: [2]f64) f64 {
    return switch (seen.stage.dir) {
        .right, .left => seen.ground,
        .up, .down => tip[1] + (seen.ground - seen.hand[1]),
    };
}

fn homes(seen: Seen, layer: *Layer) void {
    for (seen.game.runs.vein.homes.items) |home| {
        const flown: i32 = @bitCast(seen.game.tick -% home.tick);
        if (!home.live or flown < 0) continue;
        const u = float(@intCast(flown)) / Vein.home_ticks;
        const to = [2]f64{ seen.stage.feet[0] + 2 * seen.side, seen.ground - 13 };
        const blood = layer.bleeding(home.bleeds);
        vampire_ink.drop_home(blood, chest_of(seen, home), to, vampire_ink.ease_in(u), 12);
    }
}

/// the crimson reel's ring running out over the ground, he and the near mobs inside it
fn ring(seen: Seen, layer: *Layer, half: art_form_vampire_vein.Half) void {
    const thrown = seen.game.runs.vein.ring;
    const age = seen.game.tick -% thrown.tick;
    if (!thrown.live or age >= Vein.ring_ticks + 4) return;
    const r = Vein.ring_px(thrown, age);
    const x, const y = seen.stage.feet;
    art_form_vampire_vein.ring(layer.pen(), x, y - ring_up, r, r * Vein.ring_flat, seen.t, half);
}

const ring_up = 6;
