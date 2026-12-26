//! the mob kinds, states, events and hit results

const std = @import("std");
const layout = @import("engine:shader/layout.zig");

// the band around the view mobs run in: the view plus 14 tiles all round
pub const band_padding_px = 14 * layout.tile_px;

pub const max = 48;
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
    gap,
    again,
    guard,
    flipped,
    brace,
    hiss,
    bang,
    vent,
    turn,
    plant,
    count,
    burst,
    cool,
    fold,
    blind,
    roll,
    fetch,
    file,
    // a move only its kind has (its file's step), the kind's own phase (mob/Own.zig) says which
    own,
};
// the mob kinds, one file each with its row and sounds (kind.zig, cue.zig); their order is
// the Kind's
const kind_files = struct {
    pub const grazer = @import("mob/grazer.zig");
    pub const crab = @import("mob/crab.zig");
    pub const collie = @import("mob/collie.zig");
    pub const banger = @import("mob/banger.zig");
    pub const tripod = @import("mob/tripod.zig");
    pub const kite = @import("mob/kite.zig");
    pub const pigeonhole = @import("mob/pigeonhole.zig");
    pub const ogre = @import("mob/ogre.zig");
    pub const cobra = @import("mob/cobra.zig");
    pub const suit = @import("mob/suit.zig");
    pub const demon = @import("mob/demon.zig");
    pub const berserker = @import("mob/berserker.zig");
    pub const butcher = @import("mob/butcher.zig");
    pub const sackman = @import("mob/sackman.zig");
    pub const lumberjack = @import("mob/lumberjack.zig");
    pub const headless = @import("mob/headless.zig");
    pub const imp = @import("mob/imp.zig");
    pub const hellhound = @import("mob/hellhound.zig");
    pub const gunslinger = @import("mob/gunslinger.zig");
    pub const wolves = @import("mob/wolves.zig");
    pub const vultures = @import("mob/vultures.zig");
    pub const beekeeper = @import("mob/beekeeper.zig");
    pub const skeleton = @import("mob/skeleton.zig");
    pub const hag = @import("mob/hag.zig");
    pub const cursed = @import("mob/cursed.zig");
    pub const mecha = @import("mob/mecha.zig");
    pub const cowboy = @import("mob/cowboy.zig");
    pub const gargoyle = @import("mob/gargoyle.zig");
};
pub const Kind = std.meta.DeclEnum(kind_files);

pub fn kind_file(comptime kind: Kind) type {
    return @field(kind_files, @tagName(kind));
}
pub const Event = enum {
    alert,
    windup,
    lunge,
    hiss,
    bang,
    vent,
    ring,
    plant,
    burst,
    lost,
    cool,
    fold,
    wake,
    brake,
    blind,
    slam,
    bump,
    fetch,
    caught,
    jammed,
    scent,
};
pub const Hit = enum {
    none,
    clink,
    chip,
    broke,
    down,
    turned,
    rolled,
    slipped,
    toppled,
    wound,
    cracked,
    hauled,
};

pub const Role = enum { none, member, leader };
