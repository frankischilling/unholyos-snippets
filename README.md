# UnholyOS Snippets

A collection of HolyC and UnholyC++ code snippets for [UnholyOS](https://github.com/frankischilling/unholyos).

Each tool has its own folder with setup instructions and examples. The HolyC utilities run inside the guest. The paste helper runs on the Windows host.

## Snippets

| Name | Language | Description |
| --- | --- | --- |
| [Cal](./Cal) | HolyC | Prints monthly and yearly calendars at the prompt. |
| [CdAlias](./CdAlias) | HolyC | Adds Unix-style `cd` commands to the terminal. |
| [DelAlias](./DelAlias) | HolyC | Adds a `del` command for files and folders. |
| [EdAlias](./EdAlias) | HolyC | Opens the editor with `ed` or `Ed` and a path. |
| [Paste into UnholyOS](./Paste) | PowerShell | Types Windows clipboard text into QEMU or VMware Workstation. |

## Getting started

Copy HolyC files into your UnholyOS installation and follow the instructions in each folder. For clipboard pasting, run the PowerShell helper from Windows. The [paste guide](./Paste) covers both VM consoles.

Some HolyC snippets may also work on TempleOS. Compatibility depends on which system functions the snippet uses.

## Contributing

New snippets, bug fixes, and improvements are welcome. Keep each snippet in its own directory and include a README explaining what it does and how to use it.

If you encounter a bug, open an issue with the name of the snippet, your operating system version, and the steps needed to reproduce it.

## Resources

- [UnholyOS source code](https://github.com/frankischilling/unholyos)
- [TempleOS website](https://www.templeos.org/)
- [TempleOS documentation and source code](https://tinkeros.github.io/WbTempleOS/)
