//! the cyborg's punch in the run: the ram's hits and waves, the gut blow that takes the breath

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
waves: [waves_most]Wave = @splat(.{}),
next_wave: u8 = 0,
// the hits landed lately, struck or not, for the view; a new one takes the oldest's place
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// small foes off the ground
tosses: Tosses = .{},
// the px of his way done by the move under way
gone: i32 = 0,
// a foe stood before him: he goes no farther till the next move
blocked: bool = false,
// the foe whose blow the raised fist caught in this move
caught: bool = false,
// moves made: each takes the next take of its sounds
turn: u8 = 0,

const Punch = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);
const audio_sfx = @import("../../audio/sfx.zig");
const combat = @import("../../fight/combat.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const Player = @import("../../Player.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shots = @import("../../entity/Shots.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const cyborg_ink = @import("../../art/form/cyborg/ink.zig");
const art_form_cyborg_punch = @import("../../art/form/cyborg/punch.zig");
const stance = @import("../../art/form/cyborg/punch/stance.zig");
const punch_pressed_air = @import("../../art/form/cyborg/punch/pressed_air.zig");
const fight_form_cyborg_punch = @import("../../fight/form/cyborg/punch.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const arm_sound = @import("arm_sound.zig");
const foe = @import("foe.zig");
const Tosses = @import("Tosses.zig");

/// a wave of pressed air on its way; two rams' worth, past it the oldest goes
pub const Wave = struct {
    live: bool = false,
    stage: u3 = 1,
    // which of its hit's waves
    nth: u3 = 0,
    // ticks, below 0: not out yet
    age: i16 = 0,
    // the fist of its hit then, px
    from: [2]f64 = .{ 0, 0 },
    floor: f64 = 0,
    dir: SheetStrip.Dir = .right,
    struck: Shots.Struck = .empty,
};
const waves_most = 2 * load.stages;
const wave_damage = 4;
// of a fist's blow, heard
const wave_share = 0.6;

pub const Mark = struct {
    live: bool = false,
    kind: Kind = .ram,
    // the ram's stage or the weapon's level
    stage: u3 = 0,
    nth: u3 = 0,
    last: bool = false,
    // the foe was about to strike
    timed: bool = false,
    // the gust out of its back found another one
    behind: bool = false,
    tick: u32 = 0,
    // his fist and his feet's line then, px
    at: [2]f64 = .{ 0, 0 },
    floor: f64 = 0,
    dir: SheetStrip.Dir = .right,

    pub const Kind = enum { ram, gut };
};
const marks_most = 10;
/// ticks a mark is drawn at most
pub const mark_ticks = 60;

const flight_fall = 0.34;
// px a frame a thrown one leaves the ground with, by stage; a tap only shoves
const throw_up = [stance.rows.len]f32{ 0, 2.9, 3.1, 3.2, 3.2, 3 };
const Arc = struct { up: f32, ticks: u16 };
const arcs = blk: {
    var out: [throw_up.len]Arc = undefined;
    for (&out, throw_up) |*arc, up| arc.* = .{
        .up = up * up / (2 * flight_fall),
        .ticks = @intFromFloat(@round(2 * up / flight_fall * stance.frame_ticks)),
    };
    break :blk out;
};

/// px mob i is off the ground now
pub fn height(self: *const Punch, i: usize, tick: u32) f32 {
    return self.tosses.height(i, tick);
}

const inner_push = 3;
const last_push = [stance.rows.len]i32{ 9, 32, 28, 28, 30, 38 };
const big_slide = 15;
const big_recoil = 9;
/// the timed blow's harm by weapon level
const timed_damage = [3]u16{ 26, 32, 40 };
const gust_far = 52;
const gust_tall = 18;
const second = 60;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Punch, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    for (&self.waves) |*wave| wave.live = false;
    for (&self.marks) |*mark| mark.live = false;
    self.tosses.clear();
    self.gone = 0;
    self.blocked = false;
    self.caught = false;
}

pub fn move_of(player: *const Player) ?stance.Move {
    if (player.in_hand() != .punch or player.mode != .attack) return null;
    if (player.move == fight_form_cyborg_punch.gut_blow) return .gut;
    if (player.move == .light1) return .{ .ram = 0 };
    const stage = load.stage_of_move(player.move);
    return if (stage > 0) .{ .ram = stage } else null;
}

pub fn step(self: *Punch, context: Context, _: ?[4]i32) void {
    const player = context.scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const move = move_of(player);
    if (!self.awake and move == null) return;
    self.awake = true;
    for (&self.waves) |*wave| if (wave.live) self.fly(context.scene, wave);
    _ = self.tosses.step(context.scene);
    self.ring_on(context.scene);
    self.breathless(context.scene);
    self.strike(context, move orelse return);
}

fn strike(self: *Punch, context: Context, move: stance.Move) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) {
        self.gone = 0;
        self.blocked = false;
        self.caught = false;
        self.turn +%= 1;
        if (move == .ram) self.let_go(scene, move.ram);
    }
    const f = ticks / stance.frame_ticks;
    self.go(scene, move, f);
    if (move == .gut and f < stance.gut.hit) {
        // from the press on: a blow that comes first runs into the fist
        player.arms.guard.answer = .catches;
        player.arms.guard.front = true;
        if (player.arms.guard.taken()) |blow| {
            if (blow.kind == .claw) self.caught = true;
        }
    }
    if (ticks % stance.frame_ticks != 0) return;
    switch (move) {
        .gut => switch (f) {
            stance.gut.dive => say(scene, "swing", .{ .nth = self.turn }),
            stance.gut.hit => self.into_the_gut(context),
            else => {},
        },
        .ram => |stage| {
            const row = stance.rows[stage];
            for (row.hits, 0..) |hit, nth| {
                if (f == hit) self.ram(context, stage, nth);
                // the sleeve kicks open between two hits, unless the next one is there already
                const opens = nth + 1 < row.hits.len and f == hit + stroke_frames and
                    f < row.hits[nth + 1];
                if (opens and stage > 0) say(scene, "plate", .{ .nth = self.turn +% nth });
            }
            // red's jets carry him on, no foe before him, till the arm springs back
            const rides = f == row.last() + stroke_frames;
            if (stage < load.stages or !(rides or f == row.recoil) or met(scene, too_near)) return;
            const how: Said = .{ .nth = self.turn };
            if (rides) say(scene, "ride", how) else say(scene, "toss", how);
        },
    }
}

