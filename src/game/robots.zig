// rogue robots from the old world: they patrol near home, spot the player, chase, and
// telegraph an attack (the eye glows and a servo whines through its wind up; the aim follows
// for its `lock` ticks, then holds, so a roll or a step aside dodges it). after an attack
// they stand open for a moment. a hit takes hp by the move's damage (the row's hp of it puts
// one down) and chips its poise bar: a chipped robot goes on (a wind up, a lunge), a broken
// bar staggers it into the open state a parried lunge leaves (`open_ticks`, a riposte; a kind
// with `flip` lies on its back instead), and a bar left alone its `rest` ticks is whole again.
// a kind with a guard tucks on a chain's second hit (front hits under its hold clink off),
// then strikes back. down or left alone, they are back at home once the player is far away.
// a leading kind (the collie) herds the grazers near its home: they wander around it and
// attack only when it whistles them in, one machine of a herd at a time; it attacks from the
// spot that puts the player between it and its herd. downed, its herd scatters.
// struct of arrays with a kind each, the kind's numbers a comptime row (`creatures`),
// deterministic (wandering from a hash of the tick).
const std = @import("std");
const world_mod = @import("world.zig");

pub const max = 16;
pub const State = enum(u8) {
    patrol,
    alert,
    chase,
    windup,
    lunge,
    recover,
    stagger,
    open,
    down,
    // between an attack's two snaps, then the second
    gap,
    again,
    // tucked after a chain's second hit
    guard,
    // its bar broken: on its back, open to a riposte
    flipped,
    // a blast kind: braced on its spot waiting its clock, the hiss (its wind up), the bang,
    // the vent after it (soft), the quarter turn
    brace,
    hiss,
    bang,
    vent,
    turn,
};
pub const Kind = enum { grazer, crab, collie, banger };

// it starts `reach` px from the player (the guard's attack: when the guard ends) and winds up,
// the aim following for its first `lock` ticks; then it flies `active` ticks at `speed` px a
// tick, snaps again `gap` ticks later for `again` ticks if it has a second snap, and recovers.
// it hits with its body stretched `claw` px toward the aim: `harm` half hearts; a parry turns
// it aside unless it is roll only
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
};

// px from the player: it spots them this close, gives up the chase this far
pub const Senses = struct { spot: f32, give_up: f32 };

// tucked `ticks`: a hit from the front taking less than `holds` poise clinks off; then `then`
pub const Guard = struct { ticks: u16, holds: u8, then: Attack };

// a kind that braces on its spot and fires on its own clock, never aimed: braced `wait`
// ticks (plus up to `jitter`) it hisses `hiss` ticks, bangs `active` ticks (a cone `cone`
// degrees wide and `depth` px deep along its braced face: `harm` half hearts, and every other
// machine in it takes the harm and its whole bar), vents `vent` ticks (a hit then takes
// `soft` times its poise), then turns its face a quarter clockwise in `turn` ticks. the birds
// within `hush_px` keep quiet `hush_ticks` after a bang; quiet (the night) it stays braced.
// its death hisses the row's death ticks, then rings `ring` px around (`ring_harm`)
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

// a kind: its hp, its poise bar and the quiet ticks before a chipped one is whole (a hit from
// behind takes `back` times its poise), the boxes in its `size` px square sprite box (it is
// hit with its body, walks on its base), its attacks (the first whose reach the player is
// in), its guard, its ticks on its back when the bar breaks (0: it stands open) and the ticks
// its death plays (the drawing's clock)
pub const Creature = struct {
    hp: u8,
    poise: u8,
    rest: u8,
    back: u8 = 1,
    senses: Senses,
    size: f32 = 16,
    body: [4]f32,
    base: [4]f32,
    attacks: []const Attack,
    guard: ?Guard = null,
    flip: u16 = 0,
    death: u16 = 0,
    // px a tick it chases at
    run: f32 = 0.7,
    // it leads the grazers near its home (`herd_join` px) as its herd
    leads: bool = false,
    blast: ?Blast = null,

    // attack k: its own, past them the guard's
    pub fn attack(c: *const Creature, k: u8) *const Attack {
        if (k < c.attacks.len) return &c.attacks[k];
        return &c.guard.?.then;
    }
};

// an old lawn bot gone wild: one light hit chips its bar, the second (or a greatsword light,
// any heavy, the howl) breaks it, so a short chain still stuns
const grazer: Creature = .{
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

// a wreck crab (kb/creatures.txt A, it teaches poise and not to mash): a jab from range, up
// close a double clamp whose gap outlasts a roll (parry it); a chain's second hit tucks it
// (front lights clink off), then its shell spins (roll only); from behind a hit takes its bar
// twice; broken, it lies on its back. a 32 px box: the claw reaches past the shell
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

// the collie (kb/enemy-concepts.txt 3.5, the drover; it leads the grazer herd): its attacks
// hardly hurt, they move the player (a hurt knocks away from it, toward its herd). the nip
// darts 24 px out of the herding crouch (parry it); a player stepping off its line meets the
// drive, a 52 px run (roll only, told by a snow lamp)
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
};

pub const creatures = std.enums.EnumArray(Kind, Creature).init(.{
    .grazer = creature(.{}),
    .crab = creature(.{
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
    }),
    .collie = creature(.{
        .hp = 6,
        .poise = 3,
        .senses = .{ .spot = 88, .give_up = 160 },
        .size = 32,
        .body = .{ 6, 12, 20, 14 },
        .base = .{ 8, 20, 16, 6 },
        .attacks = &[_]Attack{ collie_nip, collie_drive },
        .death = 30,
        .run = 1.2,
        .leads = true,
    }),
    .banger = creature(.{
        .hp = 10,
        .poise = 8,
        .size = 32,
        .body = .{ 10, 8, 12, 20 },
        .base = .{ 9, 25, 14, 6 },
        .attacks = &[_]Attack{banger_shove},
        .flip = 60,
        .death = 60,
        .blast = banger_blast,
    }),
});

// a propane bird scarer gone wild (kb/enemy-concepts.txt 3.4, it teaches rhythm by ear and
// using one machine's attack on the others): braced on its spot it bangs on its clock about
// every 300 ticks (the hiss rising 60, roll only), then turns its horn a quarter clockwise;
// venting after a shot two lights break its bar; up close it pivots and kicks (parryable);
// knocked off its brace it lies toppled, open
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

// px and ticks the same for every kind; speeds in px per tick
pub const reset_px = 320.0;
pub const patrol_radius = 36.0;
const patrol_speed = 0.35;
const alert_ticks = 22;
// a roll only attack not out of a guard is told at least this long (the lamp code)
const roll_only_told = 20;
const stagger_ticks = 14;
const stagger_push = 1.8;
pub const open_ticks = 60;
const parry_push = 1.2;
const push_fade = 0.82;
// a lunge that lands stops dead and rebounds at this share of its speed
const bounce = 0.5;
const wander_ticks = 150;
// the herd: grazers this near a leader's home join it; it circles the player this far off,
// placed this near its spot; a call blinks the member's lamp twice over `call_ticks` (the
// leader whistles as long), then that member attacks; a downed leader's herd runs
// `scatter_ticks` from it, then each goes its own way
const herd_join = 160.0;
const circle_px = 40.0;
const placed_px = 10.0;
pub const call_ticks = 24;
const circle_ticks = 90;
const scatter_ticks = 180;
const no_lead = max;

