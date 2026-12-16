# File Manager

File Manager starts maximized in an UnholyOS terminal. Its two DolDoc panes
have independent paths, selections, filters and sort orders. The guest
draws each frame into a DolDoc sprite. Choose **View > Switch theme**
to switch between the light and [dark](Dark.png) themes.

![File Manager running in an EFI guest with a FAT32 USB volume](FileManager.png)

## Run it

Copy the folder to `~/unholyos-snippets/FileManager` inside the guest.
Only `FileManager.HC` is needed to run the app. Load it once in a terminal.

```c
#include "~/unholyos-snippets/FileManager/FileManager.HC"
FileManager;
```

Call `FileManager("~","B:/");` for Home and the RAM disk, or supply any two
mounted folders. Use `Ed("~/unholyos-snippets/FileManager/README.DD");` to
open the [guest guide](README.DD).

## Small windows

To start in your current terminal at its existing size, pass `FALSE` as
the third argument.

```c
FileManager("~","B:/",FALSE);
```

Drag the right edge, bottom edge or bottom-right corner of the guest
window to resize it. Press **F11** or choose **View > Resize / maximize**
to switch between maximized and windowed views. F11 restores the last
usable window size and position, including the original terminal when
you start maximized. If the terminal was already maximized, the first
windowed view is 62 columns by 42 rows.

![Compact file list with both folder tabs visible](Narrow.png)

- Below 57 columns, click a folder tab or press **Tab** to switch lists.
  Both folders keep their selections, marks, filters and sort order.
- Click the active drive letter to choose a volume. **Up** opens the parent
  folder. Drag a row onto the other tab to review a copy.
- Short windows use **Prev** and **Next** inside long menus. The arrow keys
  also move between pages. Click a shortened status message to read it in full.
- The minimum layout is 20 columns by 12 rows. Below that, click the blue
  area or press **F11** to maximize.

## Controls

| Task | How |
| --- | --- |
| Select or open | Click to select. Double-click or right-click to open. Tab swaps panes, arrows move and Enter opens. |
| Change folders | Click a pane title to activate it or its drive letter to choose a volume. Backspace goes up. View > Go to path accepts relative paths, absolute paths and `~`. View > Browse tree opens the native picker. |
| Change pages | Click the arrows below each pane or press Page Up or Page Down. Home and End select the first and last items. The footer shows the current page, total pages, mark count and file mask. |
| Select several items | Click the boxes or press Space. Insert marks and advances. Select can mark, clear or invert across all pages. Refreshing or changing folders clears marks. |
| Copy, move or delete | These operations use the marks in the active pane, falling back to the highlighted row. Review the list and confirm or cancel. The opposite pane is the destination. Dragging across panes adds the row to any marks and opens the copy review. |
| Work on one item | Rename, Duplicate, Open, Plain, Hex, Properties, Zip/Unzip and Run HC use the highlighted row. Compare checks the highlighted file in each pane. |
| Create | New makes an empty file. Open it to edit. MkDir makes one directory. Press Esc to accept a form or Shift-Esc to cancel. |
| Search | Filter keeps directories visible. Search lists matching files recursively. Try `*.HC;*.HC.Z`. Locate jumps to the result's folder. Reset clears the mask. Find text searches the text files matching that mask recursively and links to matching lines. |
| Inspect | Properties shows attributes and volume space. Click Name or Size to sort. Hex reads up to 256 stored bytes. Plain opens source. Sort cycles between largest, newest and name. Hidden toggles hidden entries. |
| Leave | Click X or press F10. Esc closes a menu or exits the main window. The manager restores the original terminal size and autocomplete setting. |

**Keyboard shortcuts**

F1 Help, F2 Rename, F3 Hex, F4 Open, F5 Copy, F6 Move, F7 MkDir,
F8 Delete, F9 Menus, F10 Quit. Use arrows and Enter inside menus.
Ctrl+A marks all, Ctrl+F finds text and Ctrl+R reloads the panes.

**Delete is permanent**, including folder contents. Copy, move and rename
refuse existing destinations. A move copies and checks the whole tree,
then rechecks each file before removing it. A batch can stop partway
through. Refresh both panes and inspect any partial destination before
retrying. Keep other tasks from changing files during a transfer. Recursive
file operations stop past 64 directory levels. Native file and directory
limits still apply.

Zip/Unzip uses the native single-file `.Z` format and keeps the original.
Run HC asks for confirmation before passing a trusted `.HC` or `.HC.Z`
program to the guest compiler. Guest programs have full OS access.

## Storage

Use Drives to list mapped letters. The picker labels read-only volumes.
Mount opens a supported ISO or ISO.C file through `MountFile`.
Choose Eject to unmount an image or USB volume after closing its files.
If the launching terminal is on that volume, exit, change to another drive
and reopen the manager first.

Rescan USB calls `MountIDEAuto`, which can also discover other disks. It
opens the first USB volume that the kernel reports. The tested EFI driver
handles one direct Intel UHCI mass-storage device using bulk-only SCSI,
512-byte sectors and a single primary MBR FAT32 partition. Its FAT32
writer accepts names up to 25 ASCII characters. A VM must present the
device to the guest. Wait for the unmounted message before unplugging.
A disconnected device can leave a stale letter. Reconnect and rescan.

## Verification

Tested in QEMU against [UnholyOS ad3d181c](https://github.com/frankischilling/unholyos/tree/ad3d181c0b1bad3cbac76f92f84e30fb77e89c1b).
The [USB driver](https://github.com/frankischilling/unholyos/blob/ad3d181c0b1bad3cbac76f92f84e30fb77e89c1b/Kernel/SerialDev/KUSB.UCPP)
determines which devices can mount. The [DolDoc overview](https://tinkeros.github.io/WbTempleOS/Doc/DolDocOverview.html)
describes the document controls.

To repeat the RAM disk checks after loading File Manager, run

```c
#include "~/unholyos-snippets/FileManager/Tests.HC"
FileManagerTest;
```

The tests cover verified transfers, folder traversal, no-overwrite
behavior, window layouts, paging, mouse targets, keyboard shortcuts and menus.
They require a writable B drive. They refuse an existing
`B:/UfmTest`, remove their own test tree on success and return the failure
count. A return of -1 means setup could not start. USB transfers were
checked separately using a virtual FAT32 stick. Physical hardware and
arbitrary ISO images remain unverified.
