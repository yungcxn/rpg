//! the heavies that have a file of their own, each under the name of its shape

/// how a move ends: it is over, he was struck in it, the weapon or the form is gone
pub const Ends = enum { over, struck, gone };

/// a type here has
///   acts(*, *Shard, Context, Now): a tick of its deed; `now.since` 0 as it begins
/// and where it needs them
///   lives(*, Context): every tick the Shard is in his hand, for what goes on past the move
///   ends(*, Scene, Ends): at the end of each of his moves; what lives on sets `carried.out` again
///   height(*const, usize) ?f32: px over the ground it has mob i
pub const All = struct {
    cowboy: Cowboy = .{},
};

const Cowboy = @import("Cowboy.zig");
