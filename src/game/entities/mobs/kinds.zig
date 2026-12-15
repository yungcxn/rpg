//! the rows of the mob kinds, checked at comptime

const std = @import("std");
const fight_status = @import("../../fight/status.zig");
const types = @import("types.zig");
const world_grid = @import("../../world/grid.zig");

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
    harm: u16,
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
    harm: u16,
    soft: u8,
    hush_px: f32,
    hush_ticks: u16,
    ring: f32,
    ring_harm: u16,
};

pub const Beam = struct {
    range: f32,
    near: f32,
    prefer: f32,
    view: @Vector(2, f32),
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
    harm: u16,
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
    slam_harm: u16,
    slam_poise: u8,
    hit_harm: u16,
    stun: u16,
};

pub const Shed = struct {
    speed: f32,
    reach: f32,
    ticks: u16,
    stray_harm: u16,
    self_harm: u16,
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
    hp: u16,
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
    resist: fight_status.Resist = fight_status.resist(.{}),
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

    pub fn attack(self: *const KindRow, pick: u8) *const Attack {
        if (pick < self.attacks.len) return &self.attacks[pick];
        return &self.guard.?.then;
    }
};

pub const grazer: KindRow = .{
    .shies_light = true,
    .sound_falls_off = false,
    .hp = 40,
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
        .harm = 20,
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
    .harm = 20,
    .claw = 10,
};

const crab_jab: Attack = .{
    .reach = 32,
    .windup = 18,
    .lock = 12,
    .active = 6,
    .recover = 24,
    .speed = 1,
    .harm = 20,
    .claw = 14,
};

const crab_spin: Attack = .{
    .reach = 0,
    .windup = 14,
    .lock = 10,
    .active = 16,
    .recover = 24,
    .speed = 1.5,
    .harm = 20,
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
    .harm = 10,
    .claw = 4,
};

const collie_drive: Attack = .{
    .reach = 66,
    .windup = 24,
    .lock = 16,
    .active = 20,
    .recover = 30,
    .speed = 2.6,
    .harm = 20,
    .claw = 4,
    .parry = false,
    .curve = 0.7,
};

