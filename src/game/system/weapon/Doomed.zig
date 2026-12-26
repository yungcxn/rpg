//! a small foe thrown by its last blow: it breaks in the air or as it lands, on tick `due`

const recipe = @import("recipe");
const combat = @import("../../fight/combat.zig");
const fight_hit = @import("../fight/hit.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
const foe = @import("foe.zig");

const Doomed = @This();

/// one more than these in the air breaks as it is struck
const most = 8;
const sparks = 8;

pub const List = [most]Doomed;

live: bool = false,
mob: u8 = 0,
due: u32 = 0,
harm: u16 = 0,

/// its slot in `list`, null: none is free
pub fn room(list: *List, mob: u8) ?*Doomed {
    var free: ?*Doomed = null;
    for (list) |*one| {
        if (one.live and one.mob == mob) return one;
        if (!one.live) free = one;
    }
    return free;
}

pub const Blow = struct {
    weight: combat.Weight = .flown,
    harm: u16,
    poise: u8,
    from: @Vector(2, i32),
    sound: ?recipe.Id,
    /// a small one it fells flies first and breaks after so many ticks
    breaks: ?u16 = null,
};

/// foe i struck by `blow` and thrown as `how` says, half its harm for what it meets; false: it
/// did not go in or there is nothing left to throw
pub fn throws(
    list: *List,
    tosses: *Tosses,
    context: Context,
    i: usize,
    blow: Blow,
    how: Tosses.Fling,
) bool {
    const scene = context.scene;
    const mob: u8 = @intCast(i);
    const fells = blow.breaks != null and foe.light(scene.mobs, i) and scene.mobs.shield[i].hot();
    const doom = if (fells) room(list, mob) else null;
    const harm = if (doom == null) blow.harm else 0;
    const sound = blow.sound;
    const went_in =
        fight_hit.goes_in(scene, i, blow.weight, harm, blow.poise, blow.from, sound);
    scene.player.landed = true;
    if (!went_in or !scene.mobs.alive(i)) return false;
    var thrown = how;
    thrown.harm = blow.harm / 2;
    tosses.fling(context, mob, thrown);
    if (doom) |one| one.* = .{
        .live = true,
        .mob = mob,
        .due = scene.tick + blow.breaks.?,
        .harm = blow.harm,
    };
    return true;
}

pub fn step(list: *List, scene: Scene) void {
    for (list) |*one| {
        if (!one.live or scene.tick < one.due) continue;
        one.live = false;
        // back at its home, whole, it is another one
        if (!scene.mobs.shield[one.mob].hot()) continue;
        fight_hit.mob_blow(scene, one.mob, one.harm, scene.mobs.middle(one.mob), sparks);
    }
}

pub fn clear(list: *List) void {
    for (list) |*one| one.live = false;
}

pub fn any(list: *const List) bool {
    for (list) |*one| if (one.live) return true;
    return false;
}

test "doomed: a slot each while there is room; who went home whole meanwhile is spared" {
    const t = @import("std").testing;
    const Game = @import("../../Game.zig");
    var list: List = @splat(.{});
    for (0..most + 1) |i| {
        const slot = room(&list, @intCast(i));
        try t.expectEqual(i < most, slot != null);
        if (slot) |one| one.* = .{ .live = true, .mob = @intCast(i), .harm = 10 };
    }
    try t.expectEqual(3, room(&list, 3).?.mob);
    var game = Game.init();
    game.mobs.shield[0].heat();
    const hp = game.mobs.hp[1];
    step(&list, game.make_scene());
    try t.expect(!game.mobs.alive(0) and !any(&list));
    try t.expectEqual(hp, game.mobs.hp[1]);
}
