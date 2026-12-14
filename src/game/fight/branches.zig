//! the branch table: which press with which stick, at which tick of a move, starts which move

const std = @import("std");
const combat = @import("combat.zig");
const classes = @import("classes.zig");

// the stick against the player's facing; a diagonal counts by its part along the facing
pub const Stick = enum(u8) { none, forward, back, side };

// what a row asks of the stick: `any` takes every stick, even none
pub const Want = enum(u8) { any, forward, back, side };

// the moves a row applies to; the chain's lights are the class's first `Class.lights`
pub const Group = enum(u8) { lights, early_lights, last_light, heavies };

// a row: from a move of `from`, a `press` (light or heavy) `at` ticks after the move's
// chain window opens (0: the window itself, later: a late press), with the stick `want`ed
// and, if `hit`, only after the blade landed, starts `to`; `turn` faces the stick first
pub const Row = struct {
    from: Group,
    press: combat.Press,
    want: Want = .any,
    at: u16 = 0,
    hit: bool = false,
    to: combat.Move,
    turn: bool = false,
};

// one row seen from a single move: its tick is absolute
pub const Branch = struct {
    press: combat.Press,
    want: Want,
    from_tick: u16,
    hit: bool,
    to: combat.Move,
    turn: bool,
};

pub const max_per_move = 4;
// a late press needs this many ticks of the move left to land in
pub const min_window = 4;

pub const List = struct {
    items: [max_per_move]Branch = undefined,
    len: u8 = 0,

    pub fn slice(self: *const List) []const Branch {
        return self.items[0..self.len];
    }
};

// the moves only a row reaches
pub const targets = [_]combat.Move{
    .late_light, .late_heavy, .lunge, .back_cut, .side_cut, .finisher,
};

// the rows per class, the order is the priority: the first row that fits wins, and no row
// fits means the plain chain
fn rows(weapon: combat.Weapon) []const Row {
    return switch (weapon) {
        // Hedgecutter: stick tricks on the lights, a late chop, a finisher after a landed heavy
        .hedgecutter => &.{
            .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
            .{ .from = .lights, .press = .light, .want = .side, .to = .side_cut, .turn = true },
            .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
            .{ .from = .heavies, .press = .light, .hit = true, .to = .finisher },
            .{ .from = .early_lights, .press = .light, .at = 4, .to = .late_light },
        },
        // Bridgebreaker: the lunge, a late second heavy, a finisher after any landed blow
        // the moon sword swings the Bridgebreaker's chain, slower
        .bridgebreaker, .moon => &.{
            .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
            .{ .from = .heavies, .press = .light, .hit = true, .to = .finisher },
            .{ .from = .last_light, .press = .heavy, .hit = true, .to = .finisher },
            .{ .from = .heavies, .press = .heavy, .at = 6, .to = .late_heavy },
        },
        // Glowy: quick stick tricks on the lights, a late cut, the lunge as the sword's
        .glowy => &.{
            .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
            .{ .from = .lights, .press = .light, .want = .side, .to = .side_cut, .turn = true },
            .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
            .{ .from = .last_light, .press = .heavy, .hit = true, .to = .finisher },
            .{ .from = .early_lights, .press = .light, .at = 4, .to = .late_light },
        },
        .thunder, .fire, .claws, .strikes => &.{},
        .fallow, .dreck, .reach => &.{},
        .beam_blue, .beam_red, .beam_green, .cannon, .punch => &.{},
        .shears => &.{},
        .boulderhead => &.{},
        .wellchain => &.{},
    };
}

fn in_group(comptime weapon: combat.Weapon, group: Group, move: combat.Move) bool {
    const light_count = classes.by_weapon.getPtrConst(weapon).lights;
    const light_index = std.mem.indexOfScalar(combat.Move, &combat.lights, move);
    return switch (group) {
        .lights => light_index != null and light_index.? < light_count,
        .early_lights => light_index != null and light_index.? + 1 < light_count,
        .last_light => light_index != null and light_index.? + 1 == light_count,
        .heavies => move == .heavy or move == .heavy2,
    };
}

fn build(comptime weapon: combat.Weapon) std.enums.EnumArray(combat.Move, List) {
    @setEvalBranchQuota(100_000);
    var out = std.enums.EnumArray(combat.Move, List).initFill(.{});
    for (rows(weapon)) |row| {
        if (row.press != .light and row.press != .heavy) @compileError("a row on a light or heavy");
        if (std.mem.indexOfScalar(combat.Move, &targets, row.to) == null)
            @compileError(@tagName(row.to) ++ ": a row's target is a branch move");

        var hit = false;
        for (std.enums.values(combat.Move)) |move| {
            if (!in_group(weapon, row.from, move)) continue;
            hit = true;

            const spec = classes.spec(weapon, move);
            const list = out.getPtr(move);
            if (list.len == max_per_move) @compileError(@tagName(move) ++ ": too many branches");
            const from = spec.chain_from + row.at;
            if (from + min_window > spec.total())
                @compileError(@tagName(move) ++ ": a branch window shorter than its minimum");

            const branch: Branch = .{
                .press = row.press,
                .want = row.want,
                .from_tick = from,
                .hit = row.hit,
                .to = row.to,
                .turn = row.turn,
            };
            for (list.slice()) |earlier| if (shadows(earlier, branch))
                @compileError(@tagName(move) ++ ": a row never fires, " ++ @tagName(earlier.to) ++
                    " fits wherever " ++ @tagName(branch.to) ++ " does");
            list.items[list.len] = branch;
            list.len += 1;
        }
        if (!hit) @compileError(@tagName(row.to) ++ ": a row on no move of the class");
    }
    return out;
}

