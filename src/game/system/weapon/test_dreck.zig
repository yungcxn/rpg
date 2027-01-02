//! tests: Dreck: gunk on its cuts, the stuck twist, the plunge, clinch and hamstring

const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const recipe = @import("recipe");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const entity_mob = @import("../../entity/mob.zig");
const class = @import("../../fight/class.zig");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const combat = @import("../../fight/combat.zig");
const input_control = @import("../../input/control.zig");
const Dreck = @import("Dreck.zig");
const wield = @import("../../player/wield.zig");

const t = std.testing;

fn gunked(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .gunk);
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
        _ = game.statuses.spend(Status.Carrier.mob(0), .gunk);
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

// plays the chain's wipe from its start to the end of its strike
fn wipe(game: *Game) void {
    game.player.mode = .attack;
    game.player.follow(.light3);
    const spec = game.player.spec();
    while (game.player.move == .light3 and
        game.player.mode_ticks <= spec.windup + spec.active) game.step(.empty);
}

test "dreck: the wipe leaves its streak on the foe and the knife bright, filth creeps back" {
    var game = Game.init_plain();
    dreck_at(&game, 18);
    try t.expectEqual(null, game.runs.dreck.streak_on(0));
    wipe(&game);
    const streak = game.runs.dreck.streak_on(0) orelse return error.NoStreak;
    try t.expect(streak.rightward);
    try t.expect(game.runs.dreck.blade.shines > 0 and game.runs.dreck.blade.dirt == 0);
    for (0..400) |_| game.step(.empty);
    try t.expectEqual(0, game.runs.dreck.blade.shines);
    try t.expect(game.runs.dreck.blade.dirt > 0.5);
    try t.expectEqual(null, game.runs.dreck.streak_on(0));
}

test "dreck: a wipe over a shield or a shell leaves its streak, but no gunk" {
    var game = Game.init_plain();
    dreck_at(&game, 18);
    game.player.move = .light3;
    var blow = test_util.blow(0, .{ 0, 0 });
    blow.went_in = false;
    for (0..20) |k| {
        game.tick = @intCast(k * 13);
        game.runs.dreck.cut(test_util.context(&game), blow);
    }
    try t.expect(game.runs.dreck.streak_on(0) != null);
    try t.expectEqual(0, gunked(&game));
    game.runs.dreck.streaks = .{};
    game.mobs.state[0] = .roll;
    game.runs.dreck.cut(test_util.context(&game), blow);
    try t.expectEqual(null, game.runs.dreck.streak_on(0));
}

test "dreck: level 3 wipes on over the ground, who treads there sticks once" {
    for (1..4) |blade| {
        var game = Game.init_plain();
        dreck_at(&game, 18);
        game.skilltree.set_blade_level(.dreck, @intCast(blade));
        game.mobs.hp[0] = 9000;
        game.step(.empty);
        wipe(&game);
        const tar = &game.runs.dreck.tar;
        try t.expectEqual(blade == 3, tar.left > 0);
        try t.expect(!game.runs.dreck.splash.clean());
        if (blade < 3) continue;
        const carrier = Status.Carrier.mob(0);
        const feet = fixed.px_float(.{ game.mobs.middle(0)[0], game.mobs.foot_y(0) });
        tar.from = .{ feet[0] - 20, feet[1] };
        tar.to = .{ feet[0] + 20, feet[1] };
        tar.stuck = .empty;
        game.runs.dreck.step(test_util.context(&game), null);
        try t.expectEqual(1, game.statuses.stacks(carrier, .slow));
        for (0..10) |_| game.runs.dreck.step(test_util.context(&game), null);
        try t.expectEqual(1, game.statuses.stacks(carrier, .slow));
    }
}

