//! the rows of the mob kinds, checked at comptime

const std = @import("std");
const status = @import("../../fight/status.zig");
const Vec2 = @import("engine").vec.Vec2;
const sight = @import("../../world/overworld/grid.zig").sight;
const types = @import("types.zig");
const band_padding_px = @import("Mobs.zig").band_padding_px;

const Kind = types.Kind;

pub const roll_only_told = 20;

pub const Attack = struct {
    reach: f32,
    windup: u16,
    lock: u16,
    active: u16,
    gap: u16 = 0,
    again: u16 = 0,
    recover: u16,
    speed: f32,
    harm: u8,
    claw: f32 = 0,
    parry: bool = true,
    curve: f32 = 0,
};

// a nose smells the player's scent downwind (Clouds.zig: Tracked)
pub const Senses = struct { spot: f32, give_up: f32, nose: bool = false };

pub const Guard = struct { ticks: u16, holds: u8, then: Attack };

pub const Blast = struct {
    wait: u16,
    jitter: u16,
    hiss: u16,
    active: u16,
    vent: u16,
    turn: u16,
    cone: f32,
    depth: f32,
    harm: u8,
    soft: u8,
    hush_px: f32,
    hush_ticks: u16,
    ring: f32,
    ring_harm: u8,
};

pub const Beam = struct {
    range: f32,
    near: f32,
    prefer: f32,
    view: Vec2,
    lens: f32,
    plant: u16,
    count: u8,
    focus: u8,
    snow: u8,
    blink: u8,
    blink_ticks: u8,
    grace: u8,
    follow: f32,
    active: u16,
    cool: u16,
    length: f32,
    harm: u8,
    soft: u8,
    plan: u8,
    lead: f32,
    lead_most: f32,
    wake: f32,
};

pub const Lawn = struct {
    lone_px: f32,
    herd_px: f32,
    brake: u16,
    blind: u16,
    turn_ticks: u8,
};

pub const Freewheel = struct {
    speed: f32,
    ticks: u16,
    side: f32,
    slam_harm: u8,
    slam_poise: u8,
    hit_harm: u8,
    stun: u16,
};

pub const Shed = struct {
    speed: f32,
    reach: f32,
    ticks: u16,
    stray_harm: u8,
    self_harm: u8,
    recover: u16,
};

pub const Footing = struct {
    legs: u8,
    window: u8,
};

pub const Turnabout = struct { side: f32 };

pub const Decoy = struct {
    mouth_px: f32,
    mouth_out: f32,
    file: u16,
    weak: u8,
    jam: u16,
    knocked: f32,
};

pub const Heft = enum { small, big };

pub const CrabMove = enum(u8) { clamp, jab, spin };
pub const CollieMove = enum(u8) { nip, drive };

pub const KindRow = struct {
    hp: u8,
    poise: u8,
    rest: u8,
    back: u8 = 1,
    senses: Senses,
    size: f32 = 16,
    body: [4]f32,
    base: [4]f32,
    // px below the body's middle where its hits spark and its dust lands (not the base's middle)
    feet_dy: f32 = 8,
    // small ones Reach's rake drags and the Well Chain reels in; big ones the chain pulls you to
    heft: Heft = .small,
    // backs off a burning flare at night
    shies_light: bool = false,
    // its sounds fade with distance; grazer and crab ring at full
    sound_falls_off: bool = true,
    // how it stands against each status: weak takes a stack more, immune none
    resist: status.Resist = status.resist(.{}),
    attacks: []const Attack,
    guard: ?Guard = null,
    flip: u16 = 0,
    death: u16 = 0,
    run: f32 = 0.7,
    herd: types.Role = .none,
    blast: ?Blast = null,
    beam: ?Beam = null,
    lawn: ?Lawn = null,
    freewheel: ?Freewheel = null,
    shed: ?Shed = null,
    footing: ?Footing = null,
    turnabout: ?Turnabout = null,
    winding: bool = false,
    decoy: ?Decoy = null,

    pub fn attack(c: *const KindRow, k: u8) *const Attack {
        if (k < c.attacks.len) return &c.attacks[k];
        return &c.guard.?.then;
    }
};

pub const grazer: KindRow = .{
    .shies_light = true,
    .sound_falls_off = false,
    .hp = 4,
    .poise = 2,
    .rest = 90,
    .senses = .{ .spot = 72, .give_up = 150 },
    .body = .{ 2, 3, 12, 13 },
    .base = .{ 3, 10, 10, 6 },
    .attacks = &.{.{
        .reach = 36,
        .windup = 26,
        .lock = 13,
        .active = 10,
        .recover = 34,
        .speed = 2.6,
        .harm = 2,
    }},
};

