//! the pirate under his own black water: how deep he stands in it, and who of the two is seen there

const Player = @import("../../../Player.zig");
const art_player = @import("../../../art/player.zig");
const pirate_change = @import("../../../art/form/pirate/change.zig");
const skim = @import("../../../art/form/pirate/skim.zig");

pub const frame_ticks = 2;
const into_ticks: u32 = pirate_change.into_frames * frame_ticks;
const back_ticks: u32 = pirate_change.back_frames * frame_ticks;

pub fn way(player: *const Player) pirate_change.Way {
    return if (player.morph_to == .human) .back else .into;
}

/// ticks the change he is in takes
pub fn change_ticks(player: *const Player) u32 {
    return switch (way(player)) {
        .into => into_ticks,
        .back => back_ticks,
    };
}

pub fn changes(player: *const Player) bool {
    return player.mode == .morph and player.drawn_id() == .pirate;
}

/// the frame of the picked strip his change is at
pub fn change_frame(player: *const Player) u32 {
    return (player.mode_ticks -| 1) / frame_ticks;
}

/// the frame of his body in the dash; null: he is on the grass
pub fn skim_frame(player: *const Player) ?u8 {
    if (player.form != .pirate or player.grip != null or player.flinching()) return null;
    switch (player.mode) {
        .roll => {
            // the frame whose share of the dash has begun, counted up: no divide
            const passed = player.mode_ticks * skim.way_frames;
            var at: u8 = 0;
            while (at + 1 < skim.way_frames and
                (at + 1) * @as(u32, player.rolling.ticks) <= passed) at += 1;
            return at;
        },
        .idle, .walk, .run => {
            if (player.since_roll >= skim.up_frames * frame_ticks) return null;
            return skim.way_frames + @as(u8, @intCast(player.since_roll / frame_ticks));
        },
        .attack, .morph, .swap => return null,
    }
}

/// his dash goes away from where he looks: he hops back
pub fn goes_back(player: *const Player) bool {
    return @reduce(.Add, player.roll_vel * player.dir.way()) < 0;
}

/// how deep in the water he is and how high over it, px; `man`: the cell of the man he still or
/// again is
pub const Seen = struct {
    depth: u8,
    up: u8 = 0,
    who: union(enum) { pirate, man: u32, nobody },
};

/// null: he stands on the grass, drawn as ever
pub fn seen(player: *const Player) ?Seen {
    if (skim_frame(player)) |frame| {
        const depth = skim.depth(frame);
        return if (depth == 0) null else .{ .depth = depth, .who = .pirate };
    }
    if (!changes(player)) return null;
    const shown = pirate_change.shown(way(player), change_frame(player));
    return .{
        .depth = shown.depth,
        .up = shown.up,
        .who = switch (shown.body) {
            .pirate => .pirate,
            .under => .nobody,
            .man => |man| .{ .man = man_cell(player, man) },
        },
    };
}

fn man_cell(player: *const Player, man: pirate_change.Man) u32 {
    return switch (man) {
        .lift => |at| art_player.lift.get(player.dir).cell(at),
        .hurt => art_player.hurt.get(player.dir).cell(0),
        .roll => |at| art_player.roll.get(player.dir).cell(at),
    };
}
