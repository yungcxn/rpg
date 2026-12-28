//! the mobs' logic walked whole: every kind, scene and air, the bar, the tripod's legs

const std = @import("std");
const sim = @import("sim");
const Band = @import("engine:tile/Band.zig");
const fixed = @import("engine:fixed.zig");
const walk = @import("../walk.zig");
const frontier = @import("frontier.zig");

// whole px (Mobs.init); the walk's places and bands in subpixels (engine/fixed.zig)
const Shield = std.meta.Child(@FieldType(sim.Mobs, "shield"));
const mob_home = [2]i32{ 40 * 16, 30 * 16 };
const MobEvent = enum { none, hit, parried, landed, thrown, knocked };
const mob_busy_max = 620;
const mob_states = std.EnumArray(sim.entity_mob.Kind, usize).init(.{
    .grazer = 1273,
    .crab = 6177,
    .collie = 4711,
    .banger = 10573,
    .tripod = 168787,
    .kite = 6240,
    .pigeonhole = 2113,
    .ogre = 23671,
    .cobra = 8813,
    .suit = 32686,
    .demon = 39100,
    .berserker = 13537,
    .butcher = 9927,
    .sackman = 21723,
    .lumberjack = 12521,
    .headless = 35876,
    .imp = 19573,
    .hellhound = 33753,
    .gunslinger = 39373,
    .wolves = 10965,
    .vultures = 2680,
    .beekeeper = 74883,
    .skeleton = 29174,
    .hag = 17064,
    .cursed = 28403,
    .mecha = 25090,
    .cowboy = 15878,
    .gargoyle = 30441,
});
const grazer_exact_states = 131551;
const hitter = fixed.sub(30);

// the air the bodies stand in (Clouds.zig): smoke halves the spot range, a nose in the player's
// scent tracks them; chaff only moves a lock's beam point, which the key drops, so it is no class
const Air = enum { clear, smoked, tracked };

const Scene = struct {
    air: Air = .clear,
    place: enum { inside, edge, out, broken } = .inside,
    walled: bool = false,
    touching: bool = false,
    stray: enum { none, far, near } = .none,
    // its shield is one crack short of hot, and this is the crack
    low: bool = false,
    // what it stands in: a pool that has not had her, his own cloud
    stands_in: enum { turf, pool, cloud } = .turf,
    // what the play puts in the way of his move under way (system/fight/mob/), its rules are his
    in_way: InWay = .nothing,
};
const InWay = enum {
    nothing,
    player,
    solid,
    tree,
    stump,
    noise,
    head,
    // the imps': one to toss it to, no fire left, a coal on its way, his own cut back
    mate,
    dark,
    coal,
    sent,
    bat,
    // the gunslinger's: a shot of his own came home
    home,
    // the hellhound's: a neck's clock ran out
    clock,
    // the scarred wolf's: a call, his time for one is there, one of his own flies into him; what
    // the others do is his too: the leap he called for, thrown off him, without him
    call,
    rested,
    crash,
    called,
    thrown,
    alone,
    // the vultures': his turn to come, one who does not stir under him, one to eat, one who stirs
    tears,
    lies,
    eats,
    stirs,
    // the beekeeper's: his swarm led far from him (home: it is back)
    lured,
    // the skeleton's: a foot on one of his bones (home: they all are)
    trod,
    // the hag's: the player's eyes on her
    seen,
    // the cowboy's: his loop about the player, his bike over him
    looped,
    ridden,
};
const Side = enum { front, back, flank };
const walled_ground: sim.world_grid.Tiles.Solid = .full;
const edge_shift = fixed.sub(55);
const out_shift = fixed.sub(68);
const apart_px = 200;
const touch_px = 4;
const no_scenes = [_]Scene{.{}};
const grazer_scenes = [_]Scene{ .{}, .{ .place = .edge }, .{ .place = .out } };
// on the ground his club broke, or off it
const ogre_scenes = [_]Scene{ .{}, .{ .place = .broken } };
const cobra_scenes = [_]Scene{ .{}, .{ .stands_in = .pool }, .{ .low = true } };
const suit_scenes = [_]Scene{ .{}, .{ .stands_in = .cloud } };
const demon_scenes = [_]Scene{ .{}, .{ .low = true } };
const berserker_scenes = [_]Scene{ .{}, .{ .in_way = .player } };
const butcher_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .player },
    .{ .in_way = .solid },
};
const sackman_scenes = [_]Scene{
    .{},
    .{ .in_way = .player },
    .{ .in_way = .solid },
    .{ .in_way = .solid, .low = true },
};
const lumberjack_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .player },
    .{ .in_way = .solid },
    .{ .in_way = .tree },
    .{ .in_way = .tree, .low = true },
    .{ .in_way = .stump },
    .{ .in_way = .stump, .low = true },
};
// silent, heard, his head on its way or home again
const headless_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .noise },
    .{ .in_way = .head },
};
// alone: his fire on its way, a mate who can catch, no fire anywhere, a coal that hops to him, his
// own cut back at him: it goes off in his hands, or he bats it
const imp_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .mate },
    .{ .in_way = .dark },
    .{ .in_way = .coal },
    .{ .in_way = .sent },
    .{ .in_way = .sent, .low = true },
    .{ .in_way = .bat },
};
const hellhound_scenes = [_]Scene{
    .{},
    .{ .in_way = .clock },
};
const gunslinger_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .home },
    .{ .in_way = .home, .low = true },
};
const wolves_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .rested },
    .{ .in_way = .rested, .low = true },
    .{ .in_way = .call },
    .{ .in_way = .crash },
    .{ .in_way = .crash, .low = true },
    .{ .in_way = .called },
    .{ .in_way = .thrown },
    .{ .in_way = .alone },
};
const vultures_scenes = [_]Scene{
    .{},
    .{ .in_way = .tears },
    .{ .in_way = .lies },
    .{ .in_way = .lies, .low = true },
    .{ .in_way = .eats },
    .{ .in_way = .stirs },
};
const hag_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .seen },
    .{ .in_way = .seen, .low = true },
};
const beekeeper_scenes = [_]Scene{
    .{},
    .{ .low = true },
    .{ .in_way = .home },
    .{ .in_way = .lured },
    .{ .in_way = .lured, .low = true },
};
const skeleton_scenes = [_]Scene{
    .{},
    .{ .in_way = .home },
    .{ .in_way = .trod },
};
const cursed_scenes = [_]Scene{ .{}, .{ .low = true } };
const mecha_scenes = [_]Scene{ .{}, .{ .low = true } };
// near him, an empty one of his broken, his way home cut off, one far off, none about at all
const gargoyle_scenes = [_]Scene{
    .{},
    .{ .in_way = .seen },
    .{ .in_way = .lies },
    .{ .in_way = .lies, .low = true },
    .{ .in_way = .crash },
    .{ .in_way = .called },
    .{ .in_way = .alone },
};
const cowboy_scenes = [_]Scene{
    .{},
    .{ .in_way = .looped },
    .{ .in_way = .looped, .low = true },
    .{ .in_way = .ridden, .low = true },
};
const crab_scenes = blk: {
    var out: [8]Scene = undefined;
    for (&out, 0..) |*e, i| {
        e.* = .{ .walled = i & 1 != 0, .touching = i & 2 != 0, .low = i & 4 != 0 };
    }
    break :blk out;
};
const collie_scenes = blk: {
    var out: [6]Scene = undefined;
    for (&out, 0..) |*e, i| {
        e.* = .{ .stray = @fromBackingInt(@intCast(i % 3)), .low = i / 3 == 1 };
    }
    break :blk out;
};

fn scenes_of(k: sim.entity_mob.Kind) []const Scene {
    return switch (k) {
        .grazer => comptime aired(&grazer_scenes, .grazer),
        .crab => comptime aired(&crab_scenes, .crab),
        .collie => comptime aired(&collie_scenes, .collie),
        .ogre => comptime aired(&ogre_scenes, .ogre),
        .cobra => comptime aired(&cobra_scenes, .cobra),
        .suit => comptime aired(&suit_scenes, .suit),
        .demon => comptime aired(&demon_scenes, .demon),
        .berserker => comptime aired(&berserker_scenes, .berserker),
        .butcher => comptime aired(&butcher_scenes, .butcher),
        .sackman => comptime aired(&sackman_scenes, .sackman),
        .lumberjack => comptime aired(&lumberjack_scenes, .lumberjack),
        .headless => comptime aired(&headless_scenes, .headless),
        .imp => comptime aired(&imp_scenes, .imp),
        .hellhound => comptime aired(&hellhound_scenes, .hellhound),
        .gunslinger => comptime aired(&gunslinger_scenes, .gunslinger),
        .wolves => comptime aired(&wolves_scenes, .wolves),
        .vultures => comptime aired(&vultures_scenes, .vultures),
        .beekeeper => comptime aired(&beekeeper_scenes, .beekeeper),
        .skeleton => comptime aired(&skeleton_scenes, .skeleton),
        .hag => comptime aired(&hag_scenes, .hag),
        .cursed => comptime aired(&cursed_scenes, .cursed),
        .mecha => comptime aired(&mecha_scenes, .mecha),
        .cowboy => comptime aired(&cowboy_scenes, .cowboy),
        .gargoyle => comptime aired(&gargoyle_scenes, .gargoyle),
        inline .banger,
        .tripod,
        .kite,
        .pigeonhole,
        => |kind| comptime aired(&no_scenes, kind),
    };
}

// every scene in each air the kind can tell apart: smoke for all, scent only for a nose
fn aired(comptime base: []const Scene, comptime k: sim.entity_mob.Kind) []const Scene {
    const nose = sim.mob_kind.table.get(k).senses.nose;
    const airs: []const Air = if (nose) &.{ .clear, .smoked, .tracked } else &.{ .clear, .smoked };
    var out: [base.len * airs.len]Scene = undefined;
    for (airs, 0..) |air, j| for (base, 0..) |s, i| {
        out[j * base.len + i] = s;
        out[j * base.len + i].air = air;
    };
    const all = out;
    return &all;
}

fn air_of(air: Air) sim.Clouds.Air {
    return switch (air) {
        .clear => .{},
        .smoked => .{ .smoked = true },
        .tracked => .{ .tracked = true },
    };
}

// the spot range in the scene's air, and whether a nose there tracks the player
fn seen_within(kind_row: *const sim.mob_kind.KindRow, air: Air) i32 {
    const spot = kind_row.senses.spot;
    return if (air == .smoked) @divTrunc(spot, 2) else spot;
}

fn tracks(kind_row: *const sim.mob_kind.KindRow, air: Air) bool {
    return air == .tracked and kind_row.senses.nose;
}

fn start_of(k: sim.entity_mob.Kind) sim.Mobs {
    const partner = [2]i32{ mob_home[0] + apart_px, mob_home[1] };
    const herded = [2]i32{ mob_home[0] + 40, mob_home[1] };
    return switch (k) {
        .crab => sim.Mobs.init(&.{ mob_home, partner }, &.{ .crab, .grazer }),
        .collie => sim.Mobs.init(&.{ mob_home, herded }, &.{ .collie, .grazer }),
        .grazer, .banger, .tripod, .kite, .pigeonhole => sim.Mobs.init(&.{mob_home}, &.{k}),
        .ogre, .cobra, .suit, .demon => sim.Mobs.init(&.{mob_home}, &.{k}),
        .berserker, .butcher, .sackman, .lumberjack => sim.Mobs.init(&.{mob_home}, &.{k}),
        .headless, .hellhound, .gunslinger => sim.Mobs.init(&.{mob_home}, &.{k}),
        .wolves, .vultures, .beekeeper, .skeleton, .hag => sim.Mobs.init(&.{mob_home}, &.{k}),
        .cursed => sim.Mobs.init(&.{mob_home}, &.{k}),
        .mecha => sim.Mobs.init(&.{mob_home}, &.{k}),
        .cowboy, .gargoyle => sim.Mobs.init(&.{mob_home}, &.{k}),
        .imp => sim.Mobs.init(&.{ mob_home, herded }, &.{ .imp, .imp }),
    };
}

// the walked mob and its partner
const slots_walked = 2;

// copies those two alone: whole, the 48 were most of the walk's time; `untouched` holds that no
// step changes another one
fn take(comptime T: type, to: *T, from: *const T) void {
    inline for (comptime std.meta.fieldNames(T)) |name| {
        const F = @FieldType(T, name);
        const into = &@field(to, name);
        const own = &@field(from, name);
        if (comptime by_mob(F)) {
            into[0..slots_walked].* = own[0..slots_walked].*;
        } else if (comptime is_parts(F)) take(F, into, own) else into.* = own.*;
    }
}