// the grazer with `deltas` (the fields that differ; senses field by field), checked for what
// the shared states, the bar and the explorer rely on
fn creature(comptime deltas: anytype) Creature {
    const c = over(Creature, grazer, deltas);
    if (c.hp == 0) @compileError("born down: hp 0");
    // a break refills the bar, a chip rests it: a bar is never empty, chipped while it rests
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
    if (!(c.attacks.len > 0 and near < s.spot and s.spot < s.give_up and s.give_up < reset_px))
        @compileError("ranges out of order: reach < spot < give up < reset");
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
    return c;
}

// what the shared states rely on in an attack
fn check(comptime a: Attack) void {
    if (a.windup == 0 or a.lock > a.windup) @compileError("an attack without its telegraph");
    if (a.active == 0 or a.speed <= 0 or a.harm == 0) @compileError("an attack that never hurts");
    if ((a.gap == 0) != (a.again == 0)) @compileError("a second snap without its gap");
    if (a.recover == 0) @compileError("an attack without its opening");
}

// `from` with the fields `deltas` names, struct fields field by field
fn over(comptime T: type, comptime from: T, comptime deltas: anytype) T {
    var out = from;
    for (std.meta.fieldNames(@TypeOf(deltas))) |f| {
        const d = @field(deltas, f);
        const F = @FieldType(T, f);
        @field(out, f) = if (@typeInfo(F) == .@"struct") over(F, @field(from, f), d) else d;
    }
    return out;
}

// the attack for the player `dist` px away: the first whose reach they are in
fn pick_for(comptime c: Creature, dist: f32) ?u8 {
    inline for (c.attacks, 0..) |a, k| if (dist < a.reach) return k;
    return null;
}

// the states a chain's second hit tucks a guarded kind from (not in an attack, not open)
fn tucks(s: State) bool {
    return switch (s) {
        .patrol, .alert, .chase, .recover, .stagger => true,
        else => false,
    };
}

// a blast kind's: the hiss starts, the bang goes off, its death rings out
pub const Event = enum { alert, windup, lunge, hiss, bang, ring };
// what a hit did: nothing (already down), clinked off a guard, chipped the bar, broke it, put
// the robot down
pub const Hit = enum { none, clink, chip, broke, down };

