//! the zombie beside his body: the blackthorn, the sword in his back, his chains, his wake, crows

const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const stored = @import("../../art/base/stored.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const crow_ways = @import("../../art/form/zombie/crow_ways.zig");
const player_look = @import("../../player/look.zig");
const player_form_zombie = @import("../../player/form/zombie.zig");
const Wet = @import("../../overworld/Wet.zig");
const Lurch = @import("../../system/form/zombie/Lurch.zig");
const Crows = @import("../../system/form/zombie/Crows.zig");
const dug = @import("zombie/dug.zig");
const streak = @import("zombie/streak.zig");
const sword_drawn = @import("zombie/sword_drawn.zig");
const sword_smear = @import("zombie/sword_smear.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const door_drawn = @import("zombie/door_drawn.zig");
const shovel_drawn = @import("zombie/shovel_drawn.zig");
const TellySeen = @import("zombie/TellySeen.zig");
const telly_drawn = @import("zombie/telly_drawn.zig");
const telly_out = @import("zombie/telly_out.zig");
const arm_drawn = @import("zombie/arm_drawn.zig");
const irons_drawn = @import("zombie/irons_drawn.zig");
const gallows_drawn = @import("zombie/gallows_drawn.zig");
const sods_drawn = @import("zombie/sods_drawn.zig");
const candelabra_drawn = @import("zombie/candelabra_drawn.zig");
const candelabra_fires = @import("zombie/candelabra_fires.zig");
const plough_drawn = @import("zombie/plough_drawn.zig");
const furrow_drawn = @import("zombie/furrow_drawn.zig");
const casket_drawn = @import("zombie/casket_drawn.zig");
const chains_drawn = @import("zombie/chains_drawn.zig");
const old_wound_drawn = @import("zombie/old_wound_drawn.zig");
const player_form_zombie_old_wound = @import("../../player/form/zombie/old_wound.zig");
const tumbled = @import("cyborg/drill/tumbled.zig");
const key_bias = @import("../key_bias.zig");
const blink = @import("../blink.zig");
const cull = @import("engine:cull.zig");

const Tables = zombie_pack.Tables;
const Steel = player_form_zombie.Steel;
const Birds = Tables.Of(.crows);

/// two crows dive at once at most
const streaks_most = 2 * streak.most;
pub const max_sprites = 2 * crow_ways.most_birds + 5 + streaks_most + Lurch.marks_most +
    sword_drawn.max_sprites + door_drawn.max_sprites + shovel_drawn.max_sprites +
    telly_drawn.max_sprites + telly_out.max_sprites + arm_drawn.max_sprites +
    tumbled.max_sprites + irons_drawn.max_sprites + gallows_drawn.max_sprites +
    candelabra_drawn.max_sprites + candelabra_fires.max_sprites +
    plough_drawn.max_sprites + furrow_drawn.max_sprites + casket_drawn.max_sprites +
    chains_drawn.max_sprites + old_wound_drawn.max_sprites;
pub const max_ground = Lurch.marks_most + sword_drawn.max_ground + door_drawn.max_ground +
    shovel_drawn.max_ground + telly_out.max_ground + arm_drawn.max_ground +
    irons_drawn.max_ground + gallows_drawn.max_ground + candelabra_drawn.max_ground +
    candelabra_fires.max_ground + plough_drawn.max_ground + furrow_drawn.max_ground +
    casket_drawn.max_ground + chains_drawn.max_ground + old_wound_drawn.max_ground;

/// what lies and flies apart from him
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    if (game.runs.driven.awake) sword_drawn.add(sorted, &game.runs.driven);
    if (game.runs.door.awake) {
        door_drawn.add_marks(sorted, &game.runs.door, .of(&game.counters), game.tick);
    }
    if (game.runs.shovel.awake) shovel_drawn.add_run(sorted, &game.runs.shovel, game.tick);
    if (game.runs.telly.awake) telly_out.add_marks(sorted, &game.runs.telly);
    if (game.runs.arm.awake) arm_drawn.add_marks(sorted, &game.runs.arm);
    if (game.runs.irons.awake) irons_drawn.add_marks(sorted, &game.runs.irons);
    if (game.runs.gallows.awake) gallows_drawn.add_marks(sorted, &game.runs.gallows);
    if (game.runs.candelabra.awake) candelabra_fires.add_marks(sorted, &game.runs.candelabra);
    if (game.runs.casket.awake) casket_drawn.add_marks(sorted, &game.runs.casket);
    add_marks(sorted, &game.lurch);
    old_wound_drawn.add_field(sorted, &game.old_wound);
    add_crows(sorted, &game.crows, game.tick);
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    draw_t: f32,
    _: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.drawn_id() != .zombie) return;
    const at = stored.stand(player_look.sprite_at(player, draw_t));
    if (player_form_zombie_old_wound.changes(player)) {
        return old_wound_drawn.add_body(sorted, player, at, feet_key);
    }
    const now = player_form_zombie.shown(player);
    const flip = player_form_zombie.flips(player);
    for (Tables.pieces(now.frame())) |piece| {
        const nudge: f32 = switch (player_form_zombie.layer(now, piece)) {
            .uwake => -0.09,
            .uthorn => -0.06,
            .body => continue,
            .thorn => 0.06,
            // over what he holds before him
            .grip => 0.14,
        };
        const drawn = player_form_zombie.placed_piece(piece, at, flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), feet_key + nudge);
    }
    if (player.fighter() == .door) door_drawn.add(sorted, player, at, feet_key, game.tick);
    if (player.fighter() == .shovel) shovel_drawn.add(sorted, player, at, feet_key, game.tick);
    if (player.fighter() == .telly) telly_drawn.add(sorted, player, &game.runs.telly, at, feet_key);
    if (player.fighter() == .arm) arm_drawn.add(sorted, player, at, feet_key);
    // out of its rest it is no picture: the pen draws it (add_blade)
    const at_rest = now.at_rest(player_form_zombie.sword_level(player)) orelse return;
    if (player.zombie.out > 0) return;
    for (Tables.pieces(at_rest)) |piece| {
        const nudge: f32 = switch (@as(Steel.Layer, @fromBackingInt(@intCast(piece.layer)))) {
            .usteel => -0.03,
            .steel => 0.03,
        };
        const drawn = player_form_zombie.placed_piece(piece, at, flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), feet_key + nudge);
    }
}

