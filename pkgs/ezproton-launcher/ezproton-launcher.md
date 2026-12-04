# ezproton-launcher

Install and launch Windows programs and games with Proton, without Steam or a launcher app. Double-click a `setup.exe`, and the program ends up in the start menu with right-click **Run with log**, **Rename** and **Settings**. Written in Python with a Qt window.

## ✨ Features

- Double-click an exe and it tells you whether it looks like an installer (a setup or install name, or the marks of Inno Setup, NSIS, InstallShield, WiX and the like) or a program, with that choice as the default button. Choose **Install** (runs the installer in a new prefix with [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher), then you pick the program's exe) or **Add** (adds a program that is on the disk, started from where it is). The same window has the prefix (a new one is suggested, the list has the ones that exist), the Proton version and **Run with log**, which logs the installer (Install) or starts the program once with logs (Add). Either way the shortcut list opens next, to name the entries and choose their start menu categories. A program without a Windows shortcut is named after its file, with underscores as spaces and capital first letters (my_game.exe is My Game)
- If the installer made more than one shortcut (the game, an editor, a launcher, ...), you tick which ones go in the start menu and can change their names. The first ticked one is the main entry. Each entry has its own start menu category (the game under Games, an editor under Development, ...), chosen in the list. They all run in the same prefix and share its settings
- The start menu item **ezproton-launcher** (or `ezproton-launcher gui`) opens one window with all the prefixes, running ones marked (updated every 5 seconds) and **custom** in the Settings column for those with settings of their own. **Add** makes a new prefix. A double-click (or Enter) opens a prefix's settings; its right-click menu has **Settings**, **Use defaults** (removes its own settings, asks first), **Rename** (edits the name in the list, also F2), **Stop** and **Remove** (asks first)
- Install and Add are greyed out while the Proton the prefix would use is missing (a name that is not in `~/.local/share/Steam/compatibilitytools.d` and that umu does not download itself), with **Download Proton...** beside the reason. Settings says the same under its Proton version, with the same button, but Save still works
- **Proton** (in the main window, or `ezproton-launcher proton`) downloads Proton with [ezproton](../../modules/ezproton.md): the newest GE-Proton or CachyOS Proton under its fixed `-Latest` name, or a release chosen from the list. **All installed** lists every version in `compatibilitytools.d`, and right-click **Remove** deletes one, after naming the prefixes that use it
- **Settings** has everything for a prefix: checkboxes for common options (HDR, HDR in Unreal Engine 4 games, Wayland, NVAPI, FSR 4 and DLSS upgrade, MangoHud, FPS counter, GameMode, ...), the Proton version (from `~/.local/share/Steam/compatibilitytools.d`), a text box for any other variable, **Use defaults** (puts the options, Proton version and custom variables back to the defaults, saved with Save), **Winetricks** and **Shortcuts** at the top, **Stop** (when something runs in the prefix) and **Remove** (the prefix) next to Cancel at the bottom, **Save** (keeps the window open) and **OK** (saves and closes) on the right, and under **Backup:** the buttons **Backup to zip**, **Restore from zip** and **Import from prefix**, with **Extra folder** below them. What differs from the defaults is in bold, and right-click **Use the default** puts one back
- **Winetricks** lists every winetricks package (read from the winetricks in the prefix's Proton), with a search box and a category list; winetricks' settings (`win10`, ...) are left out. Ticking a package (`vcrun2022` for the Visual C++ runtime, `dotnet48`, `d3dx9`, ...) installs it at once with the winetricks that umu-run brings, using the prefix's Proton and settings. A window shows a busy bar and winetricks' output while it works, then whether it worked; **Stop** ends it. Installed packages are ticked and locked, as winetricks cannot remove them; a new prefix starts clean. Without a package list it asks for the names as text. From a terminal: `ezproton-launcher winetricks <prefix> vcrun2022`
- **Shortcuts** lists every shortcut in the prefix with a checkbox. Ticked ones have an entry, unticking one removes it. Unticking all of them (it asks first) leaves the prefix without entries; it stays in the ezproton-launcher window and can get them back here. Double-click a name to change what the start menu shows, or a program path to point that entry to another program; The Category column sets where each entry goes in the start menu. **Original name** gives the chosen one back the name of its Windows shortcut. **Add** installs another program in the prefix, or adds one that is on the disk, and opens the list again with the new ones ticked
- Right-click **Rename** on a start menu entry changes that entry's name only
- Right-click **Run with log** starts the program with umu's output and a Proton log, shown in a window when it ends, with **Save log**. `ezproton-launcher log` shows them again
- Double-click the prefix's name at the top of Settings (it is renamed when you press Save or OK), or use **Rename** in the ezproton-launcher window, to give the prefix folder a new name; the start menu entries keep theirs
- **Backup: Backup to zip** writes the prefix's settings and saves to a zip file you choose, never the program itself. Each part is copied whole: the Windows user folder (`drive_c/users/steamuser`: Documents, Saved Games, AppData), `drive_c/ProgramData`, the user's registry (`user.reg`, where Windows programs keep their settings), the prefix's own settings from this window (Proton version, options and variables, not its programs and names), the **Extra folder** if one is set, and the settings and save folders in the program's own folder: folders named `Saved`, `Save`, `Saves`, `SaveGames`, `SaveData`, `Config`, `Configs`, `Settings`, `Profiles` or `UserData`. The program's folder is where Windows says it is installed (`InstallLocation` in the registry), or for a program added from the disk, the main program's folder or above it past folders such as `Binaries/Win64`, `platform/steam` or `Launcher`. **Restore from zip** puts such a file back, and Settings opens again with what it restored: files in it replace the ones in the prefix, others stay. The program's settings go to the program's folder in this prefix, wherever it is installed, so a backup moves between two prefixes with the same program; what has no place in the prefix (the program is not there, no extra folder set) is left out and named. Links to places outside them are left out, and a running program has to be stopped before a restore
- **Backup: Import from prefix** copies the Windows user folder of a prefix made elsewhere (Heroic, Steam, Lutris, plain Wine) into this one, with the same rule: files from there replace the ones here, others stay. Choose the prefix folder (with `drive_c` in it) or the folder above it that holds `pfx`. Folders that are links to elsewhere, such as a `Documents` that Wine links to `~/Documents`, are left out and named afterwards, since those files are on the disk already
- Under **Open With** in the file manager: **Add installed program**, **Install in an existing prefix** and **Add to an existing prefix**
- Starting a program involves neither Python nor ezproton-launcher: its start menu entry runs the prefix's `launch` script, which reads the settings and hands over to umu. The script reads them each time, so changed settings apply at once. `~/.local/share/ezproton-launcher/prefixes/<name>/launch [program.exe]` works from a terminal too
- A new version updates every prefix's launch script and start menu entries by itself: the module runs `ezproton-launcher upgrade` after `nixos-rebuild switch` (for users who are logged in) and at login
- One prefix per program in `~/.local/share/ezproton-launcher/prefixes/<name>/`; settings are plain `KEY=value` environment variables, so any Proton option works

## 🚀 Quick Start

```nix
programs.ezproton-launcher.enable = true;

# Proton to use (works without Steam installed)
services.ezproton = {
  enable = true;
  user = "alice";
};
```

Then double-click a `setup.exe`.

## ⚙️ Defaults

`programs.ezproton-launcher.defaults` is written to `/etc/ezproton-launcher/config`. Every prefix uses these variables, except the ones changed in its Settings. Out of the box only `PROTONPATH = "GE-Proton-Latest"` is set:

```nix
programs.ezproton-launcher.defaults = {
  PROTONPATH = "GE-Proton-Latest"; # set by default
  PROTON_ENABLE_WAYLAND = true;    # not set by default: native Wayland instead of XWayland
  MANGOHUD = true;                 # not set by default: performance overlay
};
```

Setting `defaults` replaces the built-in one, so keep the `PROTONPATH` line if you want it. Defaults come from `/etc/ezproton-launcher/config`, then `~/.config/ezproton-launcher/config` (later wins). A prefix's own `config` has only what differs from the defaults (an option the defaults turn on but the prefix has off is saved as `0`), so changed defaults apply at once to every prefix that did not change that setting. Pick a Proton version in a prefix's Settings to keep it from following the default. Prefixes from the version that copied every default into their `config` keep only what differs, and run as before.

## ⚙️ All Options

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `programs.ezproton-launcher.enable` | bool | `false` | Enable ezproton-launcher |
| `programs.ezproton-launcher.package` | package | `pkgs.ezproton-launcher` | The ezproton-launcher package |
| `programs.ezproton-launcher.defaults` | attrs of str, int or bool | `{ PROTONPATH = "GE-Proton-Latest"; }` | Variables every prefix uses unless changed in its Settings. Booleans become 1 and 0 |
| `programs.ezproton-launcher.exeHandler` | bool | `true` | Open `.exe` files with `ezproton-launcher add` when double-clicked. On KDE it also turns off the "Open or Execute?" question for executable files |

## 📝 Notes

- Special variables in a prefix's `config`: `LAUNCHER_EXE` (the main program), `LAUNCHER_TITLE` (the name of its start menu entry; without it the entry has the prefix's name), `LAUNCHER_CATEGORY` (the main entry's start menu category; the other entries have theirs in `links`, `Game` by default), `LAUNCHER_ARGS` (arguments for the main program, shell-quoted), `LAUNCHER_WRAPPER` (a command prefix, such as `gamemoderun`), `LAUNCHER_SAVES` (the extra folder that backups take) and `LAUNCHER_INHIBIT=0` (let the screen sleep while playing; by default it is kept awake with `kde-inhibit` on KDE, `systemd-inhibit` elsewhere).
- Qt is only loaded when a window opens. The module installs umu-launcher, which the launch scripts need on the PATH.
- The only library is PySide6 (Qt). Without a display the questions are asked in the terminal.
- Command line: `ezproton-launcher add [file.exe]` (with `--install` or `--installed`), `install-in [file.exe]`, `add-to [file.exe]`, `add-in <prefix> [file.exe]`, `run <prefix> [--log]`, `settings <prefix>`, `winetricks <prefix> [verbs]`, `shortcuts <prefix>`, `rename <prefix> [new name]`, `reset <prefix>`, `rename-shortcut <prefix> [exe]`, `remove <prefix>`, `gui`, `list`, `running`, `stop <prefix>`, `log <prefix>`, `backup <prefix> [file.zip]`, `restore <prefix> [file.zip]`, `import-saves <prefix> [folder]`.
- Start menu entries are `~/.local/share/applications/ezproton-launcher-prefix-<name>.desktop`.

*Double-click, play.* 🎮