// frames a stroke stands out before the arm goes back
const stroke_frames = 3;

// his way as drawn; a foe in the fist's reach holds him where he is
fn go(self: *Punch, scene: Scene, move: stance.Move, f: usize) void {
    const player = scene.player;
    const to: i32 = @intFromFloat(stance.way(move, f) * fixed.one);
    const by = @divTrunc(to - self.gone, 2);
    self.gone += by;
    if (by > 0) {
        const arrived = if (move == .gut) f < stance.gut.hit else f < stance.rows[move.ram].hits[0];
        if (arrived and !self.blocked) self.blocked = met(scene, contact);
        if (arrived and self.blocked) return;
        if (!arrived and met(scene, too_near)) return;
    }
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(by)), scene.solid);
}

// px before his feet a foe's body stops the run, and all that follows
const contact = 15;
const too_near = 8;

fn met(scene: Scene, ahead: i32) bool {
    const box = box_ahead(scene.player, 0, ahead, 12);
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.alive(i) and fixed.overlaps(box, scene.mobs.body_of(i))) return true;
    }
    return fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
}

// px from his feet on, `from` to `to` ahead and `wide` across; a body stands up from its feet
fn box_ahead(player: *const Player, from: i32, to: i32, wide: i32) [4]i32 {
    const feet = fixed.px(player.feet_middle());
    const long = to - from;
    return switch (player.dir) {
        .right => .{ feet[0] + from, feet[1] - wide, long, wide + 4 },
        .left => .{ feet[0] - to, feet[1] - wide, long, wide + 4 },
        .down => .{ feet[0] - @divTrunc(wide, 2), feet[1] - 8 + from, wide, long + 4 },
        .up => .{ feet[0] - @divTrunc(wide, 2), feet[1] - 8 - to, wide, long + 4 },
    };
}

/// his fist from his feet, the drawn arm's
fn fist_ahead(move: stance.Move, f: usize, dir: SheetStrip.Dir) [2]f64 {
    const now = stance.moment(move, f);
    return stance.joints(now, art_form_cyborg_punch.spot_of(move, now.beat), dir).fist;
}

fn leave(self: *Punch, scene: Scene, move: stance.Move, f: usize, how: Mark) *Mark {
    const player = scene.player;
    const feet = fixed.to_float(player.feet_middle());
    const fist = fist_ahead(move, f, player.dir);
    const out = &self.marks[self.next_mark];
    self.next_mark = (self.next_mark + 1) % marks_most;
    out.* = how;
    out.live = true;
    out.tick = scene.tick;
    out.at = .{ @round(feet[0]) + fist[0], @round(feet[1]) + fist[1] };
    out.floor = @round(feet[1]);
    out.dir = player.dir;
    return out;
}

