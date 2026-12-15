# DeskLinks

Copy [DeskLinks.HC](./DeskLinks.HC) to your guest home directory, then run
these commands.

```c
ExeFile("~/DeskLinks.HC");
DeskLinks;
```

Click a label to open the boot guide, the date and time demo, or the HolyC
print demo. You can print your own links with `DeskLink()` or add calls to
the end of `DeskLinks()`.

```c
DeskLink("Project notes","~/Project.DD");
```
