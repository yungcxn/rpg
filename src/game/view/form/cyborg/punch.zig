//! the cyborg's punch as drawn on the world: the fist in the sky, the ram, the gut blow

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../../player/look.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Punch = @import("../../../system/weapon/Punch.zig");
const load = @import("../../../fight/form/cyborg/load.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const art_form_cyborg_punch = @import("../../../art/form/cyborg/punch.zig");
const punch_fist_of_light = @import("../../../art/form/cyborg/punch/fist_of_light.zig");
const flame = @import("../../../art/form/cyborg/punch/flame.zig");
const punch_gale = @import("../../../art/form/cyborg/punch/gale.zig");
const punch_grit = @import("../../../art/form/cyborg/punch/grit.zig");
const punch_marks = @import("../../../art/form/cyborg/punch/marks.zig");
const punch_pressed_air = @import("../../../art/form/cyborg/punch/pressed_air.zig");
const punch_sky_charge = @import("../../../art/form/cyborg/punch/sky_charge.zig");
const sleeve = @import("../../../art/form/cyborg/punch/sleeve.zig");
const stance = @import("../../../art/form/cyborg/punch/stance.zig");
const blink = @import("../../blink.zig");
const hand_grip = @import("hand_grip.zig");
const float = cyborg_ink.float;

/// the most sprites a frame, the test below finds the worst
pub const max_sprites = 800;

const over_body = 0.02;
const window = 160;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    const punch = &game.runs.punch;
    if (player.in_hand() != .punch and !punch.awake) return;
    var scratch: Scratch = undefined;
    const move = Punch.move_of(player);
    const gone = blink.off(game);
    const feet = hand_grip.feet_of(body);
    const f = player.mode_ticks / stance.frame_ticks;

    // what stands behind him
    air_behind(layer.pen(), &scratch, punch, game.tick);
    scratch.begin(.{ feet[0] - window / 2, feet[1] - window / 2 }, .{ window, window });
    const arm: ?Arm = if (move) |now| .of(now, f, feet, player.dir, player.gain) else null;
    if (arm) |shown| if (shown.behind and !gone) shown.draw(layer.pen(), &scratch);
    layer.put(sorted, feet_key - over_body);

    // the same corner, nothing drawn yet
    layer.begin(.{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) });
    if (arm) |shown| {
        if (now_ram(move)) |stage| swing(layer.pen(), &scratch, feet, stage, f, player.dir);
        if (!shown.behind and !gone) shown.draw(layer.pen(), &scratch);
        if (shown.head_over and !gone) head(layer.pen(), body, player.dir, shown.spot);
    } else if (player_look.loading(player) != null and !gone) {
        raised(layer.pen(), &scratch, player, body);
    }
    blows(layer.pen(), &scratch, punch, game.tick, arm);
    layer.put(sorted, feet_key + over_body);
}

/// a small foe the last hit threw is off the ground
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    sprite.* = cell.off_ground(sprite.*, game.runs.punch.height(i, game.tick));
}

// a pen for what is drawn going right: turned about `at` the way he faces
fn Turned(comptime Pen: type) type {
    return struct {
        pen: Pen,
        at: [2]f64,
        dir: SheetStrip.Dir,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: palette.Color) void {
            const dx = @round(x) - @round(self.at[0]);
            const dy = @round(y) - @round(self.at[1]);
            const ox = @round(self.at[0]);
            const oy = @round(self.at[1]);
            switch (self.dir) {
                .right => self.pen.put(ox + dx, oy + dy, color),
                .left => self.pen.put(ox - 1 - dx, oy + dy, color),
                .down => self.pen.put(ox - dy, oy + dx, color),
                .up => self.pen.put(ox + dy, oy - dx, color),
            }
        }

        pub fn kept(self: Self, x: f64, y: f64, share: f64) bool {
            return self.pen.kept(x, y, share);
        }

        pub fn in_light(self: Self, burning: []const palette.Color) Self {
            var out = self;
            out.pen = cyborg_ink.in_light(self.pen, burning);
            return out;
        }
    };
}

fn turned(pen: anytype, at: [2]f64, dir: SheetStrip.Dir) Turned(@TypeOf(pen)) {
    return .{ .pen = pen, .at = at, .dir = dir };
}