test "dreck: a stab into the streak goes deep once, gunks him full, flashes him, throws grime" {
    var game = Game.init_plain();
    dreck_at(&game, 18);
    game.skilltree.set_blade_level(.dreck, 2);
    game.step(.empty);
    game.runs.dreck.streaks.take().* = .{ .life = Dreck.Streak.lasts, .age = 40 };
    game.player.move = .light1;
    const hooks = test_util.context(&game);
    try t.expectEqual(20, game.runs.dreck.bite(hooks, 10, 0, .{ 0, 0 }).damage);
    game.runs.dreck.cut(hooks, test_util.blow(0, .{ 0, 0 }));
    try t.expectEqual(2, gunked(&game));
    try t.expect(game.runs.dreck.flashes(0) and !game.runs.dreck.flashes(1));
    try t.expect(game.parts.count(.grime) > 0);
    try t.expectEqual(10, game.runs.dreck.bite(hooks, 10, 0, .{ 0, 0 }).damage);
    for (0..Dreck.full_flash_ticks) |_| game.runs.dreck.step(test_util.context(&game), null);
    try t.expect(!game.runs.dreck.flashes(0));
}

test "dreck: the light held goes stab, stab, wipe and on without a pause" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .dreck;
    const want = [_]combat.Move{
        .light1,     .arm_light2, .arm_light3, .arm_light1,
        .arm_light2, .arm_light3, .arm_light1,
    };
    var n: usize = 0;
    for (0..240) |_| {
        game.step(test_util.press(.attack));
        try t.expectEqual(.attack, game.player.mode);
        if (n > 0 and game.player.move == want[n - 1]) continue;
        try t.expectEqual(want[n], game.player.move);
        n += 1;
        if (n == want.len) return;
    }
    return error.StoppedEarly;
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    for (0..2) |_| game.statuses.add(carrier, .gunk, 1, 3);
    const hp = game.mobs.hp[0];
    const health = game.vitals.health;
    const home = game_overworld.built.mob_homes[0];
    game.player.place(fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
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
fn dreck_at(game: *Game, dx: i32) void {
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = .{ -fixed.one, 0 };
}

// holds the heavy key into the charged heavy, lets go (the held charge was its wind up: it lands
// at once) and steps through the plunge to its end; the sounds heard from the let go on
fn plunge(game: *Game) !test_util.Heard {
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const heard = test_util.heard_over(game, .empty, class.spec(.dreck, .charged).total());
    // what it went into is hauled out after it
    const after = fight_weapon_dreck.hauls(game.player.move);
    try t.expect(game.player.move == .charged or after.?.deep);
    return heard;
}

test "dreck: the plunge stabs ahead, stuns the mob all its stacks, the screech heard, no fill" {
    for ([_]entity_mob.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        dreck_at(&game, 18);
        game.skilltree.set_blade_level(.dreck, 3);
        const x = fixed.to_float(game.player.pos)[0];
        const heard = try plunge(&game);
        try t.expectEqual(1, heard.get(.dreck_screech));
        try t.expect(game.mobs.hp[0] < 2000);
        const carrier = Status.Carrier.mob(0);
        try t.expectEqual(Status.max_for(kind, .stun), game.statuses.stacks(carrier, .stun));
        try t.expect(game.statuses.is_stunned(carrier));
        try t.expect(@abs(fixed.to_float(game.player.pos)[0] - x) < 8);
        try t.expect(gunked(&game) < Status.max_of(kind, .gunk, 3));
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
        for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
        while (game.mobs.hp[0] == 2000) game.step(.empty);
        stops[k] = game.juice.hit_stop;
        flashes[k] = game.juice.impact;
        shakes[k] = game.juice.shake;
    }
    try t.expectEqual(flashes[0] + 1, flashes[1]);
    try t.expectEqual(flashes[0] + 2, flashes[2]);
    try t.expect(shakes[0] < shakes[1] and shakes[1] < shakes[2]);
    try t.expect(stops[0] <= stops[1] and stops[1] <= stops[2]);
    try t.expect(stops[2] <= combat.max_stop);
}

fn branch(game: *Game, stick: input_control.Action, key: input_control.Action) void {
    game.step(test_util.press(.attack));
    const light = class.spec(.dreck, .light1);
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
        const at = fixed.to_float(game.mobs.middle(0));
        for (0..fight_weapon_dreck.clinch_ticks - 1) |_| {
            game.step(.empty);
            try t.expect(game.mobs.state[0] == .stagger or game.mobs.open(0));
        }
        try t.expectEqual(at, fixed.to_float(game.mobs.middle(0)));
    };
}