const crab_clamp: Attack = .{
    .reach = 20,
    .windup = 20,
    .lock = 14,
    .active = 4,
    .gap = 22,
    .again = 6,
    .recover = 30,
    .speed = 0.5,
    .harm = 2,
    .claw = 10,
};

const crab_jab: Attack = .{
    .reach = 32,
    .windup = 18,
    .lock = 12,
    .active = 6,
    .recover = 24,
    .speed = 1,
    .harm = 2,
    .claw = 14,
};

const crab_spin: Attack = .{
    .reach = 0,
    .windup = 14,
    .lock = 10,
    .active = 16,
    .recover = 24,
    .speed = 1.5,
    .harm = 2,
    .claw = 4,
    .parry = false,
};

const collie_nip: Attack = .{
    .reach = 46,
    .windup = 18,
    .lock = 10,
    .active = 6,
    .recover = 20,
    .speed = 4,
    .harm = 1,
    .claw = 4,
};

const collie_drive: Attack = .{
    .reach = 66,
    .windup = 24,
    .lock = 16,
    .active = 20,
    .recover = 30,
    .speed = 2.6,
    .harm = 2,
    .claw = 4,
    .parry = false,
    .curve = 0.7,
};

pub const kinds = std.enums.EnumArray(Kind, KindRow).init(.{
    .grazer = kind_row(.{
        .senses = .{ .nose = true },
        .herd = .member,
        .lawn = Lawn{ .lone_px = 56, .herd_px = 96, .brake = 30, .blind = 60, .turn_ticks = 12 },
    }),
    .crab = kind_row(.{
        .resist = status.resist(.{
            // many little sprung legs: the cold mist stiffens the springs
            .slow = .weak,
            // the shell seals the cuts: the sap never gets in
            .poison = .immune,
            // one whole metal shell: the charge runs all over it
            .charge = .weak,
        }),
        .heft = .big,
        .hp = 10,
        .poise = 6,
        .back = 2,
        .size = 32,
        .body = .{ 6, 12, 20, 14 },
        .base = .{ 7, 19, 18, 8 },
        .attacks = &[_]Attack{ crab_clamp, crab_jab },
        .guard = Guard{ .ticks = 40, .holds = 4, .then = crab_spin },
        .flip = 75,
        .death = 30,
        .freewheel = Freewheel{
            .speed = 2,
            .ticks = 120,
            .side = 0.7,
            .slam_harm = 2,
            .slam_poise = 2,
            .hit_harm = 3,
            .stun = 30,
        },
    }),
    .collie = kind_row(.{
        // a lean runner: its lines run hot and carry the sap fast
        .resist = status.resist(.{ .poison = .weak }),
        .sound_falls_off = true,
        .hp = 6,
        .poise = 3,
        .senses = .{ .spot = 88, .give_up = 160, .nose = true },
        .size = 32,
        .body = .{ 6, 12, 20, 14 },
        .base = .{ 8, 20, 16, 6 },
        .attacks = &[_]Attack{ collie_nip, collie_drive },
        .death = 30,
        .run = 1.2,
        .back = 2,
        .herd = .leader,
        .shed = Shed{
            .speed = 1.9,
            .reach = 18,
            .ticks = 240,
            .stray_harm = 1,
            .self_harm = 1,
            .recover = 30,
        },
    }),
    .banger = kind_row(.{
        // a boiler built to hold fire inside it
        .resist = status.resist(.{ .burn = .immune }),
        .heft = .big,
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 10,
        .poise = 8,
        .size = 32,
        .body = .{ 10, 8, 12, 20 },
        .base = .{ 9, 25, 14, 6 },
        .attacks = &[_]Attack{banger_shove},
        .flip = 60,
        .death = 60,
        .blast = banger_blast,
        .turnabout = Turnabout{ .side = 0.7 },
    }),
    .tripod = kind_row(.{
        // three long jointed legs: the mist stiffens them, the grime clogs every knee
        .resist = status.resist(.{ .slow = .weak, .gunk = .weak }),
        .heft = .big,
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 8,
        .poise = 5,
        .back = 2,
        .senses = .{ .spot = 128, .give_up = 224 },
        .size = 48,
        .body = .{ 16, 6, 16, 38 },
        .base = .{ 17, 39, 14, 6 },
        .feet_dy = 17,
        .attacks = &[_]Attack{tripod_kick},
        .flip = 75,
        .death = 45,
        .run = 0.6,
        .beam = tripod_beam,
        .footing = Footing{ .legs = 2, .window = 90 },
    }),
    .kite = kind_row(.{
        // it rides the wind on its reel line: the mist sinks below it, no joints to foul, a cloth
        // sail catches fire at once, the line runs the charge to the ground
        .resist = status.resist(.{
            .slow = .immune,
            .gunk = .immune,
            .burn = .weak,
            .charge = .immune,
        }),
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 6,
        .poise = 3,
        .senses = .{ .spot = 96, .give_up = 160 },
        .size = 32,
        .body = .{ 9, 9, 14, 18 },
        .base = .{ 9, 23, 14, 6 },
        .attacks = &[_]Attack{kite_sweep},
        .run = 0.4,
        .winding = true,
    }),
    .pigeonhole = kind_row(.{
        .heft = .big,
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 9,
        .poise = 4,
        .back = 2,
        .senses = .{ .spot = 80, .give_up = 160 },
        .size = 32,
        .body = .{ 5, 2, 22, 26 },
        .base = .{ 7, 22, 18, 8 },
        .attacks = &[_]Attack{pigeon_post},
        .death = 30,
        .run = 0.5,
        .decoy = Decoy{
            .mouth_px = 18,
            .mouth_out = 14,
            .file = 40,
            .weak = 2,
            .jam = 40,
            .knocked = 0.8,
        },
    }),
});