// what falls and rises keeps up as up: from the side mirrored, else as it is
fn mirrored(pen: anytype, at: [2]f64, dir: SheetStrip.Dir) Turned(@TypeOf(pen)) {
    return .{ .pen = pen, .at = at, .dir = if (dir == .left) .left else .right };
}

fn is_side(dir: SheetStrip.Dir) bool {
    return dir == .right or dir == .left;
}

fn age_of(mark: *const Punch.Mark, tick: u32) ?usize {
    const ticks = tick -% mark.tick;
    if (!mark.live or ticks >= Punch.mark_ticks) return null;
    return ticks / stance.frame_ticks;
}

// the waves behind the first of a red row in one tone each: a row of px is a sprite a tone
fn thrifty(how: punch_pressed_air.Wave, nth: usize, out: *[4]palette.Color) []const palette.Color {
    if (how.stage < 5 or nth == 0) return how.ramp;
    out.* = @splat(how.ramp[if (nth % 2 == 0) 2 else 1]);
    return out;
}

fn air_behind(pen: anytype, scratch: *Scratch, punch: *const Punch, tick: u32) void {
    for (&punch.marks) |*mark| {
        const age = age_of(mark, tick) orelse continue;
        if (!mark.last or mark.kind != .ram) continue;
        const flat = turned(pen, .{ mark.at[0], mark.floor }, mark.dir);
        punch_pressed_air.furrow(flat, mark.stage, mark.at[0] + 8, mark.floor, age);
        if (mark.stage < 2 or !is_side(mark.dir)) continue;
        flame.skid(flat, mark.at[0] - 24, mark.at[0] - 8, mark.floor, age);
    }
    for (&punch.waves) |*wave| {
        var how = Punch.drawn(wave) orelse continue;
        const from = Punch.start(wave);
        const at = [2]f64{ wave.from[0], from[1] };
        const way = turned(pen, at, wave.dir);
        var tones: [4]palette.Color = undefined;
        how.ramp = thrifty(how, wave.nth, &tones);
        how.barbs = wave.nth == 0;
        // the edge round a wave as the strips have it, past the second stage the first one's only
        if (how.stage > 4 or (how.stage > 2 and wave.nth > 0)) {
            punch_pressed_air.bow(way, from, how);
            continue;
        }
        scratch.begin(.{ from[0] - window / 4, from[1] - window / 2 }, .{ window, window });
        punch_pressed_air.bow(scratch, from, how);
        scratch.lay(way, .ink, if (is_side(wave.dir)) wave.floor + 3 else wave.floor + window);
    }
}

// the light of the gut blow by weapon level, as the ram's stages
const gut_lights = [3]usize{ 1, 3, 5 };

const Arm = struct {
    joint: sleeve.Joints,
    now: stance.Moment,
    move: stance.Move,
    age: usize,
    spot: usize,
    aim: f64,
    behind: bool,
    head_over: bool,
    floor: f64,
    // the light on his fist, 0 none
    light: usize,

    fn of(
        move: stance.Move,
        f: usize,
        feet: [2]f64,
        dir: SheetStrip.Dir,
        gain: usize,
    ) Arm {
        const now = stance.moment(move, f);
        const spot = art_form_cyborg_punch.spot_of(move, now.beat);
        var joint = stance.joints(now, spot, dir);
        inline for (.{ "shoulder", "elbow", "fist" }) |name| {
            const at = &@field(joint, name);
            at.* = .{ feet[0] + at[0], feet[1] + at[1] };
        }
        const level = now.beat == .breath or now.beat == .cock or now.beat == .dive;
        const hides = level != (dir == .up);
        return .{
            .joint = joint,
            .now = now,
            .move = move,
            .age = f,
            .spot = spot,
            .aim = if (level) hand_grip.turned(dir, 0) else aim_of(joint),
            .behind = hides,
            .light = switch (move) {
                .ram => |stage| if (f < stance.rows[stage].recoil) stage else 0,
                .gut => if (f < stance.gut.wrench) gut_lights[@min(gain, 2)] else 0,
            },
            .head_over = !hides and is_side(dir) and now.beat != .settle,
            .floor = if (is_side(dir)) feet[1] else feet[1] + window,
        };
    }

    fn draw(arm: Arm, pen: anytype, scratch: *Scratch) void {
        const beat = arm.now.beat;
        const lit = arm.light > 0;
        const stage: usize = switch (arm.move) {
            .ram => |stage| stage,
            .gut => 0,
        };
        const ramp = if (lit) punch_fist_of_light.ramps[arm.light - 1] else &flame.pale;
        var plates: [6]sleeve.Plate = undefined;
        const wide = opened(arm.now, stage);
        sleeve.draw(pen, scratch, arm.joint, .{
            .slid = slid(arm.now, stage),
            .size = if (beat == .last and stage >= 2) 1.2 else 1,
            .plates = if (arm.move == .gut)
                &flaps(wide)
            else
                sleeve.kicked(&plates, stage, wide, arm.now.hit % 2 == 0),
            .lit = if (lit) &.{ .snow, ramp[2], ramp[1] } else null,
            .floor = arm.floor + 2,
        });
        if (!lit) return;
        punch_fist_of_light.draw(pen, arm.joint.fist, .{
            .stage = arm.light,
            .aim = if (beat == .fall) -90 else arm.aim,
            .edge = .ink,
            .floor = arm.floor,
        });
    }
};

