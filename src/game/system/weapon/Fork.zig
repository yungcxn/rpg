//! the cyborg's fork in the run: the one pitch it keeps, the string, the pattern in the ground

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
tone: Tone = .{},
// the foe struck last hangs on the string; at three waves it shakes and can not strike
last: ?u8 = null,
line: Line = .{},
runners: Runners = .{},
pattern: Pattern = .{},
// blows and torn foes seen lately, the oldest makes room for a new one
marks: [mark_most]Mark = @splat(.{}),
next_mark: u8 = 0,
torn: [torn_most]Torn = @splat(.{}),
next_torn: u8 = 0,

const Fork = @This();

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_form_cyborg_fork = @import("../../fight/form/cyborg/fork.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");

/// ticks a frame of the strips lasts
pub const tick_frames = 2;
pub const waves_most = 3;
/// quiet ticks that take a wave
pub const fall_ticks = 120;

/// the waves on the fork and what last changed them
pub const Tone = struct { waves: u2 = 0, from: u2 = 0, changed: u32 = 0, quiet: u16 = 0 };

/// the string held out: the foes it runs through, how long it has stood
pub const Line = struct {
    live: bool = false,
    foes: [row_most]u8 = @splat(0),
    n: u8 = 0,
    since: u32 = 0,
    climbs: u16 = 0,
};
const row_most = 3;
const line_reach = 76;
const link_reach = 44;
// ticks of the held string a wave takes, by level
const climb_ticks = [3]u16{ 52, 46, 40 };

/// the row of level 3 plucked: a wave a foe runs down the string, each foe comes apart as it lands
const Runners = struct {
    live: bool = false,
    foes: [row_most]u8 = @splat(0),
    n: u8 = 0,
    from: @Vector(2, i32) = .{ 0, 0 },
    began: u32 = 0,
};

/// ticks after the pluck the wave of foe `k` lands
pub fn pass_at(k: usize) u32 {
    return 10 + 6 * @as(u32, @intCast(k));
}

/// all waves of the fork in the ground
pub const Pattern = struct {
    state: enum { none, open, thrown } = .none,
    waves: u2 = 0,
    level: u2 = 1,
    // its middle on the ground, subpixels
    at: @Vector(2, i32) = .{ 0, 0 },
    began: u32 = 0,
    lets: u32 = 0,
};
/// ticks from one wave going in to the next
pub const sink_ticks = 10;
/// px from its middle to its rim with three waves in, by level, and the share of one and two
pub const radii = [3][2]i32{ .{ 48, 19 }, .{ 37, 17 }, .{ 60, 19 } };
pub const shares = [3]f32{ 0.5, 0.76, 1 };
pub const thrown_ticks = 64;
const ahead_px = 19;
/// the teeth of level 3 stand from here on
pub const teeth_ticks = 48;

pub const Mark = struct {
    kind: enum { none, blow, tear, plate, up, dull } = .none,
    level: u2 = 1,
    at: @Vector(2, i32) = .{ 0, 0 },
    ground: i32 = 0,
    aim: i16 = 0,
    size: u8 = 0,
    tick: u32 = 0,
};
pub const mark_most = 10;
pub const mark_ticks = 66;

/// a small foe taken apart: it is dead, its own px stand here till they lie
pub const Torn = struct {
    live: bool = false,
    mob: u8 = 0,
    level: u2 = 1,
    foot: @Vector(2, i32) = .{ 0, 0 },
    tick: u32 = 0,
    hang: u8 = 0,
    // batted: where to
    to: ?@Vector(2, i32) = null,
};
const torn_most = 5;
pub const torn_ticks = 100;
// frames the parts hang, by level; at level 2 the next blow bats them on
const hangs = [3]u8{ 3, 26, 14 };
const bat_reach = 80;

