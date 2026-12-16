# UnholyOS Snippets

A collection of HolyC and UnholyC++ code snippets for [UnholyOS](https://github.com/frankischilling/unholyos).

Each tool has its own folder with setup instructions and examples. The HolyC utilities run inside the guest. The paste helper runs on the Windows host.

## Snippets

| Name | Language | Description |
| --- | --- | --- |
| [Cal](./Cal) | HolyC | Prints monthly and yearly calendars at the prompt. |
| [CdAlias](./CdAlias) | HolyC | Adds Unix-style `cd` commands to the terminal. |
| [ClearAlias](./ClearAlias) | HolyC | Clears the terminal document with `clear`. |
| [Compiler Examples](./CompilerExamples) | HolyC | Demonstrates default arguments, function pointers, and formatted output. |
| [DelAlias](./DelAlias) | HolyC | Adds a `del` command for files and folders. |
| [DeskLinks](./DeskLinks) | HolyC | Prints a launch page with clickable DolDoc links. |
| [EdAlias](./EdAlias) | HolyC | Opens the editor with `ed` or `Ed` and a path. |
| [FileManager](./FileManager) | HolyC | Manages files in two DolDoc panes with USB drives, verified transfers and linked text search. |
| [FindSrc](./FindSrc) | HolyC | Searches source files and links to matching lines. |
| [HexHead](./HexHead) | HolyC | Shows the first 64 bytes of a small file in hexadecimal. |
| [LsAlias](./LsAlias) | HolyC | Adds `ls` and `ls -l` to the terminal. |
| [Paste into UnholyOS](./Paste) | PowerShell | Types Windows clipboard text into QEMU or VMware Workstation. |
| [PlotCSV](./PlotCSV) | HolyC | Draws a line chart from a one-column CSV file. |
| [RecentNotes](./RecentNotes) | HolyC | Lists recently edited DolDoc files with clickable links. |
| [ScratchForm](./ScratchForm) | HolyC | Takes a title, file path, and notes and prints a linked project entry. |

## Getting started

Copy HolyC files into your UnholyOS installation and follow the instructions in each folder. For clipboard pasting, run the PowerShell helper from Windows. The [paste guide](./Paste) covers both VM consoles.

Copy the collection as files into `~/unholyos-snippets` in your guest,
keeping the folder structure. Open the native catalog with
`Ed("~/unholyos-snippets/README.DD");`. Each snippet has a `README.DD`
next to its source. If a guide shows raw dollar commands after a clipboard
paste, replace it with the original file and reopen it with `Ed()`.

Some HolyC snippets may also work on TempleOS. Compatibility depends on which system functions the snippet uses.

[Implementation notes](./SnippetIdeas.md) describe the compiler and runtime
interfaces behind the new snippets.

## Contributing

New snippets, bug fixes, and improvements are welcome. Keep each snippet in its own directory and include a README explaining what it does and how to use it.

If you encounter a bug, open an issue with the name of the snippet, your operating system version, and the steps needed to reproduce it.

## Resources

- [UnholyOS source code](https://github.com/frankischilling/unholyos)
- [TempleOS website](https://www.templeos.org/)
- [TempleOS documentation and source code](https://tinkeros.github.io/WbTempleOS/)
