//! the cyborg's idea strips (agent/plans/form-cyborg.txt): the stage, his body, the crabs

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const FormRig = @import("Rig.zig");
const form_fx = @import("fx.zig");
const form_saber = @import("saber.zig");
const ease = @import("engine:ease.zig");
const art = @import("art");
const cyborg_ideas_wheel = @import("cyborg_ideas/wheel.zig");
const heavy_saber = @import("cyborg_ideas/heavy_saber.zig");
const heavy_cannon = @import("cyborg_ideas/heavy_cannon.zig");
const heavy_punch = @import("cyborg_ideas/heavy_punch.zig");

const float = form_fx.float;
const ground = form_fx.ground;

pub const width = 176;
pub const frames = 132;

const crab_spec: FormRig.Spec = .{
    .frame_w = 64,
    .center = 33,
    .ground = 27,
    .mark_dx = 0,
    .mark_dy = 0,
};

pub const Cast = struct {
    env: Env,
    // a pose strip by its name: agent/workfiles/blender/cyborg/ideas.py and arsenal/<group>.py
    poses: *std.StringHashMap(FormRig),
    crab_walk: FormRig,
    crab_idle: FormRig,
    crab_hurt: FormRig,

    pub fn load(env: Env) !Cast {
        const cast: Cast = .{
            .env = env,
            .poses = try env.arena.create(std.StringHashMap(FormRig)),
            .crab_walk = try env.rig("crab_walk", crab_spec),
            .crab_idle = try env.rig("crab_idle", crab_spec),
            .crab_hurt = try env.rig("crab_hurt", crab_spec),
        };
        cast.poses.* = .init(env.arena);
        return cast;
    }

    pub fn rig(cast: Cast, move: []const u8) FormRig {
        const slot = cast.poses.getOrPut(move) catch @panic("oom");
        if (!slot.found_existing) {
            const name = std.fmt.allocPrint(cast.env.arena, "cy_{s}", .{move}) catch @panic("oom");
            // the rig names its missing file
            slot.value_ptr.* = cast.env.rig(name, Env.cyborg_spec) catch @panic("no pose strip");
        }
        return slot.value_ptr.*;
    }

    pub fn stage(cast: Cast) ![]Canvas {
        const out = try cast.env.arena.alloc(Canvas, frames);
        for (out) |*c| c.* = try cast.env.canvas(9);
        return out;
    }

    pub fn mark(cast: Cast, name: []const u8, pose: Pose) [2]f64 {
        const m = cast.rig(pose.move).mark(name, pose.frame, pose.x, ground);
        return .{ @round(m.x), @round(m.y) };
    }
};

/// a pose held for `hold` frames while he travels `go` px along the curve
pub const Key = struct {
    move: []const u8,
    frame: u8 = 0,
    hold: u8,
    go: f64 = 0,
    out: ?ease.Curve = null,
};

pub fn is(move: []const u8, name: []const u8) bool {
    return std.mem.eql(u8, move, name);
}

pub const Pose = struct { move: []const u8, frame: u8, x: f64, key: usize, age: usize };

pub fn plan(start: f64, keys: []const Key) [frames]Pose {
    var out: [frames]Pose = undefined;
    var x = start;
    var t: usize = 0;
    for (keys, 0..) |key, index| {
        for (0..key.hold) |age| {
            if (t >= frames) return out;
            const part = float(age + 1) / float(key.hold);
            const go = key.go * if (key.out) |curve| ease.out(curve, part) else part;
            out[t] = .{
                .move = key.move,
                .frame = key.frame,
                .x = @round(x + go),
                .key = index,
                .age = age,
            };
            t += 1;
        }
        x += key.go;
    }
    const last = keys[keys.len - 1];
    while (t < frames) : (t += 1) out[t] = .{
        .move = last.move,
        .frame = last.frame,
        .x = @round(x),
        .key = keys.len - 1,
        .age = last.hold,
    };
    return out;
}

/// the frame a key starts on
pub fn start_of(keys: []const Key, index: usize) usize {
    var t: usize = 0;
    for (keys[0..index]) |key| t += key.hold;
    return t;
}

pub fn walk(comptime move: []const u8, comptime steps: usize) [steps]Key {
    var out: [steps]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = move, .frame = i % 6, .hold = 4, .go = 5 };
    return out;
}

