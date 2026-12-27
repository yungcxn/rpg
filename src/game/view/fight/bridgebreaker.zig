//! the Bridgebreaker as drawn: on his shoulder, round him, over; what it leaves in the ground

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../Player.zig");
const wield = @import("../../player/wield.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const Scratch = @import("../../art/form/cyborg/Scratch.zig");
const art_weapon_bridgebreaker = @import("../../art/weapon/bridgebreaker.zig");
const Film = @import("../../art/weapon/bridgebreaker/Film.zig");
const Place = @import("../../art/weapon/bridgebreaker/Place.zig");
const bridgebreaker_ground = @import("../../art/weapon/bridgebreaker/ground.zig");
const bridgebreaker_pole = @import("../../art/weapon/bridgebreaker/pole.zig");
const road = @import("../../art/weapon/bridgebreaker/road.zig");
const bridgebreaker_smear = @import("../../art/weapon/bridgebreaker/smear.zig");
const tail = @import("../../art/weapon/bridgebreaker/tail.zig");
const Mark = @import("../../system/weapon/Bridgebreaker.zig").Mark;
const FightSeen = @import("Seen.zig");
const GrassPen = @import("GrassPen.zig");
const Layer = @import("Layer.zig");
const key_bias = @import("../key_bias.zig");

/// the marks at once and the beam, the test below finds the worst
pub const max_sprites = 9000;

const window = 2 * 150;
const flat_key = -20;
const no_floor = std.math.floatMax(f64);

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    for (&seen.runs.bridgebreaker.marks.items) |*mark| {
        if (mark.live() and near(seen, mark.at)) return drawn(sorted, seen);
    }
}

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}

fn near(seen: FightSeen, at: [2]f32) bool {
    for (at, seen.cam, seen.view) |place, corner, size| {
        if (place < corner - window / 2 or place > corner + size + window / 2) return false;
    }
    return true;
}

// apart: its layers are on the stack only while there is a mark
noinline fn drawn(sorted: *Sorted, seen: FightSeen) void {
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;
    for (&seen.runs.bridgebreaker.marks.items) |*mark| {
        if (!mark.live() or !near(seen, mark.at)) continue;
        const place = mark.place();
        const flat = mark.kind == .trench or mark.kind == .furrow;
        for ([_]bool{ false, true }) |before| {
            if (flat and before) continue;
            layer.begin(seen.cam);
            begin_round(&scratch, place.at);
            leaves(&layer, &scratch, mark, place, before);
            const stands: f32 = if (before) 10 else -4;
            const depth: f32 = if (flat) flat_key else stands;
            const far = if (mark.dir == .up) reach_up(mark) else 0;
            layer.put(sorted, mark.at[1] + depth - far);
        }
    }
}

// what lies up the screen is behind all that stands before it
fn reach_up(mark: *const Mark) f32 {
    return switch (mark.kind) {
        .trench => @as(f32, @floatFromInt(mark.long)) * Place.share_seen,
        .lips, .wedges, .slabs => @as(f32, @floatFromInt(mark.long)) / 3,
        .furrow, .dust, .plate, .stub => 0,
    };
}

fn leaves(layer: *Layer, scratch: *Scratch, mark: *const Mark, place: Place, before: bool) void {
    const frame = mark.age / Film.frame_ticks;
    const lit = layer.lit_pen();
    const long: f64 = @floatFromInt(mark.long);
    const raised: bridgebreaker_ground.Raised = .{
        .long = long,
        .strong = mark.strong,
        .life = @floatFromInt(mark.life),
    };
    switch (mark.kind) {
        .trench => return bridgebreaker_ground.trench(lit, place, .{
            .level = mark.level,
            .long = long,
            .deep = mark.strong,
            .life = @floatFromInt(mark.life),
        }, frame),
        .furrow => return bridgebreaker_ground.furrow(lit, place, mark.long, frame),
        .dust => return bridgebreaker_ground.dust(lit, place, .{
            .long = long,
            .level = mark.level,
            .strong = mark.strong,
            .seed = mark.seed,
        }, frame, before),
        .lips => bridgebreaker_ground.lip(scratch, place, raised, frame, before),
        .wedges => bridgebreaker_ground.wedges(scratch, place, raised, frame, before),
        .slabs => road.slabs(scratch, place, raised, frame, before),
        .plate => if (before) road.plate(scratch, place, long, mark.strong, mark.seed, frame),
        .stub => if (before) road.stub(scratch, place, mark.seed, frame),
    }
    scratch.lay(lit, .ink, no_floor);
}