pub const Robots = struct {
    n: usize = 0,
    kind: [max]Kind = @splat(.grazer),
    home: [max][2]f32 = undefined,
    // sprite box top left in world px
    pos: [max][2]f32 = undefined,
    state: [max]State = @splat(.patrol),
    timer: [max]u16 = @splat(0),
    hp: [max]u8 = @splat(grazer.hp),
    poise: [max]u8 = @splat(grazer.poise),
    // ticks until a chipped bar is whole again (0: whole)
    poise_rest: [max]u8 = @splat(0),
    // the attack it is in (Creature.attack)
    pick: [max]u8 = @splat(0),
    // the lunge direction, or the push of a stagger
    aim: [max][2]f32 = @splat(.{ 0, 0 }),
    // where it looks: the way it walks, the player, held through an attack and a guard; a hit
    // from the side it turns its back on takes the row's `back` times the poise
    face: [max][2]f32 = @splat(.{ 0, 1 }),
    // the leader of its herd (no_lead: none)
    lead: [max]u8 = @splat(no_lead),
    // called in by its leader: the lamp's blink ticks left plus 1; 1: its turn to attack
    call: [max]u8 = @splat(0),
    // ticks it still runs from its downed leader, along its aim
    scatter: [max]u8 = @splat(0),
    // a blast kind's face braced, the way its cone goes: a quarter clockwise after each bang
    cone: [max][2]f32 = @splat(.{ 0, 1 }),
    // the hour's quiet (the night): blast kinds hold their fire
    quiet: bool = false,

    // a grazer joins the nearest leader within herd_join of its home
    pub fn init(homes: []const [2]f32, kinds: []const Kind) Robots {
        var r: Robots = .{ .n = @min(homes.len, max) };
        for (homes[0..r.n], kinds[0..r.n], 0..) |h, k, i| {
            r.home[i] = h;
            r.pos[i] = h;
            r.kind[i] = k;
            r.hp[i] = creatures.get(k).hp;
            r.poise[i] = creatures.get(k).poise;
        }
        for (0..r.n) |i| {
            if (r.kind[i] != .grazer) continue;
            var near: f32 = herd_join;
            for (0..r.n) |l| {
                const d = distance(r.home[l], r.home[i]);
                if (!creatures.get(r.kind[l]).leads or d >= near) continue;
                near = d;
                r.lead[i] = @intCast(l);
            }
        }
        return r;
    }

    // the living leader of robot i's herd
    pub fn leader(r: *const Robots, i: usize) ?usize {
        const l = r.lead[i];
        if (l == no_lead or !r.alive(l)) return null;
        return l;
    }

    fn member(r: *const Robots, j: usize, l: usize) bool {
        return r.lead[j] == l and r.alive(j) and r.scatter[j] == 0;
    }

    // a member of leader l's herd called in, in an attack or its recover: one machine attacks
    // at a time
    fn herd_busy(r: *const Robots, l: usize) bool {
        for (0..r.n) |j| {
            if (!r.member(j, l)) continue;
            if (r.call[j] > 0) return true;
            switch (r.state[j]) {
                .windup, .lunge, .gap, .again, .recover => return true,
                else => {},
            }
        }
        return false;
    }

    // where leader l stands to herd: `circle_px` behind the player at `target` as seen from
    // the middle of its herd (null: no herd)
    fn herd_spot(r: *const Robots, l: usize, target: [2]f32) ?[2]f32 {
        var sum = [2]f32{ 0, 0 };
        var n: f32 = 0;
        for (0..r.n) |j| if (r.member(j, l)) {
            const m = r.middle(j);
            sum = .{ sum[0] + m[0], sum[1] + m[1] };
            n += 1;
        };
        if (n == 0) return null;
        const away = unit(.{ target[0] - sum[0] / n, target[1] - sum[1] / n });
        return .{ target[0] + away[0] * circle_px, target[1] + away[1] * circle_px };
    }

    // leader l whistles the member nearest the player at `target` (within the member's spot)
    // in and stands in its alert while the call blinks; false: none to call
    fn whistle(r: *Robots, l: usize, target: [2]f32) bool {
        var pick: ?usize = null;
        var near: f32 = std.math.floatMax(f32);
        for (0..r.n) |j| {
            if (!r.member(j, l) or (r.state[j] != .patrol and r.state[j] != .chase)) continue;
            const d = distance(r.middle(j), target);
            if (d >= r.row(j).senses.spot or d >= near) continue;
            near = d;
            pick = j;
        }
        const j = pick orelse return false;
        r.call[j] = call_ticks + 1;
        r.state[l] = .alert;
        r.timer[l] = call_ticks;
        return true;
    }

    // robot i spots the player at `target`: a leader whistles a member in, any other beeps.
    // shortcut: the whistle is an alert to the game (the beep) until the collie sounds land
    fn spots(r: *Robots, i: usize, target: [2]f32) Event {
        const m = r.middle(i);
        r.face[i] = unit(.{ target[0] - m[0], target[1] - m[1] });
        if (r.row(i).leads and r.whistle(i, target)) return .alert;
        r.state[i] = .alert;
        r.timer[i] = alert_ticks;
        return .alert;
    }

    // robot i winds up attack k at the player `to` away, turned to them
    fn wind_up(r: *Robots, comptime c: Creature, i: usize, k: u8, to: [2]f32) Event {
        r.call[i] = 0;
        r.pick[i] = k;
        r.state[i] = .windup;
        r.timer[i] = c.attacks[k].windup;
        r.aim[i] = unit(to);
        r.face[i] = r.aim[i];
        return .windup;
    }

    // leader l down: its herd runs from it
    fn scatter_herd(r: *Robots, l: usize) void {
        const from = r.middle(l);
        for (0..r.n) |j| if (r.member(j, l)) {
            const m = r.middle(j);
            r.state[j] = .patrol;
            r.call[j] = 0;
            r.scatter[j] = scatter_ticks;
            r.aim[j] = unit(.{ m[0] - from[0], m[1] - from[1] });
        };
    }

    // robot i's numbers
    pub fn row(r: *const Robots, i: usize) *const Creature {
        return creatures.getPtrConst(r.kind[i]);
    }

    // the attack robot i is in (or was in last)
    pub fn strike(r: *const Robots, i: usize) *const Attack {
        return r.row(i).attack(r.pick[i]);
    }

    pub fn body_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).body;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    // the footprint that collides with the world
    pub fn base_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).base;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    // what a lunging robot hurts with: its body stretched by the attack's claw toward the aim
    pub fn strike_box(r: *const Robots, i: usize) [4]f32 {
        const b = r.body_of(i);
        const d = scale(r.aim[i], r.strike(i).claw);
        const x = b[0] + @min(0, d[0]);
        const y = b[1] + @min(0, d[1]);
        return .{ x, y, b[2] + @abs(d[0]), b[3] + @abs(d[1]) };
    }

    pub fn middle(r: *const Robots, i: usize) [2]f32 {
        const b = r.body_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn alive(r: *const Robots, i: usize) bool {
        return r.state[i] != .down;
    }

    pub fn lunging(r: *const Robots, i: usize) bool {
        return r.state[i] == .lunge or r.state[i] == .again;
    }

    // open to a riposte: parried, or its bar broken
    pub fn open(r: *const Robots, i: usize) bool {
        return r.state[i] == .open or r.state[i] == .flipped;
    }

    // `at` in robot i's bang: within its depth from the middle, inside the cone about its
    // braced face
    pub fn in_blast(r: *const Robots, i: usize, at: [2]f32) bool {
        const b = r.row(i).blast orelse return false;
        const mid = r.middle(i);
        const d = [2]f32{ at[0] - mid[0], at[1] - mid[1] };
        const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
        if (len > b.depth) return false;
        if (len < 0.001) return true;
        const along = (d[0] * r.cone[i][0] + d[1] * r.cone[i][1]) / len;
        return along >= @cos(std.math.degreesToRadians(b.cone / 2));
    }

    // `at` in robot i's death ring
    pub fn in_ring(r: *const Robots, i: usize, at: [2]f32) bool {
        const b = r.row(i).blast orelse return false;
        return distance(r.middle(i), at) <= b.ring;
    }

    // one tick of robot i against the player standing with its middle at `target`
    pub fn update(
        r: *Robots,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const world_mod.Solid,
    ) ?Event {
        switch (r.kind[i]) {
            inline else => |k| return r.act(creatures.get(k), i, target, tick, solid),
        }
    }

    // the states every kind shares, the kind's numbers constants
    fn act(
        r: *Robots,
        comptime c: Creature,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const world_mod.Solid,
    ) ?Event {
        const a = c.attack(r.pick[i]);
        const mid = r.middle(i);
        const to = [2]f32{ target[0] - mid[0], target[1] - mid[1] };
        const dist = @sqrt(to[0] * to[0] + to[1] * to[1]);
        const home_mid = [2]f32{ r.home[i][0] + c.size / 2, r.home[i][1] + c.size / 2 };
        const from_home = distance(home_mid, target);
        const calm = switch (r.state[i]) {
            .patrol, .down, .alert, .recover, .stagger, .open, .guard, .flipped, .brace => true,
            else => false,
        };
        if (from_home > reset_px and calm) {
            r.pos[i] = r.home[i];
            r.state[i] = .patrol;
            r.hp[i] = c.hp;
            r.poise[i] = c.poise;
            r.poise_rest[i] = 0;
            r.call[i] = 0;
            r.scatter[i] = 0;
            return null;
        }
        const before = r.timer[i];
        r.timer[i] -|= 1;
        if (r.call[i] > 1) r.call[i] -= 1;
        if (r.poise_rest[i] > 0) {
            r.poise_rest[i] -= 1;
            if (r.poise_rest[i] == 0) r.poise[i] = c.poise;
        }
        if (c.blast) |b| switch (r.state[i]) {
            .patrol, .alert, .chase => return r.go_brace(i, b, tick, solid),
            .brace, .hiss, .bang, .vent, .turn => return r.braced(c, b, i, to, dist, tick),
            .down => return if (b.ring_harm > 0 and before == 1) .ring else null,
            else => {},
        };
        switch (r.state[i]) {
            .down => {},
            .patrol => {
                if (r.scatter[i] > 0) {
                    r.scatter[i] -= 1;
                    r.move(i, scale(r.aim[i], c.run), solid);
                    return null;
                }
                const herd = r.leader(i);
                // called in: it stands and looks while its lamp blinks, then its turn comes
                if (herd != null and r.call[i] > 0) {
                    r.face[i] = unit(to);
                    if (r.call[i] == 1) r.state[i] = .chase;
                    return null;
                }
                // a member wanders around its leader, a lone robot around its home
                const center = if (herd) |l| [2]f32{
                    r.middle(l)[0] - c.size / 2,
                    r.middle(l)[1] - c.size / 2,
                } else r.home[i];
                const v = mix(tick / wander_ticks, @intCast(i));
                const angle = @as(f32, @floatFromInt(v % 628)) / 100;
                const goal = [2]f32{
                    center[0] + @cos(angle) * patrol_radius,
                    center[1] + @sin(angle) * patrol_radius,
                };
                r.step_toward(i, goal, patrol_speed, solid);
                if (herd == null and dist < c.senses.spot) return r.spots(i, target);
            },
            .alert => {
                r.face[i] = unit(to);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
            .chase => {
                r.face[i] = unit(to);
                if (r.leader(i) != null and r.call[i] != 1) {
                    // not its turn: back to the herd
                    r.state[i] = .patrol;
                } else if (dist > c.senses.give_up) {
                    r.state[i] = .patrol;
                    r.call[i] = 0;
                } else if (!c.leads) {
                    if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
                    r.move(i, scale(unit(to), c.run), solid);
                } else if (r.herd_spot(i, target)) |s| {
                    // a leader attacks from its spot when its herd is not and circles to it;
                    // walled off from the spot it takes what it gets; a herd idle its
                    // `circle_ticks` (the chase's timer) gets the next member whistled in
                    const busy = r.herd_busy(i);
                    if (busy) r.timer[i] = circle_ticks;
                    const k = pick_for(c, dist);
                    if (!busy and k != null and distance(mid, s) < placed_px)
                        return r.wind_up(c, i, k.?, to);
                    if (!busy and r.timer[i] == 0 and r.whistle(i, target)) return .alert;
                    const was_at = r.pos[i];
                    r.circle(i, target, s, c.run, solid);
                    const stuck = std.meta.eql(was_at, r.pos[i]);
                    if (!busy and stuck and k != null) return r.wind_up(c, i, k.?, to);
                } else {
                    if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
                    r.move(i, scale(unit(to), c.run), solid);
                }
            },
            .windup => {
                if (r.timer[i] > a.windup - a.lock) {
                    r.aim[i] = unit(to);
                    r.face[i] = r.aim[i];
                }
                if (r.timer[i] == 0) {
                    r.state[i] = .lunge;
                    r.timer[i] = a.active;
                    return .lunge;
                }
            },
            .lunge, .again => {
                r.move(i, scale(r.aim[i], a.speed), solid);
                if (r.timer[i] == 0) {
                    if (r.state[i] == .lunge and a.gap > 0) {
                        r.state[i] = .gap;
                        r.timer[i] = a.gap;
                    } else {
                        r.state[i] = .recover;
                        r.timer[i] = a.recover;
                        r.aim[i] = .{ 0, 0 };
                    }
                }
            },
            .gap => if (r.timer[i] == 0) {
                r.state[i] = .again;
                r.timer[i] = a.again;
                return .lunge;
            },
            .recover, .stagger, .open, .flipped => {
                r.move(i, r.aim[i], solid);
                r.aim[i] = scale(r.aim[i], push_fade);
                if (r.timer[i] == 0) {
                    r.state[i] = .chase;
                    // a leader back on its feet whistles the next member in
                    if (c.leads and !r.herd_busy(i) and r.whistle(i, target)) return .alert;
                }
            },
            .guard => if (c.guard) |g| if (r.timer[i] == 0) {
                r.pick[i] = c.attacks.len;
                r.state[i] = .windup;
                r.timer[i] = g.then.windup;
                r.aim[i] = unit(to);
                return .windup;
            },
            // a blast kind's own, above
            .brace, .hiss, .bang, .vent, .turn => {},
        }
        return null;
    }

    // a blast kind off its spot walks back; there it braces, facing its cone
    fn go_brace(r: *Robots, i: usize, b: Blast, tick: u32, solid: *const world_mod.Solid) ?Event {
        if (distance(r.pos[i], r.home[i]) > patrol_speed) {
            r.step_toward(i, r.home[i], patrol_speed, solid);
            return null;
        }
        r.pos[i] = r.home[i];
        r.brace(i, b, tick);
        return null;
    }

    fn brace(r: *Robots, i: usize, b: Blast, tick: u32) void {
        r.state[i] = .brace;
        r.timer[i] = b.wait + @as(u16, @intCast(mix(tick, @intCast(i)) % (@as(u32, b.jitter) + 1)));
        r.face[i] = r.cone[i];
    }

    // braced: a player up close is kicked; the clock runs out (not in the quiet): the hiss,
    // the bang, the vent, the quarter turn clockwise, braced again
    fn braced(
        r: *Robots,
        comptime c: Creature,
        b: Blast,
        i: usize,
        to: [2]f32,
        dist: f32,
        tick: u32,
    ) ?Event {
        const done = r.timer[i] == 0;
        switch (r.state[i]) {
            .brace => if (pick_for(c, dist)) |k| {
                return r.wind_up(c, i, k, to);
            } else if (done and !r.quiet) {
                r.state[i] = .hiss;
                r.timer[i] = b.hiss;
                return .hiss;
            },
            .hiss => if (done) {
                r.state[i] = .bang;
                r.timer[i] = b.active;
                return .bang;
            },
            .bang => if (done) {
                r.state[i] = .vent;
                r.timer[i] = b.vent;
            },
            .vent => if (done) {
                r.state[i] = .turn;
                r.timer[i] = b.turn;
            },
            .turn => if (done) {
                r.cone[i] = clockwise(r.cone[i]);
                r.brace(i, b, tick);
            },
            else => unreachable,
        }
        return null;
    }

    // the lunge met the player: it stops and rebounds, then stands open; a first snap of two
    // stops and the second still comes
    pub fn landed(r: *Robots, i: usize) void {
        const a = r.strike(i);
        if (r.state[i] == .lunge and a.gap > 0) {
            r.state[i] = .gap;
            r.timer[i] = a.gap;
            return;
        }
        r.state[i] = .recover;
        r.timer[i] = a.recover;
        r.aim[i] = scale(r.aim[i], -a.speed * bounce);
    }

    // the lunge was parried by a player at `from`: knocked back a little, open
    pub fn parried(r: *Robots, i: usize, from: [2]f32) void {
        const mid = r.middle(i);
        r.state[i] = .open;
        r.timer[i] = open_ticks;
        r.aim[i] = scale(unit(.{ mid[0] - from[0], mid[1] - from[1] }), parry_push);
    }

    // a hit taking `damage` hp and `poise` from a player at `from`. chipped, a robot goes on
    // (a calm one starts the chase; a guarded kind already chipped tucks, facing the hitter);
    // its bar broken, it is pushed back and stands open (or lies on its back), whole again; an
    // open robot hit is knocked out of it (a stagger). tucked, a front hit under the hold
    // clinks off
    pub fn hit(r: *Robots, i: usize, from: [2]f32, damage: u8, poise: u8) Hit {
        if (!r.alive(i)) return .none;
        const c = r.row(i);
        const mid = r.middle(i);
        const away = unit(.{ mid[0] - from[0], mid[1] - from[1] });
        const behind = away[0] * r.face[i][0] + away[1] * r.face[i][1] > 0;
        if (r.state[i] == .guard and !behind and poise < c.guard.?.holds) return .clink;
        r.hp[i] -|= damage;
        if (r.hp[i] == 0) {
            r.state[i] = .down;
            if (c.death > 0) r.timer[i] = c.death;
            if (c.leads) r.scatter_herd(i);
            return .down;
        }
        // a member hit wakes its calm leader
        if (r.leader(i)) |l| if (r.state[l] == .patrol) {
            _ = r.spots(l, from);
        };
        const venting = c.blast != null and r.state[i] == .vent;
        const soft = if (venting) c.blast.?.soft else 1;
        const taken = (if (behind) poise *| c.back else poise) *| soft;
        const chipped = r.poise[i] < c.poise;
        r.poise[i] -|= taken;
        const broke = r.poise[i] == 0;
        const was_open = r.open(i);
        if (broke) {
            r.poise[i] = c.poise;
            r.poise_rest[i] = 0;
        } else if (taken > 0) r.poise_rest[i] = c.rest;
        if (!broke and !was_open) {
            if (c.guard) |g| if (chipped and taken > 0 and tucks(r.state[i])) {
                r.state[i] = .guard;
                r.timer[i] = g.ticks;
                r.aim[i] = .{ 0, 0 };
                r.face[i] = .{ -away[0], -away[1] };
                return .chip;
            };
            if (r.state[i] == .patrol) r.state[i] = .chase;
            return .chip;
        }
        const opens = broke and !was_open;
        const flips = opens and c.flip > 0;
        r.state[i] = if (flips) .flipped else if (opens) .open else .stagger;
        r.timer[i] = if (flips) c.flip else if (opens) open_ticks else stagger_ticks;
        r.aim[i] = scale(away, stagger_push);
        return if (broke) .broke else .chip;
    }

    // steps around the player at `target` toward `spot`, holding circle_px off; far off it
    // heads straight for the spot
    fn circle(
        r: *Robots,
        i: usize,
        target: [2]f32,
        spot: [2]f32,
        speed: f32,
        solid: *const world_mod.Solid,
    ) void {
        const mid = r.middle(i);
        const left = distance(mid, spot);
        if (left <= speed) return;
        const d = distance(mid, target);
        if (d > circle_px * 1.5) {
            r.move(i, scale(unit(.{ spot[0] - mid[0], spot[1] - mid[1] }), speed), solid);
            return;
        }
        const u = unit(.{ mid[0] - target[0], mid[1] - target[1] });
        const s = unit(.{ spot[0] - target[0], spot[1] - target[1] });
        const turn: f32 = if (u[0] * s[1] - u[1] * s[0] >= 0) 1 else -1;
        const out = (circle_px - d) / circle_px * 2;
        const v = unit(.{ -u[1] * turn + u[0] * out, u[0] * turn + u[1] * out });
        r.move(i, scale(v, @min(speed, left)), solid);
    }

    // walks toward `goal`, looking the way it goes
    fn step_toward(
        r: *Robots,
        i: usize,
        goal: [2]f32,
        speed: f32,
        solid: *const world_mod.Solid,
    ) void {
        const d = [2]f32{ goal[0] - r.pos[i][0], goal[1] - r.pos[i][1] };
        if (d[0] * d[0] + d[1] * d[1] < speed * speed) return;
        r.face[i] = unit(d);
        r.move(i, scale(r.face[i], speed), solid);
    }

    // moves one axis at a time, an axis that would put the base into a wall does not move
    fn move(r: *Robots, i: usize, v: [2]f32, solid: *const world_mod.Solid) void {
        inline for (0..2) |axis| {
            const before = r.pos[i][axis];
            r.pos[i][axis] += v[axis];
            if (world_mod.first_solid_in(solid, r.base_of(i)) != null) r.pos[i][axis] = before;
        }
    }
};

fn unit(v: [2]f32) [2]f32 {
    const len = @sqrt(v[0] * v[0] + v[1] * v[1]);
    if (len < 0.001) return .{ 0, 1 };
    return .{ v[0] / len, v[1] / len };
}

// a quarter turn clockwise on the map (y down): down, left, up, right
fn clockwise(v: [2]f32) [2]f32 {
    return .{ -v[1], v[0] };
}

fn scale(v: [2]f32, k: f32) [2]f32 {
    return .{ v[0] * k, v[1] * k };
}

fn distance(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

const open_field: world_mod.Solid = @splat(false);
const lawn = creatures.get(.grazer).attacks[0];

test "a robot spots the player, beeps, chases, winds up, lunges, then stands open" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = [2]f32{ 260, 208 };
    var events: [3]?Event = .{ null, null, null };
    var seen: usize = 0;
    var tick: u32 = 0;
    while (tick < 400 and r.state[0] != .recover) : (tick += 1) {
        if (r.update(0, player, tick, &open_field)) |e| {
            if (seen < 3) events[seen] = e;
            seen += 1;
        }
    }
    try t.expectEqual(@as(?Event, .alert), events[0]);
    try t.expectEqual(@as(?Event, .windup), events[1]);
    try t.expectEqual(@as(?Event, .lunge), events[2]);
    try t.expectEqual(State.recover, r.state[0]);
}

test "a lunge that lands stops, rebounds a little and stands open" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.timer[0] = lawn.active;
    r.aim[0] = .{ 1, 0 };
    _ = r.update(0, .{ 300, 208 }, 0, &open_field);
    const at = r.pos[0][0];
    r.landed(0);
    for (0..lawn.recover - 1) |k| _ = r.update(0, .{ 300, 208 }, @intCast(k), &open_field);
    try t.expectEqual(State.recover, r.state[0]);
    try t.expect(r.pos[0][0] < at - 1 and r.pos[0][0] > at - 8);
}

