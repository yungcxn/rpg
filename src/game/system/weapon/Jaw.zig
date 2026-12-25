//! the werewolf's iron jaw in the run: bites wind its spring, notches let off throw him

const Jaw = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
traces: Marks = .{},
lifts: Lifts = .{},
chain: Chain = .{},
// the notches it stood at a tick ago
notches: u2 = 0,

const std = @import("std");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf_jaw = @import("../../fight/form/wolf/jaw.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const Player = @import("../../Player.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const Lifts = @import("Lifts.zig");
const weapon_marks = @import("marks.zig");
const jaw_din = @import("Jaw/din.zig");
const Chain = @import("Jaw/Chain.zig");

const Marks = weapon_marks.Of(.jawfx, 24);
const Fx = wolf_pack.Of(.jawfx);

/// px ahead of his feet the jaw shuts on the ground
const shuts_ahead = 20;
/// the ticks of a dig its teeth are in the ground and heard
const dug_at = 12;
const heard_at = 10;
/// px a foe goes up and the ticks it takes: off the second light, off a notch, off the leap
const over_up = .{ 17, 26 };
const off_up = .{ 15, 28 };
const leap_up = .{ 18, 30 };
/// what comes off it at rest and as he moves, a tick in so many, by level
const sheds_still = [3]u32{ 38, 52, 18 };
const sheds_moving = [3]u32{ 14, 12, 8 };

pub fn reset(self: *Jaw, context: Context) void {
    if (self.awake) fresh.put(self);
    if (context.held == .jaw) context.scene.player.beast.how.count = 0;
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Jaw, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .jaw or player.mode != .attack) return box;
    const blow = fight_form_wolf_jaw.blow_at(player.move, player.mode_ticks, player.gain) orelse
        return null;
    const side = blow.side;
    if (blow.round) {
        const at = fixed.px(shut_at(player));
        return .{ at[0] - blow.reach, at[1] - side, 2 * blow.reach, 2 * side };
    }
    const at = fixed.px(player.feet_middle());
    // a foe stands up from its feet: up and down the field is seen shorter
    const deep = @divTrunc(blow.reach * 3, 4);
    const back = blow.back;
    return switch (player.dir) {
        .right => .{ at[0] - back, at[1] - side - 4, blow.reach + back, 2 * side },
        .left => .{ at[0] - blow.reach, at[1] - side - 4, blow.reach + back, 2 * side },
        .down => .{ at[0] - side, at[1] - back, 2 * side, deep + back },
        .up => .{ at[0] - side, at[1] - deep, 2 * side, deep + back },
    };
}

// where on the ground it shuts
fn shut_at(player: *const Player) @Vector(2, i32) {
    const way = player.dir.way();
    // up and down the field is seen shorter
    const far: @Vector(2, i32) = .{ shuts_ahead, shuts_ahead * 3 / 4 };
    return player.feet_middle() + fixed.from_px(way * far);
}

/// a wound leap breaks a small one: from the second level the nearest, at the third all of them
pub fn bite(_: *const Jaw, context: Context, base: u16, mob: ?usize, _: @Vector(2, i32)) Bite {
    const scene = context.scene;
    const player = scene.player;
    const sound = jaw_din.hit_id(player.move, player.gain);
    const notches = fight_form_wolf_jaw.leapt(player.move) orelse 0;
    const i = mob orelse return .{ .damage = base, .sound = sound };
    if (notches == 0 or player.gain == 0 or scene.mobs.row(i).heft != .small) {
        return .{ .damage = base, .sound = sound };
    }
    const breaks = player.gain == 2 or nearest(scene, shut_at(player)) == i;
    const damage = if (breaks) @max(base, scene.mobs.hp[i]) else base;
    return .{ .damage = damage, .sound = sound };
}

fn nearest(scene: Scene, at: @Vector(2, i32)) ?usize {
    var best: ?usize = null;
    var least: i32 = std.math.maxInt(i32);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.row(i).heft != .small) continue;
        const off = fixed.len(scene.mobs.middle(i) - at);
        if (off >= least) continue;
        least = off;
        best = i;
    }
    return best;
}

pub fn cut(self: *Jaw, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    const act = fight_form_wolf_jaw.act_of(player.move) orelse return;
    self.traces.gash(scene, i, switch (act) {
        .aside => .cut_aside,
        .over => .cut_over,
        .under => .cut_under,
        .offs, .stops, .digs => switch (player.dir) {
            .right, .left => .cut_off,
            .down => .cut_down,
            .up => .cut_up,
        },
        .leap0, .leap1, .leap2, .leap3 => .cut_burst,
    }, player.dir == .left);
    const middle = scene.mobs.middle(i);
    const from = player.feet_middle();
    system_fx_particle.spray_off(
        scene.parts,
        shed_kind(player.gain),
        middle,
        scene.mobs.foot_y(i),
        from,
        if (act == .aside or act == .over or act == .under) 6 else 9,
    );
    if (!scene.mobs.alive(i)) return;
    const small = scene.mobs.row(i).heft == .small;
    const up: struct { f32, u16 } = switch (act) {
        .over => over_up,
        .offs => if (player.gain > 0) off_up else return,
        .leap1, .leap2, .leap3 => leap_up,
        .aside, .under, .stops, .digs, .leap0 => return,
    };
    if (small) return self.lifts.up(i, scene.tick, up[0], up[1]);
    // a big one is bitten in the leg
    if (act != .over and act != .offs) _ = scene.statuses.inflict(i, .hamstrung, 2, 1);
}

