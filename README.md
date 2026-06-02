# UberGuide

UberGuide is an [Ashita v4](https://www.ashitaxi.com/) addon for
**Final Fantasy XI**. It adds an ImGui teleport directory for the UberWarp
plugin.

It reads UberWarp's bundled route data and presents the destinations in a
compact teleport window. Selecting a route sends the matching `/uw` command.
UberGuide does not teleport by itself; UberWarp must be loaded.

## Requirements

- Ashita v4
- UberWarp plugin

## Install

Copy the `uberguide` folder into:

```text
Ashita/addons/uberguide/
```

Load it in game:

```text
/addon load uberguide
```

Open the window:

```text
/ug
```

## Commands

| Command | Description |
| --- | --- |
| `/ug` or `/uberguide` | Toggle the window. |
| `/ug show` | Show the window. |
| `/ug hide` | Hide the window. |
| `/ug reload` | Reload routes from UberWarp data. |
| `/ug nearby` | Toggle opening the window when standing near a teleport object. |
| `/ug interact` | Toggle opening after interacting with a teleport object. |
| `/ug closeonwarp` | Toggle closing after selecting a route. |
| `/ug closeoutofrange` | Toggle closing after leaving teleport range. |

## Views

- `Favorites`: Pinned routes. Drag favorites to reorder them.
- `Current Area`: Routes in the current region.
- `Regions`: Routes grouped by Vana'diel region.
- `Expansions`: Routes grouped by expansion.
- `All`: Every loaded route.
- `Config`: Behavior, filtering, and controller settings.

Right-click a destination to add or remove it from favorites.

## Defaults

UberGuide enables its main quality-of-life options by default:

- Open near supported teleport objects.
- Open after interacting with supported teleport objects.
- Close when leaving 6 yalms.
- Close after selecting a route.
- Show only learned unlocked destinations.
- Enable controller navigation and block game input while controlling the window.

## Unlock Cache

UberGuide can learn unlocked destinations from the normal teleport menu packets.
Check a Home Point, Survival Guide, or other supported teleport object once, and
UberGuide saves what that character has unlocked.

After that, `Show only unlocked destinations` can work from the saved cache,
including when the window opens near a teleport object without opening the
game's normal teleport menu first.

Unlock data is saved per character:

```text
config/addons/uberguide/<character>_<serverid>/unlocks.ini
```

## Controller

Controller navigation can be enabled from the Config tab. XInput and common
DirectInput layouts are supported.

When the UberGuide window is open, the D-pad and face buttons can control the
window. The same inputs can be blocked from the game while the window is active.

The confirm button can be set to `A` or `B`. The opposite button is used as
cancel.

## Notes

UberGuide is only a visual front end for UberWarp. It sends `/uw` commands and
does not send teleport packets directly.

If UberWarp is not loaded, UberGuide will show a warning and route selection
will not run.

## License

Use and distribute under the same terms you choose for this repository.

## Support

If you find this project useful, you can support development here:

<a href="https://www.buymeacoffee.com/rockmizx" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="50" width="210"></a>