// the wire sweeps the facing's wedge (Reel.sweeps); the reel only leans into it
const kite_sweep: Attack = .{
    .reach = 48,
    .windup = 20,
    .lock = 12,
    .active = 10,
    .recover = 24,
    .speed = 0.1,
    .harm = 2,
};

const pigeon_post: Attack = .{
    .reach = 32,
    .windup = 28,
    .lock = 18,
    .active = 8,
    .recover = 30,
    .speed = 0.5,
    .harm = 2,
    // body 11 + lunge 4 fall 12 short of a player's feet at reach; 6 spare (test_pigeonhole)
    .claw = 18,
    .parry = false,
};

const tripod_kick: Attack = .{
    .reach = 24,
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 24,
    .speed = 0.6,
    .harm = 1,
    .claw = 10,
};

const tripod_beam: Beam = .{
    .range = 144,
    .near = 48,
    .prefer = 96,
    .view = .{ 152, 82 },
    .lens = 36,
    .plant = 8,
    .count = 150,
    .focus = 90,
    .snow = 126,
    .blink = 136,
    .blink_ticks = 2,
    .grace = 8,
    .follow = 2.0,
    .active = 6,
    .cool = 90,
    .length = 160,
    .harm = 3,
    .soft = 2,
    .plan = 12,
    .lead = 30,
    .lead_most = 48,
    .wake = 32,
};

const banger_shove: Attack = .{
    .reach = 22,
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 22,
    .speed = 0.5,
    .harm = 1,
    .claw = 6,
};

const banger_blast: Blast = .{
    .wait = 174,
    .jitter = 60,
    .hiss = 60,
    .active = 6,
    .vent = 40,
    .turn = 20,
    .cone = 90,
    .depth = 72,
    .harm = 2,
    .soft = 4,
    .hush_px = 160,
    .hush_ticks = 1200,
    .ring = 48,
    .ring_harm = 1,
};