fn shed_kind(gain: usize) particle_kind.Id {
    return ([3]particle_kind.Id{ .rust_flake, .spark, .mist })[gain];
}

pub fn step(self: *Jaw, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .jaw;
    if (!self.awake and !his) return;
    self.awake = true;
    const news = self.beat.step(player, his);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
    };
    self.traces.step();
    if (!his or player.mode == .morph or !player_form_wolf.wears(player)) {
        self.chain.count = 0;
        self.notches = 0;
        return;
    }
    if (player.beast.how.count != self.notches) {
        jaw_din.turns(scene, self.notches, player.beast.how.count);
        self.notches = player.beast.how.count;
    }
    if (scene.tick % 2 == 0) self.chain.step(neck(player), player.gain);
    sheds(scene);
}

// px in the world, the last one over the ground
fn neck(player: *const Player) [3]f32 {
    return marked(player, .nape);
}

fn marked(player: *const Player, which: wolf_pack.Mark) [3]f32 {
    const frame = player_form_wolf.shown(player).frame();
    const spot = frame.mark(which);
    const feet = fixed.to_float(player.feet_middle());
    const x: f32 = @floatFromInt(spot[0]);
    const up: f32 = @floatFromInt(-@as(i32, spot[1]));
    return .{ feet[0] + if (player_form_wolf.mirrored(player)) -x else x, feet[1], up };
}

// rust falls off it, sparks run in it, cold breath comes out of it
fn sheds(scene: Scene) void {
    const player = scene.player;
    const gain = player.gain;
    const moves = player.mode != .idle;
    // no runtime divide: a constant one for each
    const due = switch (gain) {
        inline 0...2 => |at| if (moves)
            scene.tick % sheds_moving[at] == 0
        else
            scene.tick % sheds_still[at] == 0,
        3 => unreachable,
    };
    if (!due) return;
    const x, const y, const up = marked(player, .mouth);
    const at = fixed.from_floats(.{ x, y + 1 });
    scene.parts.burst(shed_kind(gain), at, up, if (gain == 2) 1 else 2, 0.3, 0.4);
}

fn acts(self: *Jaw, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain: usize = player.gain;
    const blow = fight_form_wolf_jaw.blow_at(move, tick, gain);
    const shut = if (blow) |one| one.at == tick else false;
    switch (fight_form_wolf_jaw.act_of(move) orelse return) {
        .aside, .over, .under => |light| {
            jaw_din.swings(scene, move, tick);
            if (!shut) return;
            jaw_din.shuts(scene, move);
            if (light != .under) return;
            self.traces.lie(scene, .dents0, shut_at(player), .right);
            self.clods(scene, shut_at(player), 2);
            shake(scene, 4 + 2 * gain);
        },
        .offs => {
            const part = fight_form_wolf_jaw.part_of(tick, fight_form_wolf_jaw.off_ticks);
            // each notch may meet everybody anew
            if (part.tick == 0) scene.swing.* = .{};
            if (part.tick == 1) self.kicks(scene, .skid, 5);
        },
        .stops => {},
        .digs => {
            if (tick == heard_at) jaw_din.digs(scene);
            if (tick != dug_at) return;
            self.traces.lie(scene, .dents0, shut_at(player), .right);
            self.clods(scene, shut_at(player), 4);
            shake(scene, 6);
        },
        .leap0, .leap1, .leap2, .leap3 => {
            const notches: usize = fight_form_wolf_jaw.leapt(move).?;
            if (tick == player.spec().windup) {
                jaw_din.leaps(scene, notches);
                self.kicks(scene, if (notches > 1) .skid_far else .skid, 5 + 2 * notches);
            }
            if (!shut) return;
            jaw_din.shuts(scene, move);
            const at = shut_at(player);
            const dents = [_]Fx.Move{ .dents1, .dents2, .dents3, .dents4 };
            self.traces.lie(scene, dents[notches], at, .right);
            self.clods(scene, at, 2 + 4 * notches);
            system_fx_particle.kick_up_ground(
                scene.parts,
                scene.wetness,
                at,
                0,
                std.math.pi,
                3 + notches,
            );
            scene.parts.burst(shed_kind(gain), at, 8, 4 + 2 * notches, 1.4, 1.2);
            shake(scene, 6 + 3 * notches);
        },
    }
}

fn clods(_: *Jaw, scene: Scene, at: @Vector(2, i32), count: usize) void {
    if (scene.wetness.is_water(fixed.px(at))) return;
    scene.parts.burst(.clod, at, 1, count, 1.2, 1.6);
}

// what the spring throws back: torn sod in a fan behind him
fn kicks(self: *Jaw, scene: Scene, skid: Fx.Move, count: usize) void {
    const player = scene.player;
    const feet = player.feet_middle();
    self.traces.lie(scene, skid, feet, player.dir);
    const back = fixed.angle_of(-player.dir.way());
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, feet, back, 0.5, count);
    if (!scene.wetness.is_water(fixed.px(feet))) {
        scene.parts.spray(.clod, feet, 2, count, back, 0.5, 1.4, 1.4);
    }
    shake(scene, 4);
}

fn shake(scene: Scene, amount: usize) void {
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(amount)));
}

test {
    _ = @import("test_jaw.zig");
}