// what each blow takes, by level: `tears` is a crab's whole hp, `plates` a big one's share of it
const Harm = struct { damage: u16, poise: u8 };
const blows = [3]Harm{
    .{ .damage = 10, .poise = 1 },
    .{ .damage = 12, .poise = 1 },
    .{ .damage = 15, .poise = 1 },
};
const tears = [3]Harm{
    .{ .damage = 100, .poise = 4 },
    .{ .damage = 110, .poise = 4 },
    .{ .damage = 120, .poise = 5 },
};
const plates = [3]Harm{
    .{ .damage = 40, .poise = 3 },
    .{ .damage = 50, .poise = 4 },
    .{ .damage = 60, .poise = 5 },
};
// the pattern thrown, by the waves in it
const throws = [waves_most + 1]Harm{
    .{ .damage = 5, .poise = 1 },
    .{ .damage = 15, .poise = 1 },
    .{ .damage = 25, .poise = 2 },
    .{ .damage = 40, .poise = 4 },
};
const throw_gain = 10;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Fork, _: Context) void {
    if (!self.awake) return;
    self.awake = false;
    self.tone = .{};
    self.last = null;
    self.line.live = false;
    self.line.n = 0;
    self.runners.live = false;
    self.pattern.state = .none;
    for (&self.marks) |*own| own.kind = .none;
    for (&self.torn) |*own| own.live = false;
}

pub fn step(self: *Fork, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const fights = context.held == .fork and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    self.fall_silent(scene, fights);
    self.keep_last(scene);
    self.drop_parts(scene);
    self.run_down(scene);
    if (!fights or player.move != fight_form_cyborg_fork.string) self.line.live = false;
    if (fights) self.act(context, player.move, player.mode_ticks);
    self.sound_ground(context, fights);
}

fn level_of(scene: Scene) u2 {
    return @min(scene.player.gain + 1, 3);
}

fn act(self: *Fork, context: Context, move: combat.Move, ticks: u32) void {
    const scene = context.scene;
    const windup = scene.player.spec().windup;
    const lands = ticks == windup;
    if (move == fight_form_cyborg_fork.string) return self.hold_string(scene, ticks);
    if (move == fight_form_cyborg_fork.plows) {
        if (self.pattern.state != .open and ticks < 2) self.drive_in(scene);
        return;
    }
    if (move == fight_form_cyborg_fork.plucks) {
        if (lands) self.pluck(scene);
        return;
    }
    if (move == fight_form_cyborg_fork.stamps) {
        if (lands) self.drive_in(scene);
        return;
    }
    if (move == fight_form_cyborg_fork.lifts) {
        if (lands) self.throw(context);
        return;
    }
    // the rest are the four blows; a silent fork unfolds first
    if (ticks == 1 and self.tone.waves == 0) play(scene, .cyborg_fork_open);
    if (ticks < windup and ticks + step_ticks >= windup) step_in(scene);
    if (!lands) return;
    play(scene, swings[level_of(scene) - 1]);
    self.strike(scene, move);
}

const swings: [3]recipe.Id = .{
    .cyborg_fork_swing_1, .cyborg_fork_swing_2, .cyborg_fork_swing_3,
};
const cracks: [3]recipe.Id = .{ .cyborg_fork_torn_1, .cyborg_fork_torn_2, .cyborg_fork_torn_3 };
const sinks: [3]recipe.Id = .{ .cyborg_fork_sink_1, .cyborg_fork_sink_2, .cyborg_fork_sink_3 };
const flights: [3]recipe.Id = .{
    .cyborg_fork_throw_1, .cyborg_fork_throw_2, .cyborg_fork_throw_3,
};
const tings: [3]recipe.Id = .{ .cyborg_fork_ting_1, .cyborg_fork_ting_2, .cyborg_fork_ting_3 };
// a row a level, a tone a wave
const tones: [3][3]recipe.Id = .{
    .{ .cyborg_fork_tone_1_1, .cyborg_fork_tone_1_2, .cyborg_fork_tone_1_3 },
    .{ .cyborg_fork_tone_2_1, .cyborg_fork_tone_2_2, .cyborg_fork_tone_2_3 },
    .{ .cyborg_fork_tone_3_1, .cyborg_fork_tone_3_2, .cyborg_fork_tone_3_3 },
};

fn play(scene: Scene, sound: recipe.Id) void {
    scene.play_at(sound, scene.player.feet_middle()[0]);
}

// the one number

fn set_waves(self: *Fork, scene: Scene, waves: u2) void {
    const from = self.tone.waves;
    self.tone = .{ .waves = waves, .from = from, .changed = scene.tick };
    if (waves == from) return;
    if (waves == 0) {
        play(scene, .cyborg_fork_damped);
        return play(scene, .cyborg_fork_close);
    }
    play(scene, tones[level_of(scene) - 1][waves - 1]);
    if (waves > from) play(scene, tings[waves - 1]);
}