// `earlier` fits whenever `later` fits
fn shadows(earlier: Branch, later: Branch) bool {
    const same_press = earlier.press == later.press;
    const stick = earlier.want == .any or earlier.want == later.want;
    const sooner = earlier.from_tick <= later.from_tick;
    const hit = !earlier.hit or later.hit;
    return same_press and stick and sooner and hit;
}

pub const table = blk: {
    var by_weapon = std.enums.EnumArray(
        combat.Weapon,
        std.enums.EnumArray(combat.Move, List),
    ).initUndefined();
    for (std.enums.values(combat.Weapon)) |w| by_weapon.set(w, build(w));
    break :blk by_weapon;
};

pub fn of(weapon: combat.Weapon, move: combat.Move) []const Branch {
    return table.getPtrConst(weapon).getPtrConst(move).slice();
}

pub fn fits(branch: Branch, press: combat.Press, stick: Stick, ticks: u32, landed: bool) bool {
    const stick_ok = switch (branch.want) {
        .any => true,
        .forward => stick == .forward,
        .back => stick == .back,
        .side => stick == .side,
    };
    const in_window = ticks >= branch.from_tick;
    const hit_ok = landed or !branch.hit;
    return branch.press == press and stick_ok and in_window and hit_ok;
}

// the first row of the move that fits the press, stick, tick and hit; null: the plain chain
pub fn pick(
    weapon: combat.Weapon,
    move: combat.Move,
    press: combat.Press,
    stick: Stick,
    ticks: u32,
    landed: bool,
) ?Branch {
    for (of(weapon, move)) |branch| if (fits(branch, press, stick, ticks, landed)) return branch;
    return null;
}

test "every row's target is reachable from its sources, in a window with room to land" {
    for (std.enums.values(
        combat.Weapon,
    )) |w| for (std.enums.values(combat.Move)) |m| for (of(w, m)) |b| {
        const s = classes.spec(w, m);
        try std.testing.expect(b.from_tick >= s.chain_from);
        try std.testing.expect(b.from_tick + min_window <= s.total());
        try std.testing.expect(classes.spec(w, b.to).blade());
    };
}

test "a late press comes after the chain window, an early one is the plain chain" {
    const t = std.testing;
    const at = classes.spec(.hedgecutter, .light1).chain_from;
    try t.expectEqual(@as(?Branch, null), pick(.hedgecutter, .light1, .light, .none, at, false));
    const late = pick(.hedgecutter, .light1, .light, .none, at + 4, false).?;
    try t.expectEqual(combat.Move.late_light, late.to);
    try t.expectEqual(
        combat.Move.back_cut,
        pick(.hedgecutter, .light1, .light, .back, at, false).?.to,
    );
    try t.expectEqual(
        combat.Move.side_cut,
        pick(.hedgecutter, .light1, .light, .side, at, false).?.to,
    );
    try t.expectEqual(
        combat.Move.lunge,
        pick(.hedgecutter, .light2, .heavy, .forward, at, false).?.to,
    );
}

test "a finisher needs a landed blow" {
    const t = std.testing;
    const at = classes.spec(.hedgecutter, .heavy).chain_from;
    try t.expectEqual(@as(?Branch, null), pick(.hedgecutter, .heavy, .light, .none, at, false));
    try t.expectEqual(
        combat.Move.finisher,
        pick(.hedgecutter, .heavy, .light, .none, at, true).?.to,
    );
    const last = classes.last_light(.bridgebreaker);
    try t.expectEqual(
        combat.Move.finisher,
        pick(.bridgebreaker, last, .heavy, .none, 99, true).?.to,
    );
}

test "the claws have no rows, Glowy's forward light keeps the chain, forward heavy lunges" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |m| try t.expectEqual(@as(usize, 0), of(.claws, m).len);

    const at = classes.spec(.glowy, .light1).chain_from;
    try t.expectEqual(@as(?Branch, null), pick(.glowy, .light1, .light, .forward, at, false));
    for (combat.lights[0..classes.by_weapon.getPtrConst(.glowy).lights]) |m| try t.expectEqual(
        combat.Move.lunge,
        pick(.glowy, m, .heavy, .forward, classes.spec(.glowy, m).chain_from, false).?.to,
    );
}
