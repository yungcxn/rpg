//! the tower on his palm: the arm under it, its weight on him, the light that says now, its fall

const fight_form_cyborg_thrower = @import("../../../../fight/form/cyborg/thrower.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const palette = @import("palette");
const Tower = @import("../../../../system/weapon/Thrower/Tower.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const debris = @import("../../../../art/form/cyborg/thrower/debris.zig");
const felled = @import("../../../../art/form/cyborg/thrower/felled.zig");
const jointed = @import("../../../../art/form/cyborg/thrower/jointed.zig");
const view_mob = @import("../../../mob.zig");
const Grasp = @import("Grasp.zig");
const float = cyborg_ink.float;

const over = Grasp.over;
const strain_most = 60;
const click_most = 20;
/// the light round the top one
const rim_sprites = 4;

pub fn add(grasp: Grasp) void {
    const player = &grasp.game.player;
    const tower = &grasp.thrower.tower;
    const fights = player.mode == .attack;
    const root = grasp.hand(.shoulder);
    const grip = if (fights) reaches(grasp, root) else above(grasp);
    jointed.arm(grasp.pen().in_light(&.{}), root, grip, jointed.palm);
    grasp.pay(grasp.feet_key + over, Grasp.arm_most);
    if (fights and player.move == fight_form_cyborg_thrower.fells) falls(grasp);
    const since = tower.sways orelse return;
    if (tower.n == 0) return;
    if (fights and player.move != fight_form_cyborg_thrower.sways) return;
    const age = (grasp.game.tick -| since) / Grasp.frame_ticks;
    felled.strain(grasp.pen(), grasp.feet, age, grasp.level);
    grasp.pay(grasp.feet_key - over, strain_most);
    if (tower.ripe(grasp.game.tick)) lit(grasp, tower.mobs[tower.n - 1], age);
}

// under the lowest one
fn above(grasp: Grasp) [2]f64 {
    return .{ grasp.feet[0] + 1, grasp.feet[1] - Tower.palm_up(@intCast(grasp.level - 1)) + 1 };
}

// the hand goes to the next foe, or after the tower it let go
fn reaches(grasp: Grasp, root: [2]f64) [2]f64 {
    switch (grasp.game.player.move) {
        fight_form_cyborg_thrower.picks => {
            if (grasp.ticks < fight_form_cyborg_thrower.picked) return grasp.hand(.fist);
            return above(grasp);
        },
        fight_form_cyborg_thrower.fells => {
            if (grasp.ticks < 8) return above(grasp);
            if (grasp.ticks >= 12) return grasp.hand(.fist);
            const ahead = grasp.axes(false)[0];
            return .{ root[0] + 10 * ahead[0], root[1] + 10 * ahead[1] - 8 };
        },
        fight_form_cyborg_thrower.drops => {
            return if (grasp.ticks < 8) above(grasp) else grasp.hand(.fist);
        },
        else => return above(grasp),
    }
}

// a white rim round the top one: let go now
fn lit(grasp: Grasp, mob: u8, age: usize) void {
    const top = grasp.foe(mob);
    cyborg_ink.click(grasp.pen(), .{ top.at[0], top.at[1] - top.up - 9 }, age % 4, .snow);
    grasp.pay(top.at[1] + 0.5, click_most);
    var body = view_mob.sprite(grasp.game, mob);
    const key = cull.feet(body) - over;
    body.y -= @floatCast(top.up);
    const white = cell.unlit(cell.tinted(body, @backingInt(palette.Color.snow)));
    for ([rim_sprites][2]f32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |side| {
        if (grasp.purse.left == 0) return;
        var edge = white;
        edge.x += side[0];
        edge.y += side[1];
        grasp.purse.sorted.add_keyed(edge, key);
        grasp.purse.left -= 1;
    }
}

const sweep_from = felled.sweep_from * Grasp.frame_ticks;

// the crescent its top draws as it comes down
fn falls(grasp: Grasp) void {
    if (grasp.ticks < sweep_from) return;
    const lying = grasp.thrower.fallen_px;
    const long = if (lying > 0) lying else grasp.thrower.tower.length();
    if (grasp.upright()) return goes_over(grasp);
    const axes = grasp.axes(false);
    felled.sweep(
        grasp.pen(),
        .{ grasp.feet[0] + 2 * axes[0][0], grasp.feet[1] - 3 },
        float(long) - 8,
        (grasp.ticks - sweep_from) / Grasp.frame_ticks,
        .{ .level = grasp.level, .axes = axes },
    );
    grasp.pay(grasp.feet_key - 2 * over, Grasp.air_most);
}

// toward the viewer or away: the air beside the tip, the grass dark under it until it lands
fn goes_over(grasp: Grasp) void {
    const tower = &grasp.thrower.tower;
    const age = (grasp.ticks - sweep_from) / Grasp.frame_ticks;
    const long = float(if (grasp.thrower.fallen_px > 0)
        grasp.thrower.fallen_px
    else
        tower.length());
    const ahead = grasp.axes(false)[0];
    const lies: [2]f64 = .{ grasp.feet[0], grasp.feet[1] + (long - 8) * ahead[1] };
    const falls_for = fight_form_cyborg_thrower.falls;
    var tip = lies;
    var key = lies[1] + Tower.most + 9;
    if (grasp.ticks < falls_for and tower.n > 0) {
        const mob = tower.mobs[tower.n - 1];
        const top = grasp.foe(mob);
        tip = .{ top.at[0], top.at[1] - top.up - 4 };
        key = grasp.key_of(mob);
        const near = float(grasp.ticks - sweep_from) / float(falls_for - sweep_from);
        felled.shades(grasp.pen(), lies, near);
        grasp.pay(float(grasp.purse.layer.corner[1]), Grasp.air_most);
    }
    const back: f64 = if (grasp.dir == .down) debris.up else -debris.up;
    felled.rush(grasp.pen(), tip, back, age, grasp.level);
    grasp.pay(key - over, Grasp.air_most);
}
