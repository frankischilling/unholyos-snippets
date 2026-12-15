# UnholyOS snippet implementation notes

The [snippet catalog](./README.md) links to the implementations and their
guest commands. The signatures and behavior here use
[UnholyOS main at `5769298`](https://github.com/frankischilling/unholyos/commit/57692987bb8a5e27a6b8244289b8ed4a1eca93b8)
and the linked TempleOS documentation.

## Compiler and prompt

- The [compiler examples](./CompilerExamples) exercise the actual guest
  compiler's default arguments, indirect calls, and standalone print
  statements. [Calls and default arguments](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Compiler/PrsExp.UCPP#L373),
  [statement parser](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Compiler/PrsStmt.UCPP#L314),
  [TempleOS HolyC reference](https://tinkeros.github.io/WbTempleOS/Doc/HolyC.html).
- [LsAlias](./LsAlias) and [ClearAlias](./ClearAlias) attach a callback in
  Adam and only rewrite input while the command prompt flag is set.
  LsAlias delegates listing, formatting, and mask handling to the native
  directory routines. Both aliases restore the previous callback when
  disabled in reverse load order.
  [UnholyOS prompt](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Compiler/CMisc.UCPP#L84),
  [upstream alias test](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Linux/TestHomeSnippets.hpp),
  [TempleOS command line](https://tinkeros.github.io/WbTempleOS/Doc/CmdLineOverview.html).

## Files and documents

- [HexHead](./HexHead) previews the bytes returned by `FileRead()`.
  [RecentNotes](./RecentNotes) uses the directory entries returned by
  `FilesFind()` and releases them with `DirTreeDel()`.
  [Runtime declarations](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Compiler/RuntimeHeaders.UCPP#L285),
  [file reading and expansion](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Kernel/BlkDev/DskFile.UCPP#L391).
- [FindSrc](./FindSrc) supplies masks and literal-search flags to `Find()`.
  The native search supplies the file-and-line links.
  [UnholyOS Find implementation](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Adam/Opt/Utils/Find.UCPP),
  [TempleOS search description](https://tinkeros.github.io/WbTempleOS/LiveHelp/CmdLine.html).
- [DeskLinks](./DeskLinks) and [ScratchForm](./ScratchForm) generate
  DolDoc file links with absolute guest paths. ScratchForm uses
  `PopUpForm()` and HolyC member metadata for the editable fields.
  [UnholyOS forms](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Adam/DolDoc/DocForm.UCPP),
  [TempleOS DolDoc grammar](https://tinkeros.github.io/WbTempleOS/Doc/DolDocOverview.html).
- [PlotCSV](./PlotCSV) draws into an in-memory graphics context and embeds
  the result as a sprite in the terminal document. DolDoc copies the
  sprite data, so the snippet can release its temporary buffers.
  [UnholyOS sprite insertion](https://github.com/frankischilling/unholyos/blob/57692987bb8a5e27a6b8244289b8ed4a1eca93b8/Adam/Gr/GrSpritePlot.UCPP#L641),
  [TempleOS graphics help](https://tinkeros.github.io/WbTempleOS/LiveHelp/Graphics.html).

## Guest verification

The HolyC files were loaded from a RAM disk in an UnholyOS QEMU guest.
The checks covered byte previews, live file links, alias chaining and
restoration, recursive note ordering, search presets and flags, expected
compiler output, CSV rendering and validation, and form submission and
cancellation. The submitted form link opened the selected guest file.