fn untouched(comptime T: type, now: *const T, was: *const T) bool {
    inline for (comptime std.meta.fieldNames(T)) |name| {
        const F = @FieldType(T, name);
        const into = &@field(now, name);
        const own = &@field(was, name);
        if (comptime by_mob(F)) {
            for (into[slots_walked..], own[slots_walked..]) |a, b|
                if (!std.meta.eql(a, b)) return false;
        } else if (comptime is_parts(F)) if (!untouched(F, into, own)) return false;
    }
    return true;
}

fn by_mob(comptime F: type) bool {
    return @typeInfo(F) == .array and @typeInfo(F).array.len == sim.entity_mob.max;
}

fn is_parts(comptime F: type) bool {
    return @typeInfo(F) == .@"struct" and @typeInfo(F).@"struct".layout == .auto;
}

const view = [2]i32{ 420, 240 };
const sleep = (view[0] / 2 + sim.entity_mob.band_padding_px) * fixed.one;

const Bands = struct {
    all: [8]i32 = undefined,
    n: usize = 0,
    away: i32,
    far: i32,
};

fn bands(kind_row: *const sim.mob_kind.KindRow) Bands {
    const senses = kind_row.senses;
    const reset = sleep;
    var b: Bands = .{ .away = @divTrunc(senses.give_up + reset, 2), .far = reset * 2 };
    var near: i32 = 0;
    for (kind_row.attacks) |attack| {
        // told apart by the mob's own count, picked as near
        if (attack.reach - near < fixed.one) continue;
        b.all[b.n] = @divTrunc(near + attack.reach, 2);
        b.n += 1;
        near = attack.reach;
    }
    const half_spot = @divTrunc(senses.spot, 2);
    if (half_spot > near) {
        b.all[b.n] = @divTrunc(near + half_spot, 2);
        b.n += 1;
    }
    const near_spot = @divTrunc(near + senses.spot, 2);
    const spot_give_up = @divTrunc(senses.spot + senses.give_up, 2);
    const edges = [_]i32{ near_spot, spot_give_up, b.away, b.far };
    for (edges) |distance| {
        b.all[b.n] = distance;
        b.n += 1;
    }
    return b;
}

// columns marked "not proven" are merged across states that differ in them: a known gap of the
// walk (open.json mob-walk-columns), not a proof; of `own` a kite's turn (kite.zig tests it) and
// the places an ogre or a butcher keeps are merged too
comptime {
    walk.covers(sim.Mobs, &.{
        "kind",  "state",  "timer", "hp", "poise", "poise_rest", "pick", "tripods", "blasters",
        "reels", "shield", "own",
    }, .{
        .n = "one mob walked, its partner reset each tick (start_of, mob_tick)",
        .home = "fixed by start_of",
        .pos = "reset to the scene's place each tick (mob_tick)",
        .awake_band = "set from the view each tick (mob_tick)",
        .air = "set by the scene each tick (mob_tick)",
        .target_air = "set clear each tick (mob_tick)",
        .quiet = "never set: not proven for the night's quiet",
        .herd = "the partner's reset each tick (mob_tick); not proven for the leader's calls",
        .aim = "not proven: the lunge's way and a knock's push",
        .face = "not proven: the facing a blow's side reads",
        .bend = "not proven: the collie drive's curve",
        .jolted = "only the view reads it",
        .whitened = "only the view reads it",
        .flood = "not proven: no tide here; system/world/test_tide holds it",
        .walked = "not proven: a tripod's step this tick",
        .bump = "not proven: the mob a roll last bumped",
        .held = "not proven: a grab's hold (no grab here); test_dreck and test_shears hold it",
        .in_hand = "only the cyborg's rockets read it, emptied each tick",
        .target_drift = "not proven: the target's drift between bands",
        .target_was = "not proven: the target's last place",
    });
}

const MobKey = struct {
    kind: sim.entity_mob.Kind,
    state: sim.entity_mob.State,
    timer: u16,
    hp: u16,
    // cold or hot, the only two the step tells apart; the cracks between: Shield.zig
    hot: bool,
    poise: u8,
    rest: u8,
    pick: u8,
    count: u8,
    lost: u8,
    legs: u8,
    leg_running: bool,
    spun: bool,
    reel: std.meta.Child(@FieldType(sim.Mobs, "reels")),
    phase: u8,
    own_count: i8,
    resting: bool,
    clock: u16,
};

fn mob_key(mobs: *const sim.Mobs) MobKey {
    const state = mobs.state[0];
    const attacking = state == .windup or state == .lunge or state == .gap or state == .again;
    return .{
        .kind = mobs.kind[0],
        .state = state,
        .timer = mobs.timer[0],
        .hp = mobs.hp[0],
        .hot = mobs.shield[0].hot(),
        .poise = mobs.poise[0],
        .rest = mobs.poise_rest[0],
        // what he stops for: to ride you down, or the rope
        .pick = if (attacking or mobs.kind[0] == .cowboy) mobs.pick[0] else 0,
        .count = mobs.tripods.of(0).count,
        .lost = mobs.tripods.of(0).lost,
        .legs = mobs.tripods.of(0).legs,
        .leg_running = mobs.tripods.of(0).leg_clock > 0,
        .spun = mobs.row(0).blast != null and mobs.blasters.spun[mobs.blasters.slot[0]],
        .reel = mobs.reels[0],
        .phase = mobs.own.of(0).phase,
        .own_count = own_count_of(mobs),
        .resting = mobs.own.of(0).rest > 0,
        .clock = clock_of(mobs),
    };
}

// how long his rope is changes nothing here
fn clock_of(mobs: *const sim.Mobs) u16 {
    const his = mobs.kind[0] == .cowboy and cowboy.phase_of(mobs, 0) != .rides;
    return if (his) 0 else mobs.own.of(0).clock;
}

// a hound's necks are alike: the same three ends in another order are one state
fn alike(count: i8) i8 {
    var ends: [hellhound.necks]i8 = undefined;
    for (&ends, 0..) |*end, which| end.* = count >> @intCast(2 * which) & 3;
    std.mem.sort(i8, &ends, {}, std.sort.asc(i8));
    return ends[0] | ends[1] << 2 | ends[2] << 4;
}

const Blow = struct { damage: u16 = 0, poise: u8 = 0, side: Side = .front };

fn mob_target(mobs: *const sim.Mobs, band: i32) @Vector(2, i32) {
    const from_corner = mobs.middle(0) - mobs.pos[0];
    return fixed.from_px(mob_home) + from_corner + @Vector(2, i32){ band, 0 };
}

fn mob_tick(next: *sim.Mobs, at: @Vector(2, i32), scene: Scene) void {
    const at_px = fixed.px(at);
    const cam = [2]i32{ at_px[0] - view[0] / 2, at_px[1] - view[1] / 2 };
    next.awake_band = Band.of_view(cam, view, sim.entity_mob.band_padding_px);
    next.pos[0] = fixed.from_px(mob_home);
    switch (scene.place) {
        .inside => {},
        .edge => next.pos[0][0] += edge_shift,
        .out => next.pos[0][0] += out_shift,
        .broken => if (next.own.of(0).count > 0) {
            next.pos[0] += next.own.of(0).place - next.feet(0);
        },
    }
    const travels = next.state[0] == .roll or next.state[0] == .fetch;
    const cracks = switch (next.kind[0]) {
        .cobra => cobra.sheds(next, 0),
        .demon => true,
        // these crack in the step itself, one short of hot before it
        .berserker, .butcher, .sackman, .lumberjack, .headless, .imp, .hellhound => false,
        .gunslinger, .wolves, .vultures, .beekeeper, .skeleton, .hag, .cursed => false,
        .mecha => false,
        .cowboy, .gargoyle => false,
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole, .ogre, .suit => travels,
    };
    if (scene.low and cracks) next.shield[0].heat();
    if (!next.shield[0].hot()) next.shield[0].cracks = switch (next.kind[0]) {
        .berserker => @intCast(berserker.arms_off(next, 0)),
        .butcher, .sackman, .lumberjack, .headless, .imp, .gunslinger => cracks: {
            break :cracks if (scene.low) Shield.hot_at - 1 else 0;
        },
        .wolves, .vultures, .beekeeper, .hag => if (scene.low) Shield.hot_at - 1 else 0,
        // as many as his parts are dust
        .skeleton => @intCast(skeleton.dust(next, 0).count()),
        .cursed => if (scene.low) Shield.hot_at - 1 else 0,
        .mecha => if (scene.low) Shield.hot_at - 1 else 0,
        .cowboy, .gargoyle => if (scene.low) Shield.hot_at - 1 else 0,
        // as many as his necks are shut
        .hellhound => cracks: {
            var shut: u2 = 0;
            for (0..hellhound.necks) |which|
                shut += @intFromBool(hellhound.neck(next, 0, which) == .shut);
            break :cracks shut;
        },
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => next.shield[0].cracks,
        .ogre, .cobra, .suit, .demon => next.shield[0].cracks,
    };
    if (next.kind[0] == .wolves) {
        wolves.acted(next, 0, null);
        // it runs down only where the scene says so: every other tick is its first
        const rest = &next.own.at(0).rest;
        if (scene.in_way == .rested) rest.* = 0;
        if (rest.* > 0) rest.* = wolf_rest;
    }
    if (next.kind[0] == .vultures) vultures.acted(next, 0, null);
    next.air[0..slots_walked].* = @splat(air_of(scene.air));
    next.target_air = .{};
    if (next.kind[0] == .imp) {
        // a mate looks for the fire, or lies there and is none
        next.hp[1] = if (scene.in_way == .mate) next.hp[0] else 0;
        next.state[1] = if (scene.in_way == .mate) .patrol else .down;
        next.own.at(1).* = .{};
    } else if (next.n == 2) {
        const grazer = sim.mob_kind.table.get(.grazer);
        next.hp[1] = grazer.hp;
        next.poise[1] = grazer.poise;
        next.poise_rest[1] = 0;
        next.state[1] = .blind;
        next.timer[1] = 30;
        next.herd.reset(1);
        next.herd.set_stray(1, scene.stray != .none);
        if (next.kind[0] == .collie and scene.stray == .none) next.herd.release(1);
        const touch = (next.kind[0] == .crab and scene.touching) or
            (next.kind[0] == .collie and scene.stray == .near);
        next.pos[1] = fixed.from_px(if (touch)
            .{ mob_home[0] + touch_px, mob_home[1] + touch_px }
        else
            .{ mob_home[0] + apart_px, mob_home[1] });
    }
    const ground = if (scene.walled) &walled_ground else &walk.empty;
    // he goes by ear: the play hands him the spot of the last noise
    const hears = next.kind[0] == .headless;
    const felt = next.shield[0].hot() and next.state[0] != .patrol;
    const heard = scene.in_way == .noise and
        fixed.within(at, next.feet(0), headless.hears_within(next, 0));
    if (hears and next.alive(0) and (felt or heard)) headless.hear(next, 0, at);
    const to = if (hears) headless.target(next, 0) else at;
    if (next.kind[0] == .hag and !next.asleep(0))
        hag.looked_at(next, 0, scene.in_way == .seen);
    const event = next.update(0, to, 0, ground, &walk.empty);
    if (!next.asleep(0)) meets(next, event, at, scene.in_way);
    if (!next.asleep(0)) switch (scene.stands_in) {
        .turf => {},
        .pool => _ = cobra.eat(next, 0),
        .cloud => if (suit.phase_of(next, 0) == .breathes) {
            next.own.at(0).clock = suit.breath;
        },
    };
}

