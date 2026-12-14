# Cal

Print a calendar at the UnholyOS prompt. With no arguments, `cal` shows the
current month using the guest's local date.

| Command | Output |
| --- | --- |
| `cal` | Current month |
| `cal 2 2024` | February 2024 |
| `cal 2026` | All twelve months of 2026 |
| `cal -y` | Current year |
| `cal -3` | Previous, current, and next month |
| `cal -m 2 2024` | February 2024 with weeks starting on Monday |
| `cal 9 1752` | September 1752, with the 2nd followed by the 14th |
| `cal --help` | Usage and options |

Weeks start on Sunday by default. Use `-s` to select Sunday explicitly.
The layout fits up to three months across, depending on the terminal width.
Dates follow the British calendar reform used by traditional `cal`. The
calendar uses Julian rules through September 2, 1752, and Gregorian rules
from September 14 onward. Dates within that gap are omitted. See
[cal(1)](https://man7.org/linux/man-pages/man1/cal.1.html).

## Install

Copy [Cal.HC](./Cal.HC) to your UnholyOS home directory, then load it using
the full path to your copy.

```c
AdamFile("C:/Home/Cal.HC");
```

Run `CalOff;` to turn off the `cal` command, or `Adam("CalOn;");` to turn it
back on. If several prompt aliases are loaded, turn them off in reverse load
order. You can also call `Cal(2,2024);` directly from HolyC.

The command syntax follows the common month and year forms of [util-linux
`cal`](https://github.com/util-linux/util-linux/blob/master/misc-utils/cal.c).
