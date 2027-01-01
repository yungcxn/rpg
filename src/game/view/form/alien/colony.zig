//! the Colony beside his body: beads at rest and at their trades, sinews, parts, what they leave

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const form_pack = @import("form_pack");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const AlienShape = @import("../../../art/form/alien/Shape.zig");
const sinew = @import("../../../art/form/alien/sinew.zig");
const fight_form_alien_colony = @import("../../../fight/form/alien/colony.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Player = @import("../../../Player.zig");
const input_control = @import("../../../input/control.zig");
const Colony = @import("../../../system/weapon/Colony.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const blink = @import("../../blink.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = alien_pack.Tables;
const Him = fight_form_alien_colony.Strips;
const Beads = Colony.Trade.Beads;
const BeadLine = @import("../../../fight/form/alien/BeadLine.zig");
const Swims = Colony.Swims;

/// the most runs his sinews come to (the test below)
const max_runs = 800;
/// a bead has itself and four smears
const max_pieces = 5 * @as(usize, BeadLine.most);
const pieces_a_picture = 2;
pub const max_sprites = max_runs + max_pieces + Colony.Parts.most +
    pieces_a_picture * Colony.Pictures.room;
pub const max_ground = Colony.Parts.most + pieces_a_picture * Colony.Pictures.room;

// round his feet's key: the sinews at rest and their beads are behind him, the first before him
const Part = enum { sinews, beads };
fn depth(behind: bool, part: Part) f32 {
    return switch (part) {
        .sinews => if (behind) -0.09 else 0.05,
        .beads => if (behind) -0.08 else 0.07,
    };
}

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, look: GameView, cam: [2]f32) void {
    add_field(sorted, &game.runs.colony);
    const player = &game.player;
    // the line goes with the alien: out of the seam and into it he has none
    if (player.form != .alien or player.alien.held.set != .colony) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const colony = &game.runs.colony;
    if (!colony.awake) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const at = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    var drawing: Drawing = .{
        .sorted = sorted,
        .layer = layer,
        .colony = colony,
        .player = player,
        .cam = cam,
        .at = at,
        .key = key,
        .tick = game.tick,
        .feet = fixed.to_float(player.feet_middle()),
    };
    drawing.line(&player.alien.colony.line);
}

const Drawing = struct {
    sorted: *Sorted,
    layer: *Layer,
    colony: *const Colony,
    player: *const Player,
    cam: [2]f32,
    /// where his feet are drawn, and where the sim has them
    at: [2]f32,
    feet: [2]f32,
    key: f32,
    tick: u32,

    fn line(self: *Drawing, beads: *const BeadLine) void {
        const frame = player_form_alien.shown(self.player).frame();
        const root = self.mark(frame, .root);
        const back = self.mark(frame, .back);
        const level = self.player.gain + 1;
        const behind = self.player.dir == .up;
        const woken = self.colony.woken;
        const full = beads.n == BeadLine.holds[level - 1];
        const oldest = if (full) beads.oldest() else null;
        // a depth of sinews after the other: they are drawn over one layer
        var resting: Cords = .{ .level = level, .clock = self.tick / 2 };
        resting.begins(self.layer, self.cam);
        var last = back;
        for (beads.beads(), 0..) |own, place| {
            const trade = &self.colony.trades[own.id];
            const swim = &self.colony.swims.all[own.id];
            if (trade.live and !trade.waits()) continue;
            if (place == 0 or swim.inside or !swim.known) continue;
            var px = self.hangs(swim);
            const loose = oldest == place and swim.loose > 0.2;
            resting.cord(last, px);
            last = px;
            if (loose) {
                const drop = Swims.drop(swim);
                const long: usize = @intFromFloat(@round(drop));
                resting.strand(px, long);
                px[0] += @floatCast(trig.sin(@as(f64, @floatFromInt(self.tick)) * 0.055) * 1.6);
                px[1] += drop;
            }
            const awake = place < woken or swim.fresh > 12 or swim.fresh % 4 > 1 or trade.live;
            const sleeps: Mood = if (loose) .oldest else .asleep;
            self.small(own.kind, px, if (awake) .awake else sleeps);
        }
        if (self.colony.grown(beads) == null) {
            const side: f32 = if (self.player.dir == .left) -1 else 1;
            resting.knots(last, side, self.colony.swims.speed, BeadLine.holds[level - 1] - beads.n);
        }
        resting.puts(self.sorted, self.key + depth(!behind, .sinews));
        var before: ?[3]f32 = null;
        for (beads.beads(), 0..) |own, place| {
            const trade = &self.colony.trades[own.id];
            const swim = &self.colony.swims.all[own.id];
            if (trade.live and !trade.waits()) {
                self.works(trade, root, &before);
            } else if (place == 0 and !swim.inside and swim.known) {
                self.first(own.kind, swim, self.hangs(swim), root, behind);
            }
        }
    }

    fn mark(self: *const Drawing, frame: *const Tables.Frame, which: Him.Mark) [2]f32 {
        const own = Him.mark(frame, which) orelse [2]i8{ 0, -20 };
        const x: f32 = @floatFromInt(own[0]);
        const side: f32 = if (self.player.dir == .left) -1 else 1;
        const y: f32 = @floatFromInt(own[1]);
        return .{ self.at[0] + side * x, self.at[1] + y - @as(f32, @floatFromInt(frame.lift)) };
    }

    // a bead at rest goes with him as he is drawn between two ticks
    fn hangs(self: *const Drawing, swim: *const Swims.Swim) [2]f32 {
        const own = swim.shown(self.tick);
        return .{
            own[0] + self.at[0] - self.feet[0],
            own[1] - own[2] + self.at[1] - self.feet[1],
        };
    }

    fn first(
        self: *Drawing,
        kind: BeadLine.Kind,
        swim: *const Swims.Swim,
        px: [2]f32,
        root: [2]f32,
        behind: bool,
    ) void {
        const level = self.player.gain + 1;
        const side: f32 = if (self.player.dir == .left) -1 else 1;
        var cords: Cords = .{ .level = level, .clock = self.tick / 2 };
        cords.begins(self.layer, self.cam);
        cords.cord(root, .{ px[0] - side * 5, px[1] });
        cords.puts(self.sorted, self.key + depth(behind, .sinews));
        // leaning 24 12 0 12 24 degrees, then twice with its jaws about
        const turn = std.math.clamp(@round(swim.leans / 12), -2, 2);
        const lull = self.tick / 2 % 44;
        const at: u8 = if (turn == 0 and lull > 36)
            5 + @as(u8, @intFromBool(lull > 40))
        else
            @intFromFloat(2 - turn);
        const move: Beads.Move = switch (kind) {
            inline else => |own| @field(Beads.Move, @tagName(own) ++ "_first"),
        };
        const strip = Beads.strip(move, level, .right);
        const frame = &Tables.frames[strip.first + @min(at, strip.count - 1)];
        self.bead(frame, px, side < 0, self.key + depth(behind, .beads));
    }

    const Mood = enum { awake, open, asleep, oldest };

    fn small(self: *Drawing, kind: BeadLine.Kind, px: [2]f32, mood: Mood) void {
        const behind = self.player.dir == .up;
        const key = self.key + depth(!behind, .beads);
        const side = self.player.dir == .left;
        self.bead(small_frame(kind, self.player.gain + 1, mood), px, side, key);
    }

    fn works(
        self: *Drawing,
        trade: *const Colony.Trade,
        root: [2]f32,
        before: *?[3]f32,
    ) void {
        const spot = trade.spot(self.feet);
        const px = [2]f32{ spot.at[0], spot.at[1] - spot.up };
        // from behind the foe it is under him, else over who stands on its row
        const key = spot.at[1] + if (spot.behind) -key_bias.shot else key_bias.shot;
        var cords: Cords = .{ .level = trade.level, .clock = self.tick / 2 };
        cords.begins(self.layer, self.cam);
        const hooked = trade.phase == .beast;
        const from = if (hooked) before.* else [3]f32{ root[0], root[1], self.at[1] };
        if (from) |start| {
            cords.cord(.{ start[0], start[1] }, px);
            cords.puts(self.sorted, @min(start[2], spot.at[1]) - 0.5);
        }
        before.* = .{ px[0], px[1], spot.at[1] };
        self.bead(spot.frame, px, spot.flip, key);
    }

    fn bead(
        self: *Drawing,
        frame: *const Tables.Frame,
        px: [2]f32,
        flip: bool,
        key: f32,
    ) void {
        // its middle is where the sheet's feet are
        const at = [2]f32{ @round(px[0]), @round(px[1]) };
        for (Tables.pieces(frame)) |piece| {
            const part: Beads.Layer = @fromBackingInt(@intCast(piece.layer));
            const nudge: f32 = switch (part) {
                .bead => 0,
                // where it was: under it
                .us1, .us2, .us3, .us4 => -0.01,
            };
            const drawn = stored.standing(at, @intCast(piece.body), piece.foot, flip);
            self.sorted.add_keyed(drawn, key + nudge);
        }
    }
};

fn small_frame(kind: BeadLine.Kind, level: u2, mood: Drawing.Mood) *const Tables.Frame {
    const move: Beads.Move = switch (kind) {
        inline else => |own| @field(Beads.Move, @tagName(own) ++ "_small"),
    };
    const strip = Beads.strip(move, level, .right);
    return &Tables.frames[strip.first + @min(@backingInt(mood), strip.count - 1)];
}

/// sinews of one depth, over the picture round his feet
const Cords = struct {
    level: u2,
    clock: u32,
    layer: *Layer = undefined,

    fn begins(self: *Cords, layer: *Layer, cam: [2]f32) void {
        self.layer = layer;
        layer.begin(cam);
    }

    fn cord(self: *Cords, a: [2]f32, b: [2]f32) void {
        var shape: AlienShape = undefined;
        shape.clear();
        // the picture is wider than tall and deeper above its feet: both ends fit round the middle
        const origin = middle(a, b);
        sinew.cord(&shape, self.level, wide(a), wide(b), origin, self.clock);
        self.lays(&shape, origin);
    }

    fn strand(self: *Cords, a: [2]f32, long: usize) void {
        var shape: AlienShape = undefined;
        shape.clear();
        sinew.strand(&shape, wide(a), wide(a), self.clock, long);
        self.lays(&shape, wide(a));
    }

    fn knots(self: *Cords, a: [2]f32, side: f32, speed: f32, n: usize) void {
        if (n == 0) return;
        var shape: AlienShape = undefined;
        var under: AlienShape = undefined;
        shape.clear();
        sinew.knots(&shape, &under, wide(a), wide(a), side, speed, self.clock, n);
        self.lays(&shape, wide(a));
    }

    fn lays(self: *Cords, shape: *const AlienShape, origin: [2]f64) void {
        const pen = self.layer.lit_pen();
        var each = shape.drawn();
        while (each.next()) |px| {
            const x: f64 = @floatFromInt(px.x);
            const y: f64 = @floatFromInt(px.y);
            pen.put(@round(origin[0]) + x, @round(origin[1]) + y, px.color);
        }
    }

    fn puts(self: *Cords, sorted: *Sorted, key: f32) void {
        self.layer.put(sorted, key);
    }
};

fn wide(px: [2]f32) [2]f64 {
    return .{ px[0], px[1] };
}
fn middle(a: [2]f32, b: [2]f32) [2]f64 {
    return .{ @round((a[0] + b[0]) / 2), @round((a[1] + b[1]) / 2) + 40 };
}

/// what lies and stands in the world: he may have another weapon in his hands by then
fn add_field(sorted: *Sorted, colony: *const Colony) void {
    if (!colony.awake) return;
    for (&colony.parts.all) |*part| if (part.live) add_part(sorted, part);
    for (&colony.pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        for (Tables.pieces(frame)) |piece| {
            const own = grown(piece, picture.at);
            const at = [2]f32{
                @round(picture.at[0]),
                @round(picture.at[1]) - if (picture.lies) 0 else @round(picture.up),
            };
            const drawn = stored.standing(at, @intCast(own.body), own.foot, picture.flip);
            if (picture.lies) {
                sorted.add_ground(cell.of_earth(cell.flat(drawn)));
            } else sorted.add_keyed(drawn, picture.at[1] + key_bias.shot);
        }
    }
}

// a nest of pressed grass, the bead in it stirs and looks about
fn add_part(sorted: *Sorted, part: *const Colony.Parts.Part) void {
    const Fx = Colony.Pictures.Fx;
    const level = 1;
    const sim = fixed.to_float(part.at);
    const at = [2]f32{ @round(sim[0]), @round(sim[1]) };
    for (Tables.pieces(&Tables.frames[Fx.strip(.nest, level, .right).first])) |piece| {
        const own = grown(piece, at);
        const drawn = stored.standing(at, @intCast(own.body), own.foot, false);
        sorted.add_ground(cell.of_earth(cell.flat(drawn)));
    }
    const stirs = part.age / 2 % 26;
    const up: f32 = if (stirs == 21 or stirs == 25) 5 else 4;
    const mood: Drawing.Mood = if (stirs > 17) .open else .awake;
    for (Tables.pieces(small_frame(part.kind, level, mood))) |piece| {
        const middle_px = [2]f32{ at[0], at[1] - up };
        const drawn = stored.standing(middle_px, @intCast(piece.body), piece.foot, false);
        sorted.add_keyed(drawn, at[1] + key_bias.shot);
    }
}

// where no grass grows no green is torn up
fn grown(piece: form_pack.Piece, at: [2]f32) form_pack.Piece {
    return if (bare_ground.is_bare(.{ at[0], at[1] })) piece.on_bare_ground() else piece;
}

test "colony: his line at rest and at its trades keeps to its sprites" {
    var most: usize = 0;
    const kinds = [_]BeadLine.Kind{ .kite, .collie, .vulture, .wolf, .skeleton, .imp };
    for (1..alien_pack.levels + 1) |worn| for ([_]@FieldType(Player, "dir"){ .up, .right }) |dir| {
        var game = Game.init_plain();
        game.player.form = .alien;
        game.skilltree.set_blade_level(.colony, @intCast(worn));
        game.player.alien.held = .{ .set = .colony, .levels = game.skilltree.alien };
        game.player.dir = dir;
        const line = &game.player.alien.colony.line;
        for (kinds[0 .. BeadLine.holds[worn - 1] - 1]) |kind| _ = line.takes(kind, @intCast(worn));
        for (0..700) |tick| {
            // lights as fast as they go, then the whole line let go
            const lights = tick < 400 and tick % 27 < 2;
            const held = tick >= 430 and tick < 520;
            var input: input_control.Actions = .empty;
            input.setPresent(.attack, lights);
            input.setPresent(.heavy, held);
            game.step(input);
            var buffers: Sorted.Buffers(2 * max_sprites, max_ground) = .{};
            var sorted = buffers.sorted();
            var layer: Layer = undefined;
            const feet = fixed.to_float(game.player.feet_middle());
            const cam = [2]f32{ feet[0] - 160, feet[1] - 100 };
            add(&sorted, &layer, &game, .{}, cam);
            most = @max(most, sorted.n);
        }
    };
    if (most > max_sprites or most * 3 < max_sprites * 2) {
        std.debug.print("his line comes to {d} sprites of {d}\n", .{ most, max_sprites });
        return error.ColonySprites;
    }
}
