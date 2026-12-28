# Login Updater

Offers system updates in a terminal when you log in, at most once a day:

- **`apt` packages** with `sudo apt update && sudo apt upgrade`
- **Snaps**, for example apps from the Ubuntu App Center, with
  `sudo snap refresh`

You enter your password and confirm the upgrades yourself.

For Ubuntu and other `apt`-based desktops. Needs only Bash and standard system
tools.

## How it works

1. At login, an autostart file runs `src/update.sh`.
2. If the last successful run was today, it stops there and no window opens.
3. Otherwise it waits for the network and opens a terminal with the update.
4. After the `apt` upgrade it lists available snap updates and asks before
   installing them. Without `snap`, this step is skipped.
5. After a successful run it saves the date and logs the changed packages.

If you close the window, answer "n" or an error occurs, the run does not count
and the update is offered again at the next login. Don't close the window while
packages are being installed.

Snaps also update themselves in the background, but usually not while the app
is open. Close your apps before you confirm, so none of them is held back.

Your password is never stored, and no `sudo` rules are changed.

## Installation

```bash
git clone https://github.com/Tobischlick/login-updater.git
cd login-updater
./install.sh
```

The autostart file contains the path of this folder, so run `./install.sh`
again if you move it.

To remove the autostart file:

```bash
./install.sh --uninstall
```

## Usage

Update right away, even if no update is due:

```bash
./src/update.sh --now
```

This counts as the run for the day.

## Settings

The defaults work without any configuration. To change them, copy
`.env.example` to `.env`:

| Setting | Description | Default |
|---|---|---|
| `INTERVAL_DAYS` | Days between two runs, counted in calendar days | `1` |
| `NETWORK_TIMEOUT` | Seconds to wait for a network connection after login | `60` |

## Files

Both files are in `~/.local/state/login-updater/`:

| File | Content |
|---|---|
| `last_run` | Date and time of the last successful run |
| `history.log` | Every run with the packages and versions it changed |

Delete `last_run` to be offered an update at the next login again.

## Tests

The tests use fake versions of `sudo`, `apt`, `snap` and the terminal, so
they never change your system.

```bash
for test in tests/test_*.sh; do "$test" || break; done
```

## License

[MIT](LICENSE)