fn fall_silent(self: *Fork, scene: Scene, fights: bool) void {
    const holds = fights and switch (scene.player.move) {
        fight_form_cyborg_fork.string => self.line.n > 0,
        fight_form_cyborg_fork.plows => true,
        else => false,
    };
    if (self.tone.waves == 0) return;
    if (holds) self.tone.quiet = 0 else self.tone.quiet += 1;
    if (self.tone.quiet >= fall_ticks) self.set_waves(scene, self.tone.waves - 1);
}

// parts that hung come down
fn drop_parts(self: *Fork, scene: Scene) void {
    for (&self.torn) |*parts| {
        const age = scene.tick -% parts.tick;
        if (!parts.live) continue;
        if (parts.to == null and age == (@as(u32, parts.hang) + 9) * tick_frames) {
            scene.play_at(.cyborg_fork_parts, parts.foot[0]);
        }
        if (age >= torn_ticks) parts.live = false;
    }
}

fn keep_last(self: *Fork, scene: Scene) void {
    const i = self.last orelse return;
    if (!scene.mobs.alive(i) or self.tone.waves == 0) {
        self.last = null;
    } else if (self.tone.waves == waves_most) foe.wind(scene, i, 2);
}

/// whether the tone is in mob i and how loud, 0 to 1
pub fn ringing(self: *const Fork, i: usize) f32 {
    const loud = @as(f32, @floatFromInt(self.tone.waves)) / waves_most;
    if (self.line.live) for (self.line.foes[0..self.line.n]) |own| if (own == i) return loud;
    return if (self.last == @as(u8, @intCast(i)) and self.tone.waves == waves_most) 1 else 0;
}

// the light

const step_ticks = 6;
const step_speed = fixed.sub(2);
const stands_off = 34;

// a step into the blow, none through a foe that stands before him
fn step_in(scene: Scene) void {
    const player = scene.player;
    if (ahead(scene, player.feet_middle(), stands_off, null) != null) return;
    const way = player.dir.way() * @as(@Vector(2, i32), @splat(step_speed));
    player.move_by(way, scene.solid);
}

const swing_half = 17;
const swing_ahead = 24;

fn strike(self: *Fork, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    const from = player.feet_middle();
    const at = fixed.px(from) + player.dir.way() * @as(@Vector(2, i32), @splat(swing_ahead));
    const box = [4]i32{ at[0] - swing_half, at[1] - swing_half, 2 * swing_half, 2 * swing_half };
    fight_hit.hit_objects(scene, box, .light);
    var struck: Mobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.alive(i) and fixed.overlaps(box, scene.mobs.body_of(i))) struck.set(i);
    }
    const level = level_of(scene);
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        const side: i8 = if (player.dir == .left) -1 else 1;
        fight_hit.hit_dummy(scene, side, blows[level - 1].damage, .light);
        self.mark(scene, .blow, Dummy.hit_point(game_overworld.built.dummy), from[1], move);
        self.set_waves(scene, @min(waves_most, @as(u8, self.tone.waves) + 1));
    }
    self.bat(scene, move);
    const tears_one = self.tone.waves == waves_most;
    var spent = false;
    if (tears_one) if (self.string_foe(&struck)) |i| {
        struck.unset(i);
        const cost: u2 = if (self.tear(scene, i, move)) 1 else 2;
        self.set_waves(scene, self.tone.waves - cost);
        spent = true;
    };
    var left = struck.iterator(.{});
    while (left.next()) |i| {
        self.hit(scene, i, blows[level - 1], .blow, move);
        self.last = @intCast(i);
        if (!spent) self.set_waves(scene, @min(waves_most, @as(u8, self.tone.waves) + 1));
    }
}

// the foe the tone is in when it is struck, else the first one
fn string_foe(self: *const Fork, struck: *const Mobs.Set) ?usize {
    if (self.last) |i| if (struck.isSet(i)) return i;
    return struck.findFirstSet();
}