// what his play does after his turn with what is in his way
fn meets(
    mobs: *sim.Mobs,
    event: ?sim.entity_mob.Event,
    at: @Vector(2, i32),
    in_way: InWay,
) void {
    switch (mobs.kind[0]) {
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
        .ogre, .cobra, .suit, .demon, .cursed => {},
        .mecha => {},
        .cowboy => rope_meets(mobs, at, in_way),
        .gargoyle => statues_meet(mobs, in_way),
        .berserker => if (event == .lunge) {
            const way: i32 = if (in_way == .player) -behind_him else behind_him;
            _ = berserker.hacks(mobs, 0, mobs.feet(0) + fixed.scale(mobs.aim[0], way));
        },
        .butcher => switch (butcher.phase_of(mobs, 0)) {
            .throws => switch (in_way) {
                .nothing => {},
                .player => butcher.catches(mobs, 0, at),
                .solid => butcher.misses(mobs, 0),
                .tree, .stump, .noise, .head, .mate, .dark => unreachable,
                .coal, .sent, .bat, .clock, .home => unreachable,
                .call, .rested, .crash, .called, .thrown, .alone => unreachable,
                .tears, .lies, .eats, .stirs, .lured, .trod, .seen, .looped, .ridden => unreachable,
            },
            .hauls => if (in_way == .solid) butcher.misses(mobs, 0),
            .stalks, .returns, .rears, .reels => {},
        },
        .sackman => switch (sackman.phase_of(mobs, 0)) {
            .runs => {
                if (in_way == .solid) mobs.walked[0] = false;
                sackman.runs_after(mobs, 0, at);
            },
            .spins => switch (in_way) {
                .nothing => {},
                .player => sackman.strikes(mobs, 0),
                .solid => sackman.bites(mobs, 0, sackman.eighth_of(mobs.aim[0])),
                .tree, .stump, .noise, .head, .mate, .dark => unreachable,
                .coal, .sent, .bat, .clock, .home => unreachable,
                .call, .rested, .crash, .called, .thrown, .alone => unreachable,
                .tears, .lies, .eats, .stirs, .lured, .trod, .seen, .looped, .ridden => unreachable,
            },
            .stalks, .stuck, .reels => {},
        },
        .lumberjack => if (lumberjack.phase_of(mobs, 0) == .runs) switch (in_way) {
            .nothing => {},
            .player => lumberjack.spend(mobs, 0),
            .solid => lumberjack.stops(mobs, 0),
            .tree => lumberjack.bites(mobs, 0, 1),
            .stump => lumberjack.trips(mobs, 0),
            .noise, .head, .mate, .dark, .coal, .sent, .bat, .clock, .home => unreachable,
            .call, .rested, .crash, .called, .thrown, .alone => unreachable,
            .tears, .lies, .eats, .stirs, .lured, .trod, .seen, .looped, .ridden => unreachable,
        },
        .headless => {
            if (event == .lunge and mobs.strike(0).thrown) headless.throws(mobs, 0);
            if (in_way != .head or !headless.head_off(mobs, 0)) return;
            _ = headless.missed(mobs, 0);
            headless.catches(mobs, 0);
        },
        .imp => fire_meets(mobs, at, in_way),
        .wolves => pack_meets(mobs, at, in_way),
        .vultures => birds_meet(mobs, at, in_way),
        .beekeeper => swarm_meets(mobs, event, in_way),
        .skeleton => bones_meet(mobs, in_way),
        // his eyes come before her turn (step_mob)
        .hag => {},
        .hellhound => necks_meet(mobs, event, in_way),
        .gunslinger => if (in_way == .home and mobs.alive(0)) {
            if (gunslinger.is_open(mobs, 0))
                _ = mobs.hit(0, at, gunslinger.pair.harm, 1)
            else
                gunslinger.jams(mobs, 0, at);
        },
    }
}

// what the play does with his necks: a head leaves one, a clock runs out, the last fire ends him
fn necks_meet(mobs: *sim.Mobs, event: ?sim.entity_mob.Event, in_way: InWay) void {
    if (event == .lunge and mobs.strike(0).thrown) _ = hellhound.shoots(mobs, 0);
    if (hellhound.does(mobs, 0, .swells) and mobs.timer[0] == 0)
        _ = mobs.drain(0, std.math.maxInt(u16));
    if (in_way != .clock) return;
    if (hellhound.first(mobs, 0, .buds)) |which| hellhound.becomes(mobs, 0, which, .whole);
    if (hellhound.first(mobs, 0, .glows)) |which| hellhound.becomes(mobs, 0, which, .buds);
}

const wolf_rest = 100;

// what the play does with a wolf once it has had its turn
fn pack_meets(mobs: *sim.Mobs, at: @Vector(2, i32), in_way: InWay) void {
    if (!mobs.alive(0) or wolves.does(mobs, 0, .flees)) return;
    const prowls = wolves.does(mobs, 0, .prowls);
    switch (in_way) {
        .nothing, .rested => {},
        .call => if (wolves.may_call(mobs, 0)) wolves.calls(mobs, 0),
        .crash => if (!mobs.shield[0].hot()) wolves.struck_by_own(mobs, 0, .{ fixed.one, 0 }),
        .called => if (prowls) wolves.crouches(mobs, 0, at - mobs.feet(0)),
        .thrown => if (wolves.leaps(mobs, 0) and mobs.state[0] == .lunge)
            wolves.thrown(mobs, 0),
        .alone => wolves.flees(mobs, 0),
        .player, .solid, .tree, .stump, .noise, .head, .mate, .dark => unreachable,
        .coal, .sent, .bat, .clock, .home => unreachable,
        .tears, .lies, .eats, .stirs, .lured, .trod, .seen, .looped, .ridden => unreachable,
    }
}

// what the play does with a bird once it has had its turn
fn birds_meet(mobs: *sim.Mobs, at: @Vector(2, i32), in_way: InWay) void {
    if (!mobs.alive(0)) return;
    const waits = vultures.does(mobs, 0, .rounds);
    switch (in_way) {
        .nothing => {},
        .tears => if (waits) vultures.tears(mobs, 0, at - mobs.feet(0)),
        .lies => if (vultures.stoops(mobs, 0) and mobs.state[0] == .lunge) vultures.passes(mobs, 0),
        .eats => if (waits and mobs.shield[0].hot()) vultures.lands(mobs, 0, at),
        .stirs => if (vultures.does(mobs, 0, .walks))
            vultures.lifts(mobs, 0, .{ fixed.one, 0 })
        else if (vultures.does(mobs, 0, .lands) and mobs.aloft(0))
            vultures.calls_off(mobs, 0),
        .player, .solid, .tree, .stump, .noise, .head, .mate, .dark => unreachable,
        .coal, .sent, .bat, .clock, .home => unreachable,
        .call, .rested, .crash, .called, .thrown, .alone, .lured, .trod, .seen => unreachable,
        .looped, .ridden => unreachable,
    }
}

// what the play does with his rope and his bike: about the player, over him down in the grass
fn rope_meets(mobs: *sim.Mobs, at: @Vector(2, i32), in_way: InWay) void {
    if (!mobs.alive(0)) return;
    const phase = cowboy.phase_of(mobs, 0);
    // his rounds are long and all alike: a few ticks of them
    if (phase == .rides and mobs.state[0] == .own)
        mobs.own.at(0).clock = @max(mobs.own.of(0).clock, 256);
    const lands = phase == .flies and mobs.timer[0] == 1;
    if (in_way == .looped and lands) cowboy.lands(mobs, 0, true, 0);
    if (in_way != .ridden or !cowboy.grounded(phase)) return;
    cowboy.is_met(mobs, 0);
    _ = mobs.hit(0, at, cowboy.row.hp, 1);
}

fn own_count_of(mobs: *const sim.Mobs) i8 {
    const own = mobs.own.of(0);
    if (mobs.kind[0] == .hellhound) return alike(own.count);
    // which statue is the play's, his level tells his rake
    if (mobs.kind[0] == .gargoyle) return @intCast(own.level);
    return own.count;
}

// what the play does with his statues: he is in one, called out of it, on his way to one
fn statues_meet(mobs: *sim.Mobs, in_way: InWay) void {
    if (!mobs.alive(0)) return;
    const down = @Vector(2, i32){ 0, fixed.one };
    if (mobs.own.of(0).level == 0) {
        var level: u32 = 0;
        if (in_way == .called) level = 1;
        if (in_way == .crash) level = 2;
        gargoyle.comes_as(mobs, 0, level);
        if (in_way != .alone) gargoyle.sits(mobs, 0, 0, mobs.feet(0), down);
        return;
    }
    if (in_way == .lies and !mobs.shield[0].hot()) {
        mobs.shield[0].crack();
        gargoyle.wakes(mobs, 0);
    }
    const hot = mobs.shield[0].hot();
    if (mobs.state[0] == .own) return switch (gargoyle.phase_of(mobs, 0)) {
        .stone => if (hot) gargoyle.turns_back(mobs, 0) else if (in_way == .seen)
            gargoyle.bides(mobs, 0, 1),
        .homes, .enters => if (hot or in_way == .crash) gargoyle.turns_back(mobs, 0),
        .stalks, .wakes, .slips, .fails => {},
    };
    if (!gargoyle.wants_home(mobs, 0)) return;
    if (hot) {
        if (mobs.state[0] == .chase) gargoyle.fails(mobs, 0);
        return;
    }
    const off: @Vector(2, i32) = if (in_way == .called)
        fixed.from_px(.{ 100, 0 })
    else
        gargoyle.front_of(.{ 0, 0 }, -down);
    gargoyle.homes(mobs, 0, 0, mobs.feet(0) + off, down);
}

// what the play does with his swarm: off his hand or him, led far, home
fn swarm_meets(mobs: *sim.Mobs, event: ?sim.entity_mob.Event, in_way: InWay) void {
    if (!mobs.alive(0)) return;
    const out = beekeeper.bare(mobs, 0);
    if (!out and (event == .lunge or beekeeper.roused(mobs, 0) == 1))
        return beekeeper.leaves(mobs, 0);
    if (!out) return;
    if (in_way == .home) beekeeper.comes_home(mobs, 0);
    if (in_way == .lured) mobs.shield[0].crack();
}

// what the play does with his bones: flung as he falls, trodden one at a time, all home
fn bones_meet(mobs: *sim.Mobs, in_way: InWay) void {
    if (mobs.state[0] != .own) return;
    if (skeleton.phase_of(mobs, 0) == .felled)
        return skeleton.flung(mobs, 0, skeleton.dust(mobs, 0).complement());
    var out = skeleton.away(mobs, 0).iterator();
    while (out.next()) |part| {
        if (in_way == .home) skeleton.comes_home(mobs, 0, part);
        if (in_way == .trod) return skeleton.trodden(mobs, 0, part);
    }
}

// what the play does with the pack's fire once he has had his turn
fn fire_meets(mobs: *sim.Mobs, at: @Vector(2, i32), in_way: InWay) void {
    const waits = imp.does(mobs, 0, .waits);
    const empty = imp.stands(mobs, 0) and !imp.holds_fire(mobs, 0);
    switch (in_way) {
        .nothing, .mate => {},
        .dark => if (imp.can_catch(mobs, 0)) imp.lights(mobs, 0),
        .coal => if (waits) imp.takes(mobs, 0, 1) else if (imp.can_catch(mobs, 0)) {
            imp.waits(mobs, 0);
        },
        .sent, .bat => {
            if (!waits) {
                if (empty) imp.waits(mobs, 0);
                return;
            }
            if (mobs.shield[0].hot()) {
                imp.takes(mobs, 0, 0);
                _ = mobs.hit(0, at, imp.throw.harm, 0);
                return;
            }
            if (in_way == .bat) imp.bats(mobs, 0) else imp.bursts(mobs, 0, at);
        },
        .player, .solid, .tree, .stump, .noise, .head, .clock, .home => unreachable,
        .call, .rested, .crash, .called, .thrown, .alone => unreachable,
        .tears, .lies, .eats, .stirs, .lured, .trod, .seen, .looped, .ridden => unreachable,
    }
}

const behind_him = fixed.sub(20);
const berserker = sim.entity_mob.kind_file(.berserker);
const butcher = sim.entity_mob.kind_file(.butcher);
const sackman = sim.entity_mob.kind_file(.sackman);
const lumberjack = sim.entity_mob.kind_file(.lumberjack);
const headless = sim.entity_mob.kind_file(.headless);
const imp = sim.entity_mob.kind_file(.imp);
const hellhound = sim.entity_mob.kind_file(.hellhound);
const gunslinger = sim.entity_mob.kind_file(.gunslinger);
const wolves = sim.entity_mob.kind_file(.wolves);
const vultures = sim.entity_mob.kind_file(.vultures);
const beekeeper = sim.entity_mob.kind_file(.beekeeper);
const skeleton = sim.entity_mob.kind_file(.skeleton);
const hag = sim.entity_mob.kind_file(.hag);
const cursed = sim.entity_mob.kind_file(.cursed);
const mecha = sim.entity_mob.kind_file(.mecha);
const cowboy = sim.entity_mob.kind_file(.cowboy);
const gargoyle = sim.entity_mob.kind_file(.gargoyle);
const cobra = sim.entity_mob.kind_file(.cobra);
const suit = sim.entity_mob.kind_file(.suit);
const demon = sim.entity_mob.kind_file(.demon);

fn mob_sees(next: *sim.Mobs, at: @Vector(2, i32)) bool {
    next.pos[0] = fixed.from_px(mob_home);
    return next.sees(0, at, &walk.empty);
}

