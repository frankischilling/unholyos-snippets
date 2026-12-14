# EdAlias

Open the UnholyOS editor from the prompt with `ed` or `Ed`.

```text
ed
Ed Test.HC
ed C:/Home/Test.HC
ed ../notes/first draft.HC
ed --help
```

Bare `ed` opens UnholyOS's temporary editor file. When you supply a path,
the rest of the line is the filename, including spaces. Use `/` between
directories and type spaces directly. The alias accepts letters, digits,
spaces, and `/_-.:~`. You can still call `Ed("Test.HC");` directly in HolyC.
Type `ed ?` or `ed --help` to see the usage message.

## Install

Copy [EdAlias.HC](./EdAlias.HC) to your UnholyOS home directory. Use the full
path to your copy when loading it from the terminal.

```c
AdamFile("C:/Home/EdAlias.HC");
```

Add the same call to your personal `Once.HC` or `Once.HC.Z` to load it on
startup. When using several aliases, turn them off in reverse load order.

```c
EdAliasOff;
Adam("EdAliasOn;");
```

The first line turns EdAlias off. The second turns it back on.
