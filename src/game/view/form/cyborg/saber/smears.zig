//! the blade's own light: one smear a cut hangs on it while it bites, the last bite lets it go

const std = @import("std");
const Saber = @import("../../../../system/weapon/Saber.zig");
const combat = @import("../../../../fight/combat.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const thrust_moon = @import("../../../../art/form/cyborg/saber/thrust_moon.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const blade_smear = @import("../../../../art/form/cyborg/saber/blade_smear.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const WornPx = @import("../../../../art/form/cyborg/WornPx.zig");
const SaberFist = @import("Fist.zig");
const blade_way = @import("blade_way.zig");
const swings = @import("swings.zig");
const round_light = @import("round_light.zig");

const most = 325;
const wide_most = 430;
const life = 8;
// px up the screen the one he lifts hangs at most
const lifted_far = 60;

// frames of a smear since its last bite, or since it was let go
fn age_of(fist: SaberFist, smear: *const Saber.Smear) usize {
    return fist.frames_since(smear.ended orelse smear.bitten, smear.stop);
}

pub fn add(fist: SaberFist, scratch: *Scratch) void {
    for (&fist.saber.smears) |*smear| {
        if (!smear.live) continue;
        if (smear.ended != null and age_of(fist, smear) >= life) continue;
        if (only_held(smear.move) or turned_over(fist, smear)) continue;
        if (smear.move == fight_form_cyborg_saber.hews) {
            if (round_light.sweep(fist, smear, scratch)) {
                fist.pay_light(key_of(smear), most, impact.ramps[smear.level][3]);
            }
            continue;
        }
        const thrust = smear.move == .light3 or smear.move == .riposte;
        const drawn = if (thrust) bow(fist, smear, scratch) else swept(fist, smear, scratch);
        const upright = smear.dir == .down or smear.dir == .up;
        const lifts = smear.move == fight_form_cyborg_saber.rises;
        const room: usize = if (upright or lifts) most else wide_most;
        if (drawn) fist.pay_light(key_of(smear), room, impact.ramps[smear.level][3]);
    }
}

// over the foe before him, whatever stands lower lies over it
fn key_of(smear: *const Saber.Smear) f64 {
    // the one he lifts hangs on the blade before its light
    const lifts = smear.move == fight_form_cyborg_saber.rises;
    const nearer: f64 = switch (smear.dir) {
        .right, .left => SaberFist.mob_key +
            @as(f64, if (lifts) -2 * SaberFist.over else 2),
        .down => SaberFist.before_him,
        // whom he lifts is seen before the light, not behind it
        .up => if (lifts) -lifted_far else -2 * SaberFist.over,
    };
    return smear.at[1] + nearer;
}

// the rise's light is behind him as soon as he turns the blade down
fn turned_over(fist: SaberFist, smear: *const Saber.Smear) bool {
    const player = &fist.game.player;
    return smear.move == fight_form_cyborg_saber.rises and player.mode == .attack and
        player.move == fight_form_cyborg_saber.falls and player.mode_ticks >= turns_over;
}

const turns_over = 2;

const Out = struct { pose: usize, frame: usize, to: f64 };

// how he stands as the last bite falls: the smear stays there when he goes on
fn let_go(move: combat.Move) Out {
    if (move == .light2) return .{ .pose = 1, .frame = 3, .to = -96 };
    if (move == fight_form_cyborg_saber.cleaves) return .{ .pose = 5, .frame = 4, .to = 24 };
    if (move == fight_form_cyborg_saber.splits) return .{ .pose = 5, .frame = 4, .to = 24 };
    if (move == fight_form_cyborg_saber.hammers) return .{ .pose = 5, .frame = 4, .to = 10 };
    if (move == fight_form_cyborg_saber.rises) return .{ .pose = 6, .frame = 2, .to = -66 };
    return .{ .pose = 0, .frame = 3, .to = 12 };
}

// he holds or turns it, nothing is cut; the saw and the turn draw their own round
fn only_held(move: combat.Move) bool {
    for ([_]combat.Move{
        fight_form_cyborg_saber.falls, fight_form_cyborg_saber.sinks,
        fight_form_cyborg_saber.winds, fight_form_cyborg_saber.crouches,
        fight_form_cyborg_saber.coils, fight_form_cyborg_saber.twists,
        fight_form_cyborg_saber.rolls, fight_form_cyborg_saber.turns,
    }) |one| if (move == one) return true;
    return false;
}

fn is_heavy(move: combat.Move) bool {
    return move == fight_form_cyborg_saber.cleaves or move == fight_form_cyborg_saber.rises or
        move == fight_form_cyborg_saber.hammers or move == fight_form_cyborg_saber.splits;
}

fn swept(fist: SaberFist, smear: *const Saber.Smear, scratch: *Scratch) bool {
    const player = &fist.game.player;
    const tick = fist.game.tick;
    const runs = smear.ended == null;
    const feet = [2]f64{ smear.at[0], smear.at[1] };
    const out = let_go(smear.move);
    var hand = SaberFist.fist_of(out.pose, out.frame, smear.dir);
    hand = .{ feet[0] + hand[0], feet[1] + hand[1] - smear.up };
    var to = out.to;
    if (runs) {
        if (player.move != smear.move) return false;
        // he heaves it over his head first: no light until it comes down
        if (smear.move == fight_form_cyborg_saber.hammers and
            player.mode_ticks + bite_ticks.swings < bite_ticks.slam) return false;
        hand = fist.hand() orelse return false;
        to = swings.of(fist.saber.moment(player)).deg;
    }
    const sets_out = runs and smear.fed == 0;
    const from = if (sets_out) swings.sets_out(smear.move) else swings.starts(smear.move);
    const span = @abs(to - from);
    if (span < 8) return false;
    const heavy = is_heavy(smear.move);
    const level: f64 = @floatFromInt(smear.level);
    const pressed: f32 = if (smear.move == fight_form_cyborg_saber.rises) 1.1 else 1.25;
    const opens = smear.move == fight_form_cyborg_saber.splits;
    const chop = bite_ticks.chop_grown(smear.level, smear.notch);
    const swung = if (opens) chop else bite_ticks.grown(smear.level, pressed, smear.notch);
    const long: f64 = if (heavy) swung else 1;
    const fed: f64 = @floatFromInt(smear.fed);
    const age = age_of(fist, smear);
    // none behind his back, or he seems to hold a second blade there
    const behind = if (heavy) 0.1 else @max(0, from - 90) / span;
    const hangs: f64 = @floatFromInt(@min(10, (tick - smear.born) / SaberFist.frame_ticks));
    const small: f64 = if (heavy) 7 else 5;
    const floor = SaberFist.floor(smear.dir, feet[1]);
    // it ends on the blade
    const ends = blade_way.grounded(.{
        .hand = hand,
        .deg = SaberFist.turned(smear.dir, to),
        .reach = SaberFist.reaches[smear.level] * long,
        .grown = long,
    }, smear.level, floor);
    hand = ends.hand;
    var swing: blade_smear.Swing = .{
        .hand = hand,
        .from = SaberFist.turned(smear.dir, from),
        .to = ends.deg,
        .reach = SaberFist.reaches[smear.level] * long + bite_ticks.rim,
        .thick = small + level + 1.2 * @max(0, fed - 1),
        .tail = behind + if (sets_out or !runs) 0 else 0.03 * hangs,
        .age = 0,
        .life = life,
        .tapers = true,
        .seed = smear.born,
    };
    const upright = smear.dir == .down or smear.dir == .up;
    // the round lies across his way: nothing of it is seen flat before his legs
    swing.flat = 1;
    if (!upright and swings.from_below(smear.move)) {
        swing.to = SaberFist.turned(smear.dir, to);
        const lowest = swing.reach + bite_ticks.loosens(smear.level);
        swing.flat = std.math.clamp((floor - 1 - hand[1]) / lowest, 0.1, 1);
    }
    if (heavy and upright) swing.spare = true;
    if (smear.dir == .up and smear.move == fight_form_cyborg_saber.rises) swing.single = true;
    // beside the ground it splits
    if (opens and upright) swing.single = true;
    if (!runs) {
        swing.reach += bite_ticks.loosens(smear.level);
        swing.thick = (if (heavy and !swing.single) @as(f64, 12) else 9) + 1.5 * level;
        swing.age = age;
        swing.gone = heavy;
    } else if (!sets_out) {
        swing.held = age;
        // stuck in a body the back chop keeps only what is on the blade
        if (smear.move == .light2) {
            swing.tail = @max(0, from - 22) / span;
            swing.single = true;
        }
    }
    begin(scratch, hand);
    blade_smear.paint(scratch, smear.level, swing, floor);
    lay(fist, smear, scratch, floor);
    return true;
}

// a thrust smears along itself: its moon lies round the point, the horns run back along him
fn bow(fist: SaberFist, smear: *const Saber.Smear, scratch: *Scratch) bool {
    const last = smear.ended != null;
    if (!last and smear.fed == 0) return false;
    const age = age_of(fist, smear);
    const lives: usize = if (last) 6 else 3;
    if (age >= lives) return false;
    const level: f64 = @floatFromInt(smear.level);
    const hand = SaberFist.fist_of(2, 3, smear.dir);
    const ahead = if (last) 24 + 3 * level else 15 + 2 * level;
    const tall = if (last) 12 + 2 * level else 7 + level;
    const tilt = SaberFist.turned(smear.dir, 0);
    const from = [2]f64{ smear.at[0] + hand[0], smear.at[1] + hand[1] - smear.up };
    const deep = SaberFist.reaches[smear.level] + 3 - ahead;
    const at: [2]f64 = switch (smear.dir) {
        .right, .left => .{ from[0] + deep, from[1] },
        .down => .{ from[0], from[1] + deep },
        .up => .{ from[0], from[1] - deep },
    };
    const floor = SaberFist.floor(smear.dir, smear.at[1]);
    begin(scratch, at);
    thrust_moon.draw(scratch, smear.level, .{
        .at = at,
        .ahead = ahead,
        .up = tall,
        .down = if (tilt == 0) @min(tall * 0.8, floor - 1 - at[1]) else tall,
        .from = -96,
        .to = 96,
        .tilt = tilt,
        .thick = if (last) 6 + level else 3 + level * 0.5,
        .belly = 0.5,
        .age = age,
        .life = lives,
        .seed = smear.born,
    }, floor);
    lay(fist, smear, scratch, floor);
    return true;
}

const window = [2]usize{ 160, 160 };

fn begin(scratch: *Scratch, middle: [2]f64) void {
    scratch.begin(.{ middle[0] - 80, middle[1] - 80 }, window);
}

fn lay(fist: SaberFist, smear: *const Saber.Smear, scratch: *Scratch, floor: f64) void {
    const pen = fist.pen_of(smear.dir, smear.at[0]);
    const edge = impact.ramps[smear.level][3];
    if (smear.dir == .down) return scratch.lay(pen, edge, floor);
    scratch.lay(fist.under(pen), edge, floor);
}

test "saber: his light ends where the rules say a bite reaches, a px of its edge more" {
    const t = @import("std").testing;
    const fixed = @import("engine:fixed.zig");
    const Sorted = @import("engine:Sorted.zig");
    const Layer = @import("../../../fight/Layer.zig");
    const Purse = @import("../Purse.zig");
    const player_look = @import("../../../../player/look.zig");
    const test_saber = @import("../../../../system/weapon/test_saber.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(16, 0) = .{};
    var sorted = buffers.sorted();
    var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 1000 };
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]usize{ 1, test_saber.long_hold }) |held| {
        var game = test_saber.armed(level, .right);
        try test_saber.calls(&game, .heavy, held);
        const saber = &game.runs.saber;
        const smear = found: {
            for (0..60) |_| {
                for (&saber.smears) |*one| if (one.live and one.ended != null) break :found one;
                game.step(.empty);
            }
            return error.NoLight;
        };
        // as it is let go
        game.tick = smear.ended.?;
        smear.stop = 0;
        const feet = fixed.px_float(game.player.feet_middle());
        const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
        layer.begin(.{ feet[0] - 160, feet[1] - 90 });
        var px: WornPx = undefined;
        px.read(1, body);
        var scratch: Scratch = undefined;
        try t.expect(swept(.{
            .game = &game,
            .saber = saber,
            .purse = &purse,
            .body = body,
            .px = &px,
            .feet = .{ feet[0], feet[1] },
            .feet_key = feet[1],
            .dir = .right,
            .level = level - 1,
        }, smear, &scratch));
        var end: i32 = 0;
        for (&layer.spans) |span| if (span.from <= span.to) {
            end = @max(end, layer.corner[0] + span.to);
        };
        const long = bite_ticks.grown(level - 1, 1.25, smear.notch);
        const drawn = @as(f32, @floatFromInt(end)) - smear.at[0];
        const reach: f32 = @floatFromInt(bite_ticks.reach(level - 1, long));
        errdefer @import("std").debug.print("M level {d} held {d}: drawn {d} reach {d}\n", .{
            level, held, drawn, reach,
        });
        try t.expect(@abs(drawn - reach) <= 3);
    };
}

