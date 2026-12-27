//! Hedgecutter in play: The Whet, whom an edge stops in, what it leaves; the hedge it raises

// kb/design/weapons.txt class perks: the brambles stand 5 s, mobs cannot pass them and snag on them
// for thorn damage once a wall; the player walks through (the agent's pick, 2026-12-09)
const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../entity/Mobs.zig");
const half_tile = layout.tile_px / 2;
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const art_ground = @import("../../art/ground.zig");
const prop = @import("../../art/prop.zig");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");
const Context = @import("Context.zig");
const Beat = @import("Beat.zig");
const fresh = @import("fresh.zig");
const Bite = @import("Bite.zig");
const hedgecutter_din = @import("Hedgecutter/din.zig");
const Blow = @import("Blow.zig");
const Player = @import("../../Player.zig");
const Edge = @import("../../fight/Edge.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const player_look = @import("../../player/look.zig");
const wield = @import("../../player/wield.zig");
const system_fx_particle = @import("../fx/particle.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const fight_weapon_hedgecutter = @import("../../fight/weapon/hedgecutter.zig");
const art_weapon_hedgecutter = @import("../../art/weapon/hedgecutter.zig");
const hedgecutter_beats = @import("../../art/weapon/hedgecutter/beats.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

const Hedgecutter = @This();

pub const max = 4;
pub const tiles = 5;
pub const ticks = 5 * layout.ticks_per_second;
// the look by age: two rise frames, the bramble, then it dries, sags and leaves stubs
pub const rise_frame = 4;
const dry_from = ticks - 60;
pub const sag_from = ticks - 24;
// the stubs no longer hold a mob
pub const stubs_from = ticks - 10;
pub const thorn_hp = 10;
const rise_clods = 4;
const snag_bits = 6;
const wither_bits = 3;

pub const Wall = struct {
    at: [tiles][2]u16 = @splat(.{ 0, 0 }),
    // the brambles risen, and those whose tile still has a mob on it
    up: std.StaticBitSet(tiles) = .empty,
    waiting: std.StaticBitSet(tiles) = .empty,
    // the wall's age as each bramble rose
    rose: [tiles]u16 = @splat(0),
    age: u16 = ticks,
    snagged: Mobs.Set = .empty,

    pub fn stands(self: Wall) bool {
        return self.age < ticks;
    }

    pub const live = stands;

    pub fn holds(self: Wall) bool {
        return self.age < stubs_from;
    }
};

walls: Pool(Wall, max) = .{},
marks: Pool(Mark, marks_most) = .{},
burr: Burr = .{},
beat: Beat = .{},
// the blade struck twice in the move under way
twice: bool = false,
// thirds of the edge seen whetted last, a blow taken takes them
shone: u2 = 0,

const Pool = @import("engine:data/pool.zig").Of;

const marks_most = 20;

/// plates: the rust that cracks off a dull edge; ray: the bright line, reversed the way back;
/// plumb: the same line falling; mown, gash, split: the turf under them
pub const Kind = enum { plates, ray, plumb, mown, gash, split, glint };

pub const Mark = struct {
    kind: Kind = .glint,
    /// ticks since it was made
    age: u16 = std.math.maxInt(u16),
    /// px on the world: his feet as it was made, a mark in the turf its own place
    at: [2]f32 = .{ 0, 0 },
    /// his hand then, px from his feet as he faces right
    hand: [2]i8 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    seed: u8 = 0,
    /// px it goes ahead of `at`, px it is thick or wide
    long: u8 = 0,
    wide: u8 = 0,
    reversed: bool = false,
    /// the blade's way the rust came off along, degrees as he faces right, how big its plates are
    swung: [2]i16 = .{ 0, 0 },
    big: f32 = 1,

    pub fn live(mark: Mark) bool {
        return mark.age < ticks_of(mark.kind);
    }

    /// ticks its plates hang joined before they drop
    pub fn hangs(mark: Mark) u16 {
        return if (mark.big > 1) 8 else 6;
    }
};

/// ticks each is seen: the clips' frames, two ticks each
pub fn ticks_of(kind: Kind) u16 {
    return switch (kind) {
        .plates => 88,
        .ray => 20,
        .plumb => 12,
        .mown => 180,
        .gash => 96,
        .split => 128,
        .glint => 8,
    };
}

/// level 2: the burr of a bright blow flies off as a hook on a wire and hauls the next foe in
pub const Burr = struct {
    age: u16 = std.math.maxInt(u16),
    /// px on the world: the bright line's middle and end, where it flies
    root: [2]f32 = .{ 0, 0 },
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    high: f32 = 0,
    dir: SheetStrip.Dir = .right,
    mob: ?u8 = null,

    /// ticks it flies, sits in its foe before the wire is pulled, lies after a miss
    pub const flies = 14;
    pub const hauls_at = 18;
    pub const empty_ticks = 48;
    const full_ticks = 64;

    pub fn live(burr: Burr) bool {
        return burr.age < @as(u16, if (burr.mob != null) full_ticks else empty_ticks);
    }
};

// px past the bright line the hook finds a foe, px to either side of his feet
const burr_far = 60;
const burr_side = 20;
const haul_speed = fixed.sub(3.2);

/// whom the running blade meets: a dull edge the first body, a bright one all in a line, at the
/// first level two of them
pub fn blade(self: *Hedgecutter, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    if (context.held != .hedgecutter or player.mode != .attack) return box;
    const beats = wield.beats(player) orelse return box;
    if (beats.again()) |again| {
        if (player.mode_ticks < again) self.twice = false;
        if (player.mode_ticks >= again and !self.twice) {
            self.twice = true;
            scene.swing.mobs = .empty;
            scene.swing.landed = false;
        }
    } else self.twice = false;
    const out = box orelse return null;
    const bright = goes_through(player);
    const through: usize = if (player.gain == 0) 2 else Mobs.Set.bit_length;
    const most = if (bright) through else 1;
    const struck = scene.swing.mobs.count() + @intFromBool(scene.swing.landed);
    if (struck >= most) return null;
    return first_bodies(scene, if (bright) line(player) else out, most - struck);
}

/// with a whetted edge every blow goes through, whichever it is; the draw cut only whets it
fn goes_through(player: *const Player) bool {
    if (player.move == .light3) return false;
    return wield.is_bright(player.move) or player.edge.bright();
}

// the bright line ahead of him; the chop's reaches out once it is through into the turf
fn line(player: *const Player) [4]i32 {
    var spec = player.spec();
    const falls = player.move == fight_weapon_hedgecutter.fells and
        player.mode_ticks < spec.windup + falls_ticks;
    const far = if (player.move == .charged)
        fight_weapon_hedgecutter.wide_lines[player.gain]
    else
        fight_weapon_hedgecutter.lines[player.gain];
    spec.reach = if (falls) fight_weapon_hedgecutter.reaches[player.gain] else far - 5;
    spec.niche.area = 0;
    return player.reach_box(spec);
}
const falls_ticks = 4;

// `box` cut short behind the first `most` bodies it has not met yet
fn first_bodies(scene: Scene, box: [4]i32, most: usize) [4]i32 {
    const along: usize = if (scene.player.dir == .left or scene.player.dir == .right) 0 else 1;
    const back = scene.player.dir == .left or scene.player.dir == .up;
    var nearest: [2]i32 = @splat(std.math.maxInt(i32));
    if (most > nearest.len) return box;
    const dummy = Dummy.body(game_overworld.built.dummy);
    if (!scene.swing.landed and fixed.overlaps(box, dummy)) {
        nearest[0] = into(box, dummy, along, back);
    }
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.swing.mobs.isSet(i)) continue;
        const body = scene.mobs.body_of(i);
        if (!fixed.overlaps(box, body)) continue;
        const far = into(box, body, along, back);
        if (far < nearest[0]) {
            nearest = .{ far, nearest[0] };
        } else nearest[1] = @min(nearest[1], far);
    }
    const until = nearest[most - 1];
    if (until >= box[along + 2]) return box;
    var out = box;
    if (back) out[along] += box[along + 2] - until;
    out[along + 2] = until;
    return out;
}

// px from the near side of `box` until it is one px in `body`
fn into(box: [4]i32, body: [4]i32, along: usize, back: bool) i32 {
    const far = if (back)
        box[along] + box[along + 2] - (body[along] + body[along + 2])
    else
        body[along] - box[along];
    return @max(0, far) + 1;
}

/// what strikes a second time takes half, a whetted edge a little more
pub fn bite(
    self: *const Hedgecutter,
    context: Context,
    base: u16,
    _: ?usize,
    _: @Vector(2, i32),
) Bite {
    const player = context.scene.player;
    const through = goes_through(player);
    // the draw cut is heard once, its end only thuds
    const thuds = through or self.twice;
    const nth = context.scene.swing.mobs.count() + hedgecutter_din.take(context.scene);
    const sound = hedgecutter_din.hit_id(player, thuds, nth);
    const hone = if (through) class.by_weapon.getPtrConst(.hedgecutter).hone else 0;
    const whole = base + hone;
    return .{ .damage = if (self.twice) whole / 2 else whole, .sound = sound };
}

/// the blow landed: the draw cut whets what it was drawn through, a bright one is spent once
pub fn landed(self: *Hedgecutter, context: Context, _: [4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    // the dummy knows no blow by its sound
    if (scene.swing.landed) hedgecutter_din.meets_dummy(scene, goes_through(player) or self.twice);
    if (player.move == .light3) {
        if (self.twice) {
            player.edge.whet();
            hedgecutter_din.say(scene, "whetted");
        }
    } else if (goes_through(player) and !self.twice) player.edge.spend();
}

/// a struck foe: the hook of the tear drags it along
pub fn cut(_: *Hedgecutter, context: Context, blow: Blow) void {
    const scene = context.scene;
    if (!scene.mobs.alive(blow.mob) and goes_through(scene.player)) {
        hedgecutter_din.say_from(scene, "halves", scene.player.gain, scene.mobs.feet(blow.mob));
    }
    if (scene.player.move != .light2 or !blow.went_in) return;
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(-tear_speed));
    _ = scene.mobs.hurl(blow.mob, way);
}
const tear_speed = fixed.sub(0.6);

pub fn step(self: *Hedgecutter, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    for (&self.marks.items) |*mark| {
        mark.age +|= 1;
        heard(scene, mark);
    }
    self.haul(context);
    const his = context.held == .hedgecutter;
    const news = self.beat.step(scene.player, his);
    self.rusts(scene, his);
    if (his) {
        sheds(scene);
        hedgecutter_din.carried(scene);
    }
    const runs = news.runs orelse return;
    for (runs.from..runs.until) |tick| self.acts(context, runs.move, @intCast(tick));
}

// what a mark says after the blow: plates crack, grass lies down, clods fall
fn heard(scene: Scene, mark: *const Mark) void {
    const at = fixed.from_floats(mark.at);
    switch (mark.kind) {
        .plates => if (mark.age == mark.hangs()) {
            hedgecutter_din.say_from(scene, "rust", mark.level, at);
        },
        .mown => if (mark.age == 10) hedgecutter_din.say_from(scene, "mown", mark.level, at),
        .split => if (mark.age == 4) hedgecutter_din.furrow(scene, mark.level, at),
        .gash => if (mark.age == 1) hedgecutter_din.say_from(scene, "lands", mark.level, at),
        .ray, .plumb, .glint => {},
    }
}

// a blow he took: what was whetted comes off as rust
fn rusts(self: *Hedgecutter, scene: Scene, his: bool) void {
    const player = scene.player;
    defer self.shone = player.edge.thirds;
    const struck = player.flinching() and self.shone > player.edge.thirds;
    if (!his or !struck) return;
    const feet = player.feet_middle();
    scene.parts.burst(.rust_flake, feet, 8, 14, 1.5, 1.3);
    hedgecutter_din.say(scene, "rusts");
}

// what comes off the blade as he holds it: rust, a spark of the wire, leaves and petals; a whetted
// edge glints
fn sheds(scene: Scene) void {
    const player = scene.player;
    if (!wield.is_drawn(player)) return;
    const tick = scene.tick;
    const every = ([3]u32{ 44, 52, 28 })[player.gain];
    const bright = player.edge.bright();
    const nth = quick.split(tick, every);
    const shed = nth.rest == 0 and !(bright and player.gain == 0);
    const glints = bright and tick % 36 == 18;
    if (!shed and !glints) return;
    const spot = place_on(player, if (glints) scene.parts.range(0.5, 1) else 0.8) orelse return;
    const kind: particle_kind.Id = if (glints) .glint else switch (player.gain) {
        0 => .rust_flake,
        1 => .spark,
        // no down flies in the rain
        else => if (nth.times % 2 == 0 or scene.sky.rain() > 0) .leaf_lime else .fluff,
    };
    scene.parts.emit(kind, spot.ground, spot.high, .{ 0, 0, 0 });
}

const Tip = struct { ground: @Vector(2, i32), high: f32 };

// a place `share` up the blade, null: it is put away
fn place_on(player: *const Player, share: f32) ?Tip {
    const at: wield.Hold = switch (player.mode) {
        .attack => at: {
            const blow = wield.shown(player) orelse return null;
            break :at .{ .degrees = blow.degrees, .hand = blow.hand, .behind = blow.behind };
        },
        .idle, .walk, .run => wield.at_rest(player),
        .roll, .swap, .morph => return null,
    };
    const angle = std.math.degreesToRadians(at.degrees);
    const far = art_weapon_hedgecutter.reach[player.gain] * share;
    const x = at.hand[0] + trig.cos(angle) * far;
    const down = at.hand[1] + trig.sin(angle) * far;
    const across: f32 = @floatCast(if (player.dir == .left) -x else x);
    // under his feet's line it lies nearer the eye
    return .{
        .ground = player.feet_middle() + fixed.from_floats(.{
            across,
            @floatCast(@max(0, down) + 1),
        }),
        .high = @floatCast(@max(1, -down)),
    };
}

// what falls due on a tick of the move that runs
fn acts(self: *Hedgecutter, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (move == .charge or move == .channel) return self.whets(scene);
    const beats = wield.beats(player) orelse return;
    const strikes = beats.strikes();
    if (strikes.ticks == 0) return;
    const whetted = self.shone == Edge.whole and move != .light3;
    const bright = wield.is_bright(move) or whetted;
    hedgecutter_din.swing(scene, beats, bright, tick);
    if (!bright) return self.dull(scene, beats, tick);
    const gain = player.gain;
    const wide = move == .charged;
    const far = if (wide)
        fight_weapon_hedgecutter.wide_lines[gain]
    else
        fight_weapon_hedgecutter.lines[gain];
    if (move == fight_weapon_hedgecutter.fells) {
        if (tick == strikes.from) self.leave(scene, .{ .kind = .plumb });
        if (tick == strikes.from + falls_ticks) self.splits(context);
        return;
    }
    if (tick == strikes.from) {
        const thick: u8 = if (wide) ([3]u8{ 3, 4, 5 })[gain] else ([3]u8{ 2, 3, 3 })[gain];
        self.leave(scene, .{ .kind = .ray, .long = @intCast(far), .wide = thick });
        const swath: u8 = if (wide) ([3]u8{ 7, 10, 14 })[gain] else ([3]u8{ 4, 5, 7 })[gain];
        self.leave(scene, .{ .kind = .mown, .long = @intCast(far), .wide = swath });
        mows(scene, far, if (wide) 3 else 1);
        if (gain == 1) self.throws(context, far);
    }
    if (beats.again()) |again| if (tick == again) {
        self.leave(scene, .{
            .kind = .ray,
            .long = @intCast(far),
            .wide = if (wide) 4 else 3,
            .reversed = true,
        });
        if (wide) self.raise(scene, far);
    };
}

// the stone at the tip: a third more is bright
fn whets(self: *Hedgecutter, scene: Scene) void {
    const player = scene.player;
    const time = wield.stroking(player);
    const whetted = Edge.whole * time.gap;
    if (time.ticks == whetted and player.move == .charge) hedgecutter_din.say(scene, "sings");
    if (time.ticks >= whetted) return;
    const stroke = quick.split(time.ticks, time.gap);
    if (stroke.rest == hedgecutter_beats.Stroke.whets_at(time.gap) -| hedgecutter_din.stone_ahead) {
        hedgecutter_din.stroke(scene, stroke.times);
    }
    const tip = wield.shown(player) orelse return;
    const stone = tip.stone orelse return;
    const reach: f64 = art_weapon_hedgecutter.reach[player.gain];
    const way = player.dir.ahead();
    const out: f32 = @floatCast(tip.hand[0] + 8 + 0.8 * stone.along * (reach - 8));
    const spot = player.feet_middle() + fixed.from_floats(way * @as(@Vector(2, f32), @splat(out)));
    if (stone.on and stroke.rest % 4 == 0 and stroke.rest > 0) {
        const count = 1 + @as(usize, player.gain);
        scene.parts.spray(.spark, spot, 10, count, fixed.angle_of(player.dir.way()), 0.6, 1.4, 0.9);
    }
    if (stroke.rest != hedgecutter_beats.Stroke.whets_at(time.gap)) return;
    if (player.edge.stroke()) scene.juice.shake = @max(scene.juice.shake, 2);
    self.leave(scene, .{ .kind = .glint });
}

fn dull(self: *Hedgecutter, scene: Scene, beats: BladeBeat.Move, tick: u32) void {
    const player = scene.player;
    const strikes = beats.strikes();
    // the draw cut's rust comes off where it is drawn through
    if (player.move == .light3) {
        if (tick < strikes.from or tick >= strikes.from + strikes.ticks or tick % 4 != 0) return;
        if (!player.landed) return;
        const spot = ahead(player, 14);
        const back = fixed.angle_of(-player.dir.way());
        scene.parts.spray(.spark, spot, 9, 2 + 2 * @as(usize, player.gain), back, 0.5, 1.6, 1);
        scene.parts.spray(.rust_flake, spot, 9, 1, back, 0.8, 0.8, 1);
        return;
    }
    if (tick == strikes.from + @min(2, strikes.ticks - 1)) {
        const heavy = combat.is_heavy(player.move) or player.move == .finisher;
        const light_big: f32 = if (player.move == .light2) 0.8 else 1;
        const swung = [2]f64{ beats.at(strikes.from).degrees, beats.at(tick + 1).degrees };
        self.leave(scene, .{
            .kind = .plates,
            .swung = .{ @intFromFloat(swung[0]), @intFromFloat(swung[1]) },
            .big = if (heavy) 1.3 else light_big,
        });
    }
    const freed = tick == strikes.from + strikes.ticks + 2;
    const pries = freed and player.landed and combat.is_heavy(player.move);
    if (pries) hedgecutter_din.say(scene, "pried");
    const misses = tick == strikes.from + strikes.ticks and !player.landed;
    const falling = [_]combat.Move{ .light1, .heavy, .heavy2, .late_light, .finisher };
    const falls = std.mem.indexOfScalar(combat.Move, &falling, player.move) != null;
    const sticks = combat.is_heavy(player.move) and tick == strikes.from + strikes.ticks;
    if (!sticks and !(misses and falls)) return;
    self.leave(scene, .{ .kind = .gash, .long = if (sticks) 16 else 12 });
}

// the bright chop falls through into the turf
fn splits(self: *Hedgecutter, context: Context) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const long = ([3]i32{ 46, 66, 96 })[gain];
    self.leave(scene, .{ .kind = .split, .long = @intCast(long) });
    scene.juice.shake = @max(scene.juice.shake, 8);
    hedgecutter_din.say(scene, "fells");
    const spot = ahead(scene.player, 24);
    scene.parts.burst(.clod, spot, 2, 6 + 2 * @as(usize, gain), 1.4, 1.6);
    if (gain == 1) self.throws(context, long);
    if (gain == 2) self.raise(scene, long);
}