pub fn kind_row(comptime deltas: anytype) KindRow {
    const c = over(KindRow, grazer, deltas);
    if (c.hp == 0) @compileError("born down: hp 0");
    if (c.poise == 0 or c.rest == 0) @compileError("a poise bar or a rest of 0");
    if (c.back == 0) @compileError("a back that takes no poise");
    if (c.run <= 0) @compileError("a chase that never moves");
    const s = c.senses;
    var near: f32 = 0;
    for (c.attacks) |a| {
        if (!(near < a.reach)) @compileError("reaches out of order: 0 < reach < the next");
        near = a.reach;
        check(a);
        if (!a.parry and a.windup < roll_only_told) @compileError("a roll only attack told short");
    }
    const ordered = near < s.spot and s.spot < s.give_up and s.give_up <= band_padding_px;
    if (!(c.attacks.len > 0 and ordered))
        @compileError("ranges out of order: reach < spot < give up <= the load padding");
    if (c.guard) |g| {
        if (g.ticks == 0 or g.holds == 0) @compileError("a guard that holds nothing");
        check(g.then);
    }
    for ([_][4]f32{ c.body, c.base }) |b| {
        if (b[2] <= 0 or b[3] <= 0 or b[0] < 0 or b[1] < 0 or
            b[0] + b[2] > c.size or b[1] + b[3] > c.size)
            @compileError("a box empty or outside the sprite");
    }
    if (c.blast) |b| {
        if (b.hiss == 0 or b.active == 0 or b.vent == 0 or b.turn == 0 or b.wait == 0)
            @compileError("a blast without its telegraph, bang, vent, turn or wait");
        if (b.harm == 0 or b.soft == 0 or !(b.cone > 0 and b.cone < 360 and b.depth > 0))
            @compileError("a blast that never hurts or a cone out of range");
        if (b.ring_harm > 0 and !(c.death > 0 and b.ring > 0)) @compileError("a ring untold");
        if (c.guard != null) @compileError("a blast kind braces, it does not tuck");
    }
    if (c.beam) |b| {
        if (c.blast != null or c.guard != null) @compileError("a beam kind only counts");
        if (!(b.focus < b.snow and b.snow < b.count and b.count - b.snow >= roll_only_told))
            @compileError("a burst told short: roll only from the snow, 20 ticks or more");
        if (!(b.blink > b.snow and b.blink + b.blink_ticks + 3 <= b.count))
            @compileError("the blink outside the snow or too late to roll on");
        if (!(b.grace > 0 and b.grace < b.count - b.snow)) @compileError("a grace past the snow");
        if (!(c.attacks[0].reach < b.near and b.near < b.prefer and b.prefer < b.range and
            b.range <= c.senses.give_up and c.senses.spot <= b.range))
            @compileError("beam ranges out of order: kick < near < prefer < range");
        if (b.range > sight.reach * 16 + 16) @compileError("a lock past what the search sees");
        if (b.active == 0 or b.cool == 0 or b.harm == 0 or b.plan == 0 or b.plant == 0)
            @compileError("a beam that never plants, bursts, hurts, cools or plans");
    }
    if (c.lawn) |l| {
        if (!(l.lone_px > 0 and l.lone_px < l.herd_px and l.herd_px < band_padding_px))
            @compileError("lawns out of order: lone < herd < the load padding");
        if (l.brake == 0 or l.blind == 0 or l.turn_ticks == 0)
            @compileError("a lawn without its brake, blind or turn time");
        if (l.blind < roll_only_told) @compileError("a blind opening told short");
    }
    if (c.freewheel) |f| {
        if (c.guard == null) @compileError("a freewheel needs a tucked shell");
        if (f.speed <= 0 or f.ticks == 0 or !(f.side > 0 and f.side < 1))
            @compileError("a roll that never moves or a side out of range");
        if (f.slam_harm == 0 or f.hit_harm <= f.slam_harm or f.stun == 0)
            @compileError("a roll into the player must hurt more than a slam");
    }
    if (c.shed) |d| {
        if (c.herd != .leader) @compileError("only a herd leader sheds");
        if (d.speed <= c.run or d.reach <= 0 or d.ticks == 0 or d.recover == 0)
            @compileError("a fetch slower than the chase or without reach, time or recover");
        if (d.stray_harm == 0 or d.self_harm == 0) @compileError("a drive that hurts no one");
        if (c.back < 2) @compileError("a fetching collie shows its back: back must be 2 or more");
    }
    if (c.footing) |f| {
        if (c.beam == null or f.legs < 2 or f.window == 0)
            @compileError("footing needs legs to knock: 2 or more in a window");
    }
    if (c.decoy) |d| {
        if (c.attacks.len != 1 or c.attacks[0].parry or c.guard != null)
            @compileError("a decoy kind has one post, told roll only, and no tuck");
        const reach = c.attacks[0].reach;
        if (!(d.mouth_px > 0 and d.mouth_out >= 0 and d.mouth_out + d.mouth_px <= reach))
            @compileError("the V past the post's reach or empty");
        if (d.file < roll_only_told or d.jam < roll_only_told or d.weak < 2 or c.back < 2)
            @compileError("a filing or jam opening told short or a slot grid not weak");
        if (d.knocked <= 0) @compileError("a jam that every drift sets off");
    }
    if (c.turnabout) |t| {
        if (c.blast == null or !(t.side > 0 and t.side < 1))
            @compileError("turnabout needs a blast and a side in range");
    }
    return c;
}

fn check(comptime a: Attack) void {
    if (a.windup == 0 or a.lock > a.windup) @compileError("an attack without its telegraph");
    if (a.active == 0 or a.speed <= 0 or a.harm == 0) @compileError("an attack that never hurts");
    if ((a.gap == 0) != (a.again == 0)) @compileError("a second snap without its gap");
    if (a.recover == 0) @compileError("an attack without its opening");
}

fn over(comptime T: type, comptime from: T, comptime deltas: anytype) T {
    var out = from;
    for (std.meta.fieldNames(@TypeOf(deltas))) |f| {
        const d = @field(deltas, f);
        const F = @FieldType(T, f);
        @field(out, f) = if (@typeInfo(F) == .@"struct") over(F, @field(from, f), d) else d;
    }
    return out;
}

pub fn pick_for(comptime c: KindRow, dist: f32) ?u8 {
    inline for (c.attacks, 0..) |a, k| if (dist < a.reach) return k;
    return null;
}
