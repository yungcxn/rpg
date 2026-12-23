//! a move's body: from the weapon level `gain` steps over the first on, until a later row's

const combat = @import("../../combat.zig");
const Body = @import("../../../art/form/cyborg/Body.zig");

move: combat.Move,
gain: u2 = 0,
body: *const Body,