fn begin_round(scratch: *Scratch, at: [2]f64) void {
    scratch.begin(.{ at[0] - window / 2, at[1] - Scratch.rows / 2 }, .{ window, Scratch.rows });
}

/// the beam in his hands or on his shoulder; `feet`: between them on the world
pub noinline fn held(
    sorted: *Sorted,
    seen: FightSeen,
    beam: wield.Beam,
    behind: bool,
    feet: [2]f64,
    feet_key: f32,
    shakes: f64,
) void {
    var layer: Layer = undefined;
    var scratch: Scratch = undefined;
    const player = seen.player;
    const lies = place_of(player, beam.pose);
    const at = [2]f64{ feet[0] + lies.at[0] + shakes, feet[1] + lies.at[1] };
    const level: u2 = @intCast(player.gain);
    const cover = if (lies.behind) |own| own else behind;

    layer.begin(seen.cam);
    shade(.{ .pen = layer.lit_pen() }, feet, lies, art_weapon_bridgebreaker.long[level]);
    layer.put(sorted, @as(f32, @floatCast(feet[1])) + flat_key);

    if (beam.smear) |way| {
        layer.begin(seen.cam);
        begin_round(&scratch, at);
        smeared(&scratch, at, player, beam.pose, way, lies);
        const out: Holed = .{ .pen = layer.pen(), .hole = bridgebreaker_smear.seen_through };
        scratch.lay(out, .ink, no_floor);
        layer.put(sorted, feet_key + 2 * key_bias.sword_behind);
    }

    layer.begin(seen.cam);
    const pen = layer.lit_pen();
    switch (lies.shown) {
        .turned => |turned| {
            var cutout: Cutout = undefined;
            cutout.begin();
            var bent = turned;
            bent.level = level;
            art_weapon_bridgebreaker.draw(&cutout, bent);
            cutout.stamp(pen, .{ @round(at[0]), @round(at[1]) });
            hangs(&scratch, layer.lit_pen(), at, bent, seen, lies);
        },
        .over => |over| {
            begin_round(&scratch, at);
            bridgebreaker_pole.draw(&scratch, at, over);
            const holed = Holed{ .pen = pen, .hole = bridgebreaker_pole.seen_through };
            scratch.lay(holed, .ink, no_floor);
        },
    }
    layer.put(sorted, feet_key + if (cover) key_bias.sword_behind else key_bias.sword_front);
}

const Holed = struct {
    pen: Layer.Pen,
    hole: palette.Color,

    pub fn put(self: Holed, x: f64, y: f64, color: palette.Color) void {
        if (color != self.hole) self.pen.put(x, y, color);
    }
};

// where it turns, px from between his feet on the screen, and how it is seen from there
const Lies = struct {
    at: [2]f64,
    /// px it is off the ground there
    up: f64,
    behind: ?bool = null,
    shown: union(enum) { turned: art_weapon_bridgebreaker.Seen, over: bridgebreaker_pole.Seen },
};

