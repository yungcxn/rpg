//! tests: Dreck: gunk on its cuts, the stuck twist, the slip and shank, clinch and hamstring

const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_class = @import("../../fight/class.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const fight_combat = @import("../../fight/combat.zig");
const input_control = @import("../../input/control.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const Dreck = @import("Dreck.zig");

const t = std.testing;

fn gunked(game: *const Game) u3 {
    return game.statuses.stacks(EntityStatus.Carrier.mob(0), .gunk);
}

test "dreck: a stab gunks by chance, never past the level; many stabs gunk at least once" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .light1;
    var cuts: u32 = 0;
    for (0..40) |k| {
        game.tick = @intCast(k * 13);
        game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
        cuts += gunked(&game);
        try t.expect(gunked(&game) <= 1);
        _ = game.statuses.spend(EntityStatus.Carrier.mob(0), .gunk);
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

test "dreck: the rip out of the twist fills the gunk to the max, none on the immune kite" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .rip;
    game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    try t.expectEqual(1, gunked(&game));
    game.mobs.kind[0] = .kite;
    _ = game.statuses.spend(EntityStatus.Carrier.mob(0), .gunk);
    game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    try t.expectEqual(0, gunked(&game));
}

test "dreck: a fill to the max flashes the mob and throws grime, a stab to the max never" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .light1;
    for (0..40) |k| {
        game.tick = @intCast(k * 13);
        game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
        try t.expect(!game.runs.dreck.flashes(0));
    }
    try t.expectEqual(0, game.parts.count(.grime));
    _ = game.statuses.spend(EntityStatus.Carrier.mob(0), .gunk);
    game.player.move = .rip;
    game.runs.dreck.cut(test_util.context(&game), test_util.blow(0, .{ 0, 0 }));
    try t.expect(game.runs.dreck.flashes(0) and !game.runs.dreck.flashes(1));
    try t.expect(game.parts.count(.grime) > 0);
    for (0..Dreck.full_flash_ticks) |_| {
        game.runs.dreck.step(test_util.context(&game), null);
    }
    try t.expect(!game.runs.dreck.flashes(0));
}

test "dreck: the twist sticks in a struck mob, a heavy press rips it out for +2 damage" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = fight_class.spec(.dreck, .heavy);
    for (0..twist.windup + twist.active + 10) |_| game.step(.empty);
    try t.expectEqual(.heavy, game.player.move);
    try t.expect(game.player.stuck_in(twist));
    const at = game.mobs.middle(0);
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(at, game.mobs.middle(0));
    game.step(test_util.press(.heavy));
    try t.expectEqual(.rip, game.player.move);
    for (0..30) |_| game.step(.empty);
    const rip = fight_class.spec(.dreck, .rip);
    try t.expectEqual(2000 - twist.damage - rip.damage, game.mobs.hp[0]);
}

test "dreck: a twist left alone slips out after its window" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = fight_class.spec(.dreck, .heavy);
    var ticks: u32 = 0;
    while (game.player.mode == .attack and ticks < 200) : (ticks += 1) game.step(.empty);
    try t.expect(game.player.mode != .attack);
    try t.expect(ticks > twist.total() + fight_weapon_dreck.rip_window);
    try t.expectEqual(2000 - twist.damage, game.mobs.hp[0]);
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    var game = Game.init_plain();
    const carrier = EntityStatus.Carrier.mob(0);
    for (0..2) |_| game.statuses.add(carrier, .gunk, 1, 3);
    const hp = game.mobs.hp[0];
    const health = game.vitals.health;
    const home = overworld.baked.mob_homes[0];
    game.player.place(.{ home[0] + 24, home[1] - 14 });
    game.player.dir = .left;
    for (0..200) |_| {
        try t.expect(game.mobs.state[0] != .lunge);
        if (game.statuses.stacks(carrier, .gunk) < 2) break;
        game.step(.empty);
    }
    try t.expectEqual(.recover, game.mobs.state[0]);
    try t.expectEqual(1, game.statuses.stacks(carrier, .gunk));
    const harm: f32 = @floatFromInt(test_util.grazer.attack(0).harm);
    try t.expectEqual(hp - @as(u16, @intFromFloat(@round(harm * 0.75))), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.gunk_misfire));
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(health, game.vitals.health);
}

// a still mob `dx` px right of the player, facing it, deep in hp; Dreck in hand
fn dreck_at(game: *Game, dx: f32) void {
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = .{ -1, 0 };
}

