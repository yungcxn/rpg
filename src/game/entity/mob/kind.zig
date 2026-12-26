//! the rows of the mob kinds, checked at comptime

const std = @import("std");
const game_fight_status = @import("../../fight/status.zig");
const recipe = @import("recipe");
const entity_mob = @import("../mob.zig");
const world_grid = @import("../../world/grid.zig");
const fixed = @import("engine:fixed.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

const roll_only_told = 20;

// lengths and speeds (a tick) in subpixels (engine/fixed.zig); boxes and sizes in whole px
pub const Attack = struct {
    reach: i32,
    windup: u16,
    lock: u16,
    active: u16,
    gap: u16 = 0,
    again: u16 = 0,
    recover: u16,
    speed: i32,
    harm: u16,
    claw: i32 = 0,
    parry: bool = true,
    curve: f32 = 0,
    // not picked nearer than this
    from: i32 = 0,
    // ticks before it is picked again (Own.rest)
    rest: u16 = 0,
    // it throws (system/fight/mob/): what flies strikes, the body does not
    thrown: bool = false,
    // not picked with none left on its row's count (Own.count): it takes one off
    spends: bool = false,
    // what a body's blow leaves on the player it hurt, a stack of it
    leaves: ?game_fight_status.Kind = null,
};

// a nose smells the player's scent downwind (Clouds.zig: Tracked)
const Senses = struct { spot: i32, give_up: i32, nose: bool = false };

pub const Guard = struct { ticks: u16, holds: u8, then: Attack };

pub const Blast = struct {
    wait: u16,
    jitter: u16,
    hiss: u16,
    active: u16,
    vent: u16,
    turn: u16,
    cone: f32,
    depth: i32,
    harm: u16,
    soft: u8,
    hush: i32,
    hush_ticks: u16,
    ring: i32,
    ring_harm: u16,
};

pub const Beam = struct {
    range: i32,
    near: i32,
    prefer: i32,
    view: @Vector(2, i32),
    lens: i32,
    plant: u16,
    count: u8,
    focus: u8,
    snow: u8,
    blink: u8,
    blink_ticks: u8,
    grace: u8,
    follow: i32,
    active: u16,
    cool: u16,
    length: i32,
    harm: u16,
    soft: u8,
    plan: u8,
    // ticks of the target's drift the lookout leads it by
    lead: i32,
    lead_most: i32,
    wake: i32,
};

pub const Lawn = struct {
    lone: i32,
    herd: i32,
    brake: u16,
    blind: u16,
    turn_ticks: u8,
};

pub const Freewheel = struct {
    // whole px a tick (mob/Roll.zig)
    speed: i32,
    ticks: u16,
    // the side's edge as a cos times `one` (mob/special.zig side_of)
    side: i32,
    slam_harm: u16,
    slam_poise: u8,
    hit_harm: u16,
    stun: u16,
};

pub const Shed = struct {
    speed: i32,
    reach: i32,
    ticks: u16,
    stray_harm: u16,
    self_harm: u16,
    recover: u16,
};

pub const Footing = struct {
    legs: u8,
    window: u8,
};

// side: the side's edge as a cos times `one` (mob/special.zig side_of)
pub const Turnabout = struct { side: i32 };

pub const Decoy = struct {
    mouth: i32,
    mouth_out: i32,
    file: u16,
    weak: u8,
    jam: u16,
    knocked: i32,
};

const Heft = enum { small, big };

pub const KindRow = struct {
    hp: u16,
    poise: u8,
    rest: u8,
    back: u8 = 1,
    senses: Senses,
    size: i32 = 16,
    body: [4]i32,
    base: [4]i32,
    // px below the body's middle where its hits spark and its dust lands (not the base's middle)
    feet_dy: i32 = 8,
    // small ones Reach's rake drags and the Well Chain reels in; big ones the chain pulls you to
    heft: Heft = .small,
    // backs off a burning flare at night
    shies_light: bool = false,
    // its sounds fade with distance; grazer and crab ring at full
    sound_falls_off: bool = true,
    // how it stands against each status: weak takes a stack more, immune none
    resist: game_fight_status.Resist = game_fight_status.resist(.{}),
    attacks: []const Attack,
    guard: ?Guard = null,
    flip: u16 = 0,
    death: u16 = 0,
    wreck_sound: recipe.Id = .scrap,
    // a blow its body turns aside rings with this
    clink_sound: recipe.Id = .clink,
    // gunked it fails its attack with this
    misfire_sound: recipe.Id = .gunk_misfire,
    // what its cuts bleed: every machine oil
    bleeds: particle_kind.Bleed = .oil,
    run: i32 = fixed.sub(0.7),
    herd: entity_mob.Role = .none,
    blast: ?Blast = null,
    beam: ?Beam = null,
    lawn: ?Lawn = null,
    freewheel: ?Freewheel = null,
    shed: ?Shed = null,
    footing: ?Footing = null,
    turnabout: ?Turnabout = null,
    winding: bool = false,
    decoy: ?Decoy = null,
    // it keeps a row of its own between ticks (mob/Own.zig)
    own: bool = false,
    // a px up or down counts as so many across to its reach, and its claw goes so much shorter
    // there: a tall body's blow as it is drawn; past 1 it all counts from its feet
    steep: i32 = 1,

    /// one of its attacks rests between two of it
    pub fn rests(self: *const KindRow) bool {
        for (self.attacks) |of| if (of.rest > 0) return true;
        return false;
    }

    pub fn attack(self: *const KindRow, pick: u8) *const Attack {
        if (pick < self.attacks.len) return &self.attacks[pick];
        return &self.guard.?.then;
    }
};

// the row every kind starts from: kind_row lays a kind's own fields over it
pub const base: KindRow = .{
    .shies_light = true,
    .sound_falls_off = false,
    .hp = 40,
    .poise = 2,
    .rest = 90,
    .senses = .{ .spot = fixed.sub(72), .give_up = fixed.sub(150) },
    .body = .{ 2, 3, 12, 13 },
    .base = .{ 3, 10, 10, 6 },
    .attacks = &.{.{
        .reach = fixed.sub(36),
        .windup = 26,
        .lock = 13,
        .active = 10,
        .recover = 34,
        .speed = fixed.sub(2.6),
        .harm = 20,
    }},
};

pub const table = table: {
    var out: std.enums.EnumArray(entity_mob.Kind, KindRow) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| out.set(kind, entity_mob.kind_file(kind).row);
    break :table out;
};

pub fn kind_row(comptime deltas: anytype) KindRow {
    const kind = over(KindRow, base, deltas);
    if (kind.hp == 0) @compileError("born down: hp 0");
    if (kind.poise == 0 or kind.rest == 0) @compileError("a poise bar or a rest of 0");
    if (kind.back == 0) @compileError("a back that takes no poise");
    if (kind.run <= 0) @compileError("a chase that never moves");
    check_units(kind);

    const senses = kind.senses;
    var near: i32 = 0;
    for (kind.attacks) |attack| {
        if (!(near < attack.reach)) @compileError("reaches out of order: 0 < reach < the next");
        near = attack.reach;
        check(attack);
        if (attack.from >= attack.reach) @compileError("an attack nothing is far enough for");
        if (attack.rest > 0 and !kind.own) @compileError("a rest needs the mob's own row");
        const told_short = !attack.parry and attack.windup < roll_only_told;
        if (told_short) @compileError("a roll only attack told short");
    }
    const in_padding = senses.give_up <= entity_mob.band_padding_px * fixed.one;
    const ordered = near < senses.spot and senses.spot < senses.give_up and in_padding;
    if (!(kind.attacks.len > 0 and ordered))
        @compileError("ranges out of order: reach < spot < give up <= the load padding");
    if (kind.guard) |guard| {
        if (guard.ticks == 0 or guard.holds == 0) @compileError("a guard that holds nothing");
        check(guard.then);
    }
    for ([_][4]i32{ kind.body, kind.base }) |box| {
        const empty = box[2] <= 0 or box[3] <= 0;
        const before_sprite = box[0] < 0 or box[1] < 0;
        const past_sprite = box[0] + box[2] > kind.size or box[1] + box[3] > kind.size;
        if (empty or before_sprite or past_sprite)
            @compileError("a box empty or outside the sprite");
    }

    if (kind.steep < 1) @compileError("a reach up and down longer than across");
    const own_reach = kind.blast != null or kind.beam != null or kind.herd != .none;
    if (kind.steep > 1 and own_reach) @compileError("only the plain chase reads steep");
    if (kind.blast) |blast| check_blast(kind, blast);
    if (kind.beam) |beam| check_beam(kind, beam);
    if (kind.lawn) |lawn| {
        const lawns_ordered = lawn.lone > 0 and lawn.lone < lawn.herd and
            lawn.herd < entity_mob.band_padding_px * fixed.one;
        if (!lawns_ordered) @compileError("lawns out of order: lone < herd < the load padding");
        const timed = lawn.brake > 0 and lawn.blind > 0 and lawn.turn_ticks > 0;
        if (!timed) @compileError("a lawn without its brake, blind or turn time");
        if (lawn.blind < roll_only_told) @compileError("a blind opening told short");
    }
    if (kind.freewheel) |freewheel| {
        if (kind.guard == null) @compileError("a freewheel needs a tucked shell");
        const side_in_range = freewheel.side > 0 and freewheel.side < fixed.one;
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
        const mouth_ok = decoy.mouth > 0 and decoy.mouth_out >= 0 and
            decoy.mouth_out + decoy.mouth <= reach;
        if (!mouth_ok) @compileError("the V past the post's reach or empty");
        const openings_told = decoy.file >= roll_only_told and decoy.jam >= roll_only_told;
        const weak_slots = decoy.weak >= 2 and kind.back >= 2;
        if (!openings_told or !weak_slots)
            @compileError("a filing or jam opening told short or a slot grid not weak");
        if (decoy.knocked <= 0) @compileError("a jam that every drift sets off");
    }
    if (kind.turnabout) |turnabout| {
        const side_in_range = turnabout.side > 0 and turnabout.side < fixed.one;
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
    if (beam.range > fixed.sub(world_grid.Sight.reach * 16 + 16))
        @compileError("a lock past what the search sees");
    const fires = beam.active > 0 and beam.cool > 0 and beam.harm > 0;
    const plans = beam.plan > 0 and beam.plant > 0;
    if (!fires or !plans) @compileError("a beam that never plants, bursts, hurts, cools or plans");
}

// a length under 1 px or a speed under 0.1 px a tick is a literal left in px: engine_fixed.sub
fn check_units(comptime kind: KindRow) void {
    const lengths = .{ kind.senses.spot, kind.senses.give_up };
    const speeds = .{kind.run};
    inline for (lengths) |length| fixed.check_length(length);
    inline for (speeds) |speed| fixed.check_speed(speed);
    for (kind.attacks) |attack| check_attack_units(attack);
    if (kind.guard) |guard| check_attack_units(guard.then);
    if (kind.blast) |blast| inline for (.{ blast.depth, blast.hush, blast.ring }) |length| {
        fixed.check_length(length);
    };
    if (kind.beam) |beam| {
        const beam_lengths = .{
            beam.range, beam.near,   beam.prefer,    beam.view[0], beam.view[1],
            beam.lens,  beam.length, beam.lead_most, beam.wake,
        };
        inline for (beam_lengths) |length| fixed.check_length(length);
        fixed.check_speed(beam.follow);
    }
    if (kind.lawn) |lawn| inline for (.{ lawn.lone, lawn.herd }) |length| {
        fixed.check_length(length);
    };
    if (kind.shed) |shed| {
        fixed.check_length(shed.reach);
        fixed.check_speed(shed.speed);
    }
    if (kind.decoy) |decoy| {
        inline for (.{ decoy.mouth, decoy.mouth_out }) |length| {
            fixed.check_length(length);
        }
        fixed.check_speed(decoy.knocked);
    }
}

fn check_attack_units(comptime attack: Attack) void {
    inline for (.{ attack.reach, attack.claw, attack.from }) |length| fixed.check_length(length);
    fixed.check_speed(attack.speed);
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

pub fn pick_for(comptime kind: KindRow, dist: i32) ?u8 {
    inline for (kind.attacks, 0..) |attack, k| if (dist < attack.reach) return k;
    return null;
}
