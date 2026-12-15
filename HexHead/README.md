# HexHead

Copy [HexHead.HC](./HexHead.HC) to your guest home directory and run
these commands.

```c
ExeFile("~/HexHead.HC");
HexHead("::/Doc/Boot.DD");
```

The first column is the hexadecimal offset. Each row shows up to 16 bytes.
A three-byte file containing `ABC` prints `0000 41 42 43`.

Use small files. The guest's `FileRead()` reads the entire file and can
expand compressed input before HexHead shows the first 64 bytes.