fn hit(
    self: *Fork,
    scene: Scene,
    i: usize,
    harm: Harm,
    kind: @FieldType(Mark, "kind"),
    move: combat.Move,
) void {
    const from = scene.player.feet_middle();
    const middle = scene.mobs.middle(i);
    self.mark(scene, kind, middle, scene.mobs.foot_y(i), move);
    const weight: combat.Weight = if (kind == .blow) .light else .heavy;
    const sound: recipe.Id = if (kind == .blow) .cyborg_fork_hit else .cyborg_fork_hit_last;
    _ = fight_hit.hit_mob(scene, i, weight, harm.damage, harm.poise, from, sound);
    // it hangs on the string: a blow moves it a step, not out of his reach
    const reels = scene.mobs.alive(i) and scene.mobs.state[i] == .stagger;
    if (kind == .blow and reels) scene.mobs.aim[i] = fixed.scale(scene.mobs.aim[i], fixed.one / 3);
}

/// a small one the blow fells comes apart, true; else a plate flies or it only reels
fn tear(self: *Fork, scene: Scene, i: usize, move: combat.Move) bool {
    const level = level_of(scene);
    const comes_apart = foe.light(scene.mobs, i);
    const foot: @Vector(2, i32) = .{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) };
    // what shakes can not tuck behind its shell
    if (comes_apart) foe.hold(scene, i, scene.mobs.middle(i), 0);
    const harm = if (comes_apart) tears[level - 1] else plates[level - 1];
    self.hit(scene, i, harm, if (comes_apart) .tear else .plate, move);
    play(scene, cracks[level - 1]);
    if (!comes_apart) play(scene, .cyborg_fork_plate);
    if (!scene.mobs.alive(i) and comes_apart) {
        self.torn[self.next_torn] = .{
            .live = true,
            .mob = @intCast(i),
            .level = level,
            .foot = foot,
            .tick = scene.tick,
            .hang = hangs[level - 1],
        };
        self.next_torn = (self.next_torn + 1) % torn_most;
    }
    return comes_apart;
}

// level 2: parts still hanging in reach are the next blow's shot
fn bat(self: *Fork, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    for (&self.torn) |*parts| {
        if (!parts.live or parts.level != 2 or parts.to != null) continue;
        const age = scene.tick -% parts.tick;
        if (age < 4 or age >= @as(u32, parts.hang) * tick_frames) continue;
        const way = parts.foot - player.feet_middle();
        if (!fixed.within(way, .{ 0, 0 }, fixed.sub(52))) continue;
        parts.hang = @intCast(age / tick_frames);
        const next = ahead(scene, parts.foot, bat_reach, null);
        parts.to = if (next) |i| scene.mobs.middle(i) else parts.foot +
            fixed.from_px(player.dir.way() * @as(@Vector(2, i32), @splat(48)));
        const i = next orelse continue;
        self.hit(scene, i, blows[1], .blow, move);
        self.last = @intCast(i);
        self.set_waves(scene, @min(waves_most, @as(u8, self.tone.waves) + 1));
    }
}

// the nearest living foe the way he faces, from `at` on
fn ahead(scene: Scene, at: @Vector(2, i32), reach: i32, past: ?*const Mobs.Set) ?usize {
    const way = scene.player.dir.way();
    var best: ?usize = null;
    var least: i32 = reach * fixed.one;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (past) |set| if (set.isSet(i)) continue;
        const off = scene.mobs.middle(i) - at;
        const along = @reduce(.Add, off * way);
        const across = @abs(off[0] * way[1]) + @abs(off[1] * way[0]);
        if (along <= 0 or along >= least or across > fixed.sub(18)) continue;
        least = along;
        best = i;
    }
    return best;
}

fn hold_string(self: *Fork, scene: Scene, ticks: u32) void {
    const level = level_of(scene);
    if (ticks < 2 or !self.line.live) self.line = .{ .live = true, .since = scene.tick };
    const held_before = self.line.n;
    self.line.n = 0;
    var set: Mobs.Set = .empty;
    var at = scene.player.feet_middle();
    const most: usize = if (level == 3) row_most else 1;
    for (0..most) |k| {
        const i = ahead(scene, at, if (k == 0) line_reach else link_reach, &set) orelse break;
        set.set(i);
        self.line.foes[k] = @intCast(i);
        self.line.n += 1;
        at = scene.mobs.middle(i);
    }
    if (self.line.n == 0) return;
    if (held_before == 0) self.line.since = scene.tick;
    self.last = self.line.foes[0];
    self.line.climbs += 1;
    if (self.line.climbs >= climb_ticks[level - 1] and self.tone.waves < waves_most) {
        self.line.climbs = 0;
        self.set_waves(scene, self.tone.waves + 1);
    }
    // the third wave holds every foe on the string
    if (self.tone.waves == waves_most) {
        for (self.line.foes[0..self.line.n]) |i| foe.wind(scene, i, 2);
    }
}