const Said = struct { nth: usize = 0, bend: i8 = 0, share: f32 = 1, pan: i8 = 0 };

fn say(scene: Scene, comptime label: []const u8, how: Said) void {
    put(scene, one_of(scene, label, how.nth), how);
}

// a sound of the arm's set, `nth` picks its take
fn one_of(scene: Scene, comptime label: []const u8, nth: usize) Sounds.Entry {
    var own: Sounds = .empty;
    const level = scene.skilltree.blade_gain(.punch);
    arm_sound.play(&own, "cyborg_punch_" ++ label, level, nth);
    return own.slice()[0];
}

// over what a blow's own code put for the same sound: through three foes it is one, as loud as
// the set stands
fn put(scene: Scene, heard: Sounds.Entry, how: Said) void {
    const gain = Mixer.gain_of(how.share * fight_form_cyborg_punch.sound_share);
    scene.put(heard.sound, gain, how.pan, heard.pitch + how.bend);
}

// how a foe's own sound comes to him
fn heard_from(scene: Scene, i: usize) Said {
    const away = fixed.to_float(scene.mobs.middle(i) - scene.player.feet_middle());
    const near = @as(f32, @floatFromInt(audio_sfx.gain_of(vecmath.len(away)))) / Mixer.full;
    return .{ .nth = i, .share = near, .pan = scene.pan_at(scene.mobs.middle(i)[0]) };
}

fn let_go(self: *const Punch, scene: Scene, stage: u3) void {
    switch (stage) {
        0 => say(scene, "let", .{ .nth = self.turn }),
        inline 1...load.stages => |k| {
            say(scene, "let" ++ .{'0' + @as(u8, k)}, .{ .nth = self.turn });
        },
        else => unreachable,
    }
}

// what a stroke came to, the loudest last
const Met = enum(u8) { air, turned, felled, stands };

fn louder(a: Met, b: Met) Met {
    return @fromBackingInt(@max(@backingInt(a), @backingInt(b)));
}

// how a stroke sounds that goes in
fn blow_of(self: *const Punch, scene: Scene, stage: u3, nth: usize) Sounds.Entry {
    if (nth + 1 == stance.rows[stage].hits.len) return if (is_full(scene, stage))
        one_of(scene, "last_great", self.turn)
    else
        one_of(scene, "last", self.turn);
    return switch (nth) {
        inline 0...load.stages - 1 => |k| one_of(scene, "hit" ++ .{'1' + k}, self.turn),
        else => unreachable,
    };
}

fn stroke(self: *const Punch, scene: Scene, stage: u3, nth: usize, came_to: Met) void {
    const lets_go = stage > 0 and nth + 1 == stance.rows[stage].hits.len;
    const how: Said = .{ .nth = self.turn +% nth };
    switch (came_to) {
        .stands => put(scene, self.blow_of(scene, stage, nth), .{}),
        .felled => if (lets_go)
            put(scene, self.blow_of(scene, stage, nth), .{})
        else
            say(scene, "burst", how),
        // a shut shell and a pot ring themselves, its waves go off all the same
        .air, .turned => if (lets_go)
            say(scene, "gust", .{ .nth = self.turn, .bend = gust_bends[stage] })
        else if (came_to == .air)
            say(scene, "jab", how),
    }
}

// a bigger stage's air is heavier
const gust_bends = blk: {
    var out: [load.stages + 1]i8 = undefined;
    for (&out, 0..) |*bend, stage| {
        bend.* = Mixer.pitch_of(1 - @as(f32, @floatFromInt(stage)));
    }
    break :blk out;
};

fn is_full(scene: Scene, stage: u3) bool {
    return stage == load.cap(scene.skilltree.blade_gain(.punch) + 1);
}

