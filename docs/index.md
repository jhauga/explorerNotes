# Explorer Note

<img src="images/note.png" alt="The Explorer Note icon, a yellow sticky note with a folded corner" width="128">

Explorer Note puts sticky notes in Windows File Explorer, right in the folders they are about.

A note is a small file with a sticky note icon. You add one to the folder you are looking at with a key combination, give it a title, and open it with a double-click. It opens as a small yellow sticky note instead of in an editor: the title in bold on top, then your text.

For example, in a project folder you could press the keys, type `Groceries`, and write a short list. The note shows up near the top of the folder as `#Groceries`, and its text is plain text that any text editor can read.

## Getting Started

1. **Get the app folder.** [Download the source and build it](install.md#download), or use an `ExplorerNote` app folder someone gave you.
2. **Install.** In a terminal in the app folder, run:

   ```powershell
   .\ExplorerNote.exe --install
   ```

3. **Add a note.** Open any folder in File Explorer and press **Ctrl+Shift+Alt+N**. Type a title and press Enter.
4. **Check it works.** Double-click the note. It opens as a yellow sticky note, ready for your text.

## Pages

- [Install](install.md): what you need, building the app folder, installing and uninstalling.
- [Use notes](use.md): adding, writing and closing notes, the icon next to the clock, and what Explorer Note does not do.
- [Settings and log](settings.md): the prefix, the key combination, and the record of what the app did.
- [If something goes wrong](troubleshooting.md): what to try when the keys do nothing or a note will not save.
- [For developers](developers.md): the code's layout, building, testing and the command line.