// cut grass stands up along the line and falls
fn mows(scene: Scene, far: i32, rows: usize) void {
    const player = scene.player;
    const side = @Vector(2, i32){ player.dir.way()[1], player.dir.way()[0] };
    var at: i32 = 14;
    while (at < far) : (at += 6) for (0..rows) |row| {
        const aside = (@as(i32, @intCast(row)) * 2 - @as(i32, @intCast(rows)) + 1) * 3;
        const spot = ahead(player, at) + fixed.from_px(side * @as(@Vector(2, i32), @splat(aside)));
        const tile = game_overworld.tile_index(fixed.px(spot));
        if (game_overworld.grids.surface[tile] != .grass) continue;
        scene.parts.burst(.blade, spot, 1, 1, 0.4, 1.3);
    };
}

fn ahead(player: *const Player, far: i32) @Vector(2, i32) {
    const off = player.dir.way() * @as(@Vector(2, i32), @splat(far));
    return player.feet_middle() + fixed.from_px(off);
}

// what the blow leaves behind, from where he stands and holds it
fn leave(self: *Hedgecutter, scene: Scene, mark: Mark) void {
    const player = scene.player;
    var made = mark;
    made.age = 0;
    const from: i32 = switch (mark.kind) {
        .plates, .ray, .glint => 0,
        .mown => 12,
        .plumb => ([3]i32{ 20, 26, 30 })[player.gain],
        .gash => 22 + 4 * @as(i32, player.gain),
        .split => 14,
    };
    made.at = fixed.px_float(ahead(player, from));
    if (from > 0 and mark.kind != .plumb) {
        // water closes over it
        if (scene.wetness.is_water(fixed.px(ahead(player, from)))) return;
    }
    if (wield.shown(player)) |shown| {
        const coat = player_look.reach(player).hand;
        made.hand = .{
            @intCast(@as(i32, @round(shown.hand[0])) + coat[0]),
            @intCast(@as(i32, @round(shown.hand[1])) + coat[1]),
        };
        if (mark.kind == .glint) made.swung = @splat(@round(shown.degrees));
    }
    made.dir = player.dir;
    made.level = player.gain;
    made.seed = @truncate(scene.tick);
    if (mark.kind == .mown) made.long -= 12;
    self.marks.take().* = made;
}