// what is seen of a hit after it: orange's shells come down, the breath goes out of a foe
fn ring_on(self: *const Punch, scene: Scene) void {
    for (&self.marks) |*mark| {
        // as the view counts: the frame this tick is drawn with
        const ticks = scene.tick +% 1 -% mark.tick;
        if (!mark.live or ticks >= mark_ticks or ticks % stance.frame_ticks != 0) continue;
        const f = ticks / stance.frame_ticks;
        switch (mark.kind) {
            .ram => {
                const throws = mark.stage == 3 and !mark.last;
                if (throws and f == shell_lands(mark)) say(scene, "shell", .{ .nth = mark.nth });
            },
            .gut => if (mark.timed) switch (f) {
                gust_at => if (mark.stage == 3) say(scene, "gust", .{ .nth = self.turn }),
                gasp_at => say(scene, "gasp", .{ .nth = self.turn }),
                behind_at => if (mark.behind) say(scene, "hit2", .{ .nth = self.turn }),
                else => {},
            },
        }
    }
}

// frames after a timed gut blow, the first two as view/form/cyborg/punch.zig draws them
const gust_at = 1;
const gasp_at = 2;
const behind_at = 4;

// frames after its hit, as art/form/cyborg/punch/grit.zig lets a shell fly (a test holds them
// together)
pub fn shell_lands(mark: *const Mark) usize {
    const up = 2.8 + cyborg_ink.noise(mark.nth, 4);
    const fall = 0.42;
    const high = mark.floor - (mark.at[1] - 3);
    const falls = (up + @sqrt(up * up + 2 * fall * high)) / fall;
    return stroke_frames + 1 + @as(usize, @intFromFloat(falls));
}

// a foe without breath pants (each with its wisps, view/form/cyborg/wisps.zig), and what blow it
// starts falls flat
fn breathless(self: *const Punch, scene: Scene) void {
    const mobs = scene.mobs;
    // a weapon the counter itself knocked down: the blow is all that is heard
    const countered = for (&self.marks) |*mark| {
        if (mark.live and mark.kind == .gut and scene.tick -% mark.tick == 1) break true;
    } else false;
    for (0..mobs.n) |i| {
        const left = scene.statuses.breath.left[@backingInt(Status.Carrier.mob(i))];
        if (left == 0 or !mobs.alive(i)) continue;
        if (left > 1 and (left - 1) % pant_ticks == 0) say(scene, "pant", heard_from(scene, i));
        const stalled = !countered and mobs.state[i] == .recover and
            mobs.timer[i] == mobs.strike(i).recover + Mobs.stall_ticks;
        if (stalled) say(scene, "flop", heard_from(scene, i));
    }
}
const pant_ticks = 30;

// what a hit of a row takes by its stage: one of the others, the last, worth two of them
const Share = struct { damage: u16, poise: u8 };
const shares = blk: {
    var out: [stance.rows.len][2]Share = undefined;
    for (&out, stance.rows, 0..) |*pair, row, stage| {
        const spec = @field(fight_form_cyborg_punch.moves, @tagName(load.release(stage)));
        const others = row.hits.len - 1;
        const share = spec.damage / (others + 2);
        pair.* = .{
            .{ .damage = share, .poise = @max(1, spec.poise / 2 / others) },
            .{ .damage = spec.damage - share * others, .poise = spec.poise - spec.poise / 2 },
        };
    }
    break :blk out;
};

fn ram(self: *Punch, context: Context, stage: u3, nth: usize) void {
    const scene = context.scene;
    const player = scene.player;
    const row = stance.rows[stage];
    const is_last = nth + 1 == row.hits.len;
    const f = row.hits[nth];
    const landed = self.leave(scene, .{ .ram = stage }, f, .{
        .stage = stage,
        .nth = @intCast(nth),
        .last = is_last,
    });
    if (is_last) for (0..stage) |k| {
        self.waves[self.next_wave] = .{
            .live = true,
            .stage = stage,
            .nth = @intCast(k),
            .age = -@as(i16, @intCast(k * stance.frame_ticks)),
            .from = landed.at,
            .floor = landed.floor,
            .dir = landed.dir,
        };
        self.next_wave = (self.next_wave + 1) % waves_most;
    };
    const harm = shares[stage][@intFromBool(is_last)];
    const damage = harm.damage;
    const poise = harm.poise;
    const weight: combat.Weight = if (!is_last or stage == 0) .flown else .heavy;
    const sound = self.blow_of(scene, stage, nth).sound;
    var came_to: Met = .air;
    const box = box_ahead(player, 0, reach_px, 18);
    const from = player.feet_middle();
    var big = false;
    var struck: Mobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        struck.set(i);
        const light = foe.light(scene.mobs, i);
        // a small one hangs on the fist through the row, its claws do not shut between two hits
        if (light and (stage > 0 or nth > 0)) scene.mobs.grab(i, from, grip_ticks);
        const went_in = fight_hit.hit_mob(scene, i, weight, damage, poise, from, sound);
        came_to = louder(came_to, if (!went_in) .turned else fate(scene, i));
        if (!went_in) continue;
        big = big or !light;
        const last_far = if (light) last_push[stage] else big_slide;
        const far = if (is_last) last_far else inner_push;
        if (!light and !is_last) continue;
        if (is_last and light and stage > 0) {
            self.toss(context, @intCast(i), arcs[stage], far, damage);
        } else push(context, i, far, damage);
    }
    if (is_last) for (&self.waves) |*wave| {
        // who takes the fist does not take its waves too
        if (wave.live and wave.age <= 0) for (0..scene.mobs.n) |i| {
            if (struck.isSet(i)) wave.struck.set(i);
        };
    };
    if (big and is_last and stage > 0) {
        const back = fixed.sub(big_recoil);
        player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(-back)), scene.solid);
    }
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        hit_dummy(scene, damage, weight);
        came_to = .stands;
    }
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (!fixed.overlaps(box, fight_hit.object_box(spot))) continue;
        _ = fight_hit.hit_object(scene, i);
        came_to = louder(came_to, .turned);
    }
    self.stroke(scene, stage, nth, came_to);
}

