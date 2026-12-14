# DelAlias

Delete a file or folder from the UnholyOS prompt with lowercase `del`.

```text
del old.txt
del ../notes/old draft.txt
del ~/empty folder/
del -r C:/Work/old project
```

`del path` removes a file or an empty folder. `del -r path` removes a folder
and its contents, including nested folders. A trailing `/` selects folders
only. Deletion is permanent and requires a writable drive.

Each command takes one literal path. Use `/` between directories and type
spaces directly. The supported characters are ASCII letters, digits, spaces,
and `/_-.:~`. Run `del` by itself to see the usage message.

## Install

Copy [DelAlias.HC](./DelAlias.HC) into your UnholyOS home directory. Run this
once from a terminal, using the full path to your copy.

```c
AdamFile("C:/Home/DelAlias.HC");
```

The file installs the input hook in the Adam task and prints `DelAlias enabled.`
in Adam's log. The hook stays active after the terminal that installed it closes.
If you already loaded an earlier copy, run `DelAliasOff;` before loading the
replacement.

To load it at startup, add the same call to your home directory's `Once.HC`
or `Once.HC.Z`. If you have neither file, create `Once.HC` there with that
call. The first terminal runs the personal `Once` file at startup.

## Turn it off or back on

```c
DelAliasOff;
Adam("DelAliasOn;");
```

Use the first command to turn it off and the second to turn it back on. Remove
the `AdamFile` call from your `Once` file to keep it off on the next boot.

To use DelAlias alongside [CdAlias](../CdAlias), load CdAlias first. When
turning off both, run `DelAliasOff;` before `CdAliasOff;` so each can restore
the input hook it replaced.

## How it works

The hook checks `TASKf_CMD_LINE_PMT` before rewriting `del` input into a HolyC
call. It uses `Del()` for files and empty folders and `DelTree()` for recursive
deletion. It checks that a folder is empty under the drive lock before removing
it with plain `del`. The path filter rejects quotes, wildcard characters, and
command separators. Native calls such as `Del("old.txt");` still work at the
same prompt.

- [UnholyOS command prompt](https://github.com/frankischilling/unholyos/blob/123784f4a058ef4aab0e0dd9f6961ec4c53590dd/Compiler/CMisc.cpp#L82)
- [UnholyOS native deletion](https://github.com/frankischilling/unholyos/blob/123784f4a058ef4aab0e0dd9f6961ec4c53590dd/Kernel/BlkDev/DskCopy.cpp#L89)
- [UnholyOS recursive deletion](https://github.com/frankischilling/unholyos/blob/123784f4a058ef4aab0e0dd9f6961ec4c53590dd/Adam/ABlkDev/ADskA.cpp#L156)
- [UnholyOS startup](https://github.com/frankischilling/unholyos/blob/123784f4a058ef4aab0e0dd9f6961ec4c53590dd/HomeSys.cpp#L57)