test "the wind up lasts its ticks before the lunge, the aim locks after its lock" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .chase;
    _ = r.update(0, .{ 230, 208 }, 0, &open_field);
    try t.expectEqual(State.windup, r.state[0]);
    const locked_after = lawn.lock + 1;
    var tick: u32 = 1;
    while (tick < locked_after) : (tick += 1) _ = r.update(0, .{ 230, 208 }, tick, &open_field);
    const aim = r.aim[0];
    // the player steps aside late: the aim stays
    while (r.state[0] == .windup) : (tick += 1) _ = r.update(0, .{ 208, 240 }, tick, &open_field);
    try t.expectEqual(aim, r.aim[0]);
    try t.expectEqual(@as(u32, lawn.windup + 1), tick);
}

test "a chip keeps a wind up going, a broken bar staggers it open; four hits put it down" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .windup;
    r.timer[0] = 9;
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.state[0] == .windup and r.timer[0] == 9);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    try t.expectEqual(Hit.broke, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(r.open(0) and r.timer[0] == open_ticks and r.aim[0][0] > 0);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    // hit while open: knocked out of it
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expectEqual(State.stagger, r.state[0]);
    try t.expectEqual(Hit.down, r.hit(0, .{ 180, 208 }, 1, 1));
    try t.expect(!r.alive(0));
    try t.expectEqual(Hit.none, r.hit(0, .{ 180, 208 }, 1, 1));
}

