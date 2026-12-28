//! he as the saw: the light round him behind his blade, the sparks and the cut turf it throws

const std = @import("std");
const trig = @import("engine:trig.zig");
const Player = @import("../../../../Player.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const beam_blade = @import("../../../../art/form/cyborg/saber/beam_blade.zig");
const blade_smear = @import("../../../../art/form/cyborg/saber/blade_smear.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const rim_sparks = @import("../../../../art/form/cyborg/saber/rim_sparks.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const SaberFist = @import("Fist.zig");

const float = cyborg_ink.float;

const ring_most = 400;
const blade_most = 130;
const sparks_most = 150;
/// px from his middle: the rim, the hilt, the point
const rim = 16;
const hilt = 5;
const point = 20;
// from the front or behind he is a slim round, taller by what lies ahead and behind him
const slim = 0.4;
const upright_rim = 18;
/// his curled middle in his cell; from the side the round stands on the grass, on his soles
const middle_in_cell = 32.5;
const side_rim = 15;
const side_up = 2;

pub fn shown(player: *const Player) bool {
    return player.mode == .attack and player.move == fight_form_cyborg_saber.rolls;
}

fn middle(fist: SaberFist) [2]f64 {
    const side = fist.dir == .right or fist.dir == .left;
    const up: f64 = if (side) side_up else 0;
    return .{ fist.feet[0] + 0.5, @round(fist.body.y) + middle_in_cell - up };
}

// where the blade is on its round, as he faces right; the body turns a quarter in two ticks
fn turned(fist: SaberFist) f64 {
    return 45 * float(fist.saber.wheel.beat + stands_for(fist)) - 60;
}

// ticks the world has stood for a tooth by now: the light goes round through them
fn stands_for(fist: SaberFist) usize {
    for (&fist.saber.marks) |*mark| {
        if (!mark.live or fist.game.tick - mark.tick > 1) continue;
        if (mark.move != fight_form_cyborg_saber.rolls) continue;
        return mark.stop -| fist.game.juice.hit_stop;
    }
    return 0;
}

// on the screen: over his front and top it is seen, under and behind him it is not
fn on_screen(fist: SaberFist, deg: f64) f64 {
    return switch (fist.dir) {
        .right, .left => deg,
        .down => 135 - deg,
        .up => deg - 45,
    };
}

pub fn add(fist: SaberFist, scratch: *Scratch) void {
    const at = middle(fist);
    const side = fist.dir == .right or fist.dir == .left;
    const floor = SaberFist.floor(fist.dir, fist.feet[1]);
    const age: usize = fist.saber.wheel.beat / SaberFist.frame_ticks;
    const deg = turned(fist);
    const tail = @min(300, 60 + 60 * float(age));
    var swing: blade_smear.Swing = .{
        .hand = at,
        .from = on_screen(fist, deg - tail),
        .to = on_screen(fist, deg),
        .reach = if (side) side_rim else rim,
        .thick = 7,
        .flat = 1,
        .root = 7,
        .age = 0,
        .life = 1,
        .held = if (age < 2) null else 1 + age % 2,
        .seed = age / 2,
        .spare = !side,
    };
    const over = fist.feet_key + @as(f64, switch (fist.dir) {
        .right, .left => SaberFist.mob_key + 2,
        .down => SaberFist.before_him,
        .up => 2 * SaberFist.over,
    });
    if (side) {
        ring(fist, scratch, swing, floor, null);
        fist.pay_light(over, ring_most, impact.ramps[fist.level][3]);
    } else {
        swing.slim = slim;
        swing.reach = upright_rim;
        ring(fist, scratch, swing, floor, .right);
        fist.pay_light(fist.feet_key - SaberFist.over, ring_most / 2, impact.ramps[fist.level][3]);
        ring(fist, scratch, swing, floor, .left);
        fist.pay_light(over, ring_most / 2, impact.ramps[fist.level][3]);
    }
    const now = std.math.degreesToRadians(on_screen(fist, deg));
    const across = trig.cos(now) * @as(f64, if (side) 1 else slim);
    const down = trig.sin(now);
    begin(scratch, at);
    const root = [2]f64{ at[0] + across * hilt, at[1] + down * hilt };
    // its point runs along the grass
    const room = if (side and down > 0) (floor - 2 - at[1]) / down else point;
    const long = trig.hypot(across, down) * (@min(point, room) - hilt);
    beam_blade.paint(scratch, .{
        .level = fist.level,
        .hand = root,
        .angle = std.math.radiansToDegrees(trig.atan2(down, across)),
        .long = long - 1.5,
        .struck = false,
        .ahead = 0,
        .grown = 1,
    });
    scratch.lay(fist.pen(), impact.ramps[fist.level][3], floor);
    const hidden = !side and across > 0;
    fist.pay(if (hidden) fist.feet_key - SaberFist.over else over + SaberFist.over, blade_most);
    if (fist.saber.wheel.ground_from) |from| {
        const ground_for = (fist.game.tick - from) / SaberFist.frame_ticks;
        fountain(fist, at, fist.dir, fist.level, fist.feet[1], 0, ground_for);
    }
}

fn ring(
    fist: SaberFist,
    scratch: *Scratch,
    swing: blade_smear.Swing,
    floor: f64,
    half: ?blade_smear.Side,
) void {
    begin(scratch, swing.hand);
    blade_smear.paint(scratch, fist.level, swing, floor);
    const edge = impact.ramps[fist.level][3];
    const pen = fist.pen();
    const under = fist.under(pen);
    const side = half orelse return scratch.lay(under, edge, floor);
    const at = swing.hand[0];
    if (side == .left) {
        const Nearer = SaberFist.Half(@TypeOf(pen));
        const nearer: Nearer = .{ .to = pen, .axis = 0, .at = at, .after = false };
        return scratch.lay(nearer, edge, floor);
    }
    const Beyond = SaberFist.Half(SaberFist.Under);
    const beyond: Beyond = .{ .to = under, .axis = 0, .at = at, .after = true };
    scratch.lay(beyond, edge, floor);
}

fn begin(scratch: *Scratch, at: [2]f64) void {
    scratch.begin(.{ at[0] - 40, at[1] - 40 }, .{ 80, 80 });
}

/// it goes on over the big one's head for a while after that has thrown him off
pub fn off(fist: SaberFist, mark: *const Saber.Mark, age: usize) void {
    const ground_for: usize = @intFromFloat(mark.size / SaberFist.frame_ticks);
    const at = [2]f64{ mark.at[0], mark.at[1] };
    fountain(fist, at, mark.dir, mark.level, mark.ground, age, ground_for);
}

const back_px = 32;

fn fountain(
    fist: SaberFist,
    at: [2]f64,
    dir: SaberFist.Dir,
    level: usize,
    ground: f64,
    since: usize,
    ground_for: usize,
) void {
    const side = dir == .right or dir == .left;
    const pen = fist.pen_of(dir, at[0]);
    const now = fist.game.tick / SaberFist.frame_ticks;
    const ended = @min(rim_sparks.fountain_life, since + ground_for + 1);
    for (since..@max(since, ended)) |age| {
        const born = now -% age;
        const how: rim_sparks.Fountain = .{
            .middle = at,
            .size = rim - 2,
            .level = level,
            .strong = 0.6 + 0.02 * float(@min(20, since + ground_for - age)),
            .back = if (side) at[0] + back_px else at[0] + 99,
            .floor = ground - 1,
            .n = if (side) 3 else 2,
            .both = !side,
        };
        rim_sparks.fountain(pen, born, age, how);
        if (side) rim_sparks.front(pen, born, age, how);
    }
    // behind the big one, or before it as he comes from behind
    const key = ground + SaberFist.mob_key - 2 * SaberFist.over;
    fist.pay(key, sparks_most);
}

/// a small one under the rim: three moments of sparks a bite
pub fn spray(fist: SaberFist, mark: *const Saber.Mark, age: usize) void {
    if (age >= rim_sparks.spray_life + 2) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const at = SaberFist.own(mark.dir, mark.at[0], .{ mark.at[0], mark.at[1] });
    const run = SaberFist.turned(mark.dir, 165);
    for (0..@min(3, age + 1)) |born| {
        rim_sparks.spray(pen, at, run, mark.seed + born, age - born, 5, mark.ground);
    }
    fist.pay(mark.ground + SaberFist.mob_key + 3 * SaberFist.over, 60);
}
