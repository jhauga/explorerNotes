# Install

## Before you start

- Windows 11, version 22H2 or newer.
- About 250 MB of free disk space. The app carries its own copy of the parts of Windows and .NET it needs, so running it needs nothing else installed.
- No administrator rights. Explorer Note installs for your user account only.
- A computer where Smart App Control, a Windows security feature, is off. The app is not signed, so Windows refuses to start it where Smart App Control is on.
- The `ExplorerNote` app folder. If someone gave it to you, go to [Install the app](#install-the-app). If not, start at [Download](#download): GitHub has the project's source files, and you build the app folder from them first.

## Download

Clone from GitHub:

```bash
git clone https://github.com/jhauga/explorerNotes.git
```

This needs Git, a free tool for copying projects like this one, from [git-scm.com](https://git-scm.com). The command makes a folder named `explorerNotes` with the project's source files in it. They are not the app itself, so run the install script next.

## Install with the script

The script builds the app and installs it. You need what [Build the app folder](#build-the-app-folder) lists. In a terminal in the `explorerNotes` folder, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1
```

In Git Bash, MSYS2, Cygwin or WSL, run `sh install.sh` instead. From WSL, the `explorerNotes` folder must be on a Windows drive, such as under `/mnt/c`. Explorer Note has no macOS or Linux version.

The script stops with the reason if this computer cannot take the app. Add `-Quiet` to skip the app's messages. To do the two steps yourself, build the app folder, then [install the app](#install-the-app).

## Build the app folder

You need:

- The project's source files, from [Download](#download).
- The .NET SDK, Microsoft's free kit for building .NET apps, version 11.0.101 exactly: the project refuses to build with any other version. Get it from [dotnet.microsoft.com](https://dotnet.microsoft.com/download).
- An internet connection the first time, to download the packages the app is built with, such as the Windows App SDK.

In a terminal in the `explorerNotes` folder, run:

```powershell
dotnet publish src\ExplorerNote.App\ExplorerNote.App.csproj -c Release -r win-x64 --self-contained true -o artifacts\ExplorerNote
```

The app folder is `artifacts\ExplorerNote`, inside the `explorerNotes` folder.

## Install the app

1. Open the `ExplorerNote` app folder in File Explorer.
2. Right-click an empty spot in the folder, such as to the right of the file names, and choose **Open in Terminal**.

   If the menu has no **Open in Terminal**, select the address bar at the top of the File Explorer window instead, type `powershell`, and press Enter. Windows PowerShell opens, already in the app folder.

3. Type this and press Enter:

   ```powershell
   .\ExplorerNote.exe --install
   ```

   A message says Explorer Note is installed and running, and names the key combination. Select **OK**. A sticky note icon appears in the notification area, the group of small icons next to the clock. It may be inside the arrow that shows hidden icons.

Explorer Note now starts each time you sign in to Windows. Its files are in `%LOCALAPPDATA%\Programs\ExplorerNote`, and you can delete the folder you installed from once you close the terminal, which is still working in it.

Next: [add your first note](use.md#add-a-note).

## Uninstall

1. Open **Settings**, then **Apps**, then **Installed apps**.
2. Find **Explorer Note**, select the three dots next to it, and choose **Uninstall**.
3. Choose whether to keep your settings, in case you install it again.

   A message confirms it is removed and names the program's folder.

4. Delete that folder: `%LOCALAPPDATA%\Programs\ExplorerNote`. Explorer Note cannot delete it itself, because it runs from there while uninstalling.

Your notes stay where they are. Afterward they show their file extension, `.xnote`, and a plain icon. To read one, right-click it, choose **Open with**, then **Notepad**.

You can also uninstall from a terminal in the program's folder with `.\ExplorerNote.exe --uninstall`.