test "a chipped bar is whole again after a quiet while; a hit wakes a patrolling robot" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expectEqual(Hit.chip, r.hit(0, .{ 180, 208 }, 0, 1));
    try t.expect(r.state[0] == .chase and r.poise_rest[0] == grazer.rest);
    // the player away (not so far that the robots reset)
    const away = [2]f32{ 420, 208 };
    for (0..grazer.rest - 1) |k| _ = r.update(0, away, @intCast(k), &open_field);
    try t.expectEqual(@as(u8, grazer.poise - 1), r.poise[0]);
    _ = r.update(0, away, grazer.rest, &open_field);
    try t.expect(r.poise[0] == grazer.poise and r.poise_rest[0] == 0);
    // a heavy breaks a whole bar at once
    try t.expectEqual(Hit.broke, r.hit(0, .{ 180, 208 }, 2, 4));
    try t.expect(r.open(0));
}

test "a parried robot stands open, then chases again; a riposte can take all its hp" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.state[0] = .lunge;
    r.parried(0, .{ 180, 208 });
    try t.expect(r.open(0) and r.aim[0][0] > 0);
    for (0..open_ticks - 1) |k| _ = r.update(0, .{ 230, 208 }, @intCast(k), &open_field);
    try t.expect(r.open(0));
    _ = r.update(0, .{ 230, 208 }, open_ticks, &open_field);
    try t.expectEqual(State.chase, r.state[0]);
    r.parried(0, .{ 180, 208 });
    try t.expectEqual(Hit.down, r.hit(0, .{ 180, 208 }, grazer.hp, 0));
}