test "saber: the rise's light is gone as he turns the blade down" {
    const t = @import("std").testing;
    const test_saber = @import("../../../../system/weapon/test_saber.zig");
    const Sorted = @import("engine:Sorted.zig");
    const Layer = @import("../../../fight/Layer.zig");
    const Purse = @import("../Purse.zig");
    const player_look = @import("../../../../player/look.zig");
    const fixed = @import("engine:fixed.zig");
    var layer: Layer = undefined;
    const rises = fight_form_cyborg_saber.rises;
    var game = test_saber.faced(2, .right, rises, .crab, 22);
    try test_saber.calls(&game, rises, 1);
    var lit: [2]usize = .{ 0, 0 };
    var buffers: Sorted.Buffers(1000, 0) = .{};
    while (game.player.mode == .attack) {
        game.step(.empty);
        const falls = game.player.move == fight_form_cyborg_saber.falls;
        if (falls and game.player.mode_ticks > bite_ticks.Fall.over) break;
        if (falls and game.player.mode_ticks < turns_over) continue;
        const feet = fixed.px_float(game.player.feet_middle());
        var sorted = buffers.sorted();
        var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 1000 };
        layer.begin(.{ feet[0] - 160, feet[1] - 90 });
        const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
        var px: WornPx = undefined;
        px.read(1, body);
        var scratch: Scratch = undefined;
        add(.{
            .game = &game,
            .saber = &game.runs.saber,
            .purse = &purse,
            .body = body,
            .px = &px,
            .feet = .{ feet[0], feet[1] },
            .feet_key = feet[1],
            .dir = .right,
            .level = 1,
        }, &scratch);
        lit[@intFromBool(falls)] += sorted.n;
    }
    try t.expect(lit[0] > 0);
    try t.expectEqual(0, lit[1]);
}