// holds the heavy key into the charged heavy; each tick of the slide passes `seen` the game, then
// it steps through the shank to its end
fn slip_and_shank(game: *Game, seen: *const fn (*const Game) anyerror!void) !void {
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expectEqual(.charged, game.player.move);
    const spec = fight_class.spec(.dreck, .charged);
    const slid = spec.windup + fight_weapon_dreck.slide_ticks;
    while (game.player.move == .charged and game.player.mode_ticks < slid) {
        try seen(game);
        game.step(.empty);
    }
    for (0..fight_weapon_dreck.shank_ticks + 1) |_| game.step(.empty);
}

fn clear_and_untouchable(game: *const Game) !void {
    try t.expect(game.player.invulnerable());
    try t.expect(!engine_vecmath.overlaps(game.player.feet(), game.mobs.body_of(0)));
}

fn any(_: *const Game) !void {}

test "dreck: the slip and shank goes round the mob untouchable, turns behind it, stabs its back" {
    const kinds = [_]entity_mob.Kind{ .grazer, .crab };
    for (kinds) |kind| for ([_]f32{ 2, 18 }) |gap| for ([_]f32{ -3, 3 }) |dy| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        dreck_at(&game, 30);
        const start = game.mobs.body_of(0);
        const half = game.player.feet()[2] / 2;
        test_util.feet_at(&game, .{ start[0] - gap - half, start[1] + start[3] / 2 + dy });
        game.skilltree.set_blade_level(.dreck, 3);
        try slip_and_shank(&game, clear_and_untouchable);
        const feet = game.player.feet();
        const body = game.mobs.body_of(0);
        try t.expectEqual(.left, game.player.dir);
        try t.expect(feet[0] > body[0] + body[2]);
        const middle_y = feet[1] + feet[3] / 2;
        try t.expect(middle_y > body[1] and middle_y < body[1] + body[3]);
        const damage = fight_combat.leveled(fight_class.spec(.dreck, .charged).damage, 2);
        try t.expectEqual(2000 - damage, game.mobs.hp[0]);
        try t.expectEqual(EntityStatus.max_of(kind, .gunk, 3), gunked(&game));
        try t.expect(game.parts.count(.grime) > 0);
    };
}

// the slide's feet middle at its widest across the lane, below (+) or above (-) the body's middle
fn slip_swing(game: *Game) !f32 {
    var widest: f32 = 0;
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const body = game.mobs.body_of(0);
    for (0..fight_class.spec(.dreck, .charged).total()) |_| {
        game.step(.empty);
        const feet = game.player.feet();
        const off = feet[1] + feet[3] / 2 - (body[1] + body[3] / 2);
        if (@abs(off) > @abs(widest)) widest = off;
    }
    return widest;
}

test "dreck: the slip passes below a mob level with it, over its top only from clearly higher" {
    for ([_]f32{ -3, 0, 3, -(fight_weapon_dreck.slip_above + 2) }) |dy| {
        var game = Game.init_plain();
        game.mobs.kind[0] = .crab;
        dreck_at(&game, 30);
        const start = game.mobs.body_of(0);
        const half = game.player.feet()[2] / 2;
        test_util.feet_at(&game, .{ start[0] - 4 - half, start[1] + start[3] / 2 + dy });
        const below = try slip_swing(&game) > 0;
        try t.expectEqual(dy >= -fight_weapon_dreck.slip_above, below);
    }
}

test "dreck: a mob past the slip's reach gets the plain slide" {
    var game = Game.init_plain();
    dreck_at(&game, 30);
    const start = game.mobs.body_of(0);
    const half = game.player.feet()[2] / 2;
    const out_of_reach = fight_weapon_dreck.slip_reach + 4;
    test_util.feet_at(&game, .{ start[0] - out_of_reach - half, start[1] + start[3] / 2 });
    const x = game.player.pos[0];
    try slip_and_shank(&game, any);
    try t.expectApproxEqAbs(x + fight_weapon_dreck.slip_px, game.player.pos[0], 1);
}

test "dreck: the slip is heard: the slide as it sets off, the shank as it turns, the gunk full" {
    var game = Game.init_plain();
    dreck_at(&game, 30);
    const start = game.mobs.body_of(0);
    const half = game.player.feet()[2] / 2;
    test_util.feet_at(&game, .{ start[0] - 2 - half, start[1] + start[3] / 2 });
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const heard = test_util.heard_over(&game, .empty, 60);
    try t.expectEqual(1, heard.get(.dreck_slip));
    try t.expectEqual(1, heard.get(.dreck_shank));
    try t.expectEqual(1, heard.get(.gunk_full));
    try t.expectEqual(0, heard.get(.gunk_take));
}

test "dreck: with no mob in reach the slip is a plain slide ahead, no turn" {
    var game = Game.init_plain();
    dreck_at(&game, 30);
    game.mobs.n = 0;
    const start = game.player.pos;
    try slip_and_shank(&game, any);
    try t.expectApproxEqAbs(start[0] + fight_weapon_dreck.slip_px, game.player.pos[0], 1);
    try t.expectEqual(start[1], game.player.pos[1]);
    try t.expectEqual(.right, game.player.dir);
}

