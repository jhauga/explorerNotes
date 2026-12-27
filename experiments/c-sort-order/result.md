# Experiment C result

Run on 2026-12-26 21:07. Windows build 26300.

Explorer sort columns reported by the view: `prop:System.ItemNameDisplay;`

## Order shown by the Explorer window, name ascending

1. `#hash folder` (folder)
2. `Alpha folder` (folder)
3. `!bang.txt` (file)
4. `# spaced hash.txt` (file)
5. `#2 second hash.txt` (file)
6. `#hash note.txt` (file)
7. `(paren.txt` (file)
8. `.dot.txt` (file)
9. `@at.txt` (file)
10. `[bracket.txt` (file)
11. `_underscore.txt` (file)
12. `1digit.txt` (file)
13. `9digit.txt` (file)
14. `10digit.txt` (file)
15. `apple.txt` (file)
16. `lower.txt` (file)
17. `Upper.txt` (file)
18. `Zebra.txt` (file)

## Order from StrCmpLogicalW, files only

1. `!bang.txt`
2. `# spaced hash.txt`
3. `#2 second hash.txt`
4. `#hash note.txt`
5. `(paren.txt`
6. `.dot.txt`
7. `@at.txt`
8. `[bracket.txt`
9. `_underscore.txt`
10. `1digit.txt`
11. `9digit.txt`
12. `10digit.txt`
13. `apple.txt`
14. `lower.txt`
15. `Upper.txt`
16. `Zebra.txt`

StrCmpLogicalW matches the Explorer window for the files: **True**

Among the files, `!bang.txt` is at position 1 and `#hash note.txt` is at position 4.
StrCmpLogicalW('#', '!') returns 1 (negative means # first, positive means ! first).
StrCmpLogicalW('#', '_') returns -1.
StrCmpLogicalW('#', '1') returns -1.
StrCmpLogicalW('#', 'a') returns -1.
StrCmpLogicalW('#', '.') returns -1.