// the longest wait between two hits of a row and a little
const grip_ticks = 20;

fn fate(scene: Scene, i: usize) Met {
    return if (scene.mobs.alive(i)) .stands else .felled;
}

// px before his feet the fist's knuckles come to
const reach_px = 28;

fn hit_dummy(scene: Scene, damage: u16, weight: combat.Weight) void {
    const middle = Dummy.feet(game_overworld.built.dummy)[0];
    const side: i8 = if (middle < scene.player.feet_middle()[0]) -1 else 1;
    fight_hit.hit_dummy(scene, side, damage, weight);
}

fn toss(self: *Punch, context: Context, mob: u8, arc: Arc, far: i32, damage: u16) void {
    self.tosses.fling(context, mob, .{
        .way = context.scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one)),
        .px = @floatFromInt(far),
        .up = arc.up,
        .ticks = arc.ticks,
        .lies = null,
        .harm = damage / 2,
        .turns = null,
    });
}

fn push(context: Context, i: usize, far: i32, damage: u16) void {
    const scene = context.scene;
    if (!scene.mobs.alive(i)) return;
    // a crab the blow left shut would stand like a stone
    if (foe.light(scene.mobs, i)) scene.mobs.grab(i, scene.player.feet_middle(), grip_ticks);
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    const speed = Mobs.push_for(fixed.sub(1) * far);
    context.knocks.hurl(scene, i, way, speed, damage / 2);
}

fn into_the_gut(self: *Punch, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const level: u2 = @min(player.gain + 1, 3);
    const box = box_ahead(player, 0, reach_px, 16);
    const hit = nearest(scene, box);
    const timed = if (hit) |i| self.caught or about_to_strike(scene.mobs, i) else false;
    const mark = self.leave(scene, .gut, stance.gut.hit, .{
        .kind = .gut,
        .stage = level,
        .timed = timed,
    });
    const blow = if (timed)
        one_of(scene, "hit_great", self.turn)
    else
        one_of(scene, "hit1", self.turn);
    const i = hit orelse {
        if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
            hit_dummy(scene, player.spec().damage, .light);
            put(scene, blow, .{});
        }
        return;
    };
    // the claw is dropped before the blow lands: no foe turns it off with its own
    foe.wind(scene, i, @as(u16, if (timed) level else 1) * second);
    const spec = player.spec();
    const damage = if (timed) timed_damage[level - 1] else spec.damage;
    const from = player.feet_middle();
    const weight: combat.Weight = if (timed) .big else .light;
    if (fight_hit.hit_mob(scene, i, weight, damage, spec.poise, from, blow.sound)) {
        const stands = timed or scene.mobs.alive(i);
        if (stands) put(scene, blow, .{}) else say(scene, "burst", .{ .nth = self.turn });
    }
    push(context, i, if (foe.light(scene.mobs, i)) 9 else 7, damage);
    if (!timed or level < 3) return;
    // the third level's gust out of its back: who stands behind loses a breath too
    const gust = box_ahead(player, reach_px, reach_px + gust_far, gust_tall);
    for (0..scene.mobs.n) |j| {
        if (j == i or !scene.mobs.alive(j)) continue;
        if (!fixed.overlaps(gust, scene.mobs.body_of(j))) continue;
        const lifts = about_to_strike(scene.mobs, j);
        foe.wind(scene, j, @as(u16, if (lifts) level else 1) * second);
        push(context, j, 7, 0);
        mark.behind = true;
    }
}