// level 3 with three waves: one diamond a foe runs down the string
fn pluck(self: *Fork, scene: Scene) void {
    const n = self.line.n;
    if (level_of(scene) < 3 or self.tone.waves < waves_most or n == 0) return;
    self.runners = .{
        .live = true,
        .foes = self.line.foes,
        .n = n,
        .from = middle_of(scene),
        .began = scene.tick,
    };
    self.line.n = 0;
    play(scene, .cyborg_fork_pluck);
    self.set_waves(scene, self.tone.waves - @as(u2, @intCast(n)));
}

fn run_down(self: *Fork, scene: Scene) void {
    const runners = &self.runners;
    if (!runners.live) return;
    const age = scene.tick -% runners.began;
    for (runners.foes[0..runners.n], 0..) |i, k| {
        if (!scene.mobs.alive(i) or age > pass_at(k)) continue;
        foe.wind(scene, i, 4);
        if (age == pass_at(k)) _ = self.tear(scene, i, .light3);
    }
    runners.live = age < pass_at(row_most);
}

// the heavy

fn drive_in(self: *Fork, scene: Scene) void {
    const waves = self.tone.waves;
    const level = level_of(scene);
    if (waves == 0) return self.push(scene);
    self.pattern = .{
        .state = .open,
        .waves = waves,
        .level = level,
        .at = middle_of(scene),
        .began = scene.tick,
    };
    self.last = null;
    self.tone = .{ .changed = scene.tick };
    play(scene, .cyborg_fork_hit);
}

fn middle_of(scene: Scene) @Vector(2, i32) {
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(ahead_px));
    return scene.player.feet_middle() + fixed.from_px(way);
}

// silent: dust, and what stands close steps back
fn push(self: *Fork, scene: Scene) void {
    const at = middle_of(scene);
    self.mark(scene, .dull, at, at[1], fight_form_cyborg_fork.stamps);
    play(scene, .cyborg_fork_dull);
    shakes_things(scene, at, silent);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !inside(at, silent, scene.mobs, i)) continue;
        self.hit(scene, i, throws[0], .up, fight_form_cyborg_fork.stamps);
    }
}

const silent = @Vector(2, i32){ 26, 16 };

// the ground there throws up what stands on it
fn shakes_things(scene: Scene, at: @Vector(2, i32), r: @Vector(2, i32)) void {
    fight_hit.hit_objects(scene, fixed.box_about(at, r + r), .heavy);
}

fn inside(at: @Vector(2, i32), r: @Vector(2, i32), mobs: *const Mobs, i: usize) bool {
    // squared, one far over the land is past 32 bits
    const off: @Vector(2, i64) = fixed.px(.{ mobs.middle(i)[0] - at[0], mobs.foot_y(i) - at[1] });
    const wide: @Vector(2, i64) = r;
    const x, const y = .{ off[0] * wide[1], off[1] * wide[0] };
    return x * x + y * y <= wide[0] * wide[0] * wide[1] * wide[1];
}

/// waves the ground has taken, and the rim they have drawn
pub fn taken(pattern: *const Pattern, tick: u32) u2 {
    return @intCast(@min(pattern.waves, 1 + (tick -% pattern.began) / sink_ticks));
}

fn rim(pattern: *const Pattern, tick: u32) @Vector(2, i32) {
    const share = shares[taken(pattern, tick) - 1];
    const full = radii[pattern.level - 1];
    return .{ share_of(full[0], share), share_of(full[1], share) };
}

fn share_of(px: i32, share: f32) i32 {
    return @intFromFloat(@as(f32, @floatFromInt(px)) * share);
}

const carry_step = fixed.sub(1);