fn place_of(player: *const Player, pose: Film.Pose) Lies {
    const seen: art_weapon_bridgebreaker.Seen = .{
        .level = player.gain,
        .degrees = pose.degrees,
        .slide = pose.slide,
        .turned = pose.turned,
        .upside = pose.upside,
        .bow = pose.bow,
        .whip = pose.whip,
    };
    if (player.dir == .right) return .{
        .at = .{ pose.at[0], -pose.at[1] },
        .up = pose.at[1],
        .shown = .{ .turned = seen },
    };
    if (player.dir == .left) {
        var mirrored = seen;
        mirrored.degrees = 180 - seen.degrees;
        mirrored.upside = !seen.upside;
        mirrored.bow = -seen.bow;
        mirrored.whip = -seen.whip;
        return .{
            .at = .{ -1 - pose.at[0], -pose.at[1] },
            .up = pose.at[1],
            .shown = .{ .turned = mirrored },
        };
    }
    const nearer = player.dir == .down;
    const way: f64 = if (nearer) 1 else -1;
    const long = art_weapon_bridgebreaker.long[player.gain];
    const borne = shouldered(pose, long);
    if (pose.way == .over and borne > 0) return across(pose, seen, nearer, borne);
    if (pose.way == .over) return .{
        .at = .{
            if (nearer) Place.beside_px else 0,
            way * pose.at[0] * Place.share_seen - pose.at[1],
        },
        .up = pose.at[1],
        .behind = !nearer,
        .shown = .{ .over = .{
            .level = player.gain,
            .degrees = -pose.degrees,
            .back = pose.slide,
            .nearer = nearer,
            .turned = pose.turned,
        } },
    };
    const yaw = round_him(pose.way, pose.degrees) + @as(f64, if (nearer) 170 else 0);
    const round = std.math.degreesToRadians(yaw);
    const rise = std.math.degreesToRadians(@as(f64, pose.rise));
    const x = trig.cos(round) * trig.cos(rise);
    const y = trig.sin(round) * trig.cos(rise) * Place.share_seen - trig.sin(rise);
    var flat = seen;
    flat.share = @max(0.2, trig.hypot(x, y));
    flat.degrees = std.math.radiansToDegrees(trig.atan2(y, x));
    flat.upside = false;
    const up: f64 = @max(8, pose.at[1]);
    return .{
        .at = .{ x * 5, y * 5 - up },
        .up = up,
        .behind = y < 0,
        .shown = .{ .turned = flat },
    };
}

// how far it lies over both his shoulders, 0 to 1: nearly by its middle, not by an end
fn shouldered(pose: Film.Pose, long: f64) f64 {
    const nearest_end = @min(pose.slide, long - pose.slide);
    const share = std.math.clamp(nearest_end / (0.18 * long) - 1, 0, 1);
    return share * share * (3 - 2 * share);
}

// looking up or down he bears it across, behind him, so nothing of him is hidden: out of the line
// of his look it turns there as it comes over him
fn across(
    pose: Film.Pose,
    seen: art_weapon_bridgebreaker.Seen,
    nearer: bool,
    borne: f64,
) Lies {
    const angle = std.math.degreesToRadians(@as(f64, pose.degrees));
    const way: f64 = if (nearer) 1 else -1;
    // its long end to his right as he looks up, where the first sweep takes it from
    const ahead = trig.cos(angle) > 0;
    const yaw = yoke_yaw + @as(f64, if (ahead) 180 else 0) + @as(f64, if (nearer) 170 else 0);
    const round = std.math.degreesToRadians(yaw);
    const along = way * Place.share_seen * trig.cos(angle) + trig.sin(angle);
    const x = borne * trig.cos(round);
    const y = std.math.lerp(along, trig.sin(round) * Place.share_seen, borne);
    var lies = seen;
    lies.share = @max(0.2, trig.hypot(x, y));
    lies.degrees = std.math.radiansToDegrees(trig.atan2(y, x));
    lies.upside = x < 0;
    const beside: f64 = if (nearer) Place.beside_px else 0;
    return .{
        .at = .{
            beside * (1 - borne),
            way * pose.at[0] * Place.share_seen * (1 - borne) - pose.at[1],
        },
        .up = pose.at[1],
        .behind = borne > 0.5 or (!nearer and along < 0),
        .shown = .{ .turned = lies },
    };
}

const yoke_yaw = 20;

// degrees round him as he looks up, 0 to his right, -90 ahead
fn round_him(way: Film.Way, degrees: f64) f64 {
    if (way == .back) return -10 - (degrees + 98) * 195.0 / 196.0;
    // off his shoulders
    if (degrees < -158) return 35 + (degrees + 158) * (35.0 - yoke_yaw) / 42.0;
    return 35 - (degrees + 158) * 1.165;
}