// the hook leaves the line's end for the nearest foe behind it
fn throws(self: *Hedgecutter, context: Context, far: i32) void {
    const scene = context.scene;
    const player = scene.player;
    const feet = player.feet_middle();
    const way = player.dir.way();
    hedgecutter_din.burr(scene);
    var best: i32 = far + burr_far;
    var mob: ?u8 = null;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.swing.mobs.isSet(i)) continue;
        const off = fixed.px(scene.mobs.feet(i) - feet);
        const along = @reduce(.Add, off * way);
        const across = @abs(off[0] * way[1]) + @abs(off[1] * way[0]);
        if (along <= 24 or along >= best or across > burr_side) continue;
        best = along;
        mob = @intCast(i);
    }
    self.burr = .{
        .age = 0,
        .root = fixed.px_float(ahead(player, @divTrunc(far, 2))),
        .from = fixed.px_float(ahead(player, far)),
        .to = fixed.px_float(ahead(player, far + 30)),
        .high = 7,
        .dir = player.dir,
        .mob = mob,
    };
}

fn haul(self: *Hedgecutter, context: Context) void {
    const burr = &self.burr;
    if (!burr.live()) return;
    burr.age += 1;
    const scene = context.scene;
    const i = burr.mob orelse return;
    if (!scene.mobs.alive(i)) {
        burr.age = Burr.full_ticks;
        return;
    }
    burr.to = fixed.px_float(scene.mobs.feet(i));
    if (burr.age != Burr.hauls_at) return;
    const middle = scene.mobs.middle(i);
    const from = fixed.from_floats(burr.root);
    const pull = fixed.scale(fixed.unit_or(from - scene.mobs.feet(i), .{ 0, 0 }), haul_speed);
    const foot = scene.mobs.foot_y(i);
    system_fx_particle.spark_off(scene.parts, middle, foot, from, 6);
    hedgecutter_din.taut(scene, scene.mobs.feet(i));
    _ = scene.mobs.stagger(i, from);
    _ = scene.mobs.hurl(i, pull);
    scene.juice.shake = @max(scene.juice.shake, 4);
}