fn now_ram(move: ?stance.Move) ?u3 {
    return switch (move orelse return null) {
        .ram => |stage| if (stage > 0) stage else null,
        .gut => null,
    };
}

// down out of the sky: one crescent from where the fist stood to where it is, eaten from there
fn swing(
    pen: anytype,
    scratch: *Scratch,
    feet: [2]f64,
    stage: u3,
    f: usize,
    dir: SheetStrip.Dir,
) void {
    const born = 2;
    const age = cyborg_ink.since(f, born) orelse return;
    const life = stance.rows[stage].hits[0] + 1;
    if (age + 1 >= life or !is_side(dir)) return;
    const move: stance.Move = .{ .ram = stage };
    const side: f64 = if (dir == .left) -1 else 1;
    const before = stance.way(move, f);
    const up = stance.joints(.{ .beat = .up, .age = 9, .before = .up }, art_form_cyborg_punch
        .walk_spot, dir);
    const now = stance.moment(move, f);
    const joint = stance.joints(now, art_form_cyborg_punch.spot_of(move, now.beat), dir);
    const from = [2]f64{ feet[0] + up.fist[0] - side * before, feet[1] + up.fist[1] };
    const low = [2]f64{ feet[0] + joint.shoulder[0] - side * 21, feet[1] + joint.shoulder[1] + 2 };
    const to = [2]f64{ feet[0] + joint.fist[0], feet[1] + joint.fist[1] };
    const ramp = punch_fist_of_light.ramps[stage - 1];
    const half = punch_fist_of_light.radius(stage) - 0.5;
    const eaten = float(age) / float(life);
    var u = eaten;
    while (u <= 1) : (u += 0.02) {
        const p = cyborg_ink.bend(from, low, to, u);
        const q = cyborg_ink.bend(from, low, to, u + 0.02);
        const v = (u - eaten) / (1 - eaten);
        const wide = half * (0.1 + 0.9 * v) * (1 - 0.5 * eaten);
        const aim = std.math.radiansToDegrees(trig.atan2(q[1] - p[1], q[0] - p[0]));
        var e = -wide;
        while (e <= wide) : (e += 0.5) {
            // hollow side to him, the bright rim outside
            const at = cyborg_ink.polar(p, aim + 90 * side, e);
            scratch.put(at[0], at[1], flame.tone_at(ramp, (wide - e) / (2 * wide), 0.24, 0.55));
        }
    }
    scratch.lay(pen, ramp[0], feet[1] + 2);
}

// the gut blow's two lids over the wrist
fn flaps(wide: f64) [2]sleeve.Plate {
    return .{
        .{ .hinge = 0.62, .side = -1, .long = 6, .open = 40 * wide },
        .{ .hinge = 0.62, .side = 1, .long = 6, .open = 40 * wide },
    };
}

fn aim_of(joint: sleeve.Joints) f64 {
    const dx = joint.fist[0] - joint.elbow[0];
    return std.math.radiansToDegrees(trig.atan2(joint.fist[1] - joint.elbow[1], dx));
}

fn slid(now: stance.Moment, stage: usize) f64 {
    // orange: the sleeve runs back over the elbow and throws its shell
    const kick: f64 = if (stage == 3) -0.7 else 0;
    return switch (now.beat) {
        .in, .in_deep, .last, .push, .sink, .bury => 1,
        .recoil => 0.6,
        .pull, .pull_deep, .breath => kick * flame.part(now.age, 0, 2),
        .fall, .drive, .settle, .tuck, .up, .cock, .dive, .wrench => 0,
    };
}