fn branch(game: *Game, stick: input_control.Action, key: input_control.Action) void {
    game.step(test_util.press(.attack));
    const light = fight_class.spec(.dreck, .light1);
    while (game.player.mode_ticks < light.chain_from) game.step(.empty);
    var acts = test_util.press(key);
    acts.insert(stick);
    game.step(acts);
}

// the crab standing tucks its shell on the blow after the shiv's chip: the grab pulls it out
test "dreck: the clinch holds the mob it grabs, heard: it stands reeling or opened through it" {
    const kinds = [_]entity_mob.Kind{ .grazer, .crab };
    for (kinds) |kind| for ([_]entity_mob.State{ .chase, .recover }) |state| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        game.mobs.poise[0] = game.mobs.row(0).poise;
        try clinch(&game, state);
        const at = game.mobs.middle(0);
        for (0..fight_weapon_dreck.clinch_ticks - 1) |_| {
            game.step(.empty);
            try t.expect(game.mobs.state[0] == .stagger or game.mobs.open(0));
        }
        try t.expectEqual(at, game.mobs.middle(0));
    };
}

// a crab the clinch leaves unbroken would tuck its shell on the next chip; held, it can't
test "dreck: a shiv into the clinched crab lands free, it stays held where it stands" {
    var game = Game.init_plain();
    game.mobs.kind[0] = .crab;
    game.mobs.poise[0] = game.mobs.row(0).poise;
    try clinch(&game, .recover);
    try t.expectEqual(.stagger, game.mobs.state[0]);
    const at = game.mobs.middle(0);
    const grabbed = game.mobs.hp[0];
    game.step(test_util.press(.attack));
    for (0..fight_weapon_dreck.clinch_ticks - 2) |_| {
        game.step(.empty);
        try t.expectEqual(.stagger, game.mobs.state[0]);
    }
    try t.expect(game.mobs.hp[0] < grabbed);
    try t.expectEqual(at, game.mobs.middle(0));
}

// a stab, then the clinch from stab range, stepped until its grab lands, heard once
fn clinch(game: *Game, state: entity_mob.State) !void {
    dreck_at(game, 24);
    game.mobs.state[0] = state;
    branch(game, .right, .heavy);
    try t.expectEqual(.lunge, game.player.move);
    const hp = game.mobs.hp[0];
    var grabs: u32 = 0;
    for (0..40) |_| {
        if (game.mobs.hp[0] < hp) break;
        grabs += test_util.heard_over(game, .empty, 1).get(.dreck_grab);
    }
    try t.expect(game.mobs.hp[0] < hp);
    try t.expectEqual(1, grabs);
}

test "dreck: the hamstring steps away from the mob and hamstrings it, its cable heard" {
    var game = Game.init_plain();
    dreck_at(&game, 16);
    const x = game.player.pos[0];
    branch(&game, .left, .attack);
    try t.expectEqual(.back_cut, game.player.move);
    try t.expectEqual(1, test_util.heard_over(&game, .empty, 30).get(.dreck_snap));
    try t.expect(game.player.pos[0] < x);
    try t.expectEqual(1, game.statuses.stacks(EntityStatus.Carrier.mob(0), .hamstrung));
}

// ticks mob 0 stands in its wind up before its lunge, with `stacks` of hamstrung on it; the
// stacks left after
fn windup_ticks(stacks: u3) !struct { ticks: u32, left: u3 } {
    var game = Game.init_plain();
    const carrier = EntityStatus.Carrier.mob(0);
    for (0..stacks) |_| game.statuses.add(carrier, .hamstrung, 1, 2);
    const home = overworld.baked.mob_homes[0];
    game.player.place(.{ home[0] + 24, home[1] - 14 });
    game.player.dir = .left;
    var ticks: u32 = 0;
    for (0..400) |_| {
        if (game.mobs.state[0] == .lunge) break;
        ticks += @intFromBool(game.mobs.state[0] == .windup);
        game.step(.empty);
    }
    try t.expectEqual(.lunge, game.mobs.state[0]);
    return .{ .ticks = ticks, .left = game.statuses.stacks(carrier, .hamstrung) };
}

test "hamstrung: the next wind up runs twice as long and spends a stack, it keeps no clock" {
    const plain = try windup_ticks(0);
    const limping = try windup_ticks(2);
    try t.expectApproxEqAbs(
        @as(f32, @floatFromInt(plain.ticks * EntityStatus.limp_stretch)),
        @as(f32, @floatFromInt(limping.ticks)),
        1,
    );
    try t.expectEqual(1, limping.left);
}