fn smeared(
    scratch: *Scratch,
    at: [2]f64,
    player: *const Player,
    pose: Film.Pose,
    way: Film.Smear,
    lies: Lies,
) void {
    const level: u2 = @intCast(player.gain);
    switch (lies.shown) {
        .over => |now| if (way.kind == .wall and way.age == 0) {
            var was = now;
            was.degrees = -way.from;
            bridgebreaker_pole.wall(scratch, at, was, now);
        },
        .turned => |now| {
            const side = player.dir == .left or player.dir == .right;
            const nearer: f64 = if (player.dir == .down) 170 else 0;
            const faced: f64 = if (player.dir == .left) 180 - way.from else way.from;
            const from: f64 = if (side) faced else round_him(pose.way, way.from) + nearer;
            const own: f64 = if (!side)
                round_him(pose.way, pose.degrees) + nearer
            else
                now.degrees;
            const shown: bridgebreaker_smear.Seen = .{
                .level = level,
                .from = from,
                .to = own,
                .thick = way.thick,
                .age = way.age,
                .round = if (side) 1 else Place.share_seen,
            };
            switch (way.kind) {
                .band => bridgebreaker_smear.band(scratch, at, shown),
                .wall => bridgebreaker_smear.wall(scratch, at, shown),
            }
        },
    }
}

// its shade on the grass, from end to end
fn shade(pen: GrassPen, feet: [2]f64, lies: Lies, long: f64) void {
    const from, const to = switch (lies.shown) {
        .turned => |turned| ends: {
            const angle = std.math.degreesToRadians(turned.degrees);
            const wide = trig.cos(angle) * turned.share;
            break :ends .{ -wide * turned.slide, wide * (long - turned.slide) };
        },
        .over => return,
    };
    var x = @round(@min(from, to));
    while (x <= @max(from, to)) : (x += 1) for (1..4) |down| {
        pen.put(@round(feet[0] + lies.at[0]) + x, feet[1] + @as(f64, @floatFromInt(down)), .green);
    };
}

// off its far end, behind its way
fn hangs(
    scratch: *Scratch,
    pen: Layer.Pen,
    at: [2]f64,
    beam: art_weapon_bridgebreaker.Seen,
    seen: FightSeen,
    lies: Lies,
) void {
    const far = (art_weapon_bridgebreaker.long[beam.level] - 4 - beam.slide) * beam.share;
    const angle = std.math.degreesToRadians(beam.degrees);
    const end = [2]f64{ at[0] + trig.cos(angle) * far, at[1] + trig.sin(angle) * far + 4 };
    const beat: f64 = @floatFromInt(seen.tick / Film.frame_ticks);
    const steps: f64 = switch (seen.player.mode) {
        .run => 3.5,
        .walk => 2,
        .idle, .roll, .attack, .morph, .swap => 0.8,
    };
    begin_round(scratch, end);
    tail.draw(scratch, end, .{
        .level = beam.level,
        .aside = trig.sin(beat * 0.35) * steps - beam.whip * 0.6,
        .ground = lies.up - trig.sin(angle) * far - 4,
        .lit = seen.tick % 32 < 16,
    });
    scratch.lay(pen, .ink, no_floor);
}

test "marks and beam: every blow at every level and facing, within their sprites" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const player_look = @import("../../player/look.zig");
    const test_util = @import("../../system/test_util.zig");
    const game_overworld = @import("../../overworld.zig");
    const in_hand = @import("in_hand.zig");
    const SheetStrip = @import("engine:sheet/Strip.zig");
    var buffers: Sorted.Buffers(max_sprites * 2, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for ([_]bool{
        false, true,
    }) |heavy| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        game.player.weapon = .bridgebreaker;
        game.skilltree.set_blade_level(.bridgebreaker, @intCast(level));
        const dummy = game_overworld.built.dummy;
        game.player.place(fixed.from_floats(.{ dummy[0] - 18, dummy[1] + 30 }));
        const place = game.player.feet_middle();
        var seen_at_all: usize = 0;
        for (0..260) |k| {
            game.player.dir = dir;
            test_util.feet_at(&game, place);
            const press = test_util.press(if (heavy) .heavy else .attack);
            game.step(if (k % 2 == 0) press else .empty);
            const feet = fixed.px_float(game.player.feet_middle());
            var sorted = buffers.sorted();
            const view = [2]f32{ 427, 240 };
            const seen = fight.seen(&game, .{ feet[0] - 213, feet[1] - 120 }, view);
            add(&sorted, seen);
            in_hand.add(&sorted, seen, player_look.sprite(&game.player), 100);
            most = @max(most, sorted.n);
            seen_at_all = @max(seen_at_all, sorted.n);
        }
        errdefer std.debug.print("{t} {d} {}: {d}\n", .{ dir, level, heavy, seen_at_all });
        try t.expect(seen_at_all > 200);
    };
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most > max_sprites / 2 and most < max_sprites);
}
