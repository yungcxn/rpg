//! the branch table: which press with which stick, at which tick of a move, starts which move

const std = @import("std");
const combat = @import("combat.zig");
const class = @import("class.zig");
const BranchRow = @import("BranchRow.zig");
const fight_weapon_hedgecutter = @import("weapon/hedgecutter.zig");

// the stick against the player's facing; a diagonal counts by its part along the facing
pub const Stick = enum(u8) { none, forward, back, side };

// one row seen from a single move, the link to the move it starts: its tick is absolute
pub const Link = struct {
    press: combat.Press,
    want: BranchRow.Want,
    from_tick: u16,
    hit: bool,
    to: combat.Move,
    turn: bool,
};

pub const max_per_move = 4;
// a late press needs this many ticks of the move left to land in
const min_window = 4;

pub const List = struct {
    items: [max_per_move]Link = undefined,
    len: u8 = 0,

    pub fn slice(self: *const List) []const Link {
        return self.items[0..self.len];
    }
};

// the moves only a row reaches
pub const targets = [_]combat.Move{
    .late_light, .late_heavy, .lunge, .back_cut, .side_cut, .finisher,
};

fn in_group(comptime weapon: combat.Weapon, group: BranchRow.Group, own: combat.Move) bool {
    // a bright blow of the Hedgecutter branches as the dull one it stands for
    const move = if (weapon == .hedgecutter) fight_weapon_hedgecutter.plain(own) else own;
    const light_count = class.by_weapon.getPtrConst(weapon).lights;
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
    for (class.files.get(weapon).branches) |row| {
        if (row.press != .light and row.press != .heavy) @compileError("a row on a light or heavy");
        if (std.mem.indexOfScalar(combat.Move, &targets, row.to) == null)
            @compileError(@tagName(row.to) ++ ": a row's target is a branch move");

        var hit = false;
        for (std.enums.values(combat.Move)) |move| {
            if (!in_group(weapon, row.from, move)) continue;
            hit = true;

            const spec = class.spec(weapon, move);
            const list = out.getPtr(move);
            if (list.len == max_per_move) @compileError(@tagName(move) ++ ": too many branches");
            const from = spec.chain_from + row.at;
            if (from + min_window > spec.total())
                @compileError(@tagName(move) ++ ": a branch window shorter than its minimum");

            const branch: Link = .{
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
fn shadows(earlier: Link, later: Link) bool {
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

pub fn of(weapon: combat.Weapon, move: combat.Move) []const Link {
    return table.getPtrConst(weapon).getPtrConst(move).slice();
}

pub fn fits(branch: Link, press: combat.Press, stick: Stick, ticks: u32, landed: bool) bool {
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
) ?Link {
    for (of(weapon, move)) |branch| if (fits(branch, press, stick, ticks, landed)) return branch;
    return null;
}

test "every row's target is reachable from its sources, in a window with room to land" {
    for (std.enums.values(
        combat.Weapon,
    )) |w| for (std.enums.values(combat.Move)) |m| for (of(w, m)) |b| {
        const s = class.spec(w, m);
        try std.testing.expect(b.from_tick >= s.chain_from);
        try std.testing.expect(b.from_tick + min_window <= s.total());
        try std.testing.expect(class.spec(w, b.to).blade());
    };
}

test "a late press comes after the chain window, an early one is the plain chain" {
    const t = std.testing;
    const at = class.spec(.hedgecutter, .light1).chain_from;
    try t.expectEqual(@as(?Link, null), pick(.hedgecutter, .light1, .light, .none, at, false));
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
    const at = class.spec(.hedgecutter, .heavy).chain_from;
    try t.expectEqual(@as(?Link, null), pick(.hedgecutter, .heavy, .light, .none, at, false));
    try t.expectEqual(
        combat.Move.finisher,
        pick(.hedgecutter, .heavy, .light, .none, at, true).?.to,
    );
    const last = class.last_light(.moon);
    try t.expectEqual(
        combat.Move.finisher,
        pick(.moon, last, .heavy, .none, 99, true).?.to,
    );
}

test "the claws have no rows, Glowy's forward light keeps the chain, forward heavy lunges" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |m| try t.expectEqual(@as(usize, 0), of(.claws, m).len);

    const at = class.spec(.glowy, .light1).chain_from;
    try t.expectEqual(@as(?Link, null), pick(.glowy, .light1, .light, .forward, at, false));
    for (combat.lights[0..class.by_weapon.getPtrConst(.glowy).lights]) |m| try t.expectEqual(
        combat.Move.lunge,
        pick(.glowy, m, .heavy, .forward, class.spec(.glowy, m).chain_from, false).?.to,
    );
}
