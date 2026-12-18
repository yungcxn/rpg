//! tests: Dreck: gunk on its cuts, the stuck twist, the plunge, clinch and hamstring

const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_class = @import("../../fight/class.zig");
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const input_control = @import("../../input/control.zig");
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
    const at = engine_fixed.to_float(game.mobs.middle(0));
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(at, engine_fixed.to_float(game.mobs.middle(0)));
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
    game.player.place(engine_fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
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
    game.mobs.face[0] = .{ -engine_fixed.one, 0 };
}

// holds the heavy key into the charged heavy, lets go (the held charge was its wind up: it lands
// at once) and steps through the plunge to its end; the sounds heard from the let go on
fn plunge(game: *Game) !test_util.Heard {
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const heard = test_util.heard_over(game, .empty, fight_class.spec(.dreck, .charged).total());
    try t.expectEqual(.charged, game.player.move);
    return heard;
}

test "dreck: the plunge stabs ahead, stuns the mob all its stacks, the screech heard, no fill" {
    for ([_]entity_mob.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        dreck_at(&game, 18);
        game.skilltree.set_blade_level(.dreck, 3);
        const x = engine_fixed.to_float(game.player.pos)[0];
        const heard = try plunge(&game);
        try t.expectEqual(1, heard.get(.dreck_screech));
        try t.expect(game.mobs.hp[0] < 2000);
        const carrier = EntityStatus.Carrier.mob(0);
        try t.expectEqual(EntityStatus.max_for(kind, .stun), game.statuses.stacks(carrier, .stun));
        try t.expect(game.statuses.is_stunned(carrier));
        try t.expect(@abs(engine_fixed.to_float(game.player.pos)[0] - x) < 8);
        try t.expect(gunked(&game) < EntityStatus.max_of(kind, .gunk, 3));
    }
}

// the freeze is at its most already where the plunge breaks the poise (the felled extra), so
// the flash and the shake carry the level
test "dreck: the plunge flashes a tick longer a level up, shakes more, never freezes past most" {
    var stops: [3]u8 = undefined;
    var flashes: [3]u8 = undefined;
    var shakes: [3]u8 = undefined;
    for (0..3) |k| {
        var game = Game.init_plain();
        dreck_at(&game, 18);
        game.skilltree.set_blade_level(.dreck, @intCast(k + 1));
        for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
        while (game.mobs.hp[0] == 2000) game.step(.empty);
        stops[k] = game.juice.hit_stop;
        flashes[k] = game.juice.impact;
        shakes[k] = game.juice.shake;
    }
    try t.expectEqual(flashes[0] + 1, flashes[1]);
    try t.expectEqual(flashes[0] + 2, flashes[2]);
    try t.expect(shakes[0] < shakes[1] and shakes[1] < shakes[2]);
    try t.expect(stops[0] <= stops[1] and stops[1] <= stops[2]);
    try t.expect(stops[2] <= fight_hit.max_stop);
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
        const at = engine_fixed.to_float(game.mobs.middle(0));
        for (0..fight_weapon_dreck.clinch_ticks - 1) |_| {
            game.step(.empty);
            try t.expect(game.mobs.state[0] == .stagger or game.mobs.open(0));
        }
        try t.expectEqual(at, engine_fixed.to_float(game.mobs.middle(0)));
    };
}

// a crab the clinch leaves unbroken would tuck its shell on the next chip; held, it can't
test "dreck: a shiv into the clinched crab lands free, it stays held where it stands" {
    var game = Game.init_plain();
    game.mobs.kind[0] = .crab;
    game.mobs.poise[0] = game.mobs.row(0).poise;
    try clinch(&game, .recover);
    try t.expectEqual(.stagger, game.mobs.state[0]);
    const at = engine_fixed.to_float(game.mobs.middle(0));
    const grabbed = game.mobs.hp[0];
    game.step(test_util.press(.attack));
    for (0..fight_weapon_dreck.clinch_ticks - 2) |_| {
        game.step(.empty);
        try t.expectEqual(.stagger, game.mobs.state[0]);
    }
    try t.expect(game.mobs.hp[0] < grabbed);
    try t.expectEqual(at, engine_fixed.to_float(game.mobs.middle(0)));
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
    const x = engine_fixed.to_float(game.player.pos)[0];
    branch(&game, .left, .attack);
    try t.expectEqual(.back_cut, game.player.move);
    try t.expectEqual(1, test_util.heard_over(&game, .empty, 30).get(.dreck_snap));
    try t.expect(engine_fixed.to_float(game.player.pos)[0] < x);
    try t.expectEqual(1, game.statuses.stacks(EntityStatus.Carrier.mob(0), .hamstrung));
}

// ticks mob 0 stands in its wind up before its lunge, with `stacks` of hamstrung on it; the
// stacks left after
fn windup_ticks(stacks: u3) !struct { ticks: u32, left: u3 } {
    var game = Game.init_plain();
    const carrier = EntityStatus.Carrier.mob(0);
    for (0..stacks) |_| game.statuses.add(carrier, .hamstrung, 1, 2);
    const home = overworld.baked.mob_homes[0];
    game.player.place(engine_fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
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