// its weapon up, on its way, or between two blows of a row
fn about_to_strike(mobs: *const Mobs, i: usize) bool {
    const state = mobs.state[i];
    return foe.lifts_weapon(mobs, i) or state == .lunge or state == .gap;
}

fn nearest(scene: Scene, box: [4]i32) ?usize {
    const from = scene.player.feet_middle();
    var best: ?usize = null;
    var best_far: i32 = std.math.maxInt(i32);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        const far = fixed.len(scene.mobs.middle(i) - from);
        if (far >= best_far) continue;
        best_far = far;
        best = i;
    }
    return best;
}

/// the wave as it is drawn, ahead being to the right; null: not out yet or gone
pub fn drawn(wave: *const Wave) ?punch_pressed_air.Wave {
    if (!wave.live or wave.age < 0) return null;
    const f: usize = @intCast(@divTrunc(wave.age, stance.frame_ticks));
    const grade: f64 = @floatFromInt(wave.stage);
    const k: f64 = @floatFromInt(wave.nth);
    const small = 1 - 0.13 * k;
    const first_thick = if (wave.nth == 0) 5 + grade * 0.5 else 5;
    return .{
        .stage = wave.stage,
        .age = f,
        .life = 14 - @as(usize, wave.nth),
        .far = (36 + grade * 6.5) * small,
        .tall = (17 + grade * 6.5) * small,
        .thick = if (wave.stage == 1) 4 else first_thick,
        .ramp = punch_pressed_air.air(wave.stage),
        .seed = wave.nth,
    };
}

/// where the wave's bow starts, ahead being to the right of the fist of its hit
pub fn start(wave: *const Wave) [2]f64 {
    const grade: f64 = @floatFromInt(wave.stage);
    const ahead = 25 - 3 * @as(f64, @floatFromInt(wave.nth));
    const flat = wave.dir == .right or wave.dir == .left;
    return .{ wave.from[0] + ahead, if (flat) wave.floor - 8 - grade else wave.from[1] };
}

fn fly(self: *const Punch, scene: Scene, wave: *Wave) void {
    wave.age += 1;
    const how = drawn(wave) orelse return;
    const front = punch_pressed_air.front_of(how);
    if (how.age >= how.life) {
        wave.live = false;
        return;
    }
    const from = start(wave);
    const ahead: i32 = @intFromFloat(from[0] - wave.from[0] + front);
    const at = @Vector(2, i32){ @intFromFloat(wave.from[0]), @intFromFloat(from[1]) };
    const tip = at + wave.dir.way() * @as(@Vector(2, i32), @splat(ahead));
    const ground = if (wave.dir == .right or wave.dir == .left)
        @Vector(2, i32){ tip[0], @intFromFloat(wave.floor - 2) }
    else
        tip;
    if (world_grid.Tiles.first_solid_in(scene.solid, .{ ground[0], ground[1], 1, 1 }) != null) {
        wave.live = false;
        return;
    }
    const half: i32 = @intFromFloat(how.tall / 2);
    const deep = 8;
    const box: [4]i32 = switch (wave.dir) {
        .right => .{ tip[0] - deep, tip[1] - half, deep, 2 * half },
        .left => .{ tip[0], tip[1] - half, deep, 2 * half },
        .down => .{ tip[0] - half, tip[1] - deep, 2 * half, deep },
        .up => .{ tip[0] - half, tip[1], 2 * half, deep },
    };
    for (0..scene.mobs.n) |i| {
        if (wave.struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        wave.struck.set(i);
        const source = fixed.from_px(at);
        const nth = self.turn +% wave.nth;
        const blow = one_of(scene, "hit1", nth);
        if (!fight_hit.hit_mob(scene, i, .flown, wave_damage, 1, source, blow.sound)) continue;
        // each behind the one before is smaller
        const share = wave_share * (1 - 0.15 * @as(f32, @floatFromInt(wave.nth)));
        const pan = scene.pan_at(scene.mobs.middle(i)[0]);
        const said: Said = .{ .nth = nth, .share = share, .pan = pan };
        if (scene.mobs.alive(i)) put(scene, blow, said) else say(scene, "burst", said);
    }
}

test {
    _ = @import("test_punch.zig");
}
