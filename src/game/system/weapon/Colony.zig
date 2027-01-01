//! the Colony in the run: the beads of his line, each at rest or at its trade, and what mobs leave

const Colony = @This();

// it was in his hands since the last reset or parts still lie: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
swims: Swims = .{},
/// by the bead's id
trades: [BeadLine.most]Trade = @splat(.{}),
parts: Parts = .{},
pictures: Pictures = .{},
tosses: Tosses = .{},
/// thrown up by the wind: each is struck where it lands, by the great wind harder
gusted: Mobs.Set = .empty,
gusted_big: Mobs.Set = .empty,
/// those a bead holds or brings
held: Mobs.Set = .empty,
/// the bead his last light sent: it works on while the key is held
sent: ?u3 = null,
/// beads the held heavy has woken
woken: u3 = 0,
/// the foe the line plays up into the air, a bead higher each time
juggled: ?u8 = null,
juggled_up: f32 = 0,
juggled_to: f32 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const fresh = @import("fresh.zig");
const foe = @import("foe.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
pub const Parts = @import("Colony/Parts.zig");
pub const Pictures = @import("pictures.zig").Of(.colonyfx, 72);
pub const Swims = @import("Colony/Swims.zig");
pub const Trade = @import("Colony/Trade.zig");
const beast = @import("Colony/beast.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_alien_colony = @import("../../fight/form/alien/colony.zig");
pub const BeadLine = @import("../../fight/form/alien/BeadLine.zig");
const player_form_alien = @import("../../player/form/alien.zig");
const fight_hit = @import("../fight/hit.zig");
const burn = @import("../fight/burn.zig");
const game_overworld = @import("../../overworld.zig");

/// one blow of a bead: what it takes, and how hard it is
const Harm = struct { damage: u16, poise: u8 = 1, weight: combat.Weight = .light };

// what a blow of a trade takes at the first level, by the how manieth of it
fn light_harm(kind: BeadLine.Kind, nth: usize) u16 {
    return switch (kind) {
        .sting => 13,
        .grazer => 10,
        .crab => if (nth == 2) 3 else 6,
        .collie => if (nth == 0) 6 else 8,
        .kite => 4,
        .imp => 6,
        .wolf => 14,
        .vulture => if (nth == 0) 7 else 8,
        .skeleton => 8,
    };
}
fn big_harm(kind: BeadLine.Kind, nth: usize) u16 {
    return switch (kind) {
        .sting => fight_form_alien_colony.sting_harm,
        .grazer => 22,
        .crab => switch (nth) {
            0 => 10,
            1 => 14,
            else => 5,
        },
        .collie => if (nth == 0) 12 else 16,
        .kite => 8,
        .imp => 15,
        .wolf => 28,
        .vulture => if (nth == 0) 10 else 20,
        .skeleton => 15,
    };
}
const light_more = [_]u16{ 0, 1, 2 };
const big_more = [_]u16{ 0, 3, 6 };
/// what the wind threw up takes as it lands
const lands_light = 7;
const lands_big = 18;
/// the held heavy let go: each bead of it, the last one, a bite of the beast
const spot_harm = [_]u16{ 6, 7, 0 };
const last_harm = [_]u16{ 22, 28, 0 };
const bite_harm = 9;

/// ticks from one bead of the line let go to the next
const spots_apart = [_]i32{ 24, 18, 0 };
/// px a foe is played higher by each
const plays_up = 9;
/// px a tick a goal moves between two rounds
const goal_pace = 3;
/// stamina a further round of the held light takes
const round_costs = 4;

pub fn reset(self: *Colony, _: Context) void {
    // the line is his and what lies in the grass stays there
    const parts = self.parts;
    if (self.awake) fresh.put(self);
    self.parts = parts;
    self.awake = parts.any();
}

pub fn height(self: *const Colony, i: usize, tick: u32) f32 {
    const played = if (self.juggled == @as(u8, @intCast(i))) self.juggled_up else 0;
    return @max(played, self.tosses.height(i, tick));
}

/// his own arm strikes nobody: the beads do, on their own clocks
pub fn blade(_: *Colony, context: Context, box: ?[4]i32) ?[4]i32 {
    return if (context.held == .colony) null else box;
}

pub fn step(self: *Colony, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .alien and context.held == .colony;
    if (!self.awake and !his) return;
    self.awake = true;
    self.pictures.step();
    self.parts.step();
    self.lands(scene, self.tosses.step(scene));
    self.held = .empty;
    const news = self.beat.step(player, his);
    if (!his) return self.rests();
    if (news.ended) |ended| self.ends(scene, ended);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
    };
    if (player.flinching() or player.grip != null) self.breaks_off();
    self.gathers(scene);
    self.plays(scene);
    const line = &player.alien.colony.line;
    for (line.beads()) |bead| {
        const trade = &self.trades[bead.id];
        if (trade.live) self.goes_on(context, trade, bead.id);
    }
    self.follows(scene);
}

// another weapon in his hands or he is the man again: no bead stays out
fn rests(self: *Colony) void {
    for (&self.trades) |*trade| trade.live = false;
    for (&self.swims.all) |*swim| swim.* = .{};
    self.sent = null;
    self.woken = 0;
    self.juggled = null;
}

fn line_of(scene: Scene) *BeadLine {
    return &scene.player.alien.colony.line;
}

fn feet_of(player: *const Player) [2]f32 {
    return fixed.to_float(player.feet_middle());
}

// a move that ends before its bead has left his arm: it stays with him
fn ends(self: *Colony, scene: Scene, ended: combat.Move) void {
    const act = fight_form_alien_colony.act_of(ended) orelse return;
    switch (act) {
        .sends, .great => for (&self.trades, 0..) |*trade, id| {
            if (!trade.live or trade.thrown) continue;
            trade.settles = scene.player.mode == .attack and
                scene.player.move == fight_form_alien_colony.wakes;
            if (!trade.settles) self.comes_home(scene, trade, @intCast(id));
        },
        .works => self.sent = null,
        .wakes => {
            const player = scene.player;
            const loosed = player.mode == .attack and player.move == fight_form_alien_colony.looses;
            if (!loosed) self.woken = 0;
        },
        .looses => self.woken = 0,
    }
}

// struck, what has not left him yet stays
fn breaks_off(self: *Colony) void {
    for (&self.trades) |*trade| {
        if (trade.live and (!trade.thrown or trade.waits())) trade.live = false;
    }
    self.juggled_to = 0;
}

fn acts(self: *Colony, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const act = fight_form_alien_colony.act_of(move) orelse return;
    const throws = fight_form_alien_colony.throws_at(act, player.gain);
    switch (act) {
        .sends, .great => {
            const phase: Trade.Phase = if (act == .sends) .light else .grow;
            if (tick == 0) self.sends(scene, phase);
            const id = self.sent orelse return;
            const trade = &self.trades[id];
            if (!trade.live or tick > throws) return;
            self.aims(scene, trade);
            trade.goal = trade.wants;
            if (tick < throws) return;
            trade.thrown = true;
            trade.from = feet_of(player);
            line_of(scene).first_goes_last();
            scene.sounds.insert(.swing);
        },
        .works => {},
        .wakes => self.wakes(scene, tick),
        .looses => if (tick == throws) self.looses(scene),
    }
}

fn sends(self: *Colony, scene: Scene, phase: Trade.Phase) void {
    const line = line_of(scene);
    const first = line.row[0];
    self.sent = first.id;
    self.begins(scene, first, phase);
    self.trades[first.id].rounds = if (phase == .grow) line.alike() else 0;
}

// a bead begins from where it is, at rest or still out
fn begins(self: *Colony, scene: Scene, bead: BeadLine.Bead, phase: Trade.Phase) void {
    const player = scene.player;
    const trade = &self.trades[bead.id];
    const swim = &self.swims.all[bead.id];
    const feet = feet_of(player);
    if (trade.live and !trade.waits()) {
        const spot = trade.spot(feet);
        swim.puts(spot.at, spot.up);
    }
    if (!swim.known) {
        const wants = Swims.slot(him(scene), 0, 0);
        swim.puts(.{ feet[0] + wants[0], feet[1] + wants[1] }, wants[2]);
    }
    trade.* = .{
        .live = true,
        .kind = bead.kind,
        .level = player.gain + 1,
        .facing = player_form_alien.facing(player),
        .flip = player.dir == .left,
        .from = feet,
        .start = .{ swim.at[0] - feet[0], swim.at[1] - feet[1] },
        .start_up = swim.up,
    };
    trade.begins(phase);
    // the tick it begins is its first
    trade.ticks = -1;
    self.aims(scene, trade);
    trade.goal = trade.wants;
}

const Reach = struct { from: f32, to: f32 };
// px ahead of him a bead strikes between
fn reach(kind: BeadLine.Kind, phase: Trade.Phase) Reach {
    switch (phase) {
        .spot, .spot2, .last => return .{ .from = 24, .to = 66 },
        .light, .on, .back, .miss, .grow, .big, .big_on, .beast => {},
    }
    const big = phase == .grow or phase == .big or phase == .big_on;
    return switch (kind) {
        .sting => .{ .from = 24, .to = if (big) 104 else 62 },
        .grazer => .{ .from = 24, .to = if (big) 86 else 66 },
        .crab => .{ .from = 24, .to = if (big) 74 else 62 },
        .collie => .{ .from = 26, .to = if (big) 100 else 84 },
        // its wind blows from before the foe
        .kite => if (big) .{ .from = 46, .to = 64 } else .{ .from = 37, .to = 55 },
        .imp => .{ .from = 30, .to = if (big) 84 else 46 },
        .wolf => .{ .from = 24, .to = if (big) 76 else 64 },
        .vulture => .{ .from = 24, .to = if (big) 80 else 70 },
        .skeleton => .{ .from = 24, .to = if (big) 102 else 72 },
    };
}
/// px to either side of his way a foe is still before him, and behind his feet one that is on him
const lane = 13;
const under_him = 8;

// who stands before him: the nearest, for the hound the farthest; nobody: where the sheet's foe is
fn aims(_: *Colony, scene: Scene, trade: *Trade) void {
    const feet = scene.player.feet_middle();
    const own = reach(trade.kind, trade.phase);
    const way = trade.sheet_goal();
    const far = [2]f32{ way[0] / Trade.goal_ahead, way[1] / Trade.goal_ahead };
    const nearest_first: f32 = if (trade.kind == .collie) -1 else 1;
    var found: ?f32 = null;
    var at = [2]f32{ 0, 0 };
    trade.short = 0;
    trade.goal_up = Trade.goal_height;
    for (0..scene.mobs.n + 1) |i| {
        const dummy = i == scene.mobs.n;
        if (!dummy and !scene.mobs.alive(i)) continue;
        const ground = if (dummy) Dummy.feet(game_overworld.built.dummy) else scene.mobs.feet(i);
        const off = fixed.to_float(ground - feet);
        const ahead = off[0] * far[0] + off[1] * far[1];
        const across = off[0] * far[1] + off[1] * far[0];
        if (ahead < -under_him or ahead > own.to + 8 or @abs(across) > lane) continue;
        const best = (found orelse std.math.inf(f32) * nearest_first) * nearest_first;
        if (ahead * nearest_first >= best) continue;
        found = ahead;
        const clamped = std.math.clamp(ahead, own.from, own.to);
        trade.short = @max(0, clamped - ahead);
        at = .{ off[0] + far[0] * (clamped - ahead), off[1] + far[1] * (clamped - ahead) };
        if (!dummy) {
            const middle = fixed.to_float(scene.mobs.middle(i));
            trade.goal_up = std.math.clamp(fixed.to_float(ground)[1] - middle[1], 6, 18);
        }
    }
    trade.aimed = found != null;
    const default = std.math.clamp(Trade.goal_ahead, own.from, own.to);
    const from = fixed.to_float(feet);
    trade.wants = if (found == null)
        .{ from[0] + far[0] * default, from[1] + far[1] * default }
    else
        .{ from[0] + at[0], from[1] + at[1] };
    // it bites into nothing and comes home
    if (trade.phase != .light and trade.phase != .miss) return;
    if (!Trade.has(trade.kind, .miss, trade.level)) return;
    trade.phase = if (trade.aimed) .light else .miss;
}

fn wakes(self: *Colony, scene: Scene, tick: u32) void {
    const line = line_of(scene);
    const now: u3 = @intCast(@min(
        line.n,
        fight_form_alien_colony.awake(tick, scene.player.gain),
    ));
    if (now <= self.woken and tick > 0) return;
    for (line.beads()[if (tick == 0) 0 else self.woken..now]) |bead| {
        // it starts up
        self.swims.all[bead.id].way[1] += 4;
    }
    self.woken = now;
    scene.sounds.insert(.swing);
    if (now == BeadLine.holds[scene.player.gain]) {
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
}

// what is awake goes, one after another; whoever goes is last in line after it
fn looses(self: *Colony, scene: Scene) void {
    const line = line_of(scene);
    const gain = scene.player.gain;
    const going = @min(line.n, @max(1, self.woken));
    for (0..going) |nth| {
        const bead = line.row[0];
        const side: Trade.Phase = if (nth % 2 == 0) .spot else .spot2;
        const one_spot: Trade.Phase = if (nth + 1 == going) .last else side;
        const phase: Trade.Phase = if (gain == 2) .beast else one_spot;
        self.begins(scene, bead, phase);
        const trade = &self.trades[bead.id];
        trade.nth = @intCast(nth);
        trade.ticks = -1 - spots_apart[gain] * @as(i32, @intCast(nth));
        trade.thrown = true;
        line.first_goes_last();
    }
    self.woken = 0;
    self.juggled = null;
    self.juggled_up = 0;
    self.juggled_to = 0;
    scene.sounds.insert(.swing);
}

fn goes_on(self: *Colony, context: Context, trade: *Trade, id: u3) void {
    const scene = context.scene;
    if (trade.settles) {
        trade.ticks -= 1;
        return if (trade.ticks <= 0) self.comes_home(scene, trade, id);
    }
    trade.ticks += 1;
    if (trade.waits()) return;
    if (trade.over() and !self.turns_over(scene, trade, id)) {
        return self.comes_home(scene, trade, id);
    }
    if (trade.thrown and trade.phase != .beast) for (&trade.goal, trade.wants) |*goal, wants| {
        goal.* += std.math.clamp(wants - goal.*, -goal_pace, goal_pace);
    };
    const spot = trade.spot(feet_of(scene.player));
    switch (trade.phase) {
        .grow, .miss => return,
        .beast => return self.bites_by(scene, trade, &spot),
        .spot, .spot2, .last => if (self.falls_due(trade)) return self.plays_on(context, trade),
        .light, .on, .back, .big, .big_on => {},
    }
    if (!trade.thrown) return;
    const due = self.falls_due(trade);
    if (due) self.strikes_ground(scene, trade, &spot);
    if (due or sweeps(trade)) self.strikes(context, trade, &spot);
    self.keeps(scene, trade, &spot);
    const runs = trade.kind == .collie and trade.phase != .back;
    if (runs and @mod(trade.ticks, 6) == 0) self.presses(trade.level, spot.at, .press_s);
}

// the next of its strips; false: it has done its trade
fn turns_over(self: *Colony, scene: Scene, trade: *Trade, id: u3) bool {
    const player = scene.player;
    const works = player.mode == .attack and player.move == fight_form_alien_colony.works;
    switch (trade.phase) {
        .light, .on, .miss => if (works and self.sent == id and scene.vitals.stamina > 0) {
            scene.vitals.spend(round_costs);
            trade.from = feet_of(player);
            const missed = trade.phase == .miss;
            trade.begins(if (missed) .light else .on);
            if (missed) {
                const rest = Swims.slot(him(scene), 0, 0);
                trade.start = .{ rest[0], rest[1] };
                trade.start_up = rest[2];
            }
            self.aims(scene, trade);
            return true;
        } else if (Trade.has(trade.kind, .back, trade.level)) {
            if (trade.phase == .miss) return false;
            trade.begins(.back);
            return true;
        },
        .grow => {
            trade.begins(.big);
            scene.juice.shake = @max(scene.juice.shake, 3);
            return true;
        },
        .big, .big_on => if (trade.rounds > 0 and Trade.has(trade.kind, .big_on, trade.level)) {
            trade.rounds -= 1;
            trade.begins(.big_on);
            return true;
        },
        .back, .spot, .spot2, .last, .beast => {},
    }
    return false;
}

fn comes_home(self: *Colony, scene: Scene, trade: *Trade, id: u3) void {
    const spot = trade.spot(feet_of(scene.player));
    const big = trade.phase == .big or trade.phase == .big_on or trade.phase == .grow;
    self.swims.all[id].puts(spot.at, spot.up);
    if (big) for (&self.swims.all) |*swim| if (swim.inside) {
        swim.puts(spot.at, spot.up);
        swim.inside = false;
    };
    trade.live = false;
}

// a blow of the strip is due this tick
fn falls_due(_: *const Colony, trade: *Trade) bool {
    const at = Trade.blow_at(trade.kind, trade.phase, trade.level, trade.blows) orelse return false;
    if (trade.ticks < at) return false;
    trade.blows += 1;
    return true;
}

/// beads that go through a row of foes: whoever they pass is struck
fn sweeps(trade: *const Trade) bool {
    return switch (trade.phase) {
        .back => true,
        .light, .on, .big, .big_on => switch (trade.kind) {
            .sting, .grazer, .skeleton => true,
            .imp => trade.blows > 0,
            .crab, .collie, .kite, .wolf, .vulture => false,
        },
        .miss, .grow, .spot, .spot2, .last, .beast => false,
    };
}

fn is_big(trade: *const Trade) bool {
    return trade.phase == .big or trade.phase == .big_on;
}

fn harm_of(trade: *const Trade, nth: usize) Harm {
    const gain = trade.level - 1;
    if (!is_big(trade)) return .{ .damage = light_harm(trade.kind, nth) + light_more[gain] };
    const whole = big_harm(trade.kind, nth) + big_more[gain];
    return .{
        // the others of its kind strike half as hard
        .damage = if (trade.phase == .big_on) whole / 2 else whole,
        .poise = 3,
        .weight = .heavy,
    };
}

fn box_round(at: [2]f32, across: f32, up: f32, down: f32) [4]i32 {
    return .{
        @intFromFloat(at[0] - across),
        @intFromFloat(at[1] - up),
        @intFromFloat(2 * across),
        @intFromFloat(up + down),
    };
}

fn strikes(self: *Colony, context: Context, trade: *Trade, spot: *const Trade.Spot) void {
    const scene = context.scene;
    const nth = trade.blows -| 1;
    // there and back: whoever it passed is met again past the middle of its way
    if (sweeps(trade)) {
        if (Trade.blow_at(trade.kind, trade.phase, trade.level, trade.blows)) |next| {
            if (trade.blows > 0) {
                const last = Trade.blow_at(trade.kind, trade.phase, trade.level, nth).?;
                if (trade.ticks == (last + next) / 2) trade.meets_anew();
            }
        }
    } else trade.meets_anew();
    const big = is_big(trade);
    const more: f32 = if (big) 4 else 2;
    const struck = switch (trade.kind) {
        .imp => reaches_back(trade, flames(trade, spot)),
        .kite => box_round(trade.goal, if (big) 24 else 17, 14, 6),
        // at the foe's own feet, whatever side they come from
        .wolf, .vulture => box_round(trade.goal, spot.size + more, 12, 6),
        .sting, .grazer, .crab, .collie, .skeleton => box_round(
            spot.at,
            spot.size + more,
            spot.size + 5,
            6,
        ),
    };
    const box = if (sweeps(trade)) struck else reaches_back(trade, struck);
    const harm = harm_of(trade, nth);
    const from = comes_from(scene, trade);
    var each = scene.mobs.meet(box, .body, &trade.met);
    while (each.next()) |i| {
        trade.met.set(i);
        // a hot shield keeps it off, the wind takes it all the same
        if (!self.hits(scene, trade, spot, i, harm, from) and trade.kind != .kite) continue;
        self.does(context, trade, i, nth);
    }
    strikes_dummy(scene, trade, box, harm);
    if (sweeps(trade) and @mod(trade.ticks, 4) == 0) {
        fight_hit.hit_objects(scene, box, harm.weight);
    }
}

// a foe right before him is nearer than any bead strikes: the blow takes it all the same
fn reaches_back(trade: *const Trade, box: [4]i32) [4]i32 {
    const short: i32 = @intFromFloat(@ceil(trade.short));
    var out = box;
    switch (trade.facing) {
        .right => {
            out[2] += short;
            if (!trade.flip) out[0] -= short;
        },
        .down => {
            out[3] += short;
            out[1] -= short;
        },
        .up => out[3] += short,
    }
    return out;
}

// the flame stands from its mouth to the foe and past it
fn flames(trade: *const Trade, spot: *const Trade.Spot) [4]i32 {
    const way = trade.sheet_goal();
    const long: f32 = if (is_big(trade)) 46 else 28;
    const half = long / 2 + 2;
    const at = [2]f32{
        spot.at[0] + way[0] / Trade.goal_ahead * half,
        spot.at[1] + way[1] / Trade.goal_ahead * half,
    };
    return if (trade.facing == .right) box_round(at, half, 13, 7) else box_round(at, 8, half, half);
}

// who is struck from beyond goes towards him
fn comes_from(scene: Scene, trade: *const Trade) @Vector(2, i32) {
    if (trade.kind != .wolf) return scene.player.feet_middle();
    const way = trade.sheet_goal();
    return fixed.from_floats(.{ trade.goal[0] + way[0], trade.goal[1] + way[1] });
}

// a blow of a bead on mob i; who falls by it leaves a part: what a burn, a fall or another mob
// finishes leaves none
fn hits(
    self: *Colony,
    scene: Scene,
    trade: *const Trade,
    spot: *const Trade.Spot,
    i: usize,
    harm: Harm,
    from: @Vector(2, i32),
) bool {
    const at = scene.mobs.feet(i);
    const home = scene.player.feet_middle() - at;
    if (!fight_hit.hit_mob(scene, i, harm.weight, harm.damage, harm.poise, from, .thud)) {
        return false;
    }
    self.marks(scene, trade, spot, i);
    if (scene.mobs.alive(i)) return true;
    const kind = Parts.left_by(scene.mobs, i) orelse return true;
    // towards him, out from under the wreck some leave where they fell
    const aside = fixed.scale(fixed.unit(home), falls_aside);
    self.parts.lay(kind, at + aside);
    return true;
}
const falls_aside = fixed.sub(15);

// what a bead does to whom it has struck, beside the blow
fn does(self: *Colony, context: Context, trade: *const Trade, i: usize, nth: usize) void {
    const scene = context.scene;
    if (!scene.mobs.alive(i)) return;
    const big = is_big(trade);
    const mob: u8 = @intCast(i);
    const way = fixed.from_floats(trade.sheet_goal());
    const ahead = fixed.unit_or(way, .{ fixed.one, 0 });
    switch (trade.kind) {
        .sting, .grazer, .collie, .wolf, .skeleton => {},
        .crab => if (nth == 2) self.tosses.fling(context, mob, .{
            .way = ahead,
            .px = if (big) 26 else 12,
            .up = if (big) 9 else 5,
            .ticks = 18,
            .lies = 6,
            .turns = null,
        }),
        .kite => {
            self.tosses.fling(context, mob, .{
                .way = ahead,
                .px = if (big) 44 else 26,
                .up = if (big) 36 else 22,
                .ticks = if (big) 46 else 34,
            });
            if (!foe.light(scene.mobs, i)) return;
            self.gusted.set(i);
            self.gusted_big.setValue(i, big);
        },
        .imp => _ = burn.kindle(scene, i, if (big) 2 else 1),
        .vulture => if (big and nth == 0) self.tosses.fling(context, mob, .{
            .way = ahead,
            .px = 0,
            .up = 30,
            .ticks = 38,
            .turns = null,
        }),
    }
}

// what the blow itself leaves, somebody there or not
fn strikes_ground(
    self: *Colony,
    scene: Scene,
    trade: *const Trade,
    spot: *const Trade.Spot,
) void {
    const big = is_big(trade);
    const nth = trade.blows - 1;
    const box = box_round(trade.goal, if (big) 14 else 9, 9, 6);
    const weight: combat.Weight = if (big) .heavy else .light;
    fight_hit.hit_objects(scene, box, weight);
    if (big) scene.juice.shake = @max(scene.juice.shake, 6);
    scene.play_at(if (big) .thud else .swing, fixed.from_floats(trade.goal)[0]);
    const upright = trade.facing != .right;
    switch (trade.kind) {
        .sting, .collie, .wolf, .skeleton => {},
        .grazer => self.pictures.show(.{
            .move = mown[@intFromBool(upright)][@intFromBool(big)],
            .level = trade.level,
            .at = trade.goal,
            .flip = trade.flip,
            .lies = true,
        }),
        .crab, .vulture => if (big and nth > 0) self.presses(trade.level, trade.goal, .press_big),
        .kite => self.blows_from(trade, spot, if (big) .gust_big else .gust),
        .imp => {
            self.blows_from(trade, spot, if (big) .fire_big else .fire);
            self.pictures.show(.{
                .move = if (big) .burnt_big else .burnt,
                .level = trade.level,
                .at = trade.goal,
                .lies = true,
            });
        },
    }
}

const mown = [2][2]Pictures.Fx.Move{ .{ .mown, .mown_big }, .{ .mown_v, .mown_v_big } };

fn presses(self: *Colony, level: u2, at: [2]f32, move: Pictures.Fx.Move) void {
    self.pictures.show(.{ .move = move, .level = level, .at = at, .lies = true });
}

// wind and fire come out of its mouth
fn blows_from(
    self: *Colony,
    trade: *const Trade,
    spot: *const Trade.Spot,
    move: Pictures.Fx.Move,
) void {
    const Fx = Pictures.Fx;
    const strip = Fx.strip(move, trade.level, trade.facing);
    const shown = &@import("../../art/form/alien/pack.zig").Tables.frames[strip.first];
    const mouth = Fx.mark(shown, .mouth) orelse [2]i8{ 0, 0 };
    const side: f32 = if (trade.flip) -1 else 1;
    const way = trade.sheet_goal();
    const edge = (spot.size - 2) / Trade.goal_ahead;
    const at = [2]f32{
        spot.at[0] + way[0] * edge - side * @as(f32, @floatFromInt(mouth[0])),
        spot.at[1] + way[1] * edge,
    };
    self.pictures.show(.{
        .move = move,
        .level = trade.level,
        .facing = trade.facing,
        .at = at,
        .up = spot.up + @as(f32, @floatFromInt(mouth[1])),
        .flip = trade.flip,
    });
}

// the blow on the foe itself, by the way the bead came
fn marks(
    self: *Colony,
    scene: Scene,
    trade: *const Trade,
    spot: *const Trade.Spot,
    i: usize,
) void {
    const big = is_big(trade) or trade.phase == .last;
    const feet = fixed.to_float(scene.mobs.feet(i));
    const middle = fixed.to_float(scene.mobs.middle(i));
    const up = @max(Trade.goal_height, feet[1] - middle[1]) + self.height(i, scene.tick);
    const down = trade.kind == .vulture or trade.phase == .spot or trade.phase == .spot2;
    const way: [2]f32 = if (down) .{ middle[0] - spot.at[0], 30 } else switch (trade.facing) {
        .right => .{ if (trade.flip) -1 else 1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
    self.pictures.show(.{
        .move = blows.get(slant_of(way))[@intFromBool(big)],
        .level = trade.level,
        .at = feet,
        .up = up - Trade.goal_height,
        .flip = way[0] < 0,
    });
    scene.parts.burst(.chaff, scene.mobs.feet(i), up, if (big) 7 else 3, 1.1, 1.2);
}

const Slant = enum { flat, down, straight_down, up, straight_up };
// the tangents half way between two of the eight ways
fn slant_of(way: [2]f32) Slant {
    const across = @abs(way[0]);
    const along = @abs(way[1]);
    if (along < 0.41 * across) return .flat;
    const steep = along > 2.41 * across;
    if (way[1] > 0) return if (steep) .straight_down else .down;
    return if (steep) .straight_up else .up;
}
const blows: std.EnumArray(Slant, [2]Pictures.Fx.Move) = .init(.{
    .flat = .{ .hit_0, .hard_0 },
    .down = .{ .hit_45, .hard_45 },
    .straight_down = .{ .hit_90, .hard_90 },
    .up = .{ .hit_n45, .hard_n45 },
    .straight_up = .{ .hit_n90, .hard_n90 },
});

// between its first and its last blow a claw holds whom it has, the hound brings it
fn keeps(self: *Colony, scene: Scene, trade: *const Trade, spot: *const Trade.Spot) void {
    const last: u8 = switch (trade.kind) {
        .crab => 3,
        .collie => 2,
        .sting, .grazer, .kite, .imp, .wolf, .vulture, .skeleton => return,
    };
    if (trade.blows == 0 or trade.blows >= last) return;
    const to = fixed.from_floats(if (trade.kind == .collie) spot.at else trade.goal);
    var each = trade.met.iterator(.{});
    while (each.next()) |i| {
        if (i >= scene.mobs.n or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        const over = scene.mobs.middle(i) - scene.mobs.feet(i);
        foe.hold(scene, i, to + over, if (trade.kind == .collie) fixed.sub(4) else fixed.one);
        self.held.set(i);
    }
}

fn strikes_dummy(scene: Scene, trade: *Trade, box: [4]i32, harm: Harm) void {
    const dummy = Dummy.feet(game_overworld.built.dummy);
    const at = fixed.px(dummy);
    const inside = at[0] >= box[0] - 4 and at[0] <= box[0] + box[2] + 4 and
        at[1] >= box[1] - 4 and at[1] <= box[1] + box[3] + 4;
    if (!inside or trade.met_dummy) return;
    trade.met_dummy = true;
    const side: i8 = if (dummy[0] >= scene.player.feet_middle()[0]) 1 else -1;
    fight_hit.hit_dummy(scene, side, harm.damage, harm.weight);
}

// one of the line let go strikes the spot: it plays a light foe higher, the last one throws it
fn plays_on(self: *Colony, context: Context, trade: *Trade) void {
    const scene = context.scene;
    const gain = trade.level - 1;
    const last = trade.phase == .last;
    const half: f32 = if (last) 17 else 10;
    const box = reaches_back(trade, box_round(trade.goal, half, 12, 6));
    const harm: Harm = if (last)
        .{ .damage = last_harm[gain], .poise = 4, .weight = .heavy }
    else
        .{ .damage = spot_harm[gain], .poise = 1 };
    const from = scene.player.feet_middle();
    const spot = trade.spot(feet_of(scene.player));
    trade.meets_anew();
    var each = scene.mobs.meet(box, .body, &trade.met);
    while (each.next()) |i| {
        trade.met.set(i);
        if (!self.hits(scene, trade, &spot, i, harm, from)) continue;
        if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i) or foe.slips(scene.mobs, i)) continue;
        if (last) {
            const way = fixed.from_floats(trade.sheet_goal());
            self.tosses.fling(context, @intCast(i), .{
                .way = fixed.unit_or(way, .{ fixed.one, 0 }),
                .px = 30,
                .from = if (self.juggled == @as(u8, @intCast(i))) self.juggled_up else 0,
                .up = 8,
                .ticks = 24,
            });
        } else if (self.juggled == null or self.juggled == @as(u8, @intCast(i))) {
            self.juggled = @intCast(i);
            self.juggled_to = if (gain == 0) 4 else self.juggled_to + plays_up;
        }
    }
    strikes_dummy(scene, trade, box, harm);
    fight_hit.hit_objects(scene, box, harm.weight);
    if (!last) return;
    self.juggled = null;
    self.juggled_up = 0;
    self.presses(trade.level, trade.goal, .press_big);
    self.pictures.show(.{
        .move = if (gain == 0) .burst17 else .burst21,
        .level = trade.level,
        .at = trade.goal,
        .up = trade.goal_up - Trade.goal_height,
    });
    scene.juice.shake = @max(scene.juice.shake, 8);
}

// the foe the line plays with hangs there until the last one or until none comes any more
fn plays(self: *Colony, scene: Scene) void {
    const i = self.juggled orelse return;
    const coming = for (&self.trades) |*trade| {
        if (!trade.live) continue;
        if (trade.phase == .last) break true;
    } else false;
    if (!coming) self.juggled_to = 0;
    self.juggled_up += std.math.clamp(self.juggled_to - self.juggled_up, -2, 1.5);
    const gone = i >= scene.mobs.n or !scene.mobs.alive(i);
    if (gone or (!coming and self.juggled_up <= 0)) {
        self.juggled = null;
        self.juggled_up = 0;
        return;
    }
    foe.hold(scene, i, scene.mobs.middle(i), 0);
    for (&self.trades) |*trade| {
        const spots = trade.phase == .spot or trade.phase == .spot2 or trade.phase == .last;
        if (trade.live and spots) trade.goal_up = Trade.goal_height + self.juggled_up;
    }
}

// the beast: every bead bites once whom it passes
fn bites_by(self: *Colony, scene: Scene, trade: *Trade, spot: *const Trade.Spot) void {
    const first = trade.nth == 0;
    const box = box_round(spot.at, 6 + spot.size / 2, 10, 7);
    const harm: Harm = .{
        .damage = bite_harm + if (first) @as(u16, 5) else 0,
        .poise = if (first) 3 else 1,
        .weight = if (first) .heavy else .light,
    };
    const from = scene.player.feet_middle();
    var each = scene.mobs.meet(box, .body, &trade.met);
    while (each.next()) |i| {
        trade.met.set(i);
        _ = self.hits(scene, trade, spot, i, harm, from);
    }
    strikes_dummy(scene, trade, box, harm);
    if (@mod(trade.ticks, 4) == 0) fight_hit.hit_objects(scene, box, harm.weight);
    if (!first) return;
    // its belly drags: the way round him stays pressed
    if (@mod(trade.ticks, 2) == 0) self.presses(trade.level, spot.at, .press);
    if (@mod(trade.ticks, 8) == 0) {
        scene.parts.burst(.chaff, fixed.from_floats(spot.at), 2, 3, 1.2, 1.4);
    }
    if (@mod(trade.ticks, 16) == 0) {
        scene.play_at(.swing, fixed.from_floats(spot.at)[0]);
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
}

// whoever the wind threw up is struck where it lands
fn lands(self: *Colony, scene: Scene, landed: Mobs.Set) void {
    var each = landed.iterator(.{});
    while (each.next()) |i| {
        if (!self.gusted.isSet(i)) continue;
        self.gusted.unset(i);
        if (!scene.mobs.alive(i)) continue;
        const gain = scene.player.gain;
        const at = fixed.to_float(scene.mobs.feet(i));
        const big = self.gusted_big.isSet(i);
        const own = if (big) lands_big + big_more[gain] else lands_light + light_more[gain];
        _ = fight_hit.hit_mob(scene, i, .flown, own, 1, scene.mobs.feet(i), .thud);
        self.presses(gain + 1, at, if (big) .press_big else .press);
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
}

// the part he walks over joins the line
fn gathers(self: *Colony, scene: Scene) void {
    const player = scene.player;
    const part = self.parts.walked_over(player.feet_middle()) orelse return;
    const line = line_of(scene);
    const level = player.gain + 1;
    const taken = line.takes(part.kind, level);
    if (taken.out) |old| self.falls_out(scene, old);
    const swim = &self.swims.all[taken.id];
    self.trades[taken.id].live = false;
    swim.* = .{ .fresh = 34, .way = .{ if (player.dir == .left) 5 else -5, 7 } };
    swim.puts(fixed.to_float(part.at), 3);
    player.alien.colony.taken = 0;
    scene.parts.burst(.blade, part.at, 1, 6, 1.4, 1.2);
    scene.parts.burst(.chaff, part.at, 5, 5, 1.4, 1.2);
    scene.sounds.insert(.pickup);
}

// its thread tears, it falls, cracks open and is dust
fn falls_out(self: *Colony, scene: Scene, old: BeadLine.Bead) void {
    const trade = &self.trades[old.id];
    const swim = &self.swims.all[old.id];
    var at = swim.at;
    var up = swim.up;
    if (trade.live and !trade.waits()) {
        const spot = trade.spot(feet_of(scene.player));
        at = spot.at;
        up = spot.up;
    }
    if (self.sent == old.id) self.sent = null;
    trade.live = false;
    const move: Pictures.Fx.Move = switch (old.kind) {
        inline else => |kind| @field(Pictures.Fx.Move, "old_" ++ @tagName(kind)),
    };
    const level = scene.player.gain + 1;
    self.pictures.show(.{ .move = move, .level = level, .at = at, .up = up, .falls = 0.4 });
    self.pictures.show(.{ .move = .smoke, .level = level, .at = at, .up = up, .falls = 0.4 });
}

fn him(scene: Scene) Swims.Him {
    const player = scene.player;
    return .{
        .level = player.gain + 1,
        .facing = player_form_alien.facing(player),
        .flip = player.dir == .left,
        .feet = feet_of(player),
        .lift = @floatFromInt(player_form_alien.shown(player).frame().lift),
        .clock = scene.tick / 2,
    };
}

// every second tick the beads at rest swim after him; into the first while it grows
fn follows(self: *Colony, scene: Scene) void {
    const line = line_of(scene);
    const into = self.grown(line);
    if (scene.tick % 2 == 0) self.swims.step(him(scene), line);
    for (line.beads()) |bead| {
        const swim = &self.swims.all[bead.id];
        const trade = &self.trades[bead.id];
        if (trade.live and !trade.waits()) {
            const spot = trade.spot(feet_of(scene.player));
            swim.puts(spot.at, spot.up);
            swim.way = .{ 0, 0 };
            continue;
        }
        const id = into orelse {
            swim.inside = false;
            continue;
        };
        if (trade.live) continue;
        const great = &self.trades[id];
        const spot = great.spot(feet_of(scene.player));
        const whole = Trade.ticks_of(great.kind, .grow, great.level);
        const left: f32 = if (great.phase != .grow)
            0
        else
            @min(1, @as(f32, @floatFromInt(@max(0, whole - goes_in - great.ticks))) /
                @as(f32, @floatFromInt(whole - goes_in - goes_from)));
        swim.inside = left == 0;
        // drawn in faster and faster
        const share = (1 - left) * (1 - left);
        const at = swim.at;
        swim.puts(.{
            at[0] + (spot.at[0] - at[0]) * share,
            at[1] + (spot.at[1] - at[1]) * share,
        }, swim.up + (spot.up - swim.up) * share);
    }
}
// ticks before it is grown the last of them is in it; before the first tick they go the key may
// still be held, then they stay
const goes_in = 6;
const goes_from = 11;

/// the bead all others go into
pub fn grown(self: *const Colony, line: *const BeadLine) ?u3 {
    for (line.beads()) |bead| {
        const trade = &self.trades[bead.id];
        if (!trade.live) continue;
        if (trade.phase == .grow or is_big(trade)) return bead.id;
    }
    return null;
}

test {
    _ = Parts;
    _ = Swims;
    _ = Trade;
    _ = beast;
    _ = @import("test_colony.zig");
}