// a crab the clinch leaves unbroken would tuck its shell on the next chip; held, it can't
test "dreck: a shiv into the clinched crab lands free, it stays held where it stands" {
    var game = Game.init_plain();
    game.mobs.kind[0] = .crab;
    game.mobs.poise[0] = game.mobs.row(0).poise;
    try clinch(&game, .recover);
    try t.expectEqual(.stagger, game.mobs.state[0]);
    const at = fixed.to_float(game.mobs.middle(0));
    const grabbed = game.mobs.hp[0];
    game.step(test_util.press(.attack));
    for (0..fight_weapon_dreck.clinch_ticks - 2) |_| {
        game.step(.empty);
        try t.expectEqual(.stagger, game.mobs.state[0]);
    }
    try t.expect(game.mobs.hp[0] < grabbed);
    try t.expectEqual(at, fixed.to_float(game.mobs.middle(0)));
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
    const x = fixed.to_float(game.player.pos)[0];
    branch(&game, .left, .attack);
    try t.expectEqual(.back_cut, game.player.move);
    try t.expectEqual(1, test_util.heard_over(&game, .empty, 30).get(.dreck_snap));
    try t.expect(fixed.to_float(game.player.pos)[0] < x);
    try t.expectEqual(1, game.statuses.stacks(Status.Carrier.mob(0), .hamstrung));
}

// ticks mob 0 stands in its wind up before its lunge, with `stacks` of hamstrung on it; the
// stacks left after
fn windup_ticks(stacks: u3) !struct { ticks: u32, left: u3 } {
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    for (0..stacks) |_| game.statuses.add(carrier, .hamstrung, 1, 2);
    const home = game_overworld.built.mob_homes[0];
    game.player.place(fixed.from_floats(.{ home[0] + 24, home[1] - 14 }));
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
        @as(f32, @floatFromInt(plain.ticks * Status.limp_stretch)),
        @as(f32, @floatFromInt(limping.ticks)),
        1,
    );
    try t.expectEqual(1, limping.left);
}

// one heavy at a foe of `kind`, `away` px ahead: the haul it goes on into, null: a plain stab
fn hauls_at(game: *Game, kind: entity_mob.Kind, away: i32, blade: u2) ?combat.Move {
    dreck_at(game, away);
    test_util.become(game, 0, kind);
    test_util.still(game, 0);
    game.mobs.hp[0] = 9000;
    game.skilltree.set_blade_level(.dreck, blade);
    game.step(.empty);
    game.step(test_util.press(.heavy));
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.mode != .attack) return null;
        if (fight_weapon_dreck.hauls(game.player.move) != null) return game.player.move;
    }
    return null;
}

test "dreck: whoever the heavy turns to it reaches, and hauls at him; nobody near: a plain stab" {
    for ([_]entity_mob.Kind{ .crab, .ogre }) |kind| for (1..4) |blade| {
        errdefer std.debug.print("{t} level {d}\n", .{ kind, blade });
        var farthest: i32 = 0;
        for (20..56) |away| {
            var game = Game.init_plain();
            const big = kind == .ogre;
            const own: combat.Move = if (big) .arm_heavy2 else .arm_heavy1;
            const went_on = hauls_at(&game, kind, @intCast(away), @intCast(blade));
            errdefer std.debug.print("{d} px off\n", .{away});
            const turned = game.runs.dreck.gutting.sought != null;
            try t.expectEqual(if (turned) own else null, went_on);
            if (turned) farthest = @intCast(away);
        }
        try t.expect(farthest >= 34);
        var game = Game.init_plain();
        try t.expectEqual(null, hauls_at(&game, kind, 70, @intCast(blade)));
        try t.expect(game.runs.dreck.gutting.clean());
    };
}

