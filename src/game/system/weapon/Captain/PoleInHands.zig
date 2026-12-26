//! the pole and the spyglass as his two hands hold them on the frame he shows: whichever hand it is

const std = @import("std");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const Player = @import("../../../Player.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const fire_pole = @import("../../../art/form/pirate/captain/fire_pole.zig");
const eyeglass = @import("../../../art/form/pirate/captain/eyeglass.zig");
const InHands = @import("../Gun/InHands.zig");

const PoleInHands = @This();

// the eye in the third level's pole is shut for so many strip frames of so many
const blinks = 5;
const blinks_every = 74;

/// world px on the screen; its fires, `sway` are the caller's to set
grip: fire_pole.Grip,
behind: bool,
spyglass: ?Spyglass,
/// the line his soles stand on
soles: f64,

pub const Spyglass = struct {
    hand: [2]f64,
    degrees: f64,
    left: bool,
    seen: eyeglass.Seen,
    behind: bool,
};

const Held = struct { hand: [2]f64, degrees: f64, long: f64, behind: bool };

/// null: his body hides both, or the pole is not seen in this frame
pub fn of(player: *const Player, one: player_form_pirate.Shown, tick: u32) ?PoleInHands {
    const table = &pirate_pack.table;
    const frame = one.frame();
    const feet = player_form_pirate.ground(player.pos);
    const flags = table.flags[frame];
    const sword: ?Held = held(one, feet, .{
        .hand = table.hand[frame],
        .angle = table.angle[frame],
        .long = table.long[frame],
        .behind = flags & @backingInt(pirate_pack.Flag.behind) != 0,
    });
    const other: ?Held = held(one, feet, .{
        .hand = table.off[frame],
        .angle = table.off_angle[frame],
        .long = table.off_long[frame],
        .behind = flags & @backingInt(pirate_pack.Flag.off_behind) != 0,
    });
    const own = sword orelse other orelse return null;
    const t = tick / 2;
    // the pole in the one hand, what the other holds then is the spyglass
    const looks = if (sword != null) other else null;
    return .{
        .grip = .{
            .level = player_form_pirate.level(player),
            .hand = own.hand,
            .degrees = own.degrees,
            .long = own.long,
            .left = one.dir == .left,
            .t = t,
            .awake = t % blinks_every >= blinks,
            .soles = feet[1],
        },
        .behind = own.behind,
        .spyglass = if (looks) |tube| .{
            .hand = tube.hand,
            .degrees = tube.degrees,
            .left = one.dir == .left,
            .seen = switch (one.dir) {
                .left, .right => .side,
                .down => .front,
                .up => .back,
            },
            .behind = tube.behind,
        } else null,
        .soles = feet[1],
    };
}

/// where its points are: under them on the field on his own line, px over it. a mark of the
/// points has its `at` and `up` from here
pub fn head(in_hands: *const PoleInHands) struct { at: [2]f32, up: f32 } {
    const at = fire_pole.point(in_hands.grip, 0, 0);
    return .{
        .at = .{ @floatCast(at[0]), @floatCast(in_hands.soles - InHands.soles_px) },
        .up = @floatCast(in_hands.soles - at[1]),
    };
}

const Raw = struct { hand: [2]i8, angle: i16, long: u8, behind: bool };

fn held(one: player_form_pirate.Shown, feet: [2]f32, raw: Raw) ?Held {
    const unseen = std.mem.eql(i8, &raw.hand, &pirate_pack.gone);
    if (raw.angle == pirate_pack.empty or unseen) return null;
    const left = one.dir == .left;
    const x: f64 = @floatFromInt(raw.hand[0]);
    const y: f64 = @floatFromInt(raw.hand[1]);
    const degrees: f64 = @floatFromInt(raw.angle);
    return .{
        .hand = .{ feet[0] + if (left) -x else x, feet[1] + y },
        .degrees = if (left) 180 - degrees else degrees,
        .long = @as(f64, @floatFromInt(raw.long)) / 100,
        .behind = raw.behind,
    };
}

test "in hands: the pole is in one hand in all he does, the spyglass only as he looks through it" {
    const t = std.testing;
    var player: Player = .init(.{ 0, 0 });
    player.form = .pirate;
    player.hats.set = .scarf;
    const moves = [_]pirate_pack.Move{
        .idle, .walk,  .run,         .hurt,       .stab,       .swing,       .butt, .glass,
        .call, .tap,   .glass_hold,  .glass_let,  .steer,      .order,       .let,  .dash,
        .land, .tired, .steer_ahead, .steer_back, .steer_left, .steer_right,
    };
    for (1..pirate_pack.levels + 1) |level| {
        player.hats.levels.set(.scarf, @intCast(level));
        for (moves) |move| for ([_]@TypeOf(player.dir){ .right, .left, .down, .up }) |dir| {
            var tick: u32 = 0;
            while (tick < 64) : (tick += 2) {
                const one = player_form_pirate.posed_to(&player, move, tick, dir);
                const own = PoleInHands.of(&player, one, tick) orelse {
                    std.debug.print("no pole: {t} {t} {d}\n", .{ move, dir, tick });
                    return error.NoPole;
                };
                const feet = player_form_pirate.ground(player.pos);
                try t.expect(@abs(own.grip.hand[0] - feet[0]) < 32);
                const looks = move == .glass or move == .glass_hold;
                if (own.spyglass != null and !looks) {
                    std.debug.print("a spyglass: {t} {t} {d}\n", .{ move, dir, tick });
                    return error.Spyglass;
                }
                if (move == .glass_hold) try t.expect(own.spyglass != null);
            }
        };
    }
}