fn sound_ground(self: *Fork, context: Context, fights: bool) void {
    const scene = context.scene;
    const pattern = &self.pattern;
    switch (pattern.state) {
        .none => return,
        .thrown => {
            if (scene.tick -% pattern.lets > thrown_ticks) pattern.state = .none;
            return;
        },
        .open => {},
    }
    const age = scene.tick -% pattern.began;
    if (age % sink_ticks == 0 and age / sink_ticks < pattern.waves) {
        play(scene, sinks[age / sink_ticks]);
    }
    if (pattern.level == 3 and pattern.waves == waves_most and age == teeth_ticks) {
        play(scene, .cyborg_fork_teeth);
    }
    const move = scene.player.move;
    // cut short (a roll, a blow taken) it dies out without a throw: the waves are lost
    // though the next press already drives the fork in anew
    const driven = move == fight_form_cyborg_fork.stamps and
        scene.player.mode_ticks >= scene.player.spec().windup;
    const keeps = fights and (driven or move == fight_form_cyborg_fork.plows or
        move == fight_form_cyborg_fork.lifts);
    if (!keeps) {
        pattern.state = .none;
        return;
    }
    if (move == fight_form_cyborg_fork.plows) pattern.at = middle_of(scene);
    const r = rim(pattern, scene.tick);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !inside(pattern.at, r, scene.mobs, i)) continue;
        foe.wind(scene, i, 4);
        if (foe.light(scene.mobs, i)) self.stand_on(scene, i, r);
    }
    const stays = @as(u32, pattern.waves) * sink_ticks + 6;
    const tapped = move == fight_form_cyborg_fork.stamps;
    if (tapped and scene.tick -% pattern.began >= stays) self.throw(context);
}

// the ground holds a small one; the wall of level 2 shoves it on before the rim
fn stand_on(self: *Fork, scene: Scene, i: usize, r: @Vector(2, i32)) void {
    const middle = scene.mobs.middle(i);
    if (self.pattern.level != 2) return foe.hold(scene, i, middle, 0);
    const way = scene.player.dir.way();
    const to = self.pattern.at + fixed.from_px(way * r);
    const straight: @Vector(2, i32) = @intCast(@abs(way));
    const along = straight * to + (@as(@Vector(2, i32), @splat(1)) - straight) * middle;
    foe.hold(scene, i, along, carry_step);
}

fn throw(self: *Fork, context: Context) void {
    const scene = context.scene;
    const pattern = &self.pattern;
    if (pattern.state != .open) return;
    const r = rim(pattern, scene.tick);
    var harm = throws[pattern.waves];
    harm.damage += throw_gain * @as(u16, pattern.level - 1);
    pattern.state = .thrown;
    pattern.lets = scene.tick;
    play(scene, flights[pattern.waves - 1]);
    if (pattern.level == 2) play(scene, .cyborg_fork_wall);
    if (pattern.level == 3) play(scene, .cyborg_fork_crystals);
    shakes_things(scene, pattern.at, r);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !inside(pattern.at, r, scene.mobs, i)) continue;
        self.hit(scene, i, harm, .up, fight_form_cyborg_fork.lifts);
        if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        const away = fixed.unit_or(scene.mobs.middle(i) - scene.player.feet_middle(), .{ 0, 0 });
        context.knocks.hurl(scene, i, away, fixed.sub(2), harm.damage / 2);
    }
}

fn mark(
    self: *Fork,
    scene: Scene,
    kind: @FieldType(Mark, "kind"),
    at: @Vector(2, i32),
    ground: i32,
    move: combat.Move,
) void {
    var aim: i16 = 0;
    if (move == .light1) aim = 30;
    if (move == .light2) aim = -50;
    if (move == fight_form_cyborg_fork.breaks) aim = 60;
    self.marks[self.next_mark] = .{
        .kind = kind,
        .level = level_of(scene),
        .at = at,
        .ground = ground,
        .aim = aim,
        .size = switch (kind) {
            .blow => 10,
            .tear, .plate => 17,
            .up => 12,
            .none, .dull => 0,
        },
        .tick = scene.tick,
    };
    self.next_mark = (self.next_mark + 1) % mark_most;
}

test {
    _ = @import("test_fork.zig");
}