fn mob_event(
    next: *sim.Mobs,
    at: @Vector(2, i32),
    event: MobEvent,
    blow: Blow,
) sim.entity_mob.Hit {
    switch (event) {
        .none => {},
        .hit => if (next.alive(0)) {
            const middle = next.middle(0);
            const face = next.face[0];
            const way: @Vector(2, i32) = switch (blow.side) {
                .front => face,
                .back => -face,
                .flank => .{ -face[1], face[0] },
            };
            const from_side = middle + fixed.scale(way, hitter);
            return next.hit(0, from_side, blow.damage, blow.poise);
        },
        .parried => if (next.lunging(0) and next.strike(0).parry) next.parried(0, at),
        .landed => if (next.lunging(0) and !next.strike(0).thrown) next.landed(0),
        .thrown => if (next.row(0).decoy != null) {
            _ = sim.decoy.catches(
                next,
                0,
                sim.decoy.mouth(next, 0, next.row(0).decoy.?),
                at,
            );
        },
        .knocked => if (next.row(0).decoy) |decoy| if (next.state[0] == .windup) {
            _ = sim.decoy.jam(next, 0, decoy);
        },
    }
    return .none;
}

fn mob_step(next: *sim.Mobs, band: i32, ev: MobEvent, blow: Blow, ex: Scene) void {
    const at = mob_target(next, band);
    mob_tick(next, at, ex);
    _ = mob_event(next, at, ev, blow);
}

fn pin(kind_row: *const sim.mob_kind.KindRow, next: *sim.Mobs) void {
    if (next.poise_rest[0] > 0) next.poise_rest[0] = kind_row.rest;
    if (next.hp[0] > 0) next.hp[0] = kind_row.hp;
    next.shield[0] = shield_class(next.shield[0]);
    if (kind_row.winding) next.own.at(0).* = .{};
    // a rest once begun stays: what it holds back and what it lets go are both met
    if (next.own.has(0) and next.own.of(0).rest > 0) next.own.at(0).rest = walked_rest;
    if (next.own.has(0) and next.own.of(0).clock > 0) next.own.at(0).clock = suit.breath;
    if (kind_row.footing) |footing| if (next.tripods.of(0).leg_clock > 0) {
        next.tripods.at(0).leg_clock = footing.window;
    };
}

const walked_rest = 1000;

fn shield_class(shield: Shield) Shield {
    return if (shield.hot()) .{ .cracks = Shield.hot_at } else .{};
}

// under a hot shield any harm is the end, under a cold one none is
fn damage_class(kind_row: *const sim.mob_kind.KindRow, hot: bool, damage: u16) u16 {
    return if (hot and damage > 0) kind_row.hp else @min(damage, 1);
}

fn mob_fail(
    comptime what: []const u8,
    a: MobKey,
    band: i32,
    ev: MobEvent,
    b: MobKey,
) walk.Fail {
    const fmt = "mob invariant: " ++ what ++ "\n  from {any}\n  band {d} event {s}\n  to {any}\n";
    std.debug.print(fmt, .{ a, band, @tagName(ev), b });
    return error.Invariant;
}

fn longest(of: sim.entity_mob.Kind, kind_row: *const sim.mob_kind.KindRow) u16 {
    var m: u16 = @max(sim.Mobs.open_ticks, kind_row.flip, kind_row.death);
    switch (of) {
        inline else => |kind| {
            const file = sim.entity_mob.kind_file(kind);
            if (@hasDecl(file, "longest")) m = @max(m, file.longest);
        },
    }
    if (kind_row.lawn) |lawn| m = @max(m, lawn.brake, lawn.blind);
    if (kind_row.freewheel) |freewheel| m = @max(m, freewheel.ticks, freewheel.stun);
    if (kind_row.shed) |shed| m = @max(m, shed.ticks, shed.recover);
    if (kind_row.guard) |guard| m = @max(m, guard.ticks);
    if (kind_row.blast) |b| m = @max(m, b.wait + b.jitter, b.hiss, b.active, b.vent, b.turn);
    if (kind_row.beam) |b| m = @max(m, b.plant, b.active, b.cool);
    for (0..kind_row.attacks.len + @intFromBool(kind_row.guard != null)) |k| {
        const attack = kind_row.attack(@intCast(k));
        m = @max(m, attack.windup, attack.active, attack.gap, attack.again, attack.recover);
    }
    return m;
}

fn check_mob_step(
    c: *const sim.mob_kind.KindRow,
    a: MobKey,
    seen: bool,
    band: i32,
    ev: MobEvent,
    blow: Blow,
    b: MobKey,
) walk.Fail!void {
    if (b.hp > c.hp) return mob_fail("hp over max", a, band, ev, b);
    if ((b.state == .down) != (b.hp == 0))
        return mob_fail("down and hp disagree", a, band, ev, b);
    if (b.state == .down and !b.hot) return mob_fail("down under a cold shield", a, band, ev, b);
    if (b.poise == 0 or b.poise > c.poise)
        return mob_fail("poise out of its bar", a, band, ev, b);
    if ((b.poise < c.poise) != (b.rest > 0))
        return mob_fail("a chipped bar without its rest", a, band, ev, b);
    if (b.rest > c.rest) return mob_fail("a rest too long", a, band, ev, b);
    if (b.timer > longest(b.kind, c))
        return mob_fail("a timer past the longest wait", a, band, ev, b);
    if (band >= sleep) {
        const whole = b.state == .patrol and b.hp == c.hp and b.poise == c.poise;
        if (ev == .none and !whole) return mob_fail("a sleeper not at rest", a, band, ev, b);
        return;
    }
    const at = c.attack(b.pick);
    if (b.state == .windup and a.state != .windup and b.timer != at.windup)
        return mob_fail("a wind up cut short at its start", a, band, ev, b);
    // the open belly over whom he hauled in tells the butcher's gore
    const rears = b.kind == .butcher and a.state == .own and
        a.phase == @backingInt(butcher.Phase.rears);
    // each blade up waits its own ticks (check_mecha_step); a dash goes on through whom it struck
    const blade = b.kind == .mecha and a.state == .own and
        (a.phase == @backingInt(mecha.Phase.falls) or a.phase == @backingInt(mecha.Phase.answers));
    const through = b.kind == .mecha and a.phase == @backingInt(mecha.Phase.dashes) and
        a.clock > 0;
    const told = ((a.state == .windup or rears or blade) and a.timer <= 1) or through;
    if (b.state == .lunge and a.state != .lunge and !told)
        return mob_fail("a lunge without its full telegraph", a, band, ev, b);
    if (b.state == .gap and a.state != .gap and a.state != .lunge and !told)
        return mob_fail("a gap without a first snap", a, band, ev, b);
    if (b.state == .again and a.state != .again and !(a.state == .gap and a.timer <= 1))
        return mob_fail("a second snap without its whole gap", a, band, ev, b);
    const guards = b.pick >= c.attacks.len;
    if (b.state == .windup and a.state != .windup and !at.parry and guards and
        !(a.state == .guard and a.timer <= 1))
        return mob_fail("a roll only attack without its guard", a, band, ev, b);
    const struck = a.state == .lunge or a.state == .again;
    const goes_on = b.state == .lunge or b.state == .gap or b.state == .again;
    const opening = switch (b.state) {
        .recover, .open, .flipped, .stagger, .down, .patrol => true,
        .guard => ev == .hit,
        // a pool holds her in the middle of it, the fifth flame ends it, he chokes after it
        // the axe, the hook, the cleaver and the saw are held by what they met
        .own => b.kind != .ogre and b.kind != .kite,
        // his run up ends in the wind up of his spin
        .windup => b.kind == .sackman and a.pick == 1 and b.pick == 0,
        else => false,
    };
    const slept = band >= sleep;
    if (struck and !goes_on and !opening and !slept)
        return mob_fail("a lunge not followed by an opening", a, band, ev, b);
    if (b.state == .guard and a.state != .guard and (ev != .hit or a.rest == 0))
        return mob_fail("a guard without a chain", a, band, ev, b);
    if (a.state == .guard and b.state == .guard and ev == .hit and blow.side == .front and
        blow.poise < c.guard.?.holds and b.hp != a.hp)
        return mob_fail("a guard that lets a light through", a, band, ev, b);
    if (b.state == .flipped and a.state != .flipped and
        !(ev == .hit and b.poise == c.poise and b.rest == 0))
        return mob_fail("on its back without a break", a, band, ev, b);
    if (b.state == .hiss and a.state != .hiss and !(a.state == .brace and a.timer <= 1))
        return mob_fail("a hiss before its wait ran out", a, band, ev, b);
    if (b.state == .bang and a.state != .bang and !(a.state == .hiss and a.timer <= 1))
        return mob_fail("a bang without its whole hiss", a, band, ev, b);
    const off_brace = b.state == .flipped or b.state == .stagger or b.state == .down;
    if (a.state == .bang and b.state != .bang and b.state != .vent and !off_brace)
        return mob_fail("a bang not followed by its vent", a, band, ev, b);
    const turned_by_hit = ev == .hit and blow.side == .flank and turnable(c, a, band);
    if (b.state == .turn and a.state != .turn and !turned_by_hit and
        !(a.state == .vent and a.timer <= 1))
        return mob_fail("a turn without its whole vent", a, band, ev, b);
    if (c.beam) |m| try check_beam_step(m, a, seen, band, ev, b);
    if (b.kind == .ogre) try check_ogre_step(a, band, ev, b);
}

fn check_ogre_step(a: MobKey, band: i32, ev: MobEvent, b: MobKey) walk.Fail!void {
    const Phase = sim.entity_mob.kind_file(.ogre).Phase;
    const was: Phase = @fromBackingInt(a.phase);
    const now: Phase = @fromBackingInt(b.phase);
    if (b.state == .own and !(b.hot and (now == .goes or now == .sunk)))
        return mob_fail("a sinking ogre whose shield holds", a, band, ev, b);
    if (now == .sunk and was != .sunk and !(a.state == .own and was == .goes))
        return mob_fail("an ogre sunk without his way onto the ground", a, band, ev, b);
    if (now == .goes and was != .goes and !(was == .strikes and a.own_count > 0))
        return mob_fail("ground that gives at the first blow", a, band, ev, b);
    if (was == .freed and now != .freed)
        return mob_fail("ground that gives a second time", a, band, ev, b);
    const held = a.state == .own and a.timer > 1;
    if (held and b.state != .own and b.state != .chase and b.state != .down)
        return mob_fail("an ogre torn out of the ground", a, band, ev, b);
}