/// breathing in place
pub fn stand(comptime move: []const u8, comptime beats: usize) [beats]Key {
    var out: [beats]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = move, .frame = i % 2, .hold = 12 };
    return out;
}

/// the settled dash: the crouch, the flight, the skid
pub fn dash(comptime move: []const u8, comptime far: f64) [4]Key {
    return .{
        .{ .move = move, .frame = 0, .hold = 2 },
        .{ .move = move, .frame = 1, .hold = 3, .go = far * 0.45 },
        .{ .move = move, .frame = 2, .hold = 6, .go = far * 0.5, .out = .cubic },
        .{ .move = move, .frame = 6, .hold = 4, .go = far * 0.05 },
    };
}

/// a chop or a stab of the saber, 14 frames: struck on the frame `strike` after its start
pub fn cut(comptime move: []const u8) [4]Key {
    const go: f64 = if (is(move, "chop") or is(move, "bare_chop")) 0 else 6;
    return .{
        .{ .move = move, .frame = 0, .hold = strike },
        .{ .move = move, .frame = 1, .hold = 4, .go = go, .out = .cubic },
        .{ .move = move, .frame = 2, .hold = 2 },
        .{ .move = move, .frame = 3, .hold = 4 },
    };
}
pub const strike = 4;

pub fn since(t: usize, at: usize) ?usize {
    return if (t >= at) t - at else null;
}

pub fn body(c: Canvas, cast: Cast, pose: Pose, tint: ?form_fx.Tint) void {
    form_fx.shade(c, pose.x, ground + 1, 7);
    form_fx.body(c, cast.rig(pose.move), pose.frame, pose.x, ground, tint);
    // the near arm is over the head as it drives out, the drawn head hides it
    const driven = is(pose.move, "fist") and pose.frame >= 3 and pose.frame <= 5;
    if (driven) arm(c, cast, 4, pose.x + 4, 0, false);
}

/// the machine arm alone, level, its shoulder end where the driven fist's is at `x`
pub fn arm(c: Canvas, cast: Cast, frame: usize, x: f64, lift: f64, flip: bool) void {
    const rig = cast.rig("arm_fist");
    const rows = rig.frames[frame];
    const ox = @round(x - rig.spec.center);
    const oy = @round(ground - lift - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const column = if (flip) row.len - 1 - i else i;
        c.put_raw(ox + float(column), oy + float(j), index);
    };
}

/// two or three dithered afterimages behind a dash
pub fn trail(c: Canvas, cast: Cast, poses: []const Pose, t: usize) void {
    const pose = poses[t];
    if (!is(pose.move, "dash") and !is(pose.move, "bare_dash")) return;
    if (pose.frame != 1 and pose.frame != 2) return;
    const colors = [_]palette.Color{ .sky, .blue, .navy };
    for (colors, 1..) |color, back| {
        const from = poses[t -| back * 3];
        if (!is(from.move, pose.move) or from.x >= pose.x - 2) continue;
        form_fx.ghost(
            c,
            cast.rig(from.move),
            from.frame,
            from.x,
            ground,
            color,
            0.7 - 0.15 * float(back),
        );
    }
}

pub const Smear = struct { level: usize, hand: []const u8 = "hand" };

/// the saber in hand: at rest over the shoulder, with its ribbon through a chop, its lance
/// through a stab
pub fn saber(c: Canvas, cast: Cast, pose: Pose, grown: f64, how: Smear) !void {
    const level = form_saber.levels[how.level];
    const len: usize = @intFromFloat(@round(float(level.len) * grown));
    const hand = cast.mark(how.hand, pose);
    const chops = is(pose.move, "chop") or is(pose.move, "bare_chop");
    const stabs = is(pose.move, "thrust") or is(pose.move, "bare_thrust");
    if (!chops and !stabs) {
        try form_saber.beam(cast.env, c, level, hand, form_saber.idle_angle[0], len);
        return;
    }
    // the blade's angles are the machine hand's, the flesh hand holds it the same way
    const swung = cast.rig(if (chops) "chop" else "thrust");
    var ph = form_saber.phases(swung, pose.x);
    const frame_of = [5]usize{ 0, 1, 1, 2, 3 };
    for (&ph, frame_of) |*p, frame| {
        const m = cast.rig(pose.move).mark(how.hand, frame, pose.x, ground);
        p.hand = .{ @round(m.x), @round(m.y) };
    }
    const full = form_saber.reach(level, level.len);
    const at: usize = ([4]usize{ 0, 1, 3, 4 })[pose.frame];
    if (smear_age(pose)) |age| if (chops) {
        const swing: form_saber.Swing = .{ .ph = ph, .r = full, .a0 = ph[0].deg - 10 };
        form_saber.chop_smear(c, level, how.level, swing, age);
    } else {
        const end = form_saber.tip_of(ph[1].hand, ph[1].deg, full);
        const path = [3]f64{ end[0] - 40, end[0], end[1] };
        form_saber.thrust_smear(c, level, how.level, path, age, .behind);
        form_saber.thrust_smear(c, level, how.level, path, age, .front);
    };
    try form_saber.beam(cast.env, c, level, ph[at].hand, ph[at].deg, len);
}