pub fn reset(self: *Hedgecutter, _: Context) void {
    fresh.put(self);
}

pub fn holding(self: *const Hedgecutter) bool {
    for (self.walls.items) |wall| if (wall.holds()) return true;
    return false;
}

/// the tiles risen brambles hold that are free in `solid`: closed to the mobs alone
pub fn brambles(
    self: *const Hedgecutter,
    solid: *const world_grid.Tiles.Solid,
    out: *[max * tiles]u32,
) []const u32 {
    var n: usize = 0;
    for (self.walls.items) |wall| {
        if (!wall.holds()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| {
            const tile = tile_index(wall.at[k]);
            if (solid.isSet(tile)) continue;
            out[n] = @intCast(tile);
            n += 1;
        }
    }
    return out[0..n];
}

/// the hedge stands up in the cut, along the way he faces up to `far` px, on the free tiles; a
/// bramble whose tile has a mob on it snags it and rises once it is knocked clear
pub fn raise(self: *Hedgecutter, scene: Scene, far: i32) void {
    const tile_size: @Vector(2, i32) = @splat(layout.tile_px);
    const way = scene.player.dir.way();
    const first = @divFloor(fixed.px(ahead(scene.player, hedge_from)), tile_size);
    const long: usize = @intCast(@divFloor(far - hedge_from, layout.tile_px));
    var wall: Wall = .{ .age = 0 };
    for (0..@min(tiles, long)) |k| {
        const tile = first + way * @as(@Vector(2, i32), @splat(@intCast(k)));
        const inside = tile[0] >= 0 and tile[1] >= 0 and tile[0] < world_grid.w and
            tile[1] < world_grid.h;
        if (!inside) continue;
        const at = [2]u16{ @intCast(tile[0]), @intCast(tile[1]) };
        wall.at[k] = at;
        const i = tile_index(at);
        const middle = fixed.px(Mobs.tile_mid(tile));
        if (!scene.solid.isSet(i) and !scene.wetness.is_water(middle)) wall.waiting.set(k);
    }
    if (wall.waiting.count() == 0) return;
    hedgecutter_din.say_from(scene, "grows", 2, ahead(scene.player, @divTrunc(far, 2)));
    rise_clear(scene, &wall);
    self.walls.take().* = wall;
}

// px before him the first bramble stands
const hedge_from = 20;

/// waiting brambles rise on cleared tiles; a mob pressing on a holding bramble snags, once a wall
pub fn after_mobs(self: *Hedgecutter, context: Context) void {
    const scene = context.scene;
    for (&self.walls.items) |*wall| {
        if (!wall.stands()) continue;
        wall.age += 1;
        if (wall.age == dry_from) wither(scene, wall);
        if (!wall.holds()) continue;
        if (wall.age < dry_from) rise_clear(scene, wall);
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| _ = mob_on(scene, wall, grown(tile_box(wall.at[k])));
    }
}

fn rise_clear(scene: Scene, wall: *Wall) void {
    var waiting = wall.waiting.iterator(.{});
    while (waiting.next()) |k| {
        const box = tile_box(wall.at[k]);
        if (mob_on(scene, wall, box)) continue;
        wall.waiting.unset(k);
        wall.up.set(k);
        wall.rose[k] = wall.age;
        scene.parts.burst(.clod, bramble_foot(box), 1, rise_clods, 1.2, 1.3);
        // the whole hedge has one voice, a bramble that comes late its own
        if (wall.age > 0) scene.play_at(.hedge_rise, (box[0] + half_tile) * fixed.one);
    }
}

// snags each unsnagged mob whose feet touch `box`; true when one was there
fn mob_on(scene: Scene, wall: *Wall, box: [4]i32) bool {
    var found = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !fixed.overlaps(box, scene.mobs.base_of(i))) continue;
        found = true;
        if (wall.snagged.isSet(i)) continue;
        wall.snagged.set(i);
        snag(scene, i, fixed.middle(box));
    }
    return found;
}