// the rules of the mobs with moves of their own, awake
fn check_own_step(st: Step, b: MobKey) walk.Fail!void {
    if (st.band >= sleep) return;
    const a = st.a;
    const held = a.state == .own and a.timer > 1 and b.state != .own and b.state != .down;
    const enters = b.state == .own and a.state != .own;
    switch (b.kind) {
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole, .ogre => {},
        .cobra => {
            const now: cobra.Phase = @fromBackingInt(b.phase);
            if (held) return own_fail("a cobra torn out of a pool", st, b);
            if (enters and !(st.ex.stands_in == .pool and now == .eaten and !a.hot))
                return own_fail("a cobra held by no pool, or bare by one more", st, b);
            if (now == .bare and !b.hot) return own_fail("a bare cobra whose skin holds", st, b);
        },
        .suit => {
            const was: suit.Phase = @fromBackingInt(a.phase);
            const now: suit.Phase = @fromBackingInt(b.phase);
            if (held and was != .breathes) return own_fail("a suit out of his move", st, b);
            if (b.clock > suit.breath or (now == .chokes and b.clock > 0))
                return own_fail("a breath too deep, or one as he chokes", st, b);
            // the case may come open in this very step, before the blow
            const open = was == .opens or was == .wants or was == .springs;
            const shut = open and st.ev == .hit and st.blow.damage > 0;
            if (now == .chokes and was != .chokes and !shut and was != .breathes)
                return own_fail("a choke without cause", st, b);
            if (now == .springs and b.own_count == 0)
                return own_fail("a suit springs whose case was never shut", st, b);
            if (now == .breathes and was != .breathes and was != .opens)
                return own_fail("a breath without his case", st, b);
        },
        .demon => {
            const was: demon.Phase = @fromBackingInt(a.phase);
            const now: demon.Phase = @fromBackingInt(b.phase);
            if (held) return own_fail("a demon torn out of his move", st, b);
            if (b.own_count < 0 or b.own_count > demon.flames_most)
                return own_fail("flames past five", st, b);
            const cut = st.ev == .hit and st.blow.damage > 0;
            if (b.own_count > a.own_count + @intFromBool(cut))
                return own_fail("a flame no cut lit", st, b);
            if (enters and now == .bursts and a.own_count != demon.flames_most)
                return own_fail("a ring of fewer than five", st, b);
            const throws = b.state == .lunge and a.state == .windup and a.pick == 1;
            if (throws and !(a.own_count > 0 and (cut or b.own_count == a.own_count - 1)))
                return own_fail("a throw that costs no flame", st, b);
            if (b.hot and b.state != .down and b.own_count > 0)
                return own_fail("a cold demon that burns", st, b);
            if ((was == .spent or was == .cold) and now != .spent and now != .cold)
                return own_fail("a cold demon warm again", st, b);
        },
        .berserker => {
            const now: berserker.Phase = @fromBackingInt(b.phase);
            if (held) return own_fail("a berserker torn out of his move", st, b);
            const undone = b.own_count == berserker.arms_most;
            if (b.state != .down and b.hot != undone)
                return own_fail("cracks that are not his arms", st, b);
            const hacked = now == .hacked and (enters or b.state == .down);
            if (b.own_count > a.own_count and !(hacked and
                b.own_count == a.own_count + 1 and st.ex.in_way == .player))
                return own_fail("an arm off without a blow behind him", st, b);
            const strikes = b.state == .windup or b.state == .lunge;
            if (undone and (strikes or b.clock > 0))
                return own_fail("one arm that strikes, or is mad", st, b);
            if ((b.state == .own) != (now != .strikes) and b.state != .down)
                return own_fail("a phase out of its state", st, b);
        },
        .butcher => {
            const was: butcher.Phase = @fromBackingInt(a.phase);
            const now: butcher.Phase = @fromBackingInt(b.phase);
            if (held and !(was == .hauls and st.ex.in_way == .solid))
                return own_fail("a butcher torn out of his move", st, b);
            const fits = switch (now) {
                .stalks => b.state != .own,
                .throws => b.state == .lunge and b.pick == 1,
                .returns => b.state == .recover,
                .hauls, .rears, .reels => b.state == .own or b.state == .down,
            };
            // a blow of this very step may tear him out of a throw
            if (!fits and !(st.ev == .hit and b.state != .own))
                return own_fail("a phase out of its state", st, b);
            const gaped = was == .rears and a.timer <= butcher.gapes_ticks + 1;
            if (now == .reels and was != .reels and !(gaped and st.ev == .hit))
                return own_fail("a cut into a belly that is shut", st, b);
            if (b.hot and !a.hot and now != .reels)
                return own_fail("a crack that is no cut", st, b);
            const torn = st.met == .open or st.met == .stagger;
            if (st.blow.side == .front and b.hp < a.hp and !a.hot and !torn and now != .reels)
                return own_fail("a blow through his skull", st, b);
        },
        .sackman => {
            const was: sackman.Phase = @fromBackingInt(a.phase);
            const now: sackman.Phase = @fromBackingInt(b.phase);
            if (held) return own_fail("a sack man off his cleaver", st, b);
            // the third bite and the blow that ends him may be one step
            const bit = now == .stuck and a.state != .own and a.state != .down;
            if ((enters and !bit) or (bit and st.ex.in_way != .solid))
                return own_fail("a blade that holds in nothing", st, b);
            if (b.hot and !a.hot and !bit) return own_fail("a crack without a bite", st, b);
            const freed = was == .stuck and a.state == .own and b.state != .own;
            if (freed and st.ev == .none and (b.state == .recover) != b.hot)
                return own_fail("undone he reels, else he comes on", st, b);
        },
        .lumberjack => {
            const was: lumberjack.Phase = @fromBackingInt(a.phase);
            const now: lumberjack.Phase = @fromBackingInt(b.phase);
            if (held) return own_fail("a lumberjack torn out of his move", st, b);
            if (enters and st.ex.in_way != .tree and st.ex.in_way != .stump)
                return own_fail("held by neither tree nor stump", st, b);
            const cut_free = now == .saws and (was == .stuck or enters);
            const cracked = st.ev == .hit and (cut_free or now == .lies);
            if (b.hot and !a.hot and !cracked)
                return own_fail("a crack while nothing holds him", st, b);
            const torn = st.met == .open or st.met == .stagger;
            if (b.hp < a.hp and !a.hot and !torn and !cracked)
                return own_fail("a blow through his steel", st, b);
        },
        .headless => {
            const now: headless.Phase = @fromBackingInt(b.phase);
            const heard = st.ex.in_way == .noise or st.ev == .hit or a.hot;
            if (held and !heard) return own_fail("a deaf man who stops listening", st, b);
            if (b.phase > a.phase and !heard) return own_fail("a noise nobody made", st, b);
            const winds = b.state == .windup and a.state != .windup;
            if (winds and now == .deaf) return own_fail("a blow at nothing he heard", st, b);
            if (winds and b.pick == 1 and a.own_count > 0)
                return own_fail("a throw without a head", st, b);
            // a blow of this very step may tear him out of it
            const thrown = a.state == .windup and a.timer <= 1 and a.pick == 1;
            if (b.own_count > a.own_count and !thrown)
                return own_fail("a head off without a throw", st, b);
            const fell = a.state == .lunge or st.ex.in_way == .head;
            // a cut of this very step is heard after the crack
            const still_heard = b.clock > 0 and st.ev != .hit;
            if (b.hot and !a.hot and (!fell or still_heard))
                return own_fail("a crack while he still is heard", st, b);
        },
        .imp => try check_imp_step(st, b),
        .hellhound => try check_hellhound_step(st, b),
        .gunslinger => try check_gunslinger_step(st, b),
        .wolves => try check_wolves_step(st, b),
        .vultures => try check_vultures_step(st, b),
        .beekeeper => try check_beekeeper_step(st, b),
        .skeleton => try check_skeleton_step(st, b),
        .hag => try check_hag_step(st, b),
        .cursed => try check_cursed_step(st, b),
        .mecha => try check_mecha_step(st, b),
        .cowboy => try check_cowboy_step(st, b),
        .gargoyle => try check_gargoyle_step(st, b),
    }
}

// the count goes up by a cut into the air alone and is gone by whatever feeds the blade; at three
// he is his own next, which is the one thing that cracks him
fn check_mecha_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: mecha.Phase = @fromBackingInt(a.phase);
    const now: mecha.Phase = @fromBackingInt(b.phase);
    if (b.own_count < 0 or @mod(b.own_count, mecha.most_blades + 1) > mecha.most_blades)
        return own_fail("a string out of its range", st, b);
    if (b.state == .down) {
        const fell = st.ev == .hit and a.state != .down;
        if (fell and (now != .vents or st.blow.side != .back))
            return own_fail("struck down but through his open back", st, b);
        return;
    }
    const up = @mod(b.own_count, mecha.most_blades + 1);
    const string = now == .raises or now == .falls or now == .answers;
    if (string != (up > 0)) return own_fail("blades up out of a string", st, b);
    if (string and b.state != .own and b.state != .lunge and st.ev == .none)
        return own_fail("a string out of its state", st, b);
    if ((now == .vents or now == .crossed or now == .raises) != (b.state == .own) and !string)
        return own_fail("a phase out of its state", st, b);
    if (now == .vents and !b.hot) return own_fail("open but not hot", st, b);
    if (b.hot and !a.hot and st.ev != .parried)
        return own_fail("hot by no cut answered", st, b);
    if (b.hp < a.hp and st.ev == .hit and was != .stalks and now != .stalks and now != .crossed)
        return own_fail("a blow went into steel", st, b);
    // told to parry on: every blade waits its ticks before it comes down
    const waits = (now == .falls and (was != .falls or b.own_count != a.own_count)) or
        (now == .answers and was != .answers);
    if (waits and b.state == .own and b.timer < mecha.cut.windup)
        return own_fail("a blade told short", st, b);
}

// in the saddle nothing goes in but as he reels; hot is off his bike by the taut rope alone, and
// what ends him is his bike
fn check_cowboy_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: cowboy.Phase = if (a.state == .own) @fromBackingInt(a.phase) else .rides;
    const now: cowboy.Phase = if (b.state == .own) @fromBackingInt(b.phase) else .rides;
    if (b.hp < a.hp and was != .reels and b.state != .down)
        return own_fail("hurt through steel and horns", st, b);
    // the tick may pull it taut before the blow lands
    const pulled = was == .taut or was == .slack;
    if (b.hot and !a.hot and !(pulled and st.ev == .hit))
        return own_fail("off his bike by no taut rope", st, b);
    if (b.state == .own and b.hot != cowboy.grounded(now))
        return own_fail("hot in the saddle or cold in the grass", st, b);
    if (b.state == .down and a.state != .down and st.ex.in_way != .ridden)
        return own_fail("an end his bike has no part in", st, b);
    if (now == .taut and was != .taut and was != .slack)
        return own_fail("taut with nobody in the loop", st, b);
    if (now == .rams and was != .rams and was != .revs)
        return own_fail("a ride with no word before", st, b);
}

// stone in a statue and nowhere else, undone by a broken one and nothing else
fn check_gargoyle_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: gargoyle.Phase = if (a.state == .own) @fromBackingInt(a.phase) else .stalks;
    const now: gargoyle.Phase = if (b.state == .own) @fromBackingInt(b.phase) else .stalks;
    const stone = now == .stone or now == .wakes;
    if (stone and b.hp < a.hp) return own_fail("a blow through stone", st, b);
    if (b.hot and !a.hot and st.ex.in_way != .lies)
        return own_fail("undone by no statue", st, b);
    if (now == .stone and was == .stone and b.hot)
        return own_fail("stone that holds one undone", st, b);
    if (now == .fails and !b.hot) return own_fail("cold and the stone fails him", st, b);
    const comes = a.own_count == 0;
    if (now == .stone and was != .stone and was != .enters and !comes)
        return own_fail("in it by no way in", st, b);
    if (now == .slips and was != .slips and was != .wakes)
        return own_fail("out of it with no word before", st, b);
    if (b.state == .windup and b.pick + 1 != b.own_count)
        return own_fail("a rake of another level", st, b);
    if (b.own_count < 0 or b.own_count > gargoyle.levels)
        return own_fail("a level there is not", st, b);
}

fn check_cursed_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: cursed.Phase = @fromBackingInt(a.phase);
    const now: cursed.Phase = @fromBackingInt(b.phase);
    if (b.own_count < 0 or b.own_count > cursed.thirst)
        return own_fail("a count out of its range", st, b);
    if (b.state == .down) return;
    const own = now == .turns or now == .knees;
    if (own != (b.state == .own)) return own_fail("a phase out of its state", st, b);
    if (own and b.own_count != @as(i8, if (now == .turns) cursed.thirst else 0))
        return own_fail("the count of a blade in him", st, b);
    if (!own and b.own_count == cursed.thirst)
        return own_fail("three into the air and he goes on", st, b);
    if (b.own_count > a.own_count and was != .cuts)
        return own_fail("hungrier by no cut", st, b);
    // over with its own last tick it met nobody
    const full = cursed.row.attacks[0].recover;
    const met = b.state != .own and (b.state != .recover or b.timer != full);
    const over = was == .cuts and now == .stalks and st.ev != .hit;
    if (over and met and b.own_count > 0)
        return own_fail("fed and still hungry", st, b);
    if (st.ev == .hit and st.blow.damage > 0 and now != .turns and b.own_count > 1)
        return own_fail("struck and still hungry", st, b);
    if (b.hot and !a.hot and !(was == .turns and now == .knees))
        return own_fail("a crack but by his own blade", st, b);
    const draws = b.state == .windup and a.state != .windup;
    if (draws and st.ev != .hit and b.pick % cursed.thirst != b.own_count)
        return own_fail("another cut than his hunger's", st, b);
}

// his swarm on him nothing goes in, hot or cold; out, he throws nothing and stands; led far it is
// the one thing that cracks him
fn check_beekeeper_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const out = b.own_count == 1;
    if (b.own_count < 0 or b.own_count > 1) return own_fail("more swarms than one", st, b);
    if (b.hp < a.hp and !out) return own_fail("hurt through his swarm", st, b);
    if (b.poise < a.poise and st.blow.damage > 0 and !out)
        return own_fail("shaken through his swarm", st, b);
    if (b.hot and !a.hot and !(out and st.ex.in_way == .lured))
        return own_fail("a crack by no swarm led off", st, b);
    if (b.state == .windup and out) return own_fail("a throw with no swarm to throw", st, b);
    const walks = b.state == .patrol or b.state == .alert or b.state == .chase;
    if (walks and out and st.ev != .hit) return own_fail("a step without his swarm", st, b);
    if (b.state == .own and a.state != .own and !out and st.ex.in_way != .home)
        return own_fail("he waits for bees that sit on him", st, b);
    const held = a.state == .own and a.timer > 1 and b.state != .own and b.state != .down;
    if (held and a.own_count == 1 and st.ex.in_way != .home)
        return own_fail("he walks off while they are out", st, b);
}