fn smear_age(pose: Pose) ?usize {
    return switch (pose.frame) {
        1 => pose.age / 3,
        2 => 2,
        3 => if (pose.age < 2) 3 else null,
        else => null,
    };
}

/// where the saber's strike lands
pub fn tip(cast: Cast, pose: Pose, how: Smear) [2]f64 {
    const level = form_saber.levels[how.level];
    const chops = is(pose.move, "chop") or is(pose.move, "bare_chop");
    const swung = cast.rig(if (chops) "chop" else "thrust");
    const deg = form_saber.phases(swung, pose.x)[1].deg;
    const m = cast.rig(pose.move).mark(how.hand, 1, pose.x, ground);
    return form_saber.tip_of(.{ m.x, m.y }, deg, form_saber.reach(level, level.len));
}

pub const Blow = struct { at: usize, push: f64 = 4 };

/// a crab facing him, white on a blow, thrown back along an ease; its x now
pub fn crab(c: Canvas, cast: Cast, t: usize, x: f64, blows: []const Blow) !f64 {
    var at = x;
    var flash = false;
    var hurt: ?usize = null;
    for (blows) |blow| if (since(t, blow.at)) |age| {
        at += blow.push * ease.out(.cubic, @min(1, float(age + 1) / 7));
        flash = flash or age < 2;
        if (age < 9) hurt = age / 3;
    };
    form_fx.shade(c, at, ground + 1, 7);
    const rig = if (hurt != null) cast.crab_hurt else cast.crab_idle;
    const frame = hurt orelse (t / 6) % 2;
    try rig.put(cast.env.arena, c, frame, at, ground, .{
        .flip = true,
        .recolor = if (flash) .snow else null,
    });
    return at;
}

/// a crab on its way to him
pub fn crab_coming(c: Canvas, cast: Cast, t: usize, x: f64) !void {
    form_fx.shade(c, x, ground + 1, 7);
    const count = cast.crab_walk.frames.len;
    try cast.crab_walk.put(cast.env.arena, c, (t / 3) % count, x, ground, .{ .flip = true });
}

pub const strips = [_]FormStrip{
    strip("cy_wheel", cyborg_ideas_wheel.turning),
    strip("cy_heat", cyborg_ideas_wheel.heat),
    strip("cy_scrap", cyborg_ideas_wheel.scrap),
    strip("cy_ghosts", heavy_saber.ghosts),
    strip("cy_lance", heavy_saber.lance),
    strip("cy_drag", heavy_saber.dragged),
    strip("cy_hung", heavy_cannon.hung),
    strip("cy_backblast", heavy_cannon.backblast),
    strip("cy_shot", heavy_cannon.today),
    strip("cy_arm", heavy_punch.let_go),
    strip("cy_punch", heavy_punch.today),
};

const return_frames = 7;

// he and the foes end elsewhere than they began: the loop dissolves to its first frame
fn back_to_start(out: []const Canvas) void {
    const first = out[0];
    for (out[out.len - return_frames ..], 1..) |c, step| {
        const part = float(step) / float(return_frames);
        for (c.px, first.px, 0..) |*index, start, i| {
            const x = float(i % c.w);
            const y = float(i / c.w);
            if (Canvas.keep_at(x, y, part)) index.* = start;
        }
    }
}

pub fn strip(
    comptime name: []const u8,
    comptime draw: fn (Cast, []Canvas) anyerror!void,
) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            const cast = try Cast.load(env);
            const out = try cast.stage();
            try draw(cast, out);
            if (!std.mem.startsWith(u8, name, "cy_")) back_to_start(out);
            return out;
        }
    }.make;
    return .{ .name = name, .frames = frames, .make = make, .w = width };
}