test "a downed robot is back at home, whole, once the player is far away" {
    const t = std.testing;
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.pos[0] = .{ 260, 260 };
    r.state[0] = .down;
    r.hp[0] = 0;
    _ = r.update(0, .{ 210, 210 }, 0, &open_field);
    try t.expect(!r.alive(0));
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == grazer.hp and r.poise[0] == grazer.poise);
    try t.expectEqual([2]f32{ 200, 200 }, r.pos[0]);
}

test "a creature row is the grazer with its deltas, senses field by field" {
    const t = std.testing;
    const big = comptime creature(.{ .hp = 10, .poise = 3, .senses = .{ .spot = 80 } });
    try t.expect(big.hp == 10 and big.poise == 3 and big.rest == grazer.rest);
    try t.expect(big.senses.spot == 80 and big.senses.give_up == grazer.senses.give_up);
    try t.expectEqual(grazer.attacks, big.attacks);
    try t.expectEqual(grazer.body, big.body);
    try t.expect(big.guard == null and big.flip == 0 and big.back == 1);
}

// crab: a lone one at (200, 200) facing right
const crab = creatures.get(.crab);
const crab_mid_x = 200 + crab.body[0] + crab.body[2] / 2;
const crab_mid_y = 200 + crab.body[1] + crab.body[3] / 2;
// hitters that far in front of it and behind it
const crab_front = [2]f32{ crab_mid_x + 20, crab_mid_y };
const crab_back = [2]f32{ crab_mid_x - 20, crab_mid_y };

fn lone_crab() Robots {
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.crab});
    r.face[0] = .{ 1, 0 };
    return r;
}

// steps robot 0 against a player at `at` while it is in `s`: the ticks it stays
fn ticks_in(r: *Robots, s: State, at: [2]f32) u32 {
    var n: u32 = 0;
    while (r.state[0] == s and n < 1000) : (n += 1) _ = r.update(0, at, n, &open_field);
    return n;
}

test "a crab jabs from range: wind up 18 (the aim locked after 12), snap 6, recover 24" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    const at = [2]f32{ crab_mid_x + 26, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).lock == 12 and r.strike(0).parry);
    try t.expectEqual(@as(u32, 18), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .lunge, at));
    try t.expectEqual(@as(u32, 24), ticks_in(&r, .recover, at));
    try t.expectEqual(State.chase, r.state[0]);
    // the claw reaches past the body toward the aim
    var s = lone_crab();
    s.pick[0] = 1;
    s.aim[0] = .{ 1, 0 };
    const b = s.strike_box(0);
    const reach = b[0] + b[2] - (s.body_of(0)[0] + s.body_of(0)[2]);
    try t.expectEqual(s.strike(0).claw, reach);
}

test "up close a crab clamps twice: wind up 20, snap 4, gap 22, snap 6, recover 30" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    const at = [2]f32{ crab_mid_x + 12, crab_mid_y };
    _ = r.update(0, at, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).parry);
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 4), ticks_in(&r, .lunge, at));
    try t.expectEqual(State.gap, r.state[0]);
    try t.expectEqual(@as(u32, 22), ticks_in(&r, .gap, at));
    try t.expect(r.state[0] == .again and r.lunging(0));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .again, at));
    try t.expectEqual(@as(u32, 30), ticks_in(&r, .recover, at));
    // a first snap that lands stops there, the second still comes; that one lands: recover
    var s = lone_crab();
    s.state[0] = .chase;
    _ = s.update(0, at, 0, &open_field);
    _ = ticks_in(&s, .windup, at);
    s.landed(0);
    try t.expect(s.state[0] == .gap and s.timer[0] == 22);
    _ = ticks_in(&s, .gap, at);
    s.landed(0);
    try t.expect(s.state[0] == .recover and s.timer[0] == 30);
}

test "a crab's chain: the second hit tucks it, front lights clink off, a heavy goes through" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .chase and r.poise[0] == 5);
    // the second from behind takes 2 and tucks it, turned to the hitter
    try t.expectEqual(Hit.chip, r.hit(0, crab_back, 1, 1));
    try t.expect(r.state[0] == .guard and r.timer[0] == 40 and r.poise[0] == 3);
    try t.expectEqual([2]f32{ -1, 0 }, r.face[0]);
    const hp = r.hp[0];
    try t.expectEqual(Hit.clink, r.hit(0, crab_back, 1, 1));
    try t.expectEqual(Hit.clink, r.hit(0, crab_back, 3, 3));
    try t.expect(r.hp[0] == hp and r.poise[0] == 3 and r.state[0] == .guard);
    // behind it now a light chips (twice its poise), it stays tucked; a heavy in front breaks
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 1, 1));
    try t.expect(r.state[0] == .guard and r.poise[0] == 1 and r.hp[0] == hp - 1);
    try t.expectEqual(Hit.broke, r.hit(0, crab_back, 2, 4));
    try t.expectEqual(State.flipped, r.state[0]);
}

test "a tucked crab waits 40 ticks, then its shell spins: wind up 14, spin 16, roll only" {
    const t = std.testing;
    var r = lone_crab();
    r.state[0] = .chase;
    _ = r.hit(0, crab_front, 1, 1);
    _ = r.hit(0, crab_front, 1, 1);
    try t.expectEqual(@as(u32, 40), ticks_in(&r, .guard, crab_front));
    try t.expect(r.state[0] == .windup and !r.strike(0).parry and r.strike(0).windup == 14);
    try t.expectEqual(@as(u32, 14), ticks_in(&r, .windup, crab_front));
    try t.expectEqual(@as(u32, 16), ticks_in(&r, .lunge, crab_front));
    try t.expectEqual(@as(u32, 24), ticks_in(&r, .recover, crab_front));
    // tucked in an attack it does not: a chip keeps the wind up going
    var s = lone_crab();
    _ = s.hit(0, crab_front, 1, 1);
    s.state[0] = .windup;
    s.timer[0] = 9;
    try t.expectEqual(Hit.chip, s.hit(0, crab_front, 1, 1));
    try t.expect(s.state[0] == .windup and s.timer[0] == 9);
}

