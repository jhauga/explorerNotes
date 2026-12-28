# If something goes wrong

## The key combination does nothing

Go through these in order:

1. Select a File Explorer window, or the desktop, so it is the active window, and press the keys again. In any other window the keys go to that program instead, on purpose.
2. Look for the sticky note icon next to the clock, or inside the arrow that shows hidden icons. If it is not there, Explorer Note is not running. Double-click any note to start it.
3. Check your notifications. When a press in File Explorer adds no note, Explorer Note sends a notification that says why, such as "Open a folder first". While Windows' Do Not Disturb is on, notifications do not pop up; they wait in the notification center, which opens when you select the clock. If another program already uses the combination, a notification says so too; choose another `hotkey` in the [settings](settings.md#settings).
4. Open the [log](settings.md#the-log) and look at its last lines. Each press adds a line with `hotkey pressed` and the window that was active, then a line saying which note it made or why it made none. If a press added no line at all, Explorer Note did not receive the keys.

## A notification says "File Explorer did not answer"

File Explorer was busy, so no note was added. Wait a moment and press the keys again.

## A notification says "Open a folder first."

The window shows a place that cannot hold files, such as This PC. Open a folder on a drive and try again.

## A note says "Not saved" and will not close

Windows does not allow writing in that folder, or the note is marked read-only. Your text is still in the note. Fix the folder or the file, and the note saves. To close it anyway, select **Copy the text and close**, then paste the text somewhere safe.

## A note says another program changed it

Both versions are kept: yours in the note, the other one in a note with `(conflict)` in its name, next to it.