pub const table = std.enums.EnumArray(types.Kind, KindRow).init(.{
    .grazer = kind_row(.{
        .senses = .{ .nose = true },
        .herd = .member,
        .lawn = Lawn{ .lone_px = 56, .herd_px = 96, .brake = 30, .blind = 60, .turn_ticks = 12 },
    }),
    .crab = kind_row(.{
        .resist = fight_status.resist(.{
            // many little sprung legs: the cold mist stiffens the springs
            .slow = .weak,
            // the shell seals the cuts: the poison never gets in
            .poison = .immune,
            // one whole metal shell: the charge runs all over it
            .charge = .weak,
        }),
        .heft = .big,
        .hp = 100,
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
            .slam_harm = 20,
            .slam_poise = 2,
            .hit_harm = 30,
            .stun = 30,
        },
    }),
    .collie = kind_row(.{
        // a lean runner: its lines run hot and carry the poison fast
        .resist = fight_status.resist(.{ .poison = .weak }),
        .sound_falls_off = true,
        .hp = 60,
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
            .stray_harm = 10,
            .self_harm = 10,
            .recover = 30,
        },
    }),
    .banger = kind_row(.{
        // a boiler built to hold fire inside it
        .resist = fight_status.resist(.{ .burn = .immune }),
        .heft = .big,
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 100,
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
        .resist = fight_status.resist(.{ .slow = .weak, .gunk = .weak }),
        .heft = .big,
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 80,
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
        .resist = fight_status.resist(.{
            .slow = .immune,
            .gunk = .immune,
            .burn = .weak,
            .charge = .immune,
        }),
        .shies_light = false,
        .sound_falls_off = true,
        .hp = 60,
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
        .hp = 90,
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
    .harm = 20,
};

const pigeon_post: Attack = .{
    .reach = 32,
    .windup = 28,
    .lock = 18,
    .active = 8,
    .recover = 30,
    .speed = 0.5,
    .harm = 20,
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
    .harm = 10,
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
    .harm = 30,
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
    .harm = 10,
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
    .harm = 20,
    .soft = 4,
    .hush_px = 160,
    .hush_ticks = 1200,
    .ring = 48,
    .ring_harm = 10,
};

pub fn kind_row(comptime deltas: anytype) KindRow {
    const kind = over(KindRow, grazer, deltas);
    if (kind.hp == 0) @compileError("born down: hp 0");
    if (kind.poise == 0 or kind.rest == 0) @compileError("a poise bar or a rest of 0");
    if (kind.back == 0) @compileError("a back that takes no poise");
    if (kind.run <= 0) @compileError("a chase that never moves");

    const senses = kind.senses;
    var near: f32 = 0;
    for (kind.attacks) |attack| {
        if (!(near < attack.reach)) @compileError("reaches out of order: 0 < reach < the next");
        near = attack.reach;
        check(attack);
        const told_short = !attack.parry and attack.windup < roll_only_told;
        if (told_short) @compileError("a roll only attack told short");
    }
    const in_padding = senses.give_up <= types.band_padding_px;
    const ordered = near < senses.spot and senses.spot < senses.give_up and in_padding;
    if (!(kind.attacks.len > 0 and ordered))
        @compileError("ranges out of order: reach < spot < give up <= the load padding");
    if (kind.guard) |guard| {
        if (guard.ticks == 0 or guard.holds == 0) @compileError("a guard that holds nothing");
        check(guard.then);
    }
    for ([_][4]f32{ kind.body, kind.base }) |box| {
        const empty = box[2] <= 0 or box[3] <= 0;
        const before_sprite = box[0] < 0 or box[1] < 0;
        const past_sprite = box[0] + box[2] > kind.size or box[1] + box[3] > kind.size;
        if (empty or before_sprite or past_sprite)
            @compileError("a box empty or outside the sprite");
    }

    if (kind.blast) |blast| check_blast(kind, blast);
    if (kind.beam) |beam| check_beam(kind, beam);
    if (kind.lawn) |lawn| {
        const lawns_ordered = lawn.lone_px > 0 and lawn.lone_px < lawn.herd_px and
            lawn.herd_px < types.band_padding_px;
        if (!lawns_ordered) @compileError("lawns out of order: lone < herd < the load padding");
        const timed = lawn.brake > 0 and lawn.blind > 0 and lawn.turn_ticks > 0;
        if (!timed) @compileError("a lawn without its brake, blind or turn time");
        if (lawn.blind < roll_only_told) @compileError("a blind opening told short");
    }
    if (kind.freewheel) |freewheel| {
        if (kind.guard == null) @compileError("a freewheel needs a tucked shell");
        const side_in_range = freewheel.side > 0 and freewheel.side < 1;
        const moves = freewheel.speed > 0 and freewheel.ticks > 0;
        if (!moves or !side_in_range)
            @compileError("a roll that never moves or a side out of range");
        const hit_hurts_more = freewheel.hit_harm > freewheel.slam_harm;
        if (freewheel.slam_harm == 0 or !hit_hurts_more or freewheel.stun == 0)
            @compileError("a roll into the player must hurt more than a slam");
    }
    if (kind.shed) |shed| {
        if (kind.herd != .leader) @compileError("only a herd leader sheds");
        const outruns = shed.speed > kind.run and shed.reach > 0;
        const timed = shed.ticks > 0 and shed.recover > 0;
        if (!outruns or !timed)
            @compileError("a fetch slower than the chase or without reach, time or recover");
        if (shed.stray_harm == 0 or shed.self_harm == 0) @compileError("a drive that hurts no one");
        if (kind.back < 2) @compileError("a fetching collie shows its back: back 2 or more");
    }
    if (kind.footing) |footing| {
        const knockable = kind.beam != null and footing.legs >= 2 and footing.window > 0;
        if (!knockable) @compileError("footing needs legs to knock: 2 or more in a window");
    }
    if (kind.decoy) |decoy| {
        const one_post = kind.attacks.len == 1 and !kind.attacks[0].parry;
        if (!one_post or kind.guard != null)
            @compileError("a decoy kind has one post, told roll only, and no tuck");
        const reach = kind.attacks[0].reach;
        const mouth_ok = decoy.mouth_px > 0 and decoy.mouth_out >= 0 and
            decoy.mouth_out + decoy.mouth_px <= reach;
        if (!mouth_ok) @compileError("the V past the post's reach or empty");
        const openings_told = decoy.file >= roll_only_told and decoy.jam >= roll_only_told;
        const weak_slots = decoy.weak >= 2 and kind.back >= 2;
        if (!openings_told or !weak_slots)
            @compileError("a filing or jam opening told short or a slot grid not weak");
        if (decoy.knocked <= 0) @compileError("a jam that every drift sets off");
    }
    if (kind.turnabout) |turnabout| {
        const side_in_range = turnabout.side > 0 and turnabout.side < 1;
        if (kind.blast == null or !side_in_range)
            @compileError("turnabout needs a blast and a side in range");
    }
    return kind;
}

fn check_blast(comptime kind: KindRow, comptime blast: Blast) void {
    const told = blast.hiss > 0 and blast.active > 0 and blast.vent > 0;
    const paced = blast.turn > 0 and blast.wait > 0;
    if (!told or !paced) @compileError("a blast without its telegraph, bang, vent, turn or wait");
    const hurts = blast.harm > 0 and blast.soft > 0;
    const cone_ok = blast.cone > 0 and blast.cone < 360 and blast.depth > 0;
    if (!hurts or !cone_ok) @compileError("a blast that never hurts or a cone out of range");
    const ring_told = kind.death > 0 and blast.ring > 0;
    if (blast.ring_harm > 0 and !ring_told) @compileError("a ring untold");
    if (kind.guard != null) @compileError("a blast kind braces, it does not tuck");
}

fn check_beam(comptime kind: KindRow, comptime beam: Beam) void {
    if (kind.blast != null or kind.guard != null) @compileError("a beam kind only counts");
    const snow_told = beam.count - beam.snow >= roll_only_told;
    if (!(beam.focus < beam.snow and beam.snow < beam.count and snow_told))
        @compileError("a burst told short: roll only from the snow, 20 ticks or more");
    const blink_in_time = beam.blink + beam.blink_ticks + 3 <= beam.count;
    if (!(beam.blink > beam.snow and blink_in_time))
        @compileError("the blink outside the snow or too late to roll on");
    const grace_ok = beam.grace > 0 and beam.grace < beam.count - beam.snow;
    if (!grace_ok) @compileError("a grace past the snow");
    const kick_first = kind.attacks[0].reach < beam.near;
    const ranges_ordered = beam.near < beam.prefer and beam.prefer < beam.range;
    const seen_in_range = beam.range <= kind.senses.give_up and kind.senses.spot <= beam.range;
    if (!(kick_first and ranges_ordered and seen_in_range))
        @compileError("beam ranges out of order: kick < near < prefer < range");
    if (beam.range > world_grid.Sight.reach * 16 +
        16) @compileError("a lock past what the search sees");
    const fires = beam.active > 0 and beam.cool > 0 and beam.harm > 0;
    const plans = beam.plan > 0 and beam.plant > 0;
    if (!fires or !plans) @compileError("a beam that never plants, bursts, hurts, cools or plans");
}

fn check(comptime attack: Attack) void {
    const told = attack.windup > 0 and attack.lock <= attack.windup;
    if (!told) @compileError("an attack without its telegraph");
    const hurts = attack.active > 0 and attack.speed > 0 and attack.harm > 0;
    if (!hurts) @compileError("an attack that never hurts");
    if ((attack.gap == 0) != (attack.again == 0)) @compileError("a second snap without its gap");
    if (attack.recover == 0) @compileError("an attack without its opening");
}

fn over(comptime T: type, comptime from: T, comptime deltas: anytype) T {
    var out = from;
    for (std.meta.fieldNames(@TypeOf(deltas))) |field| {
        const delta = @field(deltas, field);
        const Field = @FieldType(T, field);
        const nested = @typeInfo(Field) == .@"struct";
        @field(out, field) = if (nested) over(Field, @field(from, field), delta) else delta;
    }
    return out;
}

pub fn pick_for(comptime kind: KindRow, dist: f32) ?u8 {
    inline for (kind.attacks, 0..) |attack, k| if (dist < attack.reach) return k;
    return null;
}
