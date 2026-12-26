//! the hag in play: whether the player's eyes are on her, her candle, the stone off her, her end

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_hag = @import("../../../entity/mob/hag.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

// by how often she was seen with her claw up: less cloth, more nail
const flickers = [_][2]recipe.Id{
    .{ .hag_flicker_1, .hag_flicker_1_b }, .{ .hag_flicker_2, .hag_flicker_2_b },
    .{ .hag_flicker_3, .hag_flicker_3_b }, .{ .hag_flicker_4, .hag_flicker_4_b },
};
const breaths = [_]recipe.Id{ .hag_breath_1, .hag_breath_2, .hag_breath_3 };
const raises = [_]recipe.Id{ .hag_raise_1, .hag_raise_2, .hag_raise_3 };
const stones = [_]recipe.Id{ .hag_stone_1, .hag_stone_2, .hag_stone_3, .hag_stone_4 };
const sheds = [_]recipe.Id{ .hag_sheds_1, .hag_sheds_2, .hag_sheds_3, .hag_sheds_4 };
const swipes = [_]recipe.Id{ .hag_swipe, .hag_swipe_b };
const claws = [_]recipe.Id{ .hag_claws, .hag_claws_b };

// so near he feels the stone, wherever he looks
const touch = fixed.sub(16);

/// the quarter he faces, a little wider: on the line between two both see her
pub fn sees(dir: SheetStrip.Dir, off: @Vector(2, i32)) bool {
    const way = dir.way();
    const along: i64 = @reduce(.Add, way * off);
    const across: i64 = @reduce(.Add, @Vector(2, i32){ -way[1], way[0] } * off);
    return along > 0 and 10 * along > 9 * @abs(across);
}

/// before her turn: his drawn facing is where he looks, whatever he does and as whatever form
pub fn after(scene: Scene, i: usize, point: @Vector(2, i32)) @Vector(2, i32) {
    const mobs = scene.mobs;
    const was = entity_mob_hag.stone(mobs, i);
    const off = mobs.feet(i) - scene.player.feet_middle();
    const seen = sees(scene.player.dir, off) or fixed.within(off, .{ 0, 0 }, touch);
    entity_mob_hag.looked_at(mobs, i, seen);
    const now = entity_mob_hag.stone(mobs, i);
    const at = mobs.feet(i) + fixed.from_px(.{ 0, 1 });
    const cracks = mobs.shield[i].cracks;
    if (was == 0 and now > 0) {
        // the look that cracks her still meets her as she was
        const before = cracks - @intFromBool(mobs.shield[i].fresh(.cracked));
        const caught = entity_mob_hag.brittle(mobs, i);
        mob_voice.say(scene, i, if (caught) .hag_caught else stones[before]);
    }
    if (was < entity_mob_hag.whole_stone and now == entity_mob_hag.whole_stone) {
        scene.parts.burst(.stone, at, 14, 9, 1.4, 1.1);
    }
    if (was == entity_mob_hag.whole_stone and now < was) {
        scene.parts.burst(.stone, at, 18, 14, 1.7, 1.4);
        mob_voice.say(scene, i, sheds[cracks]);
    }
    return point;
}

const flame_high = 24;

/// after her turn: the candle goes out, burns again nearer, the claw goes up and comes down
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    if (event == .alert) mob_voice.say(scene, i, .hag_notice);
    moves(scene, i, event);
    if (entity_mob_hag.stone(mobs, i) > 0) {
        if (entity_mob_hag.brittle(mobs, i) and mobs.timer[i] > 0)
            scene.parts.burst(.clod, feet, 1, 1, 1.4, 1.1);
        return;
    }
    const arrives = event == .windup or
        (entity_mob_hag.does(mobs, i, .creeps) and mobs.timer[i] == 1);
    if (arrives) {
        scene.parts.burst(.dust, feet, 1, 4, 0.9, 0.2);
        scene.parts.burst(.ember_mote, feet, flame_high, 5, 0.6, 1);
    }
    if (entity_mob_hag.does(mobs, i, .creeps) and mobs.timer[i] == entity_mob_hag.creep_ticks) {
        scene.parts.burst(.huff, feet, flame_high, 3, 0.4, 0.8);
        mob_voice.say(scene, i, flickers[mobs.shield[i].cracks][scene.tick % 2]);
    }
}

