# LsAlias

Copy [LsAlias.HC](./LsAlias.HC) to your guest home directory and enter
`AdamFile("~/LsAlias.HC");` once from a terminal.

```text
ls
ls -l
ls ::/Demo
ls -l ~/Notes
ls ::/Demo/*.HC
ls --help
```

The long listing uses `Dir()`'s full format, including the file size and
block number. Paths can contain spaces. Use `/` as the directory separator.
The `*` and `?` wildcards use UnholyOS file matching. The prompt syntax
accepts unquoted paths with ASCII letters, digits, spaces, and `/_-.~:*?`.
You can also call `Dir("~/Notes",TRUE);` from HolyC.

Run `LsAliasOff;` to unload the hook and `Adam("LsAliasOn;");` to
enable it again. To enable it on startup, add the `AdamFile()` call to
your personal `Once.HC` or `Once.HC.Z`. When using multiple aliases,
turn them off in reverse load order.
