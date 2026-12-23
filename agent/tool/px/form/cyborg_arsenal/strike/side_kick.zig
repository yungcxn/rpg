//! the kick that frees the blade: knee up, the straight leg with his whole weight, leg down

const Canvas = @import("../../Canvas.zig");
const great_blade = @import("great_blade.zig");
const form_fx = @import("../../fx.zig");
const turned_head = @import("../fangs/turned_head.zig");

const float = great_blade.float;
const ground = great_blade.ground;

pub const Part = enum { raised, straight, down };

const Drawn = struct {
    body: []const []const u8,
    /// from the picture's left upper corner: the foot he stands on, neck, the hand with the blade
    foot: f64,
    neck: [2]f64,
    hand: [2]f64,
};

fn drawn(part: Part) Drawn {
    return switch (part) {
        .raised => .{ .body = raised, .foot = 9, .neck = .{ 9, 1 }, .hand = .{ 18, 2 } },
        .straight => .{ .body = straight, .foot = 12, .neck = .{ 7, 5 }, .hand = .{ 2, 7 } },
        .down => .{ .body = down, .foot = 9, .neck = .{ 9, 1 }, .hand = .{ 2, 3 } },
    };
}

fn corner(part: Part, x: f64) [2]f64 {
    const it = drawn(part);
    return .{ @round(x) - it.foot, ground - float(it.body.len) };
}

pub fn hand(part: Part, x: f64) [2]f64 {
    const at = corner(part, x);
    const own = drawn(part).hand;
    return .{ at[0] + own[0], at[1] + own[1] };
}

pub fn him(c: Canvas, part: Part, x: f64) void {
    const it = drawn(part);
    const at = corner(part, x);
    form_fx.shade(c, x, ground + 1, 7);
    turned_head.put(c, 0, .{ at[0] + it.neck[0], at[1] + it.neck[1] }, null, 1);
    c.sprite(it.body, at[0], at[1], 1, null);
}

const raised = Canvas.rows(&.{
    "....kkrrkkkkkkk.........",
    "...kuuiiskpppipkkkk.....",
    "...kuuuiiskppiikppok....",
    "...kkuuuukkkkkkkkook....",
    "....kriiswwwwwwwkkk.....",
    "....krrkwwwwuwwwwwuk....",
    "...krrwkwwwwwwwwwwwwk...",
    "...krrkkwwwkkkkkwwwuk...",
    "....krwkwwuk...kwwwk....",
    ".....kkkwwwk..kuuwk.....",
    ".......kwwuk..kuuuukk...",
    ".......kwwwk..kkuuuuk...",
    ".......kuuuk....kkkkk...",
    ".......kuuuuk...........",
    ".......kkkkkk...........",
});

const straight = Canvas.rows(&.{
    ".......................kkkk.",
    ".......................kuuk.",
    "....................kkkkuuk.",
    ".................kkkwwwkuuk.",
    "...kkkkrrkk....kkwuwwwwkuuuk",
    "..kpppkuikkkkkkwwuwwwwkkuuuk",
    ".kpppkuuikuuokwwwwwwkkk.kkkk",
    ".kipkkruuiisswwwwwkk........",
    "..kk.krruiiswwwwkk..........",
    ".....krrkkwwwwwk............",
    ".....krrwkwwwuk.............",
    "......krrkkwwwk.............",
    ".......kk.kwwwk.............",
    "..........kwwuk.............",
    "..........kuuuk.............",
    "..........kuuuuk............",
    "..........kkkkkk............",
});

const down = Canvas.rows(&.{
    "...kkkkrrkkkk...........",
    "..kpppkuikssikkkk.......",
    ".kpppkuuiisskuuuok......",
    ".kipkkuuuiikkkkkok......",
    "..kk.kriiiwwwkkkk.......",
    "....krriwwwwwwwuk.......",
    "...krrrwwwkkwwwwwk......",
    "...krrwkwuk..kwwwk......",
    "....krkwwwk..kwwuk......",
    ".....kkkwuk..kuuuukk....",
    "......kuuuuk..kuuuuk....",
    "......kkkkkk...kkkkk....",
});