// what she does as nobody looks is held: his eyes cut it in the middle
fn moves(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const cracks = mobs.shield[i].cracks;
    const leaps = mobs.pick[i] == entity_mob_hag.leap_pick;
    const state = mobs.state[i];
    if (state == .windup and leaps) mob_voice.hold(scene, i, .hag_gathers, .once);
    if (state == .windup and !leaps) {
        const up = entity_mob_hag.claw_up(mobs, i);
        const before_hot = @min(cracks, raises.len - 1);
        mob_voice.hold(scene, i, (if (up) &raises else &breaths)[before_hot], .once);
    }
    if (state == .lunge and leaps) mob_voice.hold(scene, i, .hag_leap, .once);
    // she came down where nobody was
    if (state == .recover and leaps and mobs.timer[i] == entity_mob_hag.leap.recover)
        mob_voice.say(scene, i, .hag_lands);
    if (event == .lunge and !leaps) mob_voice.say_one(scene, i, &swipes);
}

/// her claw met him
pub fn clawed(scene: Scene, i: usize) void {
    entity_mob_hag.landed(scene.mobs, i);
    scene.parts.burst(.blood, scene.player.feet_middle(), 12, 13, 2.4, 1.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say_one(scene, i, &claws);
}

pub const shard_flight = 22;
pub const veil_flight = 72;
pub const stub_flight = 16;
const Piece = struct { x: i32, way: @Vector(2, i32) };
const pieces = [_]Piece{
    .{ .x = -6, .way = .{ fixed.sub(-0.7), fixed.sub(0.35) } },
    .{ .x = 6, .way = .{ fixed.sub(0.9), fixed.sub(0.3) } },
    .{ .x = 1, .way = .{ fixed.sub(0.1), fixed.sub(0.7) } },
    .{ .x = 9, .way = .{ fixed.sub(1.5), fixed.sub(-0.1) } },
    .{ .x = -9, .way = .{ fixed.sub(-1.5), fixed.sub(0.05) } },
    .{ .x = -3, .way = .{ fixed.sub(-0.5), fixed.sub(-0.5) } },
    .{ .x = 5, .way = .{ fixed.sub(0.6), fixed.sub(-0.45) } },
    .{ .x = 8, .way = .{ fixed.sub(1.1), fixed.sub(0.75) } },
    .{ .x = -8, .way = .{ fixed.sub(-1.1), fixed.sub(0.6) } },
};
const drift = fixed.sub(0.14);
const stub_step = fixed.sub(0.9);

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] != entity_mob_hag.row.death - 1) return;
    const feet = mobs.feet(i);
    const back: i32 = if (mobs.face[i][0] < 0) 1 else -1;
    for (pieces, 0..) |piece, which| scene.loose.add(.{
        .kind = .shard,
        .at = feet + fixed.from_px(.{ piece.x, 0 }),
        .step = piece.way,
        .by = i,
        .look = @intCast(which),
    });
    scene.loose.add(.{ .kind = .veil, .at = feet, .step = .{ back * drift, 0 }, .by = i });
    scene.loose.add(.{
        .kind = .stub,
        .at = feet,
        .step = .{ -back * stub_step, @divTrunc(stub_step, 2) },
        .by = i,
    });
    scene.parts.burst(.stone, feet, 14, 30, 2.7, 1.9);
    scene.juice.hit_stop = 2 * fight_hit.hit_stop_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
}

/// a tick of one of her things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Hag, lives: bool) bool {
    const things = scene.loose;
    const flight: u16 = switch (kind) {
        .shard => shard_flight,
        .veil => veil_flight,
        .stub => stub_flight,
    };
    if (things.age[k] == flight) {
        things.step[k] = .{ 0, 0 };
        switch (kind) {
            .shard => scene.parts.burst(.dust, things.at[k], 1, 2, 0.7, 0.2),
            .veil, .stub => {},
        }
    }
    if (kind == .stub and !lives) scene.parts.burst(.huff, things.at[k], 5, 4, 0.4, 0.6);
    return lives;
}