fn opened(now: stance.Moment, stage: usize) f64 {
    return switch (now.beat) {
        .pull, .pull_deep => flame.part(now.age, 0, 2),
        .breath => flame.part(now.age, 0, 5),
        // red stands open to the end: the jets burn out of it
        .last, .push => if (stage == 5) 0.8 else 0,
        .in, .in_deep => if (stage == 5) 0.45 else 0,
        .recoil => if (stage < 4) 0.4 * @max(0, 1 - float(now.age) / 3) else 0,
        .cock, .dive => 1,
        .wrench => 0.8,
        .fall, .drive, .settle, .tuck, .up, .sink, .bury => 0,
    };
}

// his head once more over sleeve and light: he looks at what he strikes
fn head(on: anytype, body: layout.Sprite, dir: SheetStrip.Dir, spot: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const shown: layout.Cell = @bitCast(body.cell);
    if (arm_band.bands.get(.punch).spot_at(shown.tx, shown.ty) != spot) return;
    const facing: arm_band.Facing = switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
    const side = arm_band.cell * layout.tile_px;
    const chin = punch_marks.chin[@backingInt(facing)][spot];
    const feet_row = 46;
    for (0..@intCast(@max(0, feet_row + @as(i32, chin) + 1))) |row| for (0..side) |column| {
        const across = if (shown.flip) side - 1 - column else column;
        const x = @as(usize, shown.tx) * layout.tile_px + across;
        const index = base_sheet.pixel(x, @as(usize, shown.ty) * layout.tile_px + row);
        const color: palette.Color = @fromBackingInt(@intCast(index));
        if (color == .clear) continue;
        pen.put(@round(body.x) + float(column), @round(body.y) + float(row), color);
    };
}

// the fist in the sky

fn raised(
    pen: anytype,
    scratch: *Scratch,
    player: *const Player,
    body: layout.Sprite,
) void {
    const dir = player.dir;
    const shown: layout.Cell = @bitCast(body.cell);
    const spot = arm_band.bands.get(.punch).spot_at(shown.tx, shown.ty) orelse return;
    const feet = hand_grip.feet_of(body);
    const held: usize = player.arms.charge;
    const now: stance.Moment = .{
        .beat = .up,
        .age = (held - load.shown_from) / stance.frame_ticks,
        .before = .tuck,
    };
    var joint = stance.joints(now, spot, dir);
    inline for (.{ "shoulder", "elbow", "fist" }) |name| {
        const at = &@field(joint, name);
        at.* = .{ feet[0] + at[0], feet[1] + at[1] };
    }
    if (!is_side(dir)) {
        // straight up beside his head, seen from the front and from behind
        const out: f64 = if (dir == .down) -3 else 3;
        joint.elbow = .{ joint.shoulder[0] + out, joint.shoulder[1] - 7 };
        joint.fist = .{ joint.shoulder[0] + out, joint.shoulder[1] - 17 };
    }
    const stage: usize = player.charge_stage();
    const t = held / stance.frame_ticks;
    sleeve.draw(pen, scratch, joint, .{ .floor = feet[1] });
    if (stage == 0) return;
    const age = (held - load.at[stage - 1]) / stance.frame_ticks;
    const full = held >= load.top(player.gain + 1);
    // full: the charge stands still, the world's clock carries the light on
    const time = if (full) t + player.mode_ticks / stance.frame_ticks else t;
    punch_sky_charge.drawn_in(pen, joint.fist, feet[0], feet[1], stage, time);
    punch_sky_charge.flames(pen, joint.fist, stage, time);
    const aim = -90;
    if (age >= 1 and age <= 3) punch_fist_of_light.draw(pen, joint.fist, .{
        .stage = stage,
        .aim = aim,
        .shell = 2 * float(age),
    });
    punch_fist_of_light.draw(pen, joint.fist, .{
        .stage = stage,
        .aim = aim,
        .solid = if (age == 0) .snow else null,
    });
}

// the blows

fn blows(
    pen: anytype,
    scratch: *Scratch,
    punch: *const Punch,
    tick: u32,
    arm: ?Arm,
) void {
    for (&punch.marks) |*mark| {
        const age = age_of(mark, tick) orelse continue;
        switch (mark.kind) {
            .ram => stroke(pen, scratch, mark, age, arm),
            .gut => gut(pen, scratch, mark, age),
        }
    }
}