test "dreck: looking away he turns to the nearest before the stab" {
    var game = Game.init_plain();
    dreck_at(&game, 20);
    game.player.dir = .left;
    game.step(.empty);
    game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expectEqual(.right, game.player.dir);
}

fn plays(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

test "dreck: the haul tears once, the rope comes to lie and goes, a small one is dragged along" {
    for (1..4) |blade| for ([_]entity_mob.Kind{ .crab, .ogre }) |kind| {
        errdefer std.debug.print("{t} level {d}\n", .{ kind, blade });
        var game = Game.init_plain();
        _ = hauls_at(&game, kind, 20, @intCast(blade)) orelse return error.NoHaul;
        const before = game.mobs.hp[0];
        const from = game.mobs.middle(0);
        const gutting = &game.runs.dreck.gutting;
        try t.expect(!gutting.clean());
        try t.expectEqual(.right, game.player.dir);
        const film = wield.hauling(&game.player).?;
        plays(&game, film.turns * 2 + 2);
        try t.expectEqual(.left, game.player.dir);
        try t.expectEqual(before, game.mobs.hp[0]);
        plays(&game, (film.gives - film.turns) * 2);
        const torn = before - game.mobs.hp[0];
        try t.expect(torn >= 10);
        if (kind == .crab) {
            try t.expect(game.mobs.middle(0)[0] < from[0]);
        }
        plays(&game, 140);
        try t.expectEqual(before - torn, game.mobs.hp[0]);
        try t.expect(game.player.mode != .attack);
        try t.expect(gutting.clean());
    };
}

test "dreck: at level 3 the torn end comes down on the next one, on that side alone" {
    for (1..4) |blade| {
        errdefer std.debug.print("level {d}\n", .{blade});
        var game = Game.init_plain();
        _ = hauls_at(&game, .crab, 20, @intCast(blade)) orelse return error.NoHaul;
        game.mobs.n = 2;
        test_util.become(&game, 1, .skeleton);
        const film = wield.hauling(&game.player).?;
        plays(&game, film.gives * 2);
        const feet = game.player.feet_middle();
        game.mobs.pos[1] = game.mobs.pos[0];
        game.mobs.pos[1] += feet - fixed.from_px(.{ 40, 0 }) - game.mobs.feet(1);
        game.mobs.hp[1] = 9000;
        test_util.still(&game, 1);
        game.mobs.n = 3;
        test_util.become(&game, 2, .skeleton);
        game.mobs.pos[2] = game.mobs.pos[1];
        game.mobs.hp[2] = 9000;
        test_util.still(&game, 2);
        const heard = test_util.heard_over(&game, .empty, 60);
        try t.expectEqual(blade == 3, game.mobs.hp[1] < 9000);
        try t.expectEqual(blade == 3, game.mobs.hp[2] < 9000);
        // on two it cracks once
        try t.expectEqual(@intFromBool(blade == 3), heard.get(.dreck_wire_cracks_3));
    }
}

test "dreck: struck, rolled out, swapped or the foe dead in the middle: no rope and no grip stays" {
    const Ends = enum { struck, rolled, swapped, dead };
    for (std.enums.values(Ends)) |how| for ([_]entity_mob.Kind{ .crab, .ogre }) |kind| {
        errdefer std.debug.print("{t} {t}\n", .{ how, kind });
        var game = Game.init_plain();
        _ = hauls_at(&game, kind, 20, 2) orelse return error.NoHaul;
        plays(&game, 22);
        switch (how) {
            .struck => game.player.set_mode(.idle),
            .rolled => game.step(test_util.press(.roll)),
            .swapped => {
                game.player.set_mode(.idle);
                game.player.weapon = .moon;
            },
            .dead => game.mobs.fall(0),
        }
        plays(&game, 4);
        try t.expect(fight_weapon_dreck.hauls(game.player.move) == null or
            game.player.mode != .attack);
        try t.expect(!game.runs.dreck.gutting.holds(0) and !game.runs.dreck.gutting.holds(1));
        plays(&game, 120);
        try t.expect(game.runs.dreck.gutting.clean());
        if (how != .dead) try t.expect(!game.mobs.reeling(0));
    };
}

test "dreck: the foe dead in the tick it would tear: nothing is torn out of it" {
    for ([_]entity_mob.Kind{ .crab, .ogre }) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        var game = Game.init_plain();
        _ = hauls_at(&game, kind, 20, 2) orelse return error.NoHaul;
        const gives = wield.hauling(&game.player).?.gives * BladeBeat.film_ticks;
        while (game.player.mode_ticks + 1 < gives) game.step(.{});
        game.mobs.fall(0);
        game.step(.{});
        try t.expect(wield.hauling(&game.player) == null);
        try t.expect(!game.runs.dreck.gutting.holds(0) and !game.runs.dreck.gutting.holds(1));
    }
}