/// the sword he fights with, or that blows drove out at his chest; the dents in his door
pub fn add_blade(sorted: *Sorted, game: *const Game, draw_t: f32, cam: [2]f32) void {
    const player = &game.player;
    const figure = player_look.sprite_at(player, draw_t);
    const telly: TellySeen = .{
        .player = player,
        .run = &game.runs.telly,
        .mobs = &game.mobs,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
        .tick = game.tick,
    };
    if (telly.run.awake) telly_out.add_run(sorted, telly);
    if (game.runs.irons.awake) irons_drawn.add_furrow(sorted, &game.runs.irons, cam);
    if (game.runs.gallows.awake) sods_drawn.add(sorted, &game.runs.gallows.crawl.sods, cam);
    if (game.runs.candelabra.awake) {
        sods_drawn.add(sorted, &game.runs.candelabra.sods, cam);
        const wet: Wet = .of(&game.counters);
        candelabra_fires.add(sorted, &game.runs.candelabra, wet, cam, game.tick);
    }
    if (game.runs.plough.awake) furrow_drawn.add(sorted, game, cam);
    if (game.runs.casket.awake) sods_drawn.add(sorted, &game.runs.casket.sods, cam);
    // a blow he takes blinks him, not what he drags; the flood takes it all with him
    if (player.drawn_id() != .zombie or blink.under(game)) return;
    const irons: irons_drawn.Seen = .{
        .player = player,
        .run = &game.runs.irons,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
        .tick = game.tick,
    };
    chains_drawn.add(sorted, .{
        .chains = &game.zombie_chains,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
    });
    if (player_form_zombie_old_wound.changes(player)) return;
    if (player.fighter() == .irons) irons_drawn.add_irons(sorted, irons);
    if (player.fighter() == .gallows) gallows_drawn.add_all(sorted, .{
        .game = game,
        .player = player,
        .run = &game.runs.gallows,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
        .tick = game.tick,
    });
    if (player.fighter() == .candelabra) candelabra_drawn.add(sorted, .{
        .game = game,
        .run = &game.runs.candelabra,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
    });
    const plough: plough_drawn.Seen = .{
        .game = game,
        .run = &game.runs.plough,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
    };
    if (player.fighter() == .plough) plough_drawn.add(sorted, plough);
    if (player.fighter() == .casket) casket_drawn.add(sorted, .{
        .game = game,
        .run = &game.runs.casket,
        .feet = stored.stand(figure),
        .cam = cam,
    });
    if (blink.off(game)) return;
    if (player.fighter() == .plough) plough_drawn.add_strap(sorted, plough);
    if (player.fighter() == .telly) telly_drawn.add_held(sorted, telly);
    if (player.fighter() == .arm) arm_drawn.add_arm(sorted, .{
        .player = player,
        .run = &game.runs.arm,
        .feet = stored.stand(figure),
        .key = cull.bottom(figure),
        .cam = cam,
        .tick = game.tick,
    });
    if (player.fighter() == .irons) irons_drawn.add_cuffs(sorted, irons);
    const now = player_form_zombie.shown(player);
    if (player.fighter() == .door) {
        door_drawn.add_dents(sorted, player, stored.stand(figure), cull.bottom(figure), cam);
    }
    if (now.move != null and player.zombie.out == 0) return;
    var lines: [sword_smear.frames_most]sword_smear.Line = undefined;
    const smeared = smeared_by(player, now, game.tick, &lines);
    sword_drawn.add_blade(sorted, .{
        .blade = player_form_zombie.blade(player, now, game.tick),
        .feet = stored.stand(figure),
        .flip = player_form_zombie.sword_flips(player),
        .white = player_form_zombie.flashes(player),
        .cam = cam,
        .key = cull.bottom(figure),
        .lines = lines[0..smeared.count],
        .since = smeared.since,
    });
}