// a heap takes no blow and gets up only once nothing of him is out; a part is dust for good, by a
// foot alone, and each is a crack; what he strikes with is what he has
fn check_skeleton_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const all = (1 << skeleton.parts) - 1;
    const was_dust = a.own_count & all;
    const dust = b.own_count & all;
    if (b.own_count < 0 or dust & b.own_count >> skeleton.parts != 0)
        return own_fail("a part both dust and out", st, b);
    const slept = b.state == .patrol and b.own_count == 0;
    if (was_dust & ~dust != 0 and !slept) return own_fail("dust that is whole again", st, b);
    if (dust & ~was_dust != 0 and (st.ex.in_way != .trod or a.state != .own))
        return own_fail("a crack nobody trod", st, b);
    if (b.hot != (dust == all)) return own_fail("a shield that is not his parts", st, b);
    if (st.met == .own and b.hp < a.hp) return own_fail("a heap that is hurt", st, b);
    const up = a.state == .own and b.state != .own;
    if (up and !slept and a.own_count >> skeleton.parts != 0)
        return own_fail("up without his bones", st, b);
    if (st.met == .own and b.state == .down) return own_fail("a heap that ends", st, b);
    const stands = b.state != .own and b.state != .down;
    if (stands and b.hp <= 1 and !b.hot) return own_fail("on his feet with nothing left", st, b);
    const winds = b.state == .windup and a.state != .windup;
    const armed = dust & 1 == 0;
    if (winds and (b.pick == 1) != armed) return own_fail("a blow with what he lost", st, b);
}

// in stone nothing goes in and nothing of hers goes on; only his eyes on a raised claw crack her,
// only those on her leap make stone that breaks; no claw but after a flicker
fn check_hag_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const seen = st.ex.in_way == .seen;
    const was: hag.Phase = @bitCast(a.phase);
    const now: hag.Phase = @bitCast(b.phase);
    const was_stone = a.state == .own and was.stone > 0;
    const stone = b.state == .own and now.stone > 0;
    if (b.hp < a.hp and was_stone and was.does != .caught and seen)
        return own_fail("hurt through her stone", st, b);
    const claw_up = a.state == .windup and a.timer <= hag.hangs_for(Shield.hot_at - 1);
    if (b.hot and !a.hot and !(seen and claw_up))
        return own_fail("a crack by no eyes on a raised claw", st, b);
    const creeps = a.state == .own and was.does == .creeps;
    if (b.state == .windup and a.state != .windup and (!creeps or stone))
        return own_fail("a claw up without a flicker", st, b);
    if (seen and a.state == .windup and b.state == .lunge)
        return own_fail("a claw that falls under his eyes", st, b);
    if (stone and now.does == .caught and !was_stone and !(seen and a.hot))
        return own_fail("brittle by no leap", st, b);
    const walks = b.state == .patrol or b.state == .alert or b.state == .chase;
    if (walks and st.ev == .none) return own_fail("she walks", st, b);
}

// up high nothing touches it; only one who lies still cracks it; cold none comes down to eat
fn check_vultures_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const now: vultures.Phase = @fromBackingInt(b.phase);
    const was_round = a.state == .own and @as(vultures.Phase, @fromBackingInt(a.phase)) == .rounds;
    if (was_round and (b.hp != a.hp or b.poise != a.poise) and b.hp < a.hp)
        return own_fail("a shadow that bleeds", st, b);
    if (b.hot and !a.hot and st.ex.in_way != .lies)
        return own_fail("a crack by no still one", st, b);
    if (b.state == .own and now == .lands and !b.hot)
        return own_fail("a cold one that eats", st, b);
    if (b.state == .patrol or b.state == .alert) return own_fail("a bird that walks home", st, b);
    const tears = b.state == .windup and b.pick == 1 and a.state != .windup;
    if (tears and st.ex.in_way != .tears) return own_fail("a stoop nobody sent", st, b);
}

// only one of his own cracks him; cold he never leaps uncalled; who runs never comes back
fn check_wolves_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const now: wolves.Phase = @fromBackingInt(b.phase);
    const was_own = a.state == .own;
    if (was_own and @as(wolves.Phase, @fromBackingInt(a.phase)) == .flees) {
        const runs = b.state == .own and now == .flees;
        if (!runs and b.state != .down and b.state != .patrol)
            return own_fail("a fleeing wolf that comes back", st, b);
        return;
    }
    const by_play = st.ex.in_way != .nothing and st.ex.in_way != .rested;
    if (b.hot and !a.hot and st.ex.in_way != .crash and st.ex.in_way != .alone)
        return own_fail("a crack by no wolf", st, b);
    const leaps = b.state == .windup and a.state != .windup and b.pick == 1;
    if (leaps and !a.hot and st.ex.in_way != .called)
        return own_fail("a leap nobody called for", st, b);
    const held = was_own and a.timer > 1 and b.state != .own and b.state != .down;
    if (held and !by_play and st.met != .patrol)
        return own_fail("a wolf torn out of its move", st, b);
}

// a shot is a pipe less, home three; dry he loads, nothing else lights them; a crack is a blow into
// the open coat
fn check_gunslinger_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: gunslinger.Phase = @fromBackingInt(a.phase);
    const now: gunslinger.Phase = @fromBackingInt(b.phase);
    if (b.own_count < 0 or b.own_count > gunslinger.rounds)
        return own_fail("more pipes than he has", st, b);
    if (b.state == .patrol or b.state == .down) return;
    const home = st.ex.in_way == .home;
    const fires = a.state == .windup or a.state == .gap;
    const spent = b.own_count - a.own_count;
    const most: i8 = @as(i8, @intFromBool(fires)) + if (home) @as(i8, 3) else 0;
    if (spent > most) return own_fail("a pipe out without a shot", st, b);
    const fills = was == .loads or was == .reels;
    // a cut of this very tick finds him still loading
    const calms = st.met == .patrol or a.state == .patrol or a.state == .alert;
    // out of reach he calmed down and had six again as the shot came home
    const calm_hit = home and a.state == .chase and b.own_count == 3;
    if (spent < 0 and !(a.state == .own and fills) and !calms and !calm_hit)
        return own_fail("a pipe lit without loading", st, b);
    if (b.state == .windup and b.own_count == gunslinger.rounds and !home)
        return own_fail("he aims with nothing to shoot", st, b);
    const opened = a.state == .own and (was == .loads or was == .dry and a.timer <= 1);
    const cut = st.ev == .hit and st.blow.damage > 0 or home;
    if (b.hot and !a.hot and !(opened and cut)) return own_fail("a crack in a shut coat", st, b);
    if (b.hp < a.hp and !opened) return own_fail("hurt in a shut coat", st, b);
    const held = a.state == .own and a.timer > 1 and b.state != .own;
    if (held) return own_fail("torn out of his move", st, b);
    if (b.hot and now == .paces and was != .paces and was != .reels)
        return own_fail("hot and he still paces", st, b);
}

fn necks_in(own_count: i8, what: hellhound.Neck) u8 {
    var n: u8 = 0;
    for (0..hellhound.necks) |which| {
        n += @intFromBool((own_count >> @intCast(2 * which)) & 3 == @backingInt(what));
    }
    return n;
}

// a neck is shut by a blow while it glows and never opens again; no head, no shot; all three shut
// he swells and ends of it
fn check_hellhound_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const now: hellhound.Phase = @fromBackingInt(b.phase);
    // home asleep he is whole again
    if (b.state == .patrol and b.own_count == 0) return;
    const shut_before = necks_in(a.own_count, .shut);
    const shut = necks_in(b.own_count, .shut);
    if (shut < shut_before) return own_fail("a shut neck open again", st, b);
    const cut = st.ev == .hit and st.blow.damage > 0 and st.blow.side != .back;
    if (shut > shut_before and (!cut or shut > shut_before + 1))
        return own_fail("a neck shut without a cut", st, b);
    // or it began to as he shot this very tick
    const just_shot = a.pick == 1 and a.timer <= 1;
    const glowed = necks_in(a.own_count, .glows) > 0 or just_shot;
    if (shut > shut_before and !glowed)
        return own_fail("a neck shut that did not glow", st, b);
    if (b.hp < a.hp and b.state != .down and shut == shut_before)
        return own_fail("hurt with no neck aglow", st, b);
    if (b.hot != (shut == hellhound.necks))
        return own_fail("cracks are not his shut necks", st, b);
    if (b.state == .down) {
        if (shut < hellhound.necks) return own_fail("down too soon", st, b);
        return;
    }
    const shoots = b.state == .windup and b.pick == 1;
    if (shoots and necks_in(b.own_count, .whole) == 0)
        return own_fail("a shot without a head", st, b);
    if (b.hot and !(b.state == .own and now == .swells))
        return own_fail("hot and not swelling", st, b);
    const held = a.state == .own and a.timer > 1 and b.state != .own;
    if (held) return own_fail("a hound torn out of his move", st, b);
}

// one fire: who has none is not hurt, throws nothing, and gets one only from a spark or a flight
fn check_imp_step(st: Step, b: MobKey) walk.Fail!void {
    const a = st.a;
    const was: imp.Phase = @fromBackingInt(a.phase);
    const now: imp.Phase = @fromBackingInt(b.phase);
    const calms = was == .holds and st.met == .patrol;
    const flies = st.ex.in_way == .sent or st.ex.in_way == .bat;
    const held = a.state == .own and a.timer > 1 and b.state != .own and b.state != .down;
    if (held and !calms) return own_fail("an imp torn out of his move", st, b);
    const lit = was == .lights and a.timer <= 1;
    const caught = was == .waits and (st.ex.in_way == .coal or (a.hot and flies));
    if (b.own_count > a.own_count and !lit and !caught)
        return own_fail("a fire from nowhere", st, b);
    if (b.state == .down) return;
    if (now == .burnt and b.own_count > 0) return own_fail("a burnt one with a fire", st, b);
    const throws = b.state == .windup and a.state != .windup;
    if (throws and b.own_count == 0) return own_fail("a throw with empty hands", st, b);
    // a shove without harm out of his calm: he winds up at once
    if (throws and a.state == .own and a.resting and st.ex.in_way == .mate)
        return own_fail("a throw at you before it went round", st, b);
    if (now == .passes and was != .passes and st.ex.in_way != .mate)
        return own_fail("a pass to nobody", st, b);
    const blown = st.ev == .hit and st.blow.damage > 0 and (a.own_count > 0 or lit or caught);
    const burst = now == .burnt and (was != .burnt or b.timer > a.timer);
    if (burst and !blown and !(was == .waits and st.ex.in_way == .sent))
        return own_fail("burnt without his fire", st, b);
    if (b.hot and !a.hot and !burst) return own_fail("a crack while he is not burnt", st, b);
    const up = was == .burnt and now != .burnt;
    const up_for = now == .lights or (now == .waits and flies);
    if (up and !(up_for and a.timer <= 1 and st.ex.in_way != .mate))
        return own_fail("a burnt one up while a mate stands", st, b);
}

fn own_fail(comptime what: []const u8, st: Step, b: MobKey) walk.Fail {
    std.debug.print("in {any}\n", .{st.ex});
    return mob_fail(what, st.a, st.band, st.ev, b);
}

fn turnable(kind_row: *const sim.mob_kind.KindRow, was: MobKey, band: i32) bool {
    const out_of_reach = band >= kind_row.attacks[kind_row.attacks.len - 1].reach;
    const near = band < sleep;
    if (!near) return false;
    return switch (was.state) {
        .chase, .patrol, .alert => true,
        .brace => out_of_reach,
        .hiss => was.timer > 1,
        .turn => was.timer <= 1,
        else => false,
    };
}

// met: the state the event meets, after this step's tick
const Step = struct {
    a: MobKey,
    met: sim.entity_mob.State,
    ex: Scene,
    ev: MobEvent,
    blow: Blow,
    band: i32,
};

fn special_fail(
    comptime what: []const u8,
    step_state: Step,
    hit: sim.entity_mob.Hit,
    now: MobKey,
) walk.Fail {
    const fmt = "specialty: " ++ what ++
        "\n  from {any}\n  band {d} event {s} hit {s}\n  {any}\n  to {any}\n";
    std.debug.print(fmt, .{
        step_state.a,
        step_state.band,
        @tagName(step_state.ev),
        @tagName(hit),
        step_state.ex,
        now,
    });
    return error.Invariant;
}

