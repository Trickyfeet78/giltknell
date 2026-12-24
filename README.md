# Giltknell

The clocks stopped at 11:59. As a second city falls out of the sky, Iona has one minute to save the passengers on her tram.

![Tavren, Calder and Nyrix in the arena](media/Tavren-Calder-Nyrix.png)

Giltknell is a 3D fantasy fighting game for Windows. Play through 15 chapters and 45 missions, pick a matchup in Quick Fight, practice with any of 19 fighters in Training, or challenge a friend on the same PC. Local versus supports a shared keyboard, a controller and keyboard, or two controllers.

## Play from source

1. Download the repository and extract the ZIP, or clone it with Git.
2. Open [Godot 4.5.1 Standard](https://godotengine.org/download/archive/4.5.1-stable/) and import `vesperfall/project.godot`.
3. Wait for the first asset import to finish, then press **F5**. Try Iona in Training and press **J, J, K** to launch your opponent with Daybreak.

See the [controls](docs/PLAY.txt) and [fighter guide](docs/Fighters.md) for guard breaks, counters and combos. Combat includes bright flashes and camera shake. You can disable camera shake in Settings.

## Build and test on Windows

Install the matching Godot 4.5.1 export templates from the editor. From the repository root in PowerShell, set the path to the Godot executable and run

```powershell
.\build.ps1 -Godot "C:\Tools\Godot_v4.5.1-stable_win64.exe" -Verify
```

The script imports the assets, runs campaign and combat checks, exports the game, and checks startup and fighter moves in the exported build. Omit `-Verify` to skip the extended campaign tests. Logs and the Windows ZIP appear under `build/`. Extract the entire ZIP before running `Giltknell.exe` so the data pack stays beside it.

The game runs offline. See [credits and asset notes](docs/CREDITS.txt) and [Godot notices](docs/licenses/).