fn stroke(
    pen: anytype,
    scratch: *Scratch,
    mark: *const Punch.Mark,
    age: usize,
    arm: ?Arm,
) void {
    const at = mark.at;
    const way = turned(pen, at, mark.dir);
    const grade = float(mark.stage);
    const floor = if (is_side(mark.dir)) mark.floor else mark.floor + window;
    // red's last hit has its own waves, the ones before give way to them
    const over = mark.stage == 5 and arm != null and arm.?.now.beat == .last;
    if (mark.stage == 0 or !(mark.last or over)) small_wave(way, scratch, mark, age, floor);
    if (mark.stage >= 1) {
        // flame and splash stay on the arm as it goes on
        const here = if (arm) |now| (if (now.move == .ram) now.joint.fist else at) else at;
        const on_arm = turned(pen, here, mark.dir);
        const ramp = punch_fist_of_light.ramps[mark.stage - 1];
        jet(scratch, .{ here[0] - 12, here[1] }, age, mark, ramp);
        scratch.lay(on_arm, .ink, floor + 2);
        if (age < 4) {
            // the blow splashes back round the fist
            const long = if (mark.last) 8 + grade * 1.6 else 5 + grade * 0.8;
            const grown: f64 = ([_]f64{ 0.7, 1, 1.05, 1.1 })[age];
            // blue would look like one more claw above the fist
            const steep: f64 = if (mark.stage == 2) 146 else 118;
            const aims = [_]f64{ -steep, steep, -150, 152 };
            for (aims, [_]f64{ 1, 0.8, 0.6, 0.7 }, 0..) |aim, share, k| {
                if (k >= 2 and mark.stage < 3) break;
                const wide = if (mark.last) 3 + grade * 0.6 else 2.8;
                flame.tongue(scratch, .{ here[0] + 5, here[1] }, aim, .{
                    .long = long * share * grown,
                    .wide = wide * (1 - float(age) * 0.12),
                    .eaten = 0.16 * float(age),
                    .white = 0.6 - 0.1 * float(age),
                    .ramp = ramp,
                });
            }
            scratch.lay(on_arm, .ink, floor + 3);
        }
    }
    const loose = mirrored(pen, at, mark.dir);
    if (mark.stage == 3 and !mark.last) if (cyborg_ink.since(age, 3)) |out| {
        punch_grit.shell(loose, .{ at[0] - 8, at[1] - 3 }, mark.floor, out, mark.nth);
    };
    // the bolts run off along the ground the way he strikes, all else flies up
    const off = if (mark.stage == 2 and !is_side(mark.dir)) way else loose;
    punch_grit.off(off, .{ at[0] + 3, at[1] }, .{
        .stage = mark.stage,
        .age = age,
        .seed = mark.nth + @as(usize, mark.stage) * 7,
        .last = mark.last,
        .floor = if (mark.stage == 2 and !is_side(mark.dir)) at[1] + 2 else mark.floor,
    });
}

fn small_wave(
    way: anytype,
    scratch: *Scratch,
    mark: *const Punch.Mark,
    age: usize,
    floor: f64,
) void {
    const grade = float(mark.stage);
    const tapped = mark.stage == 0;
    const lasts: usize = if (mark.last) 9 else 7;
    const tall: f64 = if (mark.last) 15 else 11;
    const from: [2]f64 = if (tapped)
        .{ mark.at[0] + 15, mark.at[1] }
    else
        .{ mark.at[0] + 19, mark.at[1] - 1 };
    punch_pressed_air.bow(scratch, from, .{
        .stage = mark.stage,
        .age = age,
        .life = if (tapped) lasts else 10,
        .far = if (tapped) 14 else 48,
        .tall = if (tapped) tall else 11 + grade * 2 + float(mark.nth) * 1.5,
        .thick = switch (mark.stage) {
            0 => 3,
            1 => 2.6,
            2...7 => 5,
        },
        .ramp = if (tapped) &flame.pale else punch_pressed_air.air(mark.stage),
        .seed = mark.nth,
        .small = true,
    });
    scratch.lay(way, if (tapped) .wine else .ink, floor + 3);
}

