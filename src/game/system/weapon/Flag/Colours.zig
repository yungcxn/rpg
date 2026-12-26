//! the flag as it is seen: the cloth on its pole, what flies off it, what it leaves on the ground

cloth: Cloth = .{},
scraps: Scraps = .{},
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
seams: [Crewman.most]Seam = @splat(.{}),
// the tick of his move, or the game's, the cloth last moved at: a strip frame is two
last: u32 = 0,

const Colours = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const fight_form_pirate_flag = @import("../../../fight/form/pirate/flag.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const Player = @import("../../../Player.zig");
const Crewman = @import("../../../entity/Crewman.zig");
const Cloth = @import("../../../art/form/pirate/flag/Cloth.zig");
const Scraps = @import("../../../art/form/pirate/flag/Scraps.zig");
const Scrap = @import("../../../art/form/pirate/flag/Scraps/Scrap.zig");
const bulge = @import("../../../art/form/pirate/flag/Cloth/bulge.zig");
const trig = @import("engine:trig.zig");
const flag_ground = @import("../../../art/form/pirate/flag/ground.zig");
const Scene = @import("../../Scene.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Flag = @import("../Flag.zig");
const Skull = @import("Skull.zig");
const Crew = @import("Crew.zig");

const marks_most = 20;

/// what a deed leaves for a while: on the ground, or fire bursting off a struck body
pub const Mark = struct {
    pub const Kind = enum { hem, gust, torn, flames, crown, thorn };

    kind: Kind = .hem,
    // strip frames, `life` of them; 0: none
    age: u16 = 0,
    life: u16 = 0,
    at: [2]f64 = .{ 0, 0 },
    look: [2]f64 = .{ 1, 0 },
    level: u2 = 1,
    // a crown's share of a light blow's, px to both sides of torn turf
    size: f64 = 1,
    seed: u32 = 0,

    pub fn live(mark: *const Mark) bool {
        return mark.age < mark.life;
    }
};

/// the turf cracks where a man will come, he breaks it open
const Seam = struct {
    live: bool = false,
    at: [2]f64 = .{ 0, 0 },
    // strip frames since it cracked, since he broke out
    age: u16 = 0,
    opened: ?u16 = null,

    // unopened it closes: the call was broken off
    const waits = 60;
};

/// what the hop, the swap and a change of form have no flag for
pub fn flies(player: *const Player) bool {
    if (player.form != .pirate or player.hats.set != .tricorn) return false;
    return player.mode != .swap and player.mode != .morph;
}

pub fn held(player: *const Player) ?Cloth.Held {
    if (!flies(player)) return null;
    const grip = player_form_pirate.grip(player) orelse return null;
    const feet = feet_of(player);
    const fights = player.mode == .attack;
    const flat = fights and player.move == .light3;
    return .{
        .fist = .{ feet[0] + grip.fist[0], feet[1] - player.hop_lift() + grip.fist[1] },
        .degrees = grip.degrees,
        .long = grip.long,
        .look = look_of(player),
        .ground = feet[1],
        .smear = fights and fight_form_pirate_flag.smears(player.move, player.mode_ticks),
        .flat = flat,
        // laid down it is carried round, not hanging
        .gust = if (flat) .{ 0, -0.9 } else .{ 0, 0 },
    };
}

pub fn feet_of(player: *const Player) [2]f64 {
    const at = player_form_pirate.ground(player.pos);
    return .{ at[0], at[1] };
}

pub fn look_of(player: *const Player) [2]f64 {
    const way = player.dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

/// nothing hangs, flies or lies any more
pub fn clear(self: *Colours) void {
    self.cloth.hung = false;
    self.cloth.stretch = 0;
    self.cloth.time = 0;
    self.scraps.len = 0;
    for (&self.marks) |*mark| mark.life = 0;
    for (&self.seams) |*seam| seam.live = false;
    self.last = 0;
}

pub fn step(self: *Colours, scene: Scene, flag: *const Flag) void {
    const player = scene.player;
    self.left_behind(player);
    if (!self.is_due(scene)) return;
    for (&self.marks) |*mark| mark.age +|= @intFromBool(mark.live());
    self.split(&flag.crew);
    self.risen(scene.wetness, &flag.crew);
    const cloth = &self.cloth;
    const now = held(player) orelse {
        cloth.hung = false;
        const feet = feet_of(player);
        self.scraps.step(.{ .place = feet, .ground = feet[1] }, Scrap.no_wind);
        return;
    };
    cloth.level = player.gain;
    cloth.full = flag.shown;
    cloth.hot = @intCast(flag.flares / 2);
    cloth.bare = flag.skull.out() or swelling(player, flag) != null;
    cloth.jaw = 0;
    cloth.swell = 1;
    const flared = (Flag.flare_ticks - flag.flares) / 2;
    if (flared < full_jaw.len) self.fills(player, now, flared);
    cloth.step(now);
    self.scraps.shed(cloth, .{
        .ground = now.ground,
        .look = now.look,
        .level = level_of(player),
        .time = cloth.time,
        .speed = cloth.speed,
    });
    self.charged(scene.wetness, player, now);
    self.gnaws(scene, &flag.skull);
    if (flag.skull.phase == .ash and flag.skull.age / 2 == ash_from) {
        const at = fixed.to_float(flag.skull.at);
        const way = flag.skull.dir.way();
        const look = [2]f64{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
        self.scraps.ash(.{ at[0], at[1] }, look);
    }
    self.scraps.step(.{ .place = cloth.at(0.3, 0), .ground = now.ground }, Scrap.no_wind);
}

/// the held skull's way out of the cloth: null while it is still on it
pub fn swelling(player: *const Player, flag: *const Flag) ?bulge.Out {
    if (player.mode != .attack or flag.skull.out()) return null;
    const throws = player.move == fight_form_pirate_flag.throws;
    if (!throws and player.move != fight_form_pirate_flag.raises) return null;
    if (flag.stage == 0) return null;
    const since: f64 = @floatFromInt(if (throws) 40 else player.mode_ticks - flag.opened_at);
    const eased = @min(1, since / 12);
    const wave = trig.sin(since * 0.55);
    return .{
        .stage = @as(f64, @floatFromInt(flag.stage - 1)) + eased * eased * (3 - 2 * eased),
        .jaw = ([3]f64{ 0, 1, 3 })[flag.stage - 1] * (0.6 + 0.4 * wave),
        .nod = if (player.mode_ticks / 4 % 2 == 0) 0 else 1,
        .age = player.mode_ticks / 2,
    };
}

/// the skull come full works its jaw once while the cloth swells and sheds a little
const full_jaw = [_]u8{ 1, 2, 3, 3, 2, 2, 1, 0 };

fn fills(self: *Colours, player: *const Player, now: Cloth.Held, frame: usize) void {
    const cloth = &self.cloth;
    const share = @as(f64, @floatFromInt(frame + 1)) / full_jaw.len;
    cloth.jaw = full_jaw[frame];
    cloth.swell = 1 + 0.1 * trig.sin(share * std.math.pi);
    if (frame % 2 != 0 or !cloth.hung) return;
    const along = [_]f64{ 0.3, 0.8, 0.5, 0.95 };
    const at = cloth.at(along[frame / 2], -0.5);
    const up = now.ground - at[1];
    self.scraps.rags(.{ at[0], now.ground }, up, level_of(player), .{
        .count = 1,
        .power = 1.2,
        .spread = 1,
        .life = 22,
    });
}

// the skull tears the grass it flies over and drops rags; in a foe its teeth strike shards
fn gnaws(self: *Colours, scene: Scene, skull: *const Skull) void {
    if (!skull.lit) return;
    const px = fixed.to_float(skull.at);
    const level = skull.level + 1;
    const frame = skull.age / 2;
    const way = skull.dir.way();
    const look = [2]f64{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
    const behind = [2]f64{ px[0] - 6 * look[0], px[1] - 6 * look[1] };
    switch (skull.phase) {
        .flies => {
            if (frame % 2 != 0) return;
            self.scraps.rags(behind, skull.lift + 6, level, .{
                .count = 1,
                .power = 0.7,
                .spread = 2,
                .life = 13,
            });
            if (frame > 5) self.leave(.torn, 16, .{
                .at = behind,
                .look = .{ -look[0], -look[1] },
                .size = 5,
                .seed = scene.tick,
            });
        },
        .bites => {
            if (frame % 5 == 2) self.scraps.rags(.{ px[0], px[1] }, 8, level, .{
                .count = 1,
                .power = 1.2,
                .spread = 3,
                .life = 14,
            });
            if (frame % 4 == 1) scene.parts.burst(.spark, skull.at, skull.lift, 3, 1.2, 0.8);
        },
        .none, .ash => {},
    }
}

// strip frames the fallen skull caves in before its flakes go home
const ash_from = Skull.ash_ticks / 2;

// his strips' frames are two ticks from the move's start; a hit stop holds the cloth with him
fn is_due(self: *Colours, scene: Scene) bool {
    const player = scene.player;
    const now = if (player.mode == .attack) player.mode_ticks else scene.tick;
    if (now % 2 != 0 or now == self.last) return false;
    self.last = now;
    return true;
}

pub fn crack(self: *Colours, k: usize, at: @Vector(2, i32)) void {
    const px = fixed.to_float(at);
    self.seams[k] = .{ .live = true, .at = .{ px[0], px[1] } };
}

fn split(self: *Colours, crew: *const Crew) void {
    for (&self.seams, &crew.men, 0..) |*seam, *man, k| {
        if (man.phase == .waits and (!seam.live or seam.opened != null)) self.crack(k, man.at);
        if (!seam.live) continue;
        seam.age += 1;
        if (seam.opened) |*open| open.* += 1;
        if (man.phase == .climbs and seam.opened == null) seam.opened = 0;
        const closed = if (seam.opened) |open| open >= flag_ground.seam_open_life else false;
        const left_shut = seam.opened == null and seam.age >= Seam.waits and man.phase != .waits;
        if (closed or left_shut) seam.live = false;
    }
}

/// the flag's level as its drawings count it, from 1
pub fn level_of(player: *const Player) u2 {
    return player.gain + 1;
}

// where the hem went over the grass, on the tick the blow is out
fn left_behind(self: *Colours, player: *const Player) void {
    if (!flies(player) or player.mode != .attack) return;
    const move = player.move;
    const feet = feet_of(player);
    const now: Mark = .{
        .at = feet,
        .look = look_of(player),
        .level = level_of(player),
        .seed = player.mode_ticks +% @as(u32, @bitCast(player.pos[0])),
    };
    const lands = (fight_form_pirate_flag.blow_of(move) orelse return).at;
    if (player.mode_ticks != lands) return;
    if (move == .light4) {
        var thorn = now;
        thorn.at = self.cloth.pole_end(0);
        self.leave(.thorn, thorn_life, thorn);
    }
    if (move == .light1 or move == .light3) self.leave(.hem, flag_ground.mark_life, now);
    if (move == .light3) self.leave(.gust, flag_ground.gust_life, now);
}

const thorn_life = @import("../../../art/form/pirate/flag/pole.zig").thorn_frames;

pub fn leave(self: *Colours, kind: Mark.Kind, life: u16, how: Mark) void {
    const mark = &self.marks[self.next_mark];
    mark.* = how;
    mark.kind = kind;
    mark.life = life;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

// the turf his run tears, embers and flames behind him by level
fn charged(self: *Colours, wet: Wet, player: *const Player, now: Cloth.Held) void {
    const run = fight_form_pirate_flag.runs;
    const from = fight_form_pirate_flag.Run.from;
    if (player.mode != .attack or player.move != run or player.mode_ticks < from) return;
    const frame = (player.mode_ticks - from) / 2;
    const feet = feet_of(player);
    // behind him, degrees on the screen
    const aim: f64 = switch (player.dir) {
        .right => 180,
        .left => 0,
        .down => -90,
        .up => 90,
    };
    if (frame % 4 == 0) {
        self.leave(.torn, ground_life, .{
            .at = feet,
            .look = now.look,
            .size = 10,
            .seed = frame,
        });
        if (!wet.is_over_water(fixed.px(player.feet_middle()))) self.scraps.throw(.turf, feet, .{
            .count = 4,
            .power = 2,
            .aim = aim,
            .fan = 60,
            .lift = 1.6,
            .rest = 14,
        });
    }
    if (frame % 3 != 0 or player.gain == 0) return;
    if (player.gain == 2) return self.leave(.flames, flames_life, .{
        .at = feet,
        .look = now.look,
        .level = 3,
        .seed = frame,
    });
    self.scraps.throw(.ember, feet, .{
        .count = 3,
        .power = 1.2,
        .aim = aim,
        .fan = 90,
        .lift = 1,
        .life = 18,
        .rest = 14,
    });
}

const ground_life = 30;
pub const flames_life = 26;

// the turf off a man as he climbs, the rags he goes to
fn risen(self: *Colours, wet: Wet, crew: *const Crew) void {
    for (&crew.men) |*man| {
        const has_turf = !wet.is_over_water(fixed.px(man.at));
        const px = fixed.to_float(man.at);
        const at = [2]f64{ px[0], px[1] };
        const frame = man.age / 2;
        const level = crew.level + 1;
        const sinks = Crew.sink_ticks[@intFromBool(crew.held)];
        switch (man.phase) {
            .climbs => if (frame == 0 and has_turf) self.scraps.sods(at, 12, 7),
            .fights => if (has_turf and man.deed == .chop and man.deed_age / 2 == 12) {
                self.scraps.sods(at, 18, 6);
            },
            .leaves => if (man.age >= sinks) {
                const going = (man.age - sinks) / 2;
                if (going < Scraps.leaving_frames) self.scraps.leave(at, level, @intCast(going));
            },
            .scatters => if (frame == 0) self.falls_apart(man, level),
            .none, .waits => {},
        }
    }
}

/// a man goes to rags where he stands
pub fn falls_apart(self: *Colours, man: *const Crewman, level: u2) void {
    const px = fixed.to_float(man.at);
    self.scraps.rags(.{ px[0], px[1] }, 14, level, .{ .count = 6 });
}

/// what a blow of his tears loose off foe i, `size` 1 a light's
pub fn struck(self: *Colours, scene: Scene, i: usize, size: f64) void {
    const mobs = scene.mobs;
    const feet = fixed.to_float(mobs.feet(i));
    const middle = fixed.to_float(mobs.middle(i));
    const at = [2]f64{ feet[0], feet[1] };
    const player = scene.player;
    const look = look_of(player);
    self.scraps.tear(at, feet[1] - middle[1], look, level_of(player), size);
    self.leave(.crown, flag_ground.crown_life, .{
        .at = .{ middle[0], middle[1] + 2 },
        .look = look,
        .level = level_of(player),
        .size = size,
        .seed = scene.tick,
    });
}

test "at rest the cloth hangs on his pole and sheds, in the swap it is gone" {
    const Game = @import("../../../Game.zig");
    const t = std.testing;
    for (1..4) |level| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        game.player.form = .pirate;
        game.skilltree.hats.set(.tricorn, @intCast(level));
        const colours = &game.runs.flag.colours;
        for (0..200) |_| game.step(.empty);
        try t.expect(colours.cloth.hung and colours.cloth.time > 90);
        try t.expectEqual(level - 1, colours.cloth.level);
        try t.expect(colours.scraps.len > 0);
        game.player.set_mode(.swap);
        for (0..3) |_| game.step(.empty);
        try t.expect(!colours.cloth.hung);
    }
}