fn check_special_step(
    c: *const sim.mob_kind.KindRow,
    st: Step,
    hit: sim.entity_mob.Hit,
    b: MobKey,
) walk.Fail!void {
    const a = st.a;
    const idle = st.ev == .none;
    const hits = st.ev == .hit;
    const near = st.band < sleep;
    const tracked = tracks(c, st.ex.air);
    // the target's distance: the band less how far the place moved the mob toward it
    const moved: i32 = switch (st.ex.place) {
        .inside, .broken => 0,
        .edge => edge_shift,
        .out => out_shift,
    };
    const apart: i32 = @intCast(@abs(st.band - moved));
    // the broken ground lies where his club fell, nearer the target by what the key does not say
    const placed = st.ex.place != .broken;
    const unseen = apart >= seen_within(c, st.ex.air) and !tracked;
    if (idle and placed and a.state == .patrol and b.state == .alert and unseen)
        return special_fail("spotted past its spot range in this air", st, hit, b);
    if (idle and near and tracked and a.state == .chase and b.state == .patrol)
        return special_fail("a nose in the scent that gives up the chase", st, hit, b);
    if (idle and near and tracked and st.ex.stray == .none and a.state == .patrol and
        b.state == .patrol)
        return special_fail("a nose in the scent that does not smell the player", st, hit, b);
    if (c.lawn) |l| {
        const lunging = a.state == .lunge or a.state == .again;
        const knocked = a.state == .stagger or a.state == .open or a.state == .flipped;
        if (idle and near and lunging and st.ex.place != .inside and
            !(b.state == .open and b.timer == l.brake))
            return special_fail("a lunge at the line that does not brake", st, hit, b);
        if (b.state == .blind and a.state != .blind and
            !((knocked and st.ex.place == .out and b.timer == l.blind) or !near))
            return special_fail("blind away from the line or its time wrong", st, hit, b);
        if (idle and near and knocked and st.ex.place == .out and b.state != .blind)
            return special_fail("knocked over the line but not blind", st, hit, b);
        if (a.state == .blind and near and !hits) {
            const done = a.timer <= 1;
            if (done and b.state != .patrol)
                return special_fail("blind past its time", st, hit, b);
            if (!done and !(b.state == .blind and b.timer == a.timer - 1))
                return special_fail("blind cut short", st, hit, b);
        }
    }
    if (c.decoy) |d| {
        const thrown_in = st.ev == .thrown and st.met == .windup;
        if (b.state == .file and a.state != .file and !(thrown_in and b.timer == d.file))
            return special_fail("filing without a throw into the open V", st, hit, b);
        if (thrown_in and b.state != .file) return special_fail("a throw into the V", st, hit, b);
        if (st.ev == .thrown and st.met != .windup and b.state == .file and a.state != .file)
            return special_fail("a catch with the V shut", st, hit, b);
        if (st.ev == .knocked and st.met == .windup and !(b.state == .open and b.timer == d.jam))
            return special_fail("a knocked mob in the V that does not jam", st, hit, b);
        if (a.state == .file and idle and near) {
            const done = a.timer <= 1;
            if (done and b.state != .chase) return special_fail("filing past its time", st, hit, b);
            if (!done and !(b.state == .file and b.timer == a.timer - 1))
                return special_fail("filing cut short", st, hit, b);
        }
    }
    if (c.freewheel) |f| {
        if (hit == .rolled and !(a.state == .guard and st.blow.side == .flank and
            b.state == .roll and b.timer == f.ticks))
            return special_fail("a roll not from a side hit on the tuck", st, hit, b);
        if (b.state == .roll and a.state != .roll and hit != .rolled)
            return special_fail("a roll without a side hit", st, hit, b);
        if (a.state == .roll and idle and near) {
            if (st.ex.walled or st.ex.touching) {
                const ends: sim.entity_mob.State = if (st.ex.low or a.hot) .down else .open;
                if (b.state != ends or (ends == .open and b.timer != f.stun))
                    return special_fail("a roll that ignores a body or a wall", st, hit, b);
            } else if (a.timer > 1 and !(b.state == .roll and b.timer == a.timer - 1)) {
                return special_fail("a free roll that stops early", st, hit, b);
            } else if (a.timer <= 1 and b.state != .recover) {
                return special_fail("a roll that never runs out", st, hit, b);
            }
        }
    }
    if (c.shed) |d| {
        const loose = a.state == .patrol or a.state == .alert or a.state == .chase;
        if (b.state == .fetch and a.state != .fetch and !(loose and st.ex.stray != .none))
            return special_fail("a fetch without a stray", st, hit, b);
        if (loose and near and idle and st.ex.stray != .none and
            !(b.state == .fetch and b.timer == d.ticks))
            return special_fail("a stray the collie does not fetch", st, hit, b);
        if (a.state == .fetch and near and idle) {
            const ok = switch (st.ex.stray) {
                .none => b.state == .chase,
                .far => if (a.timer <= 1)
                    b.state == .chase
                else
                    b.state == .fetch and b.timer == a.timer - 1,
                .near => if (st.ex.low or a.hot) b.state == .down else b.state == .recover and
                    b.timer == d.recover,
            };
            if (!ok) return special_fail("a fetch that ends wrong", st, hit, b);
        }
    }
    if (c.turnabout != null) {
        const braced = turnable(c, a, st.band);
        if (hit == .turned and !(braced and st.blow.side == .flank and b.state == .turn and
            b.spun and b.timer == c.blast.?.turn))
            return special_fail("a turn not from a side hit while braced", st, hit, b);
        if (braced and hits and st.blow.side == .flank and
            !(b.state == .turn or b.state == .flipped or b.state == .down))
            return special_fail("a side hit on a braced banger that does not turn it", st, hit, b);
        if (b.spun and (b.state == .hiss or b.state == .bang or b.state == .vent))
            return special_fail("a turn left over into the next blast", st, hit, b);
    }
    if (c.footing) |f| {
        if (b.legs >= f.legs or (b.legs > 0) != b.leg_running)
            return special_fail("legs out of their window", st, hit, b);
        if (hit == .slipped and !((b.legs == a.legs + 1 or b.legs == 1) and b.leg_running))
            return special_fail("a slip that does not count a leg", st, hit, b);
        if (hit == .toppled and !(a.legs + 1 == f.legs and b.state == .flipped and b.legs == 0))
            return special_fail("a topple without its legs", st, hit, b);
        if (b.legs > a.legs and hit != .slipped)
            return special_fail("a leg counted without a slip", st, hit, b);
        if (b.legs < a.legs and hit != .toppled and !a.leg_running and near)
            return special_fail("a leg forgiven before its window ran out", st, hit, b);
    }
}

fn check_beam_step(
    m: sim.mob_kind.Beam,
    a: MobKey,
    seen: bool,
    band: i32,
    ev: MobEvent,
    b: MobKey,
) walk.Fail!void {
    const in_count = a.state == .count and b.state == .count;
    if (b.count > a.count and !(a.state == .count and seen and b.count == a.count + 1))
        return mob_fail("a count that grows unseen or by leaps", a, band, ev, b);
    if (in_count and !seen and b.count > m.snow)
        return mob_fail("a count past the snow with the player unseen", a, band, ev, b);
    if (b.lost > m.grace or (b.lost > 0 and b.state != .count))
        return mob_fail("a lost count past its grace", a, band, ev, b);
    if (b.state == .count and a.state != .count and
        !(a.state == .plant and b.count == 0) and !(a.state == .chase and b.count == a.count))
        return mob_fail("a count without its plant", a, band, ev, b);
    if (b.state == .burst and a.state != .burst and !(a.state == .count and b.count == m.count))
        return mob_fail("a burst without its whole count", a, band, ev, b);
    const off = b.state == .stagger or b.state == .flipped or b.state == .down;
    if (a.state == .burst and b.state != .burst and b.state != .cool and !off)
        return mob_fail("a burst not followed by its cool", a, band, ev, b);
    const kept = switch (b.state) {
        .count, .burst, .windup, .lunge, .recover => true,
        .chase => a.state == .recover,
        else => false,
    };
    if (b.count > 0 and !kept) return mob_fail("a count kept outside its kick", a, band, ev, b);
    if (a.state == .chase and a.count > 0 and b.state != .count and b.count != 0)
        return mob_fail("a kick that keeps its count from it", a, band, ev, b);
}

fn check_mob_calms(
    kind_row: *const sim.mob_kind.KindRow,
    mobs: *const sim.Mobs,
    next: *sim.Mobs,
) walk.Fail!void {
    const away = bands(kind_row).away;
    const rest: sim.entity_mob.State = if (kind_row.blast != null) .brace else .patrol;
    take(sim.Mobs, next, mobs);
    for (0..mob_busy_max) |_| {
        // a bird's shadow goes round home
        const circles = next.kind[0] == .vultures and vultures.does(next, 0, .rounds);
        const statue = next.kind[0] == .hag and hag.does(next, 0, .sleeps);
        const sits = next.kind[0] == .gargoyle and gargoyle.in_stone(next, 0);
        const calm = next.state[0] == rest or next.state[0] == .down or circles or statue or sits;
        if (calm and next.poise[0] == kind_row.poise) return;
        mob_step(next, away, .none, .{}, .{});
    }
    const what = "never calms with the player away";
    return mob_fail(what, mob_key(mobs), away, .none, mob_key(next));
}

fn check_twin(
    c: *const sim.mob_kind.KindRow,
    r: *const sim.Mobs,
    band: i32,
    ev: MobEvent,
    blow: Blow,
    ex: Scene,
    n: *const sim.Mobs,
) walk.Fail!void {
    var twin = r.*;
    pin(c, &twin);
    if (r.poise_rest[0] == 1) twin.poise_rest[0] = 1;
    var ticked = r.*;
    mob_tick(&ticked, mob_target(r, band), ex);
    var b = blow;
    b.damage = damage_class(c, ticked.shield[0].hot(), blow.damage);
    mob_step(&twin, band, ev, b, ex);
    pin(c, &twin);
    var end = n.*;
    pin(c, &end);
    if (!std.meta.eql(mob_key(&twin), mob_key(&end)))
        return mob_fail("a step the main walk misses", mob_key(r), band, ev, mob_key(n));
}

fn has_own_moves(k: sim.entity_mob.Kind) bool {
    return switch (k) {
        inline else => |kind| @hasDecl(sim.entity_mob.kind_file(kind), "step"),
    };
}

fn reachable(
    k: sim.entity_mob.Kind,
    kind_row: *const sim.mob_kind.KindRow,
) std.EnumSet(sim.entity_mob.State) {
    var s: std.EnumSet(sim.entity_mob.State) = .full;
    var snaps = false;
    for (kind_row.attacks) |attack| snaps = snaps or attack.gap > 0;
    if (kind_row.guard) |guard| snaps = snaps or guard.then.gap > 0;
    if (!snaps) {
        s.remove(.gap);
        s.remove(.again);
    }
    if (kind_row.guard == null) s.remove(.guard);
    if (kind_row.flip == 0) s.remove(.flipped);
    if (kind_row.lawn == null) s.remove(.blind);
    if (kind_row.freewheel == null) s.remove(.roll);
    if (kind_row.shed == null) s.remove(.fetch);
    if (kind_row.decoy == null) s.remove(.file);
    if (!has_own_moves(k)) s.remove(.own);
    // it never walks: from its shadow to the ground and back
    if (k == .vultures) for ([_]sim.entity_mob.State{ .alert, .chase }) |b| s.remove(b);
    // her candle says she has seen him
    if (k == .hag) s.remove(.alert);
    if (kind_row.blast == null) {
        for ([_]sim.entity_mob.State{
            .brace,
            .hiss,
            .bang,
            .vent,
            .turn,
        }) |b| s.remove(b);
    } else s.remove(.alert);
    const beams = [_]sim.entity_mob.State{ .plant, .count, .burst, .cool, .fold };
    if (kind_row.beam == null) for (beams) |b| s.remove(b);
    return s;
}

const Walk = enum { main, exact };

