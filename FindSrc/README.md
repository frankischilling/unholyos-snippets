# FindSrc

Copy [FindSrc.HC](./FindSrc.HC) to your guest home directory, then run
these commands.

```c
ExeFile("~/FindSrc.HC");
FindSrc("Date2Struct","::/Demo","hc");
FindSrc("Date2Struct","::/Demo","hc",TRUE,TRUE);
```

The arguments are the literal search text, directory, language, whole-label
matching, case sensitivity, and recursion. The last three default to
`FALSE,FALSE,TRUE`. The default directory is the current directory.
The native `Find()` results link to the matching lines.

| Language | Extensions |
| --- | --- |
| `all` | All extensions listed below |
| `hc` | `.HC` and `.HH` |
| `ucpp` | `.UCPP` and `.UHPP` |
| `asm` | `.ASM` and `.INC` |

Each preset includes the corresponding `.Z` variants.
