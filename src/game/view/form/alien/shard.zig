//! the Shard beside his body: what he holds, its smear, the shapes that swim round him, his scales

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");
const form_pack = @import("form_pack");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const AlienShape = @import("../../../art/form/alien/Shape.zig");
const plating = @import("../../../art/form/alien/plating.zig");
const scales = @import("../../../art/form/alien/scales.zig");
const shoal = @import("../../../art/form/alien/shoal.zig");
const tail_blow = @import("../../../art/form/alien/tail_blow.zig");
const alien_shard_numbers = @import("../../../art/form/alien/shard_numbers.zig");
const fight_form_alien_shard = @import("../../../fight/form/alien/shard.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_shard = @import("../../../player/form/alien/shard.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Player = @import("../../../Player.zig");
const Shard = @import("../../../system/weapon/Shard.zig");
const shard_heavies = @import("shard/heavies.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const blink = @import("../../blink.zig");
const view_mob = @import("../../mob.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = alien_pack.Tables;
const Fx = Shard.Pictures.Fx;

/// the most runs the pens come to: the smear of his hew (the test below), what swims, the
/// motes, the skin on a foe
const max_smear = 2400;
const max_runs = max_smear + 1400;
const max_pieces = 16;
pub const max_sprites = max_runs + max_pieces + 2 * most_pictures + heavies_room;
pub const max_ground = 2 * most_pictures + heavies_room;
const most_pictures = Shard.Pictures.room + Shard.Pictures2.room + Shard.Pictures3.room;
/// what the heavies' files draw in the land, of each kind of sprite
const heavies_room = blk: {
    var out: usize = 0;
    for (std.meta.declarations(shard_heavies)) |name| {
        out += @field(shard_heavies, name).max_sprites;
    }
    break :blk out;
};

// round his feet's key, from the back: what swims behind him, his pieces by their order, what hangs
// before him, the smear, what swims before him
const key_behind = -0.09;
const key_piece = 0.005;
const key_held = 0.03;
const key_smear = 0.06;
const key_before = 0.08;

pub const Drawing = struct {
    sorted: *Sorted,
    layer: *Layer,
    cam: [2]f32,
    shape: AlienShape,
    other: AlienShape,

    pub fn clears(self: *Drawing) void {
        self.shape.clear();
        self.other.clear();
    }

    /// the picture with its 0, 0 on the whole px `at`
    pub fn lays(self: *Drawing, shape: *const AlienShape, at: [2]f32, flip: bool, key: f32) void {
        self.layer.begin(self.cam);
        var pen = self.layer.lit_pen().in_light(&.{ .snow, .sky });
        if (flip) pen.mirror = at[0] - 0.5;
        var each = shape.drawn();
        while (each.next()) |dot| pen.put(at[0] + px(dot.x), at[1] + px(dot.y), dot.color);
        self.layer.put(self.sorted, key);
    }
};

pub fn whole(at: [2]f32) [2]f32 {
    return .{ @floor(at[0] + 0.5), @floor(at[1] + 0.5) };
}

fn px(value: anytype) f64 {
    return @floatFromInt(value);
}

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    const run = &game.runs.shard;
    const his = player.drawn_id() == .alien and player.alien.held.set == .shard;
    if (!run.awake and !his) return;
    // set by clears: a default would copy its whole 60 KB
    var drawing: Drawing = undefined;
    drawing.sorted = sorted;
    drawing.layer = layer;
    drawing.cam = cam;
    if (run.awake) add_field(&drawing, game);
    if (!his or player_form_alien_change.hidden(player) or blink.off(game)) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const at = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    const pose = player_form_alien_shard.pose(player);
    const own: Him = .{
        .drawing = &drawing,
        .player = player,
        .run = run,
        .pose = pose,
        .now = player_form_alien.shown(player),
        .at = at,
        .key = key,
        .flip = player.dir == .left,
    };
    own.add_pieces();
    own.add_held();
    own.add_shell();
    own.add_smear();
    own.add_reserve();
    own.add_tail_blow();
}

const Him = struct {
    drawing: *Drawing,
    player: *const Player,
    run: *const Shard,
    pose: player_form_alien_shard.Pose,
    now: player_form_alien.Shown,
    at: [2]f32,
    key: f32,
    flip: bool,

    fn carried(self: *const Him) *const fight_form_alien_shard.Carried {
        return &self.player.alien.shard;
    }

    // all of his picture but the figure itself, in its order
    fn add_pieces(self: *const Him) void {
        const frame = self.now.frame();
        const pieces = Tables.pieces(frame);
        var own: f32 = 0;
        for (pieces, 0..) |piece, nth| if (piece.layer == self.pose.strip.body) {
            own = @floatFromInt(nth);
        };
        const bare = self.carried().out and self.pose.deed != null;
        for (pieces, 0..) |piece, nth| {
            if (piece.layer == self.pose.strip.body) continue;
            // his claws alone: the thing is out of his hand
            if (bare and piece.layer != self.pose.strip.tail) continue;
            const over = @as(f32, @floatFromInt(nth)) - own;
            const metal: Metal = if (piece.layer == self.pose.strip.tail) .no else .yes;
            self.puts(piece, self.at, self.key + over * key_piece, metal);
        }
    }

    const Metal = enum { yes, no };

    fn puts(self: *const Him, piece: form_pack.Piece, at: [2]f32, key: f32, metal: Metal) void {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, self.flip);
        const aloft = stored.aloft(drawn, self.now.frame().lift);
        // the metal shines by itself at night, he does not
        self.drawing.sorted.add_keyed(if (metal == .yes) cell.unlit(aloft) else aloft, key);
    }

    // where a mark of his frame is, his feet: it has none there
    fn marked(self: *const Him, place: ?u8) [2]f32 {
        const mark = self.now.frame().marks[place orelse return self.at];
        if (std.meta.eql(mark, alien_pack.no_mark)) return self.at;
        const x: f32 = @floatFromInt(mark[0]);
        const y: f32 = @floatFromInt(mark[1]);
        return .{ self.at[0] + if (self.flip) -x else x, self.at[1] + y };
    }

    // what he has learnt hangs on his hand in every strip that holds him alone
    fn add_held(self: *const Him) void {
        const own = self.pose.own orelse return;
        const held = self.carried();
        if (held.out) return self.add_left();
        const learns = own == .learn and self.pose.tick < fight_form_alien_shard.learn.held;
        if (learns) return self.add_coming();
        const row = fight_form_alien_shard.shapes.row(held.newest());
        const calls = own == .call and row.up != null;
        const strip = if (calls) row.up.? else row.held;
        const pictures = strip.pictures(self.now.level, self.now.facing);
        const tick: u32 = @as(u32, held.baked) % hold_round;
        const nth = Tables.frame_at(pictures, if (calls) 0 else tick);
        const frame = &Tables.frames[pictures.first + nth];
        const own_strip = self.pose.strip;
        var at = self.marked(if (row.grown) own_strip.root else own_strip.hand);
        // it stands on legs of its own beside him
        const stands = strip.row(self.now.level, self.now.facing, nth).stands;
        if (stands != alien_shard_numbers.hangs and own != .dodge) {
            at[1] = self.at[1] + @as(f32, @floatFromInt(stands));
        }
        for (Tables.pieces(frame)) |piece| self.puts(piece, at, self.key + key_held, .yes);
    }

    // it is out: what stayed in his hand
    fn add_left(self: *const Him) void {
        const held = self.carried();
        const strip = fight_form_alien_shard.shapes.row(held.known[0]).left orelse return;
        const pictures = strip.pictures(self.now.level, self.now.facing);
        const nth = Tables.frame_at(pictures, @as(u32, held.baked) % hold_round);
        const at = self.marked(self.pose.strip.hand);
        for (Tables.pieces(&Tables.frames[pictures.first + nth])) |piece| {
            self.puts(piece, at, self.key + key_held, .yes);
        }
    }

    // the scales close to the new shape out of his hand
    fn add_coming(self: *const Him) void {
        const teacher = self.run.teacher orelse return;
        if (self.pose.tick < fight_form_alien_shard.learn.comes) return;
        const span = fight_form_alien_shard.learn.held - fight_form_alien_shard.learn.comes;
        const gone = self.pose.tick - fight_form_alien_shard.learn.comes + 1;
        const there = px(gone) / px(@as(u16, span));
        const strip = fight_form_alien_shard.shapes.row(teacher.shape).held;
        const pictures = strip.pictures(self.now.level, self.now.facing);
        const pieces = Tables.pieces(&Tables.frames[pictures.first]);
        if (pieces.len == 0) return;
        const angle = px(strip.row(self.now.level, self.now.facing, 0).angle);
        self.drawing.clears();
        const shape = &self.drawing.shape;
        scales.closing(shape, &self.drawing.other, pieces[0], angle, there, self.clock());
        const at = self.marked(self.pose.strip.hand);
        self.drawing.lays(shape, whole(at), self.flip, self.key + key_held);
    }

    fn clock(self: *const Him) f64 {
        return px(self.carried().free / 2);
    }

    // the crab's shell: it shuts over him, rolls, springs open
    fn add_shell(self: *const Him) void {
        const now = self.pose.deed orelse return;
        if (now.deed.act != .rolls) return;
        const facing = self.now.facing;
        const level = self.now.level;
        if (self.run.ball.live) {
            const pictures = Fx.strip(.ball, level, facing);
            const turns = self.run.ball.turned * (1 / @as(f32, std.math.tau));
            const share = turns - @floor(turns);
            const nth: usize = @intFromFloat(share * @as(f32, @floatFromInt(pictures.count)));
            const frame = &Tables.frames[pictures.first + @min(nth, pictures.count - 1)];
            const at = [2]f32{ self.at[0], self.at[1] - @round(self.run.ball.up) };
            for (Tables.pieces(frame)) |piece| self.puts(piece, at, self.key, .yes);
            return;
        }
        const whole_shut = Fx.ticks(.shut, level, facing);
        const shut_at = now.deed.waits_at;
        const opens_at = shut_at + now.deed.waits;
        const tick = if (now.since < shut_at)
            (now.since + whole_shut) -| shut_at
        else
            (opens_at + whole_shut) -| (now.since + 1);
        const shuts = now.since < shut_at and now.since + whole_shut >= shut_at;
        const opens = now.since >= shut_at and now.since + 1 < opens_at + whole_shut;
        if (!shuts and !opens) return;
        const pictures = Fx.strip(.shut, level, facing);
        const nth = Tables.frame_at(pictures, @min(tick, whole_shut - 1));
        const frame = &Tables.frames[pictures.first + nth];
        for (Tables.pieces(frame)) |piece| self.puts(piece, self.at, self.key + key_held, .yes);
    }

    // the last places of what strikes, worked out of its strip: nothing of it is kept
    fn add_smear(self: *const Him) void {
        const now = self.pose.deed orelse return;
        if (self.carried().out) return;
        const level = self.now.level;
        const facing = self.now.facing;
        var way: Way = undefined;
        const strikes = lay_way(&way, self.pose.strip, level, facing, self.now.at);
        if (!strikes or now.deed.act == .rolls) return;
        self.drawing.clears();
        const shape = &self.drawing.shape;
        const feet = whole(self.at);
        const other = &self.drawing.other;
        scales.smear(shape, other, &way, level, feet[0], self.clock(), facing == .down);
        self.drawing.lays(shape, feet, self.flip, self.key + key_smear);
    }

    // the `nth` of those he holds
    fn swimming(self: *const Him, nth: usize) scales.School {
        return .{
            .place = px(nth - 1) * std.math.pi,
            .clock = self.clock(),
            .level = self.now.level,
            .hand = .{ 12, -12 },
            .out = self.run.schools[nth - 1],
        };
    }

    // the oldest closes over his shoulder, strikes who is behind him and swims on with the others
    fn add_tail_blow(self: *const Him) void {
        const blow = &self.run.tail_blow;
        if (!blow.live) return;
        const strip = fight_form_alien_shard.shapes.row(blow.shape).behind orelse return;
        const facing: form_pack.Facing = switch (blow.dir) {
            .down => .down,
            .up => .up,
            .left, .right => .right,
        };
        const pieces = Tables.pieces(&Tables.frames[strip.pictures(self.now.level, facing).first]);
        if (pieces.len == 0) return;
        const from = self.swimming(self.carried().known.len - 1).spot();
        const now = tail_blow.place(blow.frame(), facing, from, .{ blow.to[0], blow.to[1] });
        const flip = blow.dir == .left;
        // up the picture it passes behind his head
        const by_him: f32 = if (blow.dir == .down) key_behind else key_before;
        const key = @max(self.key + by_him, self.at[1] + blow.foot + key_before);
        self.drawing.clears();
        tail_blow.streak(&self.drawing.shape, blow.frame(), facing, now.at);
        self.drawing.lays(&self.drawing.shape, whole(self.at), flip, key);
        const x: f32 = @floatCast(now.at[0]);
        const y: f32 = @floatCast(now.at[1]);
        const at = whole(.{ self.at[0] + if (flip) -x else x, self.at[1] + y });
        if (now.there >= 0.99) {
            for (pieces) |piece| {
                const drawn = stored.standing(at, @intCast(piece.body), piece.foot, flip);
                self.drawing.sorted.add_keyed(cell.unlit(drawn), key + key_piece);
            }
            return;
        }
        self.drawing.clears();
        const shape = &self.drawing.shape;
        const angle = tail_blow.angle(facing);
        scales.closing(shape, &self.drawing.other, pieces[0], angle, now.there, self.clock());
        self.drawing.lays(shape, at, flip, key + key_piece);
    }

    // the shapes he holds besides swim round him as small schools, with none his own loose scales
    fn add_reserve(self: *const Him) void {
        const held = self.carried();
        const level = self.now.level;
        const count = @min(held.count, level);
        const hidden = player_form_alien.body_of(self.now) == null;
        if (hidden) return;
        if (count > 1) for (1..count) |nth| {
            // the oldest is at its blow
            if (nth + 1 == held.known.len and self.run.tail_blow.live) continue;
            const swims = self.swimming(nth);
            self.drawing.clears();
            scales.school(&self.drawing.shape, swims);
            const over: f32 = if (swims.before()) key_before else key_behind;
            self.drawing.lays(&self.drawing.shape, whole(self.at), self.flip, self.key + over);
        };
        if (level < 3 or count > 1) return;
        const facing = self.now.facing;
        const lies = self.pose.strip.swim(level, facing, self.now.at) orelse return;
        const pose: shoal.Pose = .{
            .lean = hundredths(lies.lean),
            .sink = hundredths(lies.sink),
            .drag = hundredths(lies.drag),
            .away = hundredths(lies.away),
            .hand = .{ hundredths(lies.hand[0]), hundredths(lies.hand[1]) },
            .head = .{ hundredths(lies.head[0]), hundredths(lies.head[1]) },
        };
        self.drawing.clears();
        const under = &self.drawing.shape;
        const over = &self.drawing.other;
        shoal.swim(under, over, facing, &pose, self.clock());
        self.drawing.lays(under, whole(self.at), self.flip, self.key + key_behind);
        self.drawing.lays(over, whole(self.at), self.flip, self.key + key_before);
    }
};

const Way = [scales.smear_places]scales.Blade;

// where the blade was in the last frames of `strip` up to `at`, oldest first; false: none struck
fn lay_way(
    way: *Way,
    strip: *const alien_shard_numbers.Strip,
    level: u2,
    facing: form_pack.Facing,
    at: usize,
) bool {
    const pictures = strip.pictures(level, facing);
    var strikes = false;
    var gone: f64 = 0;
    for (0..way.len) |back| {
        const nth = at -| back;
        const held = strip.row(level, facing, nth);
        const place = &way[way.len - 1 - back];
        place.* = .{
            .root = .{ px(held.hand[0]), px(held.hand[1]) },
            .angle = px(held.angle),
            .long = px(held.length) / 10,
            .strikes = held.hot > 0 and back <= at,
        };
        // the sheet says 0 to 360: it turned the short way
        if (back > 0) {
            const turned = place.angle - way[way.len - back].angle;
            if (turned > 180) place.angle -= 360;
            if (turned < -180) place.angle += 360;
        }
        switch (facing) {
            .right => place.root[0] -= gone,
            .down => place.root[1] -= gone,
            .up => place.root[1] += gone,
        }
        strikes = strikes or place.strikes;
        if (nth > 0) gone += px(Tables.frames[pictures.first + nth].go) / 10;
    }
    return strikes;
}

fn hundredths(value: i16) f64 {
    return px(value) / 100;
}

/// a round of what hangs in his hand, ticks
const hold_round = 120;

/// what lies, flies and runs in the land, and the metal on the foe he learns from
fn add_field(drawing: *Drawing, game: *const Game) void {
    const run = &game.runs.shard;
    add_pictures(drawing, &run.pictures);
    add_pictures(drawing, &run.pictures2);
    add_pictures(drawing, &run.pictures3);
    const level = game.player.gain + 1;
    for (&run.motes.all) |*mote| if (mote.live) {
        drawing.clears();
        const seed = px(mote.seed);
        scales.mote(&drawing.shape, level, mote.angle, px(mote.ticks / 2), seed, mote.is_down());
        const at = whole(.{ mote.at[0], mote.at[1] - mote.up });
        drawing.lays(&drawing.shape, at, false, mote.at[1] + key_bias.shot);
    };
    add_hound(drawing, game);
    inline for (comptime std.meta.declarations(shard_heavies)) |name| {
        @field(shard_heavies, name).add(drawing, game);
    }
    if (run.teacher) |*teacher| if (game.mobs.alive(teacher.mob)) add_skin(drawing, game, teacher);
}

fn add_pictures(drawing: *Drawing, pictures: anytype) void {
    for (&pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        for (Tables.pieces(frame)) |piece| {
            const at = [2]f32{
                @round(picture.at[0]),
                @round(picture.at[1]) - if (picture.lies) 0 else @round(picture.up),
            };
            const drawn = stored.standing(at, @intCast(piece.body), piece.foot, picture.flip);
            if (picture.lies) {
                drawing.sorted.add_ground(cell.of_earth(cell.flat(drawn)));
            } else drawing.sorted.add_keyed(drawn, picture.at[1] + key_bias.shot);
        }
    }
}

fn add_hound(drawing: *Drawing, game: *const Game) void {
    const hound = &game.runs.shard.hound;
    if (hound.phase == .none) return;
    const strip = Fx.strip(.hound, game.player.gain + 1, .right);
    const ticks = Fx.ticks(.hound, game.player.gain + 1, .right);
    const at = Tables.frame_at(strip, player_form_alien.round_of(@truncate(game.tick), ticks));
    for (Tables.pieces(&Tables.frames[strip.first + at])) |piece| {
        const drawn = stored.standing(
            whole(hound.at),
            @intCast(piece.body),
            piece.foot,
            hound.looks < 0,
        );
        drawing.sorted.add_keyed(cell.unlit(drawn), hound.at[1]);
    }
}

// its plates climb him who teaches row by row, stand up, slip off him as one and swim to the hand
fn add_skin(drawing: *Drawing, game: *const Game, teacher: *const Shard.Teacher) void {
    const learn = fight_form_alien_shard.learn;
    const ticks = teacher.ticks;
    if (ticks < learn.runs or ticks >= learn.slid) return;
    const mobs = &game.mobs;
    const level = game.player.gain + 1;
    const clock = px(game.player.alien.shard.free / 2);
    const feet = whole(fixed.to_float(mobs.feet(teacher.mob)));
    const his = fixed.to_float(game.player.feet_middle());
    const key = @max(feet[1], his[1]) + key_bias.shot;
    // set by read: a default would copy its whole 30 KB
    var figure: AlienShape = undefined;
    read_mob(&figure, game, teacher.mob, feet);
    const cast: plating.Cast = .of(&figure, clock);
    const toward_palm = palm(game.player.dir);
    const hand = [2]f64{ his[0] + toward_palm[0] - feet[0], his[1] + toward_palm[1] - feet[1] };
    drawing.clears();
    const shape = &drawing.shape;
    if (ticks < learn.rises) {
        const frame = px((ticks - learn.runs) / 2 + 1);
        const climbs = frame / px(@as(u16, (learn.rises - learn.runs) / 2));
        plating.settled(shape, &cast, climbs);
        drawing.lays(shape, feet, false, key);
        drawing.clears();
        add_stream(shape, &cast, hand, climbs, px(ticks - learn.runs) / 2, level);
        drawing.lays(shape, feet, false, key);
        return;
    }
    if (ticks < learn.slides) {
        plating.raised(shape, &cast, level, 1.1);
        plating.settled(shape, &cast, 1);
        drawing.lays(shape, feet, false, key);
        return;
    }
    plating.slides(shape, &drawing.other, &cast, .{
        .side = if (his[0] < feet[0]) -1 else 1,
        .hand = hand,
        .gone = px(ticks - learn.slides) / px(@as(u16, learn.slid - learn.slides)),
        .big = mobs.row(teacher.mob).heft != .small,
    });
    drawing.lays(shape, feet, false, key);
}

// px from his feet his open hand is as he learns
fn palm(dir: @FieldType(Player, "dir")) [2]f64 {
    return switch (dir) {
        .right => .{ 17, -14 },
        .left => .{ -17, -14 },
        .down => .{ -8, -4 },
        .up => .{ 9, -12 },
    };
}

// mob i as it is drawn now, round its feet, the layers over its body too
fn read_mob(out: *AlienShape, game: *const Game, i: usize, feet: [2]f32) void {
    out.clear();
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    const worn = view_mob.skins(game, i, &skins);
    read_sprite(out, view_mob.sprite(game, i), feet);
    for (skins[0..worn]) |skin| read_sprite(out, skin, feet);
}

fn read_sprite(out: *AlienShape, sprite: layout.Sprite, feet: [2]f32) void {
    const size: layout.Size = @bitCast(sprite.size);
    const shown: layout.Cell = @bitCast(sprite.cell);
    const wide = @as(usize, size.w) * layout.tile_px;
    const left: i32 = @intFromFloat(@round(sprite.x) - feet[0]);
    const top: i32 = @intFromFloat(@round(sprite.y) - feet[1]);
    for (0..@as(usize, size.h) * layout.tile_px) |y| for (0..wide) |x| {
        const color = base_sheet.pixel(
            @as(usize, shown.tx) * layout.tile_px + if (shown.flip) wide - 1 - x else x,
            @as(usize, shown.ty) * layout.tile_px + y,
        );
        if (color == 0) continue;
        const at = [2]i32{ left + @as(i32, @intCast(x)), top + @as(i32, @intCast(y)) };
        out.put(at[0], at[1], @fromBackingInt(@intCast(color)));
    };
}

// out of his palm in a bow, each scale to the row that is being laid
fn add_stream(
    shape: *AlienShape,
    cast: *const plating.Cast,
    hand: [2]f64,
    climbs: f64,
    frames: f64,
    level: u2,
) void {
    const count = 13 + 3 * @as(usize, level);
    const high = px(-cast.frame.top);
    const wide = px(cast.frame.right - cast.frame.left) * 0.4;
    const row = -climbs * high;
    const share_of_all = 1 / px(count);
    // the last of them are on their way as the highest row is laid
    const on = @min(1, (1 - climbs) * 1.8);
    for (0..count) |nth| {
        const at = @rem(px(nth) * share_of_all + frames * 0.075, 1);
        if (at > frames * 0.13 or at < (1 - on) * 1.3) continue;
        const beside: f64 = if (nth % 3 > 0) 1 else -1;
        const noise = number.noise(@intCast(nth), 3, 0);
        const end = [2]f64{ wide * (0.2 + 0.8 * noise) * beside, row - 2 };
        const bow = trig.sin(std.math.pi * at) * (8 + 5 * px(nth % 3));
        const way = trig.atan2(end[1] - hand[1], end[0] - hand[0]) * (180.0 / std.math.pi);
        scales.scale(shape, .{
            .at = .{ number.mix(hand[0], end[0], at), number.mix(hand[1], end[1], at) - bow },
            .angle = way,
            .long = if (level > 1) 5.8 else 4.6,
            .turn = px(nth) + cast.clock * 0.4,
            .wide = 1.5,
        });
    }
    shape.outline(.ink);
}

test "shard: the smear of no blow takes more runs than are kept for it" {
    const shapes = fight_form_alien_shard.shapes;
    var most: usize = 0;
    var drawing: Drawing = undefined;
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(form_pack.Facing)) |facing| {
        const level: u2 = @intCast(worn);
        for (0..std.enums.values(shapes.Shape).len + 1) |nth| {
            const row = shapes.row(if (nth == 0) null else std.enums.values(shapes.Shape)[nth - 1]);
            var deeds: [2 + 8]*const shapes.Deed = @splat(&row.lights[0]);
            deeds[1] = row.heavy;
            for (row.heavy.parts, deeds[2..][0..row.heavy.parts.len]) |*part, *own| own.* = part;
            for (deeds) |deed| {
                const pictures = deed.strip.pictures(level, facing);
                for (0..pictures.count) |at| {
                    var way: Way = undefined;
                    if (!lay_way(&way, &deed.strip, level, facing, at)) continue;
                    drawing.clears();
                    const shape = &drawing.shape;
                    scales.smear(shape, &drawing.other, &way, level, 0, 0, facing == .down);
                    most = @max(most, runs_of(shape));
                }
            }
        }
    };
    try std.testing.expect(most > 400 and most <= max_smear);
}

fn runs_of(shape: *const AlienShape) usize {
    var runs: usize = 0;
    var each = shape.drawn();
    var last: [2]i32 = .{ -1000, 0 };
    var color: @import("palette").Color = .clear;
    while (each.next()) |dot| {
        if (dot.y != last[1] or dot.x != last[0] + 1 or dot.color != color) runs += 1;
        last = .{ dot.x, dot.y };
        color = dot.color;
    }
    return runs;
}