const Smeared = struct { count: usize = 0, since: u8 = 0 };

// where the blade was in the frames of its strip in which it smears itself, oldest first
fn smeared_by(
    player: *const Player,
    now: player_form_zombie.Shown,
    tick: u64,
    lines: *[sword_smear.frames_most]sword_smear.Line,
) Smeared {
    if (now.sheet != .sword) return .{};
    const pose = driven.pose(player.move, player.mode_ticks, player.gain);
    const from, const to = driven.smears(pose.move) orelse return .{};
    const frame_ticks = 2;
    const here = pose.tick / frame_ticks;
    const last = @min(here, to / frame_ticks - 1);
    const since = here - last;
    if (pose.tick < from or since > sword_smear.stays) return .{};
    const oldest = @max(from / frame_ticks, here -| (sword_smear.frames_most - 1));
    if (oldest > last) return .{};
    const way: @Vector(2, f64) = switch (now.facing) {
        .right => .{ 1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
    const count = last - oldest + 1;
    for (lines[0..count], oldest..) |*line, frame| {
        const then = player_form_zombie.earlier(now, @intCast(frame * frame_ticks));
        var gone: f64 = 0;
        for (frame + 1..here + 1) |later| {
            gone += player_form_zombie.gone(now, @intCast(later * frame_ticks));
        }
        const aside = way * @as(@Vector(2, f64), @splat(gone * frame_ticks));
        line.* = .of(player_form_zombie.blade(player, then, tick), aside);
    }
    return .{ .count = count, .since = @intCast(since) };
}

fn moved_aside(sprite: *layout.Sprite, off: [2]f32) void {
    sprite.x += @round(off[0]);
    sprite.y += @round(off[1]);
}

/// who is in the hand of his arm, in a noose or in a hand of his box is where that is
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    if (game.runs.arm.awake) moved_aside(sprite, game.runs.arm.apart_of(i));
    if (game.runs.gallows.awake) moved_aside(sprite, game.runs.gallows.apart_of(i));
    if (game.runs.casket.awake) {
        moved_aside(sprite, game.runs.casket.apart_of(i));
        // his bar and signs stand over the box
        sprite.y -= casket_drawn.raises(&game.runs.casket, i);
    }
}

/// in place of `sprite`: who lies or hangs in the hand of his arm, in a noose, in his box
pub fn turned(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite, key: f32) bool {
    if (game.runs.casket.awake) {
        if (casket_drawn.add_guest(sorted, game, i, sprite)) return true;
        if (game.runs.casket.turn_of(i)) |turn| {
            return tumbled.lay(sorted, game, i, sprite, key, turn, .whole);
        }
    }
    const in_hand = if (game.runs.arm.awake) game.runs.arm.turn_of(i) else null;
    const hangs = if (game.runs.gallows.awake) game.runs.gallows.turn_of(i) else null;
    const turn = in_hand orelse hangs orelse return false;
    return tumbled.lay(sorted, game, i, sprite, key, turn, .eighths);
}

/// what mob i wears is drawn with it already: it is in his box
pub fn wears_inside(game: *const Game, i: usize) bool {
    return game.runs.casket.awake and game.runs.casket.is_in(i);
}

pub const light = old_wound_drawn.light;

fn add_marks(sorted: *Sorted, lurch: *const Lurch) void {
    for (&lurch.marks) |*mark| {
        const frame = mark.frame() orelse continue;
        const x: f32 = @floatFromInt(mark.at[0]);
        const y: f32 = @floatFromInt(mark.at[1]);
        for (Tables.pieces(frame)) |piece| {
            const at = [2]f32{ x, y };
            switch (mark.move) {
                .furrow1, .furrow2 => dug.lay(sorted, piece, at, mark.flip),
                .blot => {
                    const shown = dug.piece(piece, at);
                    const drawn = player_form_zombie.placed_piece(shown, at, mark.flip);
                    sorted.add_keyed(cell.unlit(drawn), y + key_bias.shot);
                },
            }
        }
    }
}

fn add_crows(sorted: *Sorted, crows: *const Crows, tick: u64) void {
    if (crows.asleep()) return;
    for (&crows.fallen) |*piece| add_fallen(sorted, piece);
    if (crows.gone == 1) return;
    // the tick a frame of theirs began on shows it half way
    const half = tick % crow_ways.frame_ticks == 1;
    for (crows.birds[0..crows.count()], 0..) |*bird, nth| {
        const pos = bird.drawn(half);
        const at = [2]f32{ @round(pos[0]), @round(pos[1]) };
        const up = @max(0, @round(pos[2] + bird.rides()));
        const near: f32 = switch (bird.state) {
            .stoops, .pecks => 0.6,
            .rounds, .looks_down, .home => 0,
        };
        const frame = picture(bird, nth == 0 and crows.level > 1, crows.level);
        const raised = [2]f32{ at[0], at[1] - up };
        const high: u8 = @intFromFloat(@min(up, 255));
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, raised, bird.left);
            sorted.add_keyed(stored.aloft(drawn, high), at[1] + near);
        }
        add_streak(sorted, bird, half, crows.level, at[1] + near - 0.1);
        const load = bird.load orelse continue;
        if (bird.view == .away) continue;
        const beak = frame.mark(.beak);
        const across: f32 = @floatFromInt(if (bird.left) -@as(i16, beak[0]) else beak[0]);
        const hangs = [2]f32{ raised[0] + across, raised[1] + @as(f32, @floatFromInt(beak[1])) };
        add_load(sorted, load, hangs, high, at[1] + near + 0.1);
    }
}