// the jet the open plates let out behind the elbow
fn jet(
    scratch: *Scratch,
    elbow: [2]f64,
    age: usize,
    mark: *const Punch.Mark,
    ramp: []const palette.Color,
) void {
    const long_life: usize = if (mark.stage == 5) 11 else 7;
    const life: usize = if (mark.last) long_life else 4;
    if (age >= life) return;
    const grade = float(mark.stage);
    const u = float(age) / float(life);
    const flicker: f64 = if (age % 2 == 0) 1 else 0.72;
    const full = if (mark.last) 6 + grade * 4.6 else 4 + grade * 2;
    const long = full * flicker * (1 - u * 0.5);
    const wide = (if (mark.last) 3 + grade * 0.9 else 3.4) * (1 - u * 0.4);
    const white = 0.5 - 0.3 * u;
    const out: flame.Tongue = .{ .long = long, .wide = wide, .white = white, .ramp = ramp };
    flame.tongue(scratch, elbow, 180, out);
    if (mark.stage == 5 and mark.last) for ([_]f64{ 150, 210 }) |aim| {
        flame.tongue(scratch, elbow, aim, .{
            .long = long * 0.55,
            .wide = wide * 0.6,
            .white = 0.3,
            .ramp = ramp,
        });
    };
}

fn gut(pen: anytype, scratch: *Scratch, mark: *const Punch.Mark, age: usize) void {
    const at = mark.at;
    const level: usize = mark.stage;
    const way = turned(pen, at, mark.dir);
    const loose = mirrored(pen, at, mark.dir);
    const floor = if (is_side(mark.dir)) mark.floor else mark.floor + window;
    const size: f64 = if (mark.timed) 10 + 3 * float(level) else 6;
    const accent = punch_gale.accent(level);
    punch_gale.splash(way, scratch, .{ at[0] + 5, at[1] }, age, size, accent, floor);
    if (!mark.timed) return;
    // the struck foe is just ahead of the fist, its breath leaves it upward
    const ahead = mark.dir.ahead();
    const far: f64 = if (is_side(mark.dir)) 8 else 5;
    const mouth = [2]f64{ at[0] + ahead[0] * far, at[1] + ahead[1] * far - 6 };
    if (cyborg_ink.since(age, 1)) |out| if (level == 3) {
        punch_gale.gust(way, scratch, .{ at[0] + 14, at[1] }, out, .{
            .far = 52,
            .tall = 18,
            .level = level,
            .floor = floor,
        });
    };
    if (cyborg_ink.since(age, 2)) |out| {
        punch_gale.gasp(pen, scratch, mouth, out, level, mark.floor);
        punch_gale.motes(loose, .{ at[0] + 6, at[1] - 4 }, out, level, .{
            .aim = -90,
            .n = 4 + level,
            .floor = mark.floor,
        });
    }
}

test "punch: every move, stage and facing within its sprites, a foe in the fist" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 4, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..load.stages + 4) |which| {
        var game: Game = Game.init();
        _ = test_util.mob_target(&game, 20);
        game.mobs.hp[0] = 60000;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.tools.insert(.overdrive_punch);
        const level: u2 = @intCast(if (which > load.stages) which - load.stages else 3);
        game.skilltree.set_blade_level(.punch, level);
        game.player.arms.held = .punch;
        game.step(.empty);
        game.player.dir = dir;
        const gut_level = which > load.stages;
        if (gut_level) game.step(.initOne(.heavy)) else {
            for (0..if (which == 0) 2 else load.at[which - 1] + 1) |held| {
                game.step(.initOne(.attack));
                if (held % 7 == 0) most = @max(most, drawn_now(&game, &layer, &buffers));
            }
            game.step(.empty);
        }
        for (0..100) |ticks| {
            if (gut_level and ticks < 8) game.mobs.state[0] = .windup;
            game.step(.empty);
            most = @max(most, drawn_now(&game, &layer, &buffers));
        }
    };
    if (most > max_sprites) std.debug.print("WORST punch {d}\n", .{most});
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}

fn drawn_now(game: *const Game, layer: *Layer, buffers: anytype) usize {
    var sorted = buffers.sorted();
    const body = player_look.drawn(&game.player, player_look.sprite_at(&game.player, 1));
    layer.begin(.{ body.x - 150, body.y - 90 });
    add(&sorted, layer, game, body, 0);
    return sorted.n;
}
