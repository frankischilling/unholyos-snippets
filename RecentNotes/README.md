# RecentNotes

Copy [RecentNotes.HC](./RecentNotes.HC) to your guest home directory, then
run these commands.

```c
ExeFile("~/RecentNotes.HC");
RecentNotes("~/Notes");
```

`RecentNotes;` searches your whole home directory. The list includes up
to ten `.DD` and `.DD.Z` files found recursively. The most recently
modified file comes first. Files with equal timestamps are ordered by full
path. Click a result to open it.