test "a crab's bar: 6 from the front, 3 from behind; broken it lies on its back 75 ticks" {
    const t = std.testing;
    // a heavy (4) chips, the second breaks: the grazer's rules
    var r = lone_crab();
    try t.expectEqual(Hit.chip, r.hit(0, crab_front, 2, 4));
    try t.expectEqual(Hit.broke, r.hit(0, crab_front, 2, 4));
    try t.expect(r.state[0] == .flipped and r.open(0) and r.timer[0] == 75);
    try t.expect(r.poise[0] == 6 and r.poise_rest[0] == 0);
    try t.expectEqual(@as(u32, 75), ticks_in(&r, .flipped, crab_front));
    try t.expectEqual(State.chase, r.state[0]);
    // from behind a light takes 2: three break a whole bar (in a wind up it goes on)
    var s = lone_crab();
    s.state[0] = .windup;
    s.timer[0] = 20;
    try t.expectEqual(Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(Hit.chip, s.hit(0, crab_back, 1, 1));
    try t.expect(s.state[0] == .windup and s.poise[0] == 2);
    try t.expectEqual(Hit.broke, s.hit(0, crab_back, 1, 1));
    try t.expectEqual(State.flipped, s.state[0]);
    // on its back a hit rights it (a stagger), as a hit knocks any robot out of open
    try t.expectEqual(Hit.chip, s.hit(0, crab_front, 1, 0));
    try t.expectEqual(State.stagger, s.state[0]);
}

test "a crab goes down with its death's ticks to play; back at home it is whole" {
    const t = std.testing;
    var r = lone_crab();
    try t.expectEqual(Hit.down, r.hit(0, crab_front, crab.hp, 0));
    try t.expect(!r.alive(0) and r.timer[0] == crab.death);
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == crab.hp and r.poise[0] == crab.poise);
}

// collie: a lone one at (200, 200) facing right, then one with a herd of three grazers (and a
// fourth too far away to join)
const collie = creatures.get(.collie);

fn lone_collie(at: f32) struct { Robots, [2]f32 } {
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.collie});
    r.state[0] = .chase;
    const m = r.middle(0);
    return .{ r, .{ m[0] + at, m[1] } };
}

test "a lone collie nips up close (wind up 18, dart 6, recover 20), drives from further" {
    const t = std.testing;
    var r, const near = lone_collie(30);
    _ = r.update(0, near, 0, &open_field);
    try t.expect(r.state[0] == .windup and r.strike(0).parry and r.strike(0).harm == 1);
    try t.expectEqual(@as(u32, 18), ticks_in(&r, .windup, near));
    const at = r.pos[0][0];
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .lunge, near));
    try t.expectEqual(@as(f32, 24), r.pos[0][0] - at);
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .recover, near));
    var s, const far = lone_collie(56);
    _ = s.update(0, far, 0, &open_field);
    try t.expect(s.state[0] == .windup and !s.strike(0).parry and s.strike(0).harm == 2);
    try t.expectEqual(@as(u32, 24), ticks_in(&s, .windup, far));
    try t.expectEqual(@as(u32, 20), ticks_in(&s, .lunge, far));
    try t.expectEqual(@as(u32, 30), ticks_in(&s, .recover, far));
}

const herd_homes = [_][2]f32{
    .{ 200, 200 }, .{ 260, 200 }, .{ 250, 250 }, .{ 170, 260 }, .{ 520, 200 },
};
const herd_kinds = [_]Kind{ .collie, .grazer, .grazer, .grazer, .grazer };

fn with_herd() Robots {
    return Robots.init(&herd_homes, &herd_kinds);
}

test "grazers near a collie's home join its herd and wander around it" {
    const t = std.testing;
    var r = with_herd();
    for (1..4) |j| try t.expectEqual(@as(?usize, 0), r.leader(j));
    try t.expectEqual(@as(?usize, null), r.leader(4));
    // the player off the collie's spot, not so far that the robots reset
    const player = [2]f32{ 216, 440 };
    var far: f32 = 0;
    for (0..3000) |k| {
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
        if (k < 600) continue;
        for (1..4) |j| far = @max(far, distance(r.middle(j), r.middle(0)));
    }
    try t.expect(far < 48);
    for (0..r.n) |i| try t.expectEqual(State.patrol, r.state[i]);
}

// the herd against a player standing at `player` for `ticks`: one machine attacks at a time,
// a member only when called, the collie only from its spot (the player between it and the
// herd's middle); the whistles and the collie's attacks counted
fn herd_fight(r: *Robots, player: [2]f32, ticks: u32) ![2]u32 {
    const t = std.testing;
    var calls: u32 = 0;
    var strikes: u32 = 0;
    for (0..ticks) |k| {
        var was: [max]State = undefined;
        var called: [max]u8 = undefined;
        for (0..r.n) |i| {
            was[i] = r.state[i];
            called[i] = r.call[i];
        }
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
        var attacking: u32 = 0;
        for (0..4) |i| {
            const s = r.state[i];
            attacking += @intFromBool(s == .windup or s == .lunge);
            if (r.call[i] > called[i]) calls += 1;
            if (s != .windup or was[i] == .windup) continue;
            if (i > 0) {
                try t.expectEqual(@as(u8, 1), called[i]);
                continue;
            }
            strikes += 1;
            const spot = r.herd_spot(0, player).?;
            const m = r.middle(0);
            const to_me = unit(.{ m[0] - player[0], m[1] - player[1] });
            const to_spot = unit(.{ spot[0] - player[0], spot[1] - player[1] });
            try t.expect(to_me[0] * to_spot[0] + to_me[1] * to_spot[1] > 0.9);
        }
        try t.expect(attacking <= 1);
    }
    return .{ calls, strikes };
}

test "the collie whistles one grazer in at a time and attacks from behind the player" {
    const t = std.testing;
    var r = with_herd();
    const player = [2]f32{ 236, 186 };
    // it spots the player and whistles: one member blinks, the collie stands as long
    _ = r.update(0, player, 0, &open_field);
    try t.expect(r.state[0] == .alert and r.timer[0] == call_ticks);
    var blinking: u32 = 0;
    for (1..4) |j| blinking += @intFromBool(r.call[j] == call_ticks + 1);
    try t.expectEqual(@as(u32, 1), blinking);
    const calls, const strikes = try herd_fight(&r, player, 3000);
    try t.expect(calls >= 4 and strikes >= 4);
}

test "a member hit wakes its collie; a downed collie's herd scatters, then each goes alone" {
    const t = std.testing;
    var r = with_herd();
    const m = r.middle(1);
    try t.expectEqual(Hit.chip, r.hit(1, .{ m[0] + 20, m[1] }, 1, 1));
    try t.expectEqual(State.alert, r.state[0]);
    try t.expectEqual(@as(u8, call_ticks + 1), r.call[1]);
    try t.expectEqual(Hit.down, r.hit(0, .{ 180, 210 }, collie.hp, 0));
    const before = distance(r.middle(2), r.middle(0));
    for (1..4) |j| try t.expect(r.state[j] == .patrol and r.scatter[j] == scatter_ticks);
    try t.expect(r.call[1] == 0 and r.leader(1) == null);
    const player = [2]f32{ 216, 440 };
    for (0..scatter_ticks) |k| {
        for (0..r.n) |i| _ = r.update(i, player, @intCast(k), &open_field);
    }
    try t.expect(distance(r.middle(2), r.middle(0)) > before + 100);
    for (1..4) |j| try t.expectEqual(@as(u8, 0), r.scatter[j]);
    // alone now: a grazer spots the player by itself
    const near = [2]f32{ r.middle(2)[0] + 40, r.middle(2)[1] };
    _ = r.update(2, near, scatter_ticks, &open_field);
    try t.expectEqual(State.alert, r.state[2]);
}