// every sound of a haul at a foe of `kind`, the ticks it was first heard in
const Haul = struct {
    first: std.enums.EnumMap(recipe.Id, u16) = .{},
    times: std.enums.EnumArray(recipe.Id, u8) = .initFill(0),
    gives: u16,

    fn of(kind: entity_mob.Kind, blade: u2) !Haul {
        var game = Game.init_plain();
        _ = hauls_at(&game, kind, 20, blade) orelse return error.NoHaul;
        const film = wield.hauling(&game.player).?;
        var out: Haul = .{ .gives = film.gives * BladeBeat.film_ticks };
        for (0..240) |tick| {
            var played = game.sounds.iterator();
            while (played.next()) |sound| {
                if (out.times.get(sound.sound) == 0) out.first.put(sound.sound, @intCast(tick));
                out.times.getPtr(sound.sound).* += 1;
            }
            game.step(.empty);
        }
        return out;
    }
};

test "dreck: a haul is heard in its order, each word once, the tear as it gives, in its matter" {
    @setEvalBranchQuota(10_000);
    const words = [_][]const u8{ "slips", "turns", "heaves2", "gives", "slaps" };
    inline for (.{ .ogre, .mecha }, .{ "gut", "wire" }, .{ "wire", "gut" }) |kind, own, not| {
        inline for (1..4) |blade| {
            errdefer std.debug.print("{t} level {d}\n", .{ kind, blade });
            const heard = try Haul.of(kind, blade);
            const digit = std.fmt.comptimePrint("_{d}", .{blade});
            var last: u16 = 0;
            inline for (words) |word| {
                const id = @field(recipe.Id, "dreck_" ++ own ++ "_" ++ word ++ digit);
                try t.expectEqual(1, heard.times.get(id));
                try t.expect(heard.first.get(id).? >= last);
                last = heard.first.get(id).?;
                const other = @field(recipe.Id, "dreck_" ++ not ++ "_" ++ word ++ digit);
                try t.expectEqual(0, heard.times.get(other));
            }
            const gives = @field(recipe.Id, "dreck_" ++ own ++ "_gives" ++ digit);
            try t.expectApproxEqAbs(
                @as(f32, @floatFromInt(heard.gives)),
                @as(f32, @floatFromInt(heard.first.get(gives).? + 4)),
                1,
            );
            const goes = if (kind == .ogre) "dreck_dries" else "dreck_fuse";
            const stirs = if (kind == .ogre) "dreck_gulp" else "dreck_sparks";
            try t.expectEqual(1, heard.times.get(@field(recipe.Id, goes ++ digit)));
            try t.expectEqual(1, heard.times.get(@field(recipe.Id, stirs ++ digit)));
        }
    }
}
