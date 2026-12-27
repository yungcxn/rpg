//! the pirate's cutlass, pistol and coin: cursed silver rings backwards, the buried coins answer

const machine = @import("engine:audio/made/machine.zig");
const flesh = @import("cutlass/flesh.zig");
const cutlass_silver = @import("cutlass/silver.zig");
const steelwork = @import("cutlass/steelwork.zig");

const makers = cutlass_silver.makers ++ steelwork.makers ++ flesh.makers;

pub const sounds = machine.sounds_with("cutlass", &makers, &.{
    .{
        .seconds = &.{ 0.14959, 0.18159, 0.22159 },
        .line =
        \\press glue 0 db -14 = made clink [1900|1700|1500] [150|190|240] 2700 120 rev
        ,
    },
    .{
        .seconds = &.{ 0.15006, 0.17856, 0.21897, 0.15103, 0.17856, 0.21822 },
        .line =
        \\cut glue 0 db -5 hp 62 = made shot [1.6|2|2.5] 5 0 [.3|.5|.7] .2 d [60|70|85] h 0
        \\    v .8
        \\ + made iron [2300|1800|1400] [90|120|160] 7 40 .85 1 rev at 30 v [.45|.55|.65]
        ,
    },
    .{
        .seconds = &.{ 0.39859, 0.39863, 0.40959 },
        .line =
        \\cutfull glue 0 db -3 hp 62 = made swish [1400|1150|950] .15 .3 .3 5 v .7
        \\ + made meat [120|96|78] 90 0 v .8
        \\ + made dong [430|350|270] [240|320|420] 60 rev at 20 v .8
        ,
    },
    .{
        .seconds = &.{ 0.51156, 0.81309, 1.21319 },
        .line =
        \\cutfull! glue 0 db 3 = made meat [100|80|62] [140|200|280] 0 0
        \\ + made swish [900|700|520] [.2|.24|.3] .15 .3 4 v .8
        \\ + made pour [20|60|160] [.3|.6|1] 1.6 1900 .9 60 0 0 rev at 60 v [.7|.8|.9]
        \\ + made iron [480|380|300] 50 14 120 .9 1 at [468|768|1168] v .8
        ,
    },
    .{
        .seconds = &.{ 0.17359, 0.20359, 0.24359, 0.17359, 0.20359, 0.24359 },
        .line =
        \\hit glue 0 db -7 = made meat [160|130|104] [60|80|110] .5 0
        \\ + made bone [980|800|640] [1|2|4] [.02|.05|.09] .5 rev at 24 v [.35|.5|.6]
        ,
    },
    .{
        .seconds = &.{ 0.15241, 0.18241, 0.22241, 0.13766, 0.16766, 0.20766 },
        .line =
        \\part1 glue 0 db -8 = made rip [.11|.14|.18] [2600|2200|1800] [900|700|500] 300 rev
        \\ + made clink [1900|1650|1400] [130|170|220] 2050 130 rev v .6
        ,
    },
    .{
        .seconds = &.{ 0.17578, 0.44678, 0.44628 },
        .line =
        \\part2 glue 0 db -5.5 = made iron [760|580|430] [110|140|180] 7 40 .7 1 rev
        \\ + made meat [120|98|80] 100 .4 0 at [105|129|161] v .9
        \\ + 2+made answer 2300 1 .1 300 900 at 180 v .3
        ,
    },
    .{
        .seconds = &.{ 0.22781, 0.22656, 0.22963 },
        .line =
        \\ready glue 0 db -15 = made flutter 4 [.18|.21|.24] [500|420|340]
        \\ + made pour [3|5|8] .1 1 3000 .8 40 0 0 rev at 40 v .4
        ,
    },
    .{
        .seconds = &.{ 0.17131, 0.19138, 0.21109 },
        .line =
        \\in glue 0 db -13 = made sheath 1 [.09|.11|.13] 90 rev
        ,
    },
    .{
        .seconds = &.{ 0.37022, 0.36928, 0.37259 },
        .line =
        \\up glue 0 db -5 = made toss [2100|1750|1400] [17|14|11] [500|650|800] .363 rev
        \\ + 2+made toss [1840|1840|1330] [13|13|9] 600 .36 rev v .5
        ,
    },
    .{
        .seconds = &.{ 0.31175, 0.51784, 0.74634 },
        .line =
        \\tail glue 0 db -5 = made drop [2100|1750|1400] 6 30 0 0 14 2
        \\ + made answer [1500|1300|1100] [1|2|4] [.1|.24|.44] [260|360|500] [1300|1000|800]
        \\    at 90 v [.35|.45|.55]
        ,
    },
    .{
        .seconds = &.{ 0.87928, 1.33425, 2.25313 },
        .line =
        \\head glue 0 db -2.5 room 1.3 .1 2600 = made
        \\    clink [1900|1330|640] [800|1200|2200] [2015|1420|690] [700|1000|2000]
        \\ + made answer [1900|1700|1500] [3|7|16] [.4|.7|1] [500|600|800] [1100|900|700]
        \\    at [140|160|180] v [.5|.6|.6]
        \\ + 3+made pour 260 1.1 1.8 1700 1.2 70 0 0 rev at 420 v .8
        ,
    },
    .{
        .seconds = &.{ 0.04625, 0.63950, 1.26297, 0.04416, 0.63959, 1.24544 },
        .line =
        \\shot glue 0 db -4 hp 62 = made shot [2.1|2.7|3.4] 14 0 [.5|.7|.9] .3 h 0
        \\    d [60|90|130]
        \\ + 2+made shot [2.7|2.7|3.4] 0 1 .2 0 [.8|.8|1] rev at 60 v [.5|.5|.7]
        \\ + 3+made answer 1700 4 .4 500 900 at 560 v .5
        ,
    },
    .{
        .seconds = &.{ 0.05922, 0.07825, 0.12681, 0.06041, 0.08494, 0.10138 },
        .line =
        \\shotfull glue 0 db -8 hp 62 = made drop [900|640|450] 6 30 0 0 [70|110|170] .9
        \\ + made meat [120|95|75] [80|110|150] 0 v .9
        \\ + made shot [2.2|2.8|3.5] 3 0 .3 .1 h 0 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.14284, 0.16284, 0.19284, 0.13116, 0.15116, 0.17753 },
        .line =
        \\hitfull glue 0 db -9 = made meat [130|104|84] [80|110|150] .8 0
        \\ + made rip [.07|.09|.12] 1700 700 500 rev at 30 v .6
        ,
    },
    .{
        .seconds = &.{ 0.27238, 0.31522, 0.37691, 0.28388, 0.32631, 0.38766 },
        .line =
        \\opens glue 0 db -4 = made rip [.15|.19|.25] [1700|1300|1000] 500 700 rev
        \\ + made meat [110|88|70] 130 .9 0 at [186|226|286] v .9
        ,
    },
    .{
        .seconds = &.{ 0.44831, 0.62866, 0.93591 },
        .line =
        \\opens! glue 0 db 3 = made shot [3|3.8|4.8] 0 0 .9 0 h 0 d 90 v .8
        \\ + made rip [.2|.27|.36] [2100|1600|1200] 420 900 rev at 40
        \\ + made drop [700|520|380] 6 30 0 0 [240|420|700] 1 at [280|350|440] v .9
        ,
    },
    .{
        .seconds = &.{ 0.35881, 0.45531, 0.58897, 0.35466, 0.46166, 0.59297 },
        .line =
        \\breaks glue 0 db -7 = made bone [760|600|460] 1 .02 .7
        \\ + made bone [760|600|460] [6|10|16] [.16|.24|.34] .5 rev at 30
        \\ + made drop [1900|1600|1300] 6 30 0 0 [60|90|140] 1.4 at [310|390|490] v .8
        ,
    },
    .{
        .seconds = &.{ 0.35419, 0.47419, 0.61419 },
        .line =
        \\burns glue 0 db -8 = made quench [.3|.42|.56] [2200|1800|1400] .4 rev
        \\ + made clink 1330 260 1390 240 rev v .4
        ,
    },
    .{
        .seconds = &.{ 0.71697, 1.07047, 2.48297 },
        .line =
        \\burns! glue 0 db 4.5 hp 62 = made shot [4.4|5.4|6.8] 0 0 [.8|1|1] 0 h 0
        \\    d [140|180|240]
        \\ + made dong [260|190|140] [600|950|1500] 60 rev at 60 v .7
        \\ + made clink [1330|1000|760] [500|800|1250] [1420|1075|812] [450|700|1100] rev
        \\    at [160|230|400] v .6
        \\ + made meat [88|76|66] [160|220|320] 0 at [600|915|1410] v 1.1
        \\ + 3+made answer 1500 9 .7 500 800 at 1560 v .35
        ,
    },
    .{
        .seconds = &.{ 0.26959, 0.31959, 0.37959 },
        .line =
        \\turns glue 0 db -11 = made flutter [7|6|5] [.26|.31|.37] [560|450|360] rev
        \\ + made toss 1330 [7|6|5] 500 [.26|.31|.37] rev v .5
        ,
    },
    .{
        .seconds = &.{ 0.13116, 0.18641, 0.26597 },
        .line =
        \\caught glue 0 db -9 = noise lp 900>300@30 .8 d [40|60|90]
        \\ + made iron [1100|820|600] [90|150|230] 8 40 .75 1 rev at 8 v .7
        ,
    },
    .{
        .seconds = &.{ 0.21959, 0.24959, 0.27959 },
        .line =
        \\out glue 0 db -13 = made sheath 0 [.09|.12|.15] [200|300|420] rev
        ,
    },
    .{
        .seconds = &.{ 0.28831, 0.40113, 0.52878 },
        .line =
        \\plates glue 0 db -5 = made drop [640|500|380] 6 [60|70|90] [1|2|3] 0 [80|120|170] .8
        \\ + made iron [560|430|330] [200|280|380] 9 40 .8 1 rev at [60|90|120] v .7
        \\ + 2+made meat [84|84|70] 110 0 at [330|330|430] v .8
        ,
    },
    .{
        .seconds = &.{ 0.35591, 0.50000, 0.66000 },
        .line =
        \\kept glue 0 db -10 = made
        \\    clink [1330|1100|900] [420|600|800] [1356|1122|918] [420|600|800] a 90
        ,
    },
    .{
        .seconds = &.{ 0.30113, 0.36788, 0.38328 },
        .line =
        \\knee glue 0 db -8 = made meat [100|82|68] [110|150|200] .5 0
        \\ + made answer 1700 [1|2|3] .16 260 800 at 100 v .4
        ,
    },
    .{
        .seconds = &.{ 0.26725, 0.34822, 0.44900 },
        .line =
        \\rises glue 0 db -14 = made cave [.26|.34|.44] [140|115|92] [40|60|90] rev
        ,
    },
    // graves open at the third level alone
    .{
        .seconds = &.{1.22369},
        .line =
        \\grave glue 0 db -5 = made cave .9 60 20
        \\ + made answer 1300 22 .85 520 600
        \\    v .8
        ,
    },
    .{
        .seconds = &.{0.96328},
        .line =
        \\throws glue 0 db -6 = made spew .3 260 0 v .6
        \\ + made pour 160 .7 1.3 1800 1 60 0 0 rev at 20
        \\ + made meat 60 180 .3 0 at 828 v .9
        ,
    },
    .{
        .seconds = &.{ 0.22763, 0.27731, 0.32338 },
        .line =
        \\whirl glue 0 db -12 = made cloth 1 [.2|.25|.3] [380|320|260] rev
        ,
    },
    .{
        .seconds = &.{ 0.12959, 0.16759, 0.19959, 0.12959, 0.16759, 0.19959 },
        .line =
        \\draw glue 0 db -15 = made lock [1|2|2] [30|34|50] [1500|1300|1000] rev
        ,
    },
    .{
        .seconds = &.{ 0.34959, 0.45725, 0.54959, 0.34959, 0.45763, 0.54959 },
        .line =
        \\thrown glue 0 db -14 = made tumble [2|3|5] [.14|.22|.34] 3 rev
        \\ + 2+made answer 1700 [1|1|2] .1 200 800 at 200 v .3
        ,
    },
    .{
        .seconds = &.{ 1.04763, 1.30534, 1.65956 },
        .line =
        \\lost glue 0 db -2 = made clink [1900|1700|1400] 60 1330 40
        \\ + made answer 1500 [5|10|20] [.6|.9|1.2] 600 900 at 120 v .6
        \\ + made meat [100|80|66] 120 0 v .7
        ,
    },
    .{
        .seconds = &.{ 0.24759, 0.31959, 0.42759 },
        .line =
        \\struck glue 0 db -6 = made meat [112|98|82] [160|200|250] 1 0
        \\ + made dong [420|330|250] [220|300|420] 60 rev at 40 v .5
        ,
    },
});

test {
    _ = cutlass_silver;
    _ = steelwork;
    _ = flesh;
}