// banger: a lone one braced at (200, 200), the player well away (not so far it resets)
const banger = creatures.get(.banger);
const bang_of = banger.blast.?;
const banger_mid = [2]f32{ 200 + banger.body[0] + banger.body[2] / 2, 200 + banger.body[1] + 10 };
const banger_away = [2]f32{ banger_mid[0] + 200, banger_mid[1] };

fn lone_banger() Robots {
    var r = Robots.init(&.{.{ 200, 200 }}, &.{.banger});
    _ = r.update(0, banger_away, 0, &open_field);
    return r;
}

test "a banger braces, hisses 60, bangs 6, vents 40, turns a quarter clockwise in 20" {
    const t = std.testing;
    var r = lone_banger();
    try t.expect(r.state[0] == .brace and r.timer[0] >= bang_of.wait);
    try t.expect(r.timer[0] <= bang_of.wait + bang_of.jitter);
    try t.expectEqual([2]f32{ 0, 1 }, r.face[0]);
    const wait = r.timer[0];
    try t.expectEqual(@as(u32, wait), ticks_in(&r, .brace, banger_away));
    try t.expectEqual(@as(u32, 60), ticks_in(&r, .hiss, banger_away));
    try t.expectEqual(@as(u32, 6), ticks_in(&r, .bang, banger_away));
    try t.expectEqual(@as(u32, 40), ticks_in(&r, .vent, banger_away));
    try t.expectEqual(@as(u32, 20), ticks_in(&r, .turn, banger_away));
    // down, then left, up, right, down again: always clockwise, braced facing it
    try t.expect(r.state[0] == .brace and r.cone[0][0] == -1 and r.face[0][0] == -1);
    for ([_][2]f32{ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 } }) |next| {
        while (r.state[0] != .turn) _ = r.update(0, banger_away, 0, &open_field);
        _ = ticks_in(&r, .turn, banger_away);
        try t.expect(@abs(r.cone[0][0] - next[0]) < 0.001 and @abs(r.cone[0][1] - next[1]) < 0.001);
    }
}

test "the bang's events: the hiss, then the bang; quiet (the night) it holds its fire" {
    const t = std.testing;
    var r = lone_banger();
    r.timer[0] = 1;
    try t.expectEqual(@as(?Event, .hiss), r.update(0, banger_away, 0, &open_field));
    r.timer[0] = 1;
    try t.expectEqual(@as(?Event, .bang), r.update(0, banger_away, 0, &open_field));
    var q = lone_banger();
    q.quiet = true;
    for (0..1000) |k| _ = q.update(0, banger_away, @intCast(k), &open_field);
    try t.expect(q.state[0] == .brace and q.timer[0] == 0);
    q.quiet = false;
    try t.expectEqual(@as(?Event, .hiss), q.update(0, banger_away, 0, &open_field));
}

test "the bang's cone: 90 degrees wide, 72 px deep along its braced face" {
    const t = std.testing;
    var r = lone_banger();
    const m = r.middle(0);
    try t.expect(r.in_blast(0, .{ m[0], m[1] + 70 }));
    try t.expect(!r.in_blast(0, .{ m[0], m[1] + 74 }));
    try t.expect(r.in_blast(0, .{ m[0] + 30, m[1] + 31 }));
    try t.expect(!r.in_blast(0, .{ m[0] + 31, m[1] + 29 }));
    try t.expect(!r.in_blast(0, .{ m[0], m[1] - 20 }));
    r.cone[0] = .{ -1, 0 };
    try t.expect(r.in_blast(0, .{ m[0] - 40, m[1] }) and !r.in_blast(0, .{ m[0], m[1] + 40 }));
    try t.expect(r.in_ring(0, .{ m[0] + 47, m[1] }) and !r.in_ring(0, .{ m[0] + 49, m[1] }));
    // a kind without a blast has neither
    const g = Robots.init(&.{.{ 200, 200 }}, &.{.grazer});
    try t.expect(!g.in_blast(0, g.middle(0)) and !g.in_ring(0, g.middle(0)));
}

test "up close a braced banger pivots and kicks: wind up 16, kick 5, recover 22, back braced" {
    const t = std.testing;
    var r = lone_banger();
    const m = r.middle(0);
    const at = [2]f32{ m[0] - 14, m[1] };
    try t.expectEqual(@as(?Event, .windup), r.update(0, at, 0, &open_field));
    try t.expect(r.strike(0).parry and r.face[0][0] < 0);
    try t.expectEqual(@as(u32, 16), ticks_in(&r, .windup, at));
    try t.expectEqual(@as(u32, 5), ticks_in(&r, .lunge, at));
    try t.expectEqual(@as(u32, 22), ticks_in(&r, .recover, at));
    // it walks back onto its spot and braces facing its cone again
    for (0..60) |k| {
        if (r.state[0] == .brace) break;
        _ = r.update(0, banger_away, @intCast(k), &open_field);
    }
    try t.expect(r.state[0] == .brace and r.face[0][1] == 1);
    try t.expectEqual([2]f32{ 200, 200 }, r.pos[0]);
    // parried, it topples open
    r.state[0] = .lunge;
    r.parried(0, at);
    try t.expect(r.open(0));
}

test "a banger's bar: 8 braced, venting a light takes 4; broken it lies toppled 60 ticks" {
    const t = std.testing;
    var r = lone_banger();
    try t.expectEqual(Hit.chip, r.hit(0, banger_away, 1, 1));
    try t.expect(r.state[0] == .brace and r.poise[0] == 7);
    var s = lone_banger();
    s.state[0] = .vent;
    s.timer[0] = 30;
    try t.expectEqual(Hit.chip, s.hit(0, banger_away, 1, 1));
    try t.expect(s.state[0] == .vent and s.poise[0] == 4);
    try t.expectEqual(Hit.broke, s.hit(0, banger_away, 1, 1));
    try t.expect(s.state[0] == .flipped and s.timer[0] == 60);
}

test "a banger's death hisses 60 ticks, then rings once; far away it is whole again" {
    const t = std.testing;
    var r = lone_banger();
    try t.expectEqual(Hit.down, r.hit(0, banger_away, banger.hp, 0));
    var rings: u32 = 0;
    var ticks: u32 = 0;
    for (0..200) |k| {
        if (r.update(0, banger_away, @intCast(k), &open_field) == .ring) {
            rings += 1;
            ticks = @intCast(k + 1);
        }
    }
    try t.expect(rings == 1 and ticks == banger.death and !r.alive(0));
    _ = r.update(0, .{ 900, 900 }, 1, &open_field);
    try t.expect(r.alive(0) and r.hp[0] == banger.hp);
}