fn snag(scene: Scene, i: usize, from: @Vector(2, i32)) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const height = fixed.float_of(foot - middle[1]);
    scene.parts.burst(.leaf_rust, .{ middle[0], foot }, height, snag_bits, 1.1, 1.2);
    scene.play_at(.thorn_snag, middle[0]);
    if (fight_hit.drain(scene, i, thorn_hp, .blow)) return;
    _ = scene.mobs.stagger(i, from);
}

// the risen brambles shed dry bits and crackle, heard at the first
fn wither(scene: Scene, wall: *const Wall) void {
    var up_tiles = wall.up.iterator(.{});
    while (up_tiles.next()) |k| {
        scene.parts.burst(.leaf_rust, bramble_foot(tile_box(wall.at[k])), 8, wither_bits, 0.5, 0.4);
    }
    const first = wall.up.findFirstSet() orelse return;
    scene.play_at(.hedge_wither, (tile_box(wall.at[first])[0] + half_tile) * fixed.one);
}

/// the cell bramble `k` shows at its age; every other one is mirrored
pub fn cell(wall: Wall, k: usize) u32 {
    const since_rose = wall.age - wall.rose[k];
    const look: u32 = look: {
        if (since_rose < rise_frame) break :look prop.things.hedge_rise[0];
        if (since_rose < 2 * rise_frame) break :look prop.things.hedge_rise[1];
        if (wall.age < dry_from) break :look art_ground.flora.brambles[0];
        if (wall.age < sag_from) break :look prop.things.hedge_dry;
        if (wall.age < stubs_from) break :look prop.things.hedge_sag;
        break :look prop.things.hedge_stubs;
    };
    var out: layout.Cell = @bitCast(look);
    out.flip = k % 2 == 1;
    return @bitCast(out);
}

pub fn tile_box(at: [2]u16) [4]i32 {
    const tile = layout.tile_px;
    return .{ @as(i32, at[0]) * tile, @as(i32, at[1]) * tile, tile, tile };
}

// where a bramble's bits burst from: its tile's foot, a px above the tile's bottom
fn bramble_foot(box: [4]i32) @Vector(2, i32) {
    return fixed.from_px(.{ box[0] + half_tile, box[1] + 15 });
}

fn grown(box: [4]i32) [4]i32 {
    return .{ box[0] - 1, box[1] - 1, box[2] + 2, box[3] + 2 };
}

fn tile_index(at: [2]u16) usize {
    return @as(usize, at[1]) * world_grid.w + at[0];
}