// one thread's part of a walk
fn Visitor(comptime depth: Walk) type {
    return struct {
        const Self = @This();
        const Reached = frontier.Of(sim.Mobs, MobKey, Self);

        kind: sim.entity_mob.Kind,
        kind_row: *const sim.mob_kind.KindRow,
        bnd: Bands,
        sides: usize,
        // where every walk of the kind starts: the slots it never touches stay as they are there
        start: *const sim.Mobs,
        ticked: sim.Mobs,
        next: sim.Mobs,

        fn init(k: sim.entity_mob.Kind, start: *const sim.Mobs) Self {
            const kind_row = sim.mob_kind.table.getPtrConst(k);
            const flanks = kind_row.freewheel != null or kind_row.turnabout != null;
            const sides: usize = sides: {
                if (flanks) break :sides 3;
                const by_side = k == .butcher or k == .hellhound or k == .mecha;
                if (kind_row.back > 1 or kind_row.guard != null or by_side) break :sides 2;
                break :sides 1;
            };
            return .{
                .kind = k,
                .kind_row = kind_row,
                .bnd = bands(kind_row),
                .sides = sides,
                .start = start,
                .ticked = start.*,
                .next = start.*,
            };
        }

        pub const parts = 1;

        pub fn visit(self: *Self, finds: *Reached.Finds, mobs: *const sim.Mobs, _: u32) !void {
            if (depth == .main) try check_mob_calms(self.kind_row, mobs, &self.next);
            var refill_list: [std.enums.values(Refill).len]Refill = undefined;
            const nights: usize = if (self.kind_row.beam != null) 2 else 1;
            const variants = self.refills(mobs, &refill_list);
            for (self.bnd.all[0..self.bnd.n]) |band| for (variants) |refill| {
                for (0..nights) |night| for (scenes_of(self.kind)) |scene| {
                    const ticked = &self.ticked;
                    take(sim.Mobs, ticked, mobs);
                    switch (refill) {
                        .none => {},
                        .rest => ticked.poise_rest[0] = 1,
                        .legs => ticked.tripods.at(0).leg_clock = 1,
                        .breath => ticked.own.at(0).clock = 1,
                        .rested => ticked.own.at(0).rest = 1,
                    }
                    ticked.quiet = night == 1;
                    const at = mob_target(mobs, band);
                    const sighted = mob_sees(ticked, at);
                    mob_tick(ticked, at, scene);
                    try self.strike(finds, mobs, band, scene, sighted);
                };
            };
            for ([_]*const sim.Mobs{ &self.ticked, &self.next }) |end| {
                if (untouched(sim.Mobs, end, self.start)) continue;
                std.debug.print("{t}: a step changes a mob that is not walked\n", .{self.kind});
                return error.Invariant;
            }
        }

        // every event and blow on the mob as its tick left it
        fn strike(
            self: *Self,
            finds: *Reached.Finds,
            mobs: *const sim.Mobs,
            band: i32,
            scene: Scene,
            sighted: bool,
        ) !void {
            const kind_row = self.kind_row;
            const sides = self.sides;
            const bar = @as(usize, kind_row.poise) + 1;
            // the exact walk deals whole half hearts: the step reads hp only as 0 or more
            // (verify.txt)
            const halves_max = kind_row.hp / sim.hp.half_heart;
            const damages: usize = if (depth == .main) 3 else @as(usize, halves_max) + 1;
            const at = mob_target(mobs, band);
            const was = mob_key(mobs);
            const next = &self.next;
            for (std.enums.values(MobEvent)) |event| {
                const event_blows: usize = if (event == .hit) damages * bar * sides else 1;
                for (0..event_blows) |x| {
                    const d: u16 = @intCast(x / sides / bar);
                    const halves = d * sim.hp.half_heart;
                    const blow: Blow = .{
                        .damage = if (depth == .main)
                            ([3]u16{ 0, 1, kind_row.hp })[d]
                        else
                            halves,
                        .poise = @intCast(x / sides % bar),
                        .side = @fromBackingInt(@intCast(x % sides)),
                    };
                    take(sim.Mobs, next, &self.ticked);
                    const hit = mob_event(next, at, event, blow);
                    if (depth == .exact)
                        try check_twin(kind_row, mobs, band, event, blow, scene, next);
                    const now = mob_key(next);
                    try check_mob_step(kind_row, was, sighted, band, event, blow, now);
                    const stepped: Step = .{
                        .a = was,
                        .met = self.ticked.state[0],
                        .ex = scene,
                        .ev = event,
                        .blow = blow,
                        .band = band,
                    };
                    try check_special_step(kind_row, stepped, hit, now);
                    try check_own_step(stepped, now);
                    if (depth == .main) pin(kind_row, next);
                    next.quiet = false;
                    next.shield[0] = shield_class(next.shield[0]);
                    try finds.add(mob_key(next), next);
                }
            }
        }

        fn refills(
            self: *const Self,
            mobs: *const sim.Mobs,
            list: *[std.enums.values(Refill).len]Refill,
        ) []const Refill {
            const k = self.kind;
            // no headless man rests from a throw while his head is still away
            const bereft = k == .headless and headless.head_off(mobs, 0);
            const rested = k == .demon or k == .butcher or k == .sackman or k == .beekeeper or
                (k == .headless and !bereft);
            const wanted = [_]struct { Refill, bool }{
                .{ .rest, mobs.poise_rest[0] > 0 },
                .{ .legs, mobs.tripods.of(0).leg_clock > 0 },
                .{ .breath, mobs.own.of(0).clock > 0 },
                .{ .rested, rested and mobs.own.of(0).rest > 0 },
            };
            list[0] = .none;
            var n: usize = 1;
            for (wanted) |one| if (depth == .main and one[1]) {
                list[n] = one[0];
                n += 1;
            };
            return list[0..n];
        }
    };
}

fn explore_mob(k: sim.entity_mob.Kind, comptime depth: Walk, threads: usize) !usize {
    const gpa = std.heap.smp_allocator;
    const kind_row = sim.mob_kind.table.getPtrConst(k);
    const cold = start_of(k);
    var hot = cold;
    hot.shield[0].heat();
    if (k == .berserker) hot.own.at(0).count = berserker.arms_most;
    if (k == .hellhound) hot.own.at(0).count = hellhound.all_shut;
    if (k == .skeleton) hot.own.at(0).count = (1 << skeleton.parts) - 1;

    const visitors = try gpa.alloc(Visitor(depth), threads);
    defer gpa.free(visitors);
    for (visitors) |*visitor| visitor.* = .init(k, &cold);
    var reached: Visitor(depth).Reached = .{};
    defer reached.deinit(gpa);
    for ([_]*const sim.Mobs{ &cold, &hot }) |start| try reached.start(gpa, mob_key(start), start);
    try reached.walk(gpa, visitors, std.math.maxInt(u32));
    var states: std.EnumSet(sim.entity_mob.State) = .empty;
    for (reached.states.items) |*state| states.insert(state.state[0]);
    const want = reachable(k, kind_row);
    if (!states.eql(want)) {
        for (std.enums.values(sim.entity_mob.State)) |state| {
            if (states.contains(state) == want.contains(state)) continue;
            std.debug.print("{t} error: {t}\n", .{ k, state });
        }
        var missing = want;
        missing.setIntersection(states.complement());
        var extra = states;
        extra.setIntersection(want.complement());
        std.debug.print("{t}: states never reached {any}, reached but unexpected {any}\n", .{
            k,
            missing.bits.mask,
            extra.bits.mask,
        });
        return error.Invariant;
    }
    return reached.states.items.len;
}

// a clock pinned to its whole, on its last tick: the bar's rest, the tripod's legs, the suit's
// breath or the berserker's madness, the rest of a far attack
const Refill = enum { none, rest, legs, breath, rested };

fn bar_rule(kind_row: *const sim.mob_kind.KindRow, poise: u8, rest: u8, hits: u8) [2]u8 {
    const start_poise = if (rest == 1) kind_row.poise else poise;
    if (hits >= start_poise) return .{ kind_row.poise, 0 };
    if (hits > 0) return .{ start_poise - hits, kind_row.rest };
    return .{ start_poise, rest -| 1 };
}

fn bar_fail(comptime what: []const u8, from: [2]u8, hits: usize, to: [2]u8) walk.Fail {
    const fmt = "bar: " ++ what ++ "\n  from {any} taking {d}\n  to {any}\n";
    std.debug.print(fmt, .{ from, hits, to });
    return error.Invariant;
}

fn explore_bar(gpa: std.mem.Allocator, k: sim.entity_mob.Kind) !usize {
    const kind_row = sim.mob_kind.table.getPtrConst(k);
    const b = bands(kind_row);
    var start = start_of(k);
    // up in the air no blow meets it
    if (start.aloft(0)) start.state[0] = .chase;
    var seen: std.AutoHashMapUnmanaged([2]u8, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList([2]u8) = .empty;
    defer queue.deinit(gpa);
    try seen.put(gpa, .{ kind_row.poise, 0 }, {});
    try queue.append(gpa, .{ kind_row.poise, 0 });
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const from = queue.items[head];
        var mobs = start;
        mobs.poise[0] = from[0];
        mobs.poise_rest[0] = from[1];
        for (0..@as(usize, kind_row.poise) + 2) |hits| {
            const reset = hits > kind_row.poise;
            var next = mobs;
            if (reset)
                mob_step(&next, b.far, .none, .{}, .{})
            else
                mob_step(&next, b.away, .hit, .{ .poise = @intCast(hits) }, .{});
            const to = [2]u8{ next.poise[0], next.poise_rest[0] };
            const want: [2]u8 = if (reset)
                .{ kind_row.poise, 0 }
            else
                bar_rule(kind_row, from[0], from[1], @intCast(hits));
            if (!std.meta.eql(to, want)) return bar_fail("a step off the rules", from, hits, to);
            if ((try seen.getOrPut(gpa, to)).found_existing) continue;
            const whole = to[0] == kind_row.poise;
            const outside = to[0] == 0 or to[0] > kind_row.poise or whole == (to[1] > 0) or
                to[1] > kind_row.rest;
            if (outside)
                return bar_fail("a pair outside the pinned classes", from, hits, to);
            try queue.append(gpa, to);
        }
    }
    return queue.items.len;
}

test "mob logic: every reachable state keeps the telegraph, the opening, and calms down" {
    const Job = struct {
        kind: sim.entity_mob.Kind,
        reached: anyerror!usize = 0,

        fn run(job: *@This()) void {
            job.reached = explore_mob(job.kind, .main, frontier.cores());
        }
    };
    var jobs: [std.enums.values(sim.entity_mob.Kind).len]Job = undefined;
    for (&jobs, std.enums.values(sim.entity_mob.Kind)) |*job, k| job.* = .{ .kind = k };
    try frontier.each(std.testing.allocator, @as([]Job, &jobs), Job.run);
    var wrong = false;
    for (&jobs) |*job| {
        // one kind's fault hides no other's
        const reached = job.reached catch |err| {
            std.debug.print("{t}: {t}\n", .{ job.kind, err });
            wrong = true;
            continue;
        };
        if (reached == mob_states.get(job.kind)) continue;
        std.debug.print("{t}: {d} states\n", .{ job.kind, reached });
        wrong = true;
    }
    try std.testing.expect(!wrong);
}

test "mob bar: every pair reached keeps the rules, and every pinned class is reached" {
    for (std.enums.values(sim.entity_mob.Kind)) |k| {
        const kind_row = sim.mob_kind.table.get(k);
        const pairs = 1 + (@as(usize, kind_row.poise) - 1) * kind_row.rest;
        try std.testing.expectEqual(pairs, try explore_bar(std.testing.allocator, k));
    }
}

test "mob abstraction: every concrete step of the grazer has its twin in the main walk" {
    const reached = try explore_mob(.grazer, .exact, frontier.cores());
    try std.testing.expectEqual(grazer_exact_states, reached);
}

fn legs_rule(footing: sim.mob_kind.Footing, pair: [2]u8, hit: bool) [2]u8 {
    if (hit) {
        if (pair[0] + 1 >= footing.legs) return .{ 0, 0 };
        return .{ pair[0] + 1, footing.window };
    }
    if (pair[1] == 0) return pair;
    if (pair[1] == 1) return .{ 0, 0 };
    return .{ pair[0], pair[1] - 1 };
}

fn explore_legs(gpa: std.mem.Allocator) !usize {
    const footing = sim.mob_kind.table.get(.tripod).footing.?;
    var seen: std.AutoHashMapUnmanaged([2]u8, void) = .empty;
    defer seen.deinit(gpa);
    var queue: std.ArrayList([2]u8) = .empty;
    defer queue.deinit(gpa);
    try seen.put(gpa, .{ 0, 0 }, {});
    try queue.append(gpa, .{ 0, 0 });
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const from = queue.items[head];
        for ([_]bool{ false, true }) |hit| {
            var mobs = sim.Mobs.init(&.{mob_home}, &.{.tripod});
            mobs.tripods.at(0).legs = from[0];
            mobs.tripods.at(0).leg_clock = from[1];
            if (hit) {
                mobs.walked[0] = true;
                const struck_from = fixed.from_px(mob_home) + @Vector(2, i32){ hitter, 0 };
                _ = mobs.hit(0, struck_from, 0, 0);
            } else sim.entity_mob_special.tick_legs(&mobs, 0);
            const to = [2]u8{ mobs.tripods.of(0).legs, mobs.tripods.of(0).leg_clock };
            if (!std.meta.eql(to, legs_rule(footing, from, hit))) {
                std.debug.print("legs: {any} hit {} gave {any}\n", .{ from, hit, to });
                return error.Invariant;
            }
            if ((to[0] > 0) != (to[1] > 0) or to[0] >= footing.legs or to[1] > footing.window)
                return error.Invariant;
            if ((try seen.getOrPut(gpa, to)).found_existing) continue;
            try queue.append(gpa, to);
        }
    }
    return queue.items.len;
}

test "tripod legs: every pair reached keeps the window, the topple and the forgiving" {
    const footing = sim.mob_kind.table.get(.tripod).footing.?;
    const reached = try explore_legs(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 1 + footing.window), reached);
}