fn add_load(sorted: *Sorted, what: u2, at: [2]f32, high: u8, key: f32) void {
    const strip = Birds.strip(.load, 1, .right);
    for (Tables.pieces(&Tables.frames[strip.first + what])) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, at, false);
        sorted.add_keyed(stored.aloft(drawn, high), key);
    }
}

fn add_fallen(sorted: *Sorted, piece: *const Crows.Fallen) void {
    const fades = 10;
    if (piece.lain >= Crows.Fallen.lies) return;
    if (piece.lain > fades and piece.lain % 4 < 2) return;
    const at = [2]f32{ @round(piece.at[0]), @round(piece.at[1]) };
    const up = @round(piece.at[2]);
    // it hangs from its top px: on the ground it lies on its lowest
    const tall = 4;
    const raised = [2]f32{ at[0], at[1] - up - tall };
    add_load(sorted, piece.what, raised, @intFromFloat(up), at[1] - 0.1);
}

fn picture(bird: *const Crows.Bird, leads: bool, level: u2) *const Tables.Frame {
    const move: Birds.Move = switch (bird.view) {
        .side => if (leads) .leadside else .side,
        .away => if (leads) .leadaway else .away,
        .come => if (leads) .leadcome else .come,
    };
    const pose: Crows.Pose = switch (bird.view) {
        .side => bird.pose,
        .away, .come => switch (bird.pose) {
            .up, .land => .up,
            .down, .low => .down,
            .mid, .bow, .stoop => .mid,
        },
    };
    return &Tables.frames[Birds.strip(move, level, .right).first + @backingInt(pose)];
}

fn add_streak(sorted: *Sorted, bird: *const Crows.Bird, half: bool, level: u2, key: f32) void {
    const breast = 1;
    var way: [Crows.Bird.trail_most][2]f32 = undefined;
    const known = bird.trail[0..bird.trail_n];
    for (known, way[0..known.len]) |at, *seen| seen.* = .{ at[0], at[1] - at[2] - breast };
    if (known.len > 0 and bird.state == .stoops) {
        const head = bird.drawn(half);
        way[0] = .{ head[0], head[1] - head[2] - breast };
    }
    streak.draw(.{ .sorted = sorted, .key = key }, way[0..known.len], bird.pos[1], level);
}

test {
    _ = @import("test_zombie.zig");
}
