# CdAlias

A small HolyC utility that adds Unix-style `cd` commands to the UnholyOS terminal.

Normally, changing directories requires a HolyC function call:

```c
Cd("C:/Home");
```

With CdAlias loaded, you can type:

```sh
cd C:/Home
```

There is no need for parentheses, quotation marks, or a semicolon.

## Commands

| Command | Description |
| --- | --- |
| `cd` | Return to the home directory. |
| `cd --help` or `cd ?` | Show usage and stay in the current directory. |
| `cd ~` | Change to the home directory. |
| `cd ..` | Move up one directory. |
| `cd .` | Stay in the current directory. |
| `cd /` | Change to the root directory. |
| `cd test` | Open a directory named `test`. |
| `cd /Demo` | Open the demo directory. |
| `cd C:/Home` | Change to an absolute path on drive C. |

The original HolyC `Cd()` function remains available.

## Installation

Download [CdAlias.HC](./CdAlias.HC) and place it in your home directory.

Your file should be located at:

```text
~/CdAlias.HC
```

From the terminal, run:

```c
AdamFile("~/CdAlias.HC");
```

You should see:

```text
CD alias enabled.
```

The file must be loaded through `AdamFile()` because the input hook needs to reside in the Adam task. This keeps the hook available after the terminal that loaded it closes.

## Loading at startup

To enable CdAlias automatically when the operating system boots, open your personal startup file:

```c
Ed("~/MakeHome.HC");
```

If you do not already have a personal `MakeHome.HC`, copy the default startup file from the root directory into your home directory first.

Add the following line to the end of the file:

```c
#include "~/CdAlias.HC"
```

Save the file and reboot.

Test the manual installation before adding CdAlias to your startup configuration.

## Disabling CdAlias

Run:

```c
CdAliasOff;
```

This restores the original input handler if CdAlias still owns the hook.

To disable it permanently, remove the `#include` line from `~/MakeHome.HC` and reboot.

## How it works

CdAlias hooks the existing `fp_getstr2` input callback and checks `TASKf_CMD_LINE_PMT` to determine whether the current input comes from the command prompt.

When it encounters a lowercase `cd` command, it converts the supplied path into a native HolyC function call before passing the input to the compiler.

For example:

```sh
cd ..
```

Becomes:

```c
Cd("..");
```

Directory traversal is handled by the existing `Cd()` function. Other input is passed through without modification.

## Limitations

- The alias is case-sensitive.
- Only ordinary path characters are accepted.
- Quoted paths and shell command chaining are not supported.
- Other utilities that modify `fp_getstr2` may conflict with CdAlias.

CdAlias relies on the TempleOS input APIs. Test it on your UnholyOS or TempleOS installation before enabling it at startup.

## References

- [TempleOS command-line implementation](https://tinkeros.github.io/WbTempleOS/Compiler/CMisc.html)
- [TempleOS DolDoc implementation](https://tinkeros.github.io/WbTempleOS/Adam/DolDoc/MakeDoc.html)
- [TempleOS programming guidelines](https://tinkeros.github.io/WbTempleOS/Doc/GuideLines.html)
- [UnholyOS](https://github.com/frankischilling/unholyos)
