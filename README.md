# wake

wake is a Mac app in the menu bar that keeps a Mac awake, even with its lid
closed. It is a menu bar version of
[caffeinate+](https://github.com/clashman/caffeinate-plus), a command line
tool by clashman. This repository also holds the site,
[wake.calmapps.com](https://wake.calmapps.com), from which the app and its
updates are downloaded.

## Purpose

A Mac goes to sleep when it is idle, and a MacBook goes to sleep when its
lid is closed, which stops a download, a build or a backup. wake keeps the
Mac awake in one of two modes.

- **While the lid is open.** The Mac stays awake, and sleeps as usual when
  the lid is closed. wake holds an assertion against idle sleep through
  `caffeinate`, which Apple ships and which any account may run, so this
  mode needs no password.
- **Even when the lid is closed.** A MacBook stays awake after its lid is
  closed. The system setting that stops a closing lid from putting the Mac
  to sleep, `SleepDisabled`, may be changed only by an administrator. The
  first time this mode is turned on, wake explains why it needs an
  administrator's password, asks for it once, and writes a rule for `sudo`
  that lets the account run the three `pmset` commands that it needs, and
  nothing else, without a password. A helper then disables sleep while the
  lid is open and enables it again as soon as the lid closes. Closing the
  lid is what puts a Mac to sleep, so a Mac whose lid is already closed
  stays awake. If the lid is opened again, the helper disables sleep again.

In both modes the panel can also keep the display on, turn wake off after
1, 2, 4 or 8 hours, and remember the switch across logins. When wake is
turned off while the lid is closed, the Mac goes to sleep at once, as it
would have done when the lid closed.

The app has three parts.

- **The worker**, in `cmd/worker`, is a Go program that holds the state,
  watches the lid and the sleep setting once a second, and runs
  `caffeinate`, `pmset` and the helper. It is built on
  [vero](https://github.com/imclaren/vero).
- **The Mac front end**, in `macos`, is a SwiftUI app in the menu bar,
  built as a Swift package, which starts the worker and shows its state.
- **The site**, in `site` and `cmd/server`, serves the app's page, its
  privacy page and the release folder with the installers and the Sparkle
  appcast.

## When to use it and when not to

Use it when a Mac must keep working while nobody uses it, such as during a
long download, a build or a backup, and in particular when a MacBook must
keep working with its lid closed.

Do not use it in these cases:

- **A Mac on which no administrator's password can be given.** The mode for
  a closed lid needs the password once. The mode for an open lid works
  without it.
- **A Mac that must sleep as soon as nobody uses it.** While wake is on, the
  Mac does not sleep when it is idle, and with the switch remembered and no
  timer it never sleeps.
- **Systems other than macOS.** The worker builds on other systems, but
  there it reports that there is no lid and refuses to turn on.

## Installation

Download the disk image or the installer package from
[wake.calmapps.com](https://wake.calmapps.com), or install the app with
[Homebrew](https://brew.sh) with the following command.

```bash
brew install --cask imclaren/tap/wake
```

The app requires macOS 13 or later. The first time the Mac is kept awake
with its lid closed, the app explains why it needs an administrator's
password, and then asks for it once.

### Build and run

Building requires a Mac with Apple silicon, Xcode and Go.

1. Get the code.

   ```bash
   git clone https://github.com/imclaren/wake && cd wake
   ```

2. Build the worker and the app. The script builds the Go worker, builds
   the Swift package, and copies the worker into the folder that holds
   the app's executable.

   ```bash
   cd macos && ./build.sh
   ```

3. Run the app. `VERO_PROFILE` gives this copy its own settings, so that it
   cannot change the settings of a copy that is in use.

   ```bash
   VERO_PROFILE=dev ./.build/debug/wake
   ```

The debug build is a bare executable, not an app bundle. It is sufficient
for work on the panel and the switch.

### Open at login and updates

"Open at login" and "Check for Updates" need a real app bundle. To make
one, install the command of [vero](https://github.com/imclaren/vero) and run
`vero install`, which builds the bundle, signs it with the Developer ID
certificate in the keychain, or ad hoc without one, and puts it in
Applications.

```bash
go install github.com/imclaren/vero/cmd/vero@latest
vero install
```

## Usage

Click the icon in the menu bar to open the panel, and turn on its switch.
The panel offers the following choices:

- the mode, which is to stay awake while the lid is open or even when it is
  closed;
- whether the display stays on as well;
- when wake turns itself off, which is never, or after 1, 2, 4 or 8 hours;
- whether the switch is remembered across logins.

A change of mode while wake is on takes effect at once, and a change of the
timer starts it again from that moment. When the switch is remembered, the
worker keeps its state in `settings.json` in its folder,
`~/Library/Application Support/wake`, and turns wake on again when it
starts, without the timer.

### Release

A release is signed, notarised and published by `scripts/release.sh`. It
builds the installer and the disk image, makes the release folder with the
Sparkle appcast, and replaces the repository's `releases` branch with that
folder as a single commit, which it force-pushes, so that the repository's
history does not grow by every installer.

#### Before the first release

1. Clone [vero](https://github.com/imclaren/vero) into the folder that holds
   this repository, or set `VERO` to a clone.

   ```bash
   git clone https://github.com/imclaren/vero ../vero
   ```

2. Install a Developer ID Application certificate and a Developer ID
   Installer certificate, from the Apple Developer account, in the
   keychain.

3. Store a notarytool profile. It asks for an app-specific password, which
   is made at appleid.apple.com.

   ```bash
   xcrun notarytool store-credentials wake --apple-id you@example.com --team-id TEAMID
   ```

4. Make the signing key. It signs every update, and a lost key means that
   installed copies never update again, so back the folder up.

   ```bash
   go run -C ../vero/cmd/vero-repo . key --dir ~/.config/wake/vero-key --name "Your name" --email you@example.com
   ```

5. In a fork, give the fork its own site, key and bundle identifier.
   Otherwise its copies would request their updates from wake.calmapps.com.
   In `vero-app.toml`, change `id`, `homepage`, `site` and `feed`, and set
   `sparkle_public_key` to the public key that step 4 printed.

6. Name the certificates and the profile in `~/.config/wake/release.env`,
   which is outside the repository. Without that file, the script uses the
   defaults at the top of its `ONE-TIME SETUP` section, which are those of
   calmapps.

   ```bash
   VERO_MAC_IDENTITY="Developer ID Application: Your Name (TEAMID)"
   VERO_MAC_INSTALLER="Developer ID Installer: Your Name (TEAMID)"
   VERO_NOTARY_PROFILE="wake"
   WAKE_MAINTAINER="Your Name <you@example.com>"
   ```

   The file may also set `WAKE_KEY` to the signing key's folder. The command
   `vero credentials` reports what is set up.

#### Each release

1. Check that everything builds, with a dry run. It signs ad hoc, sends
   nothing to Apple, and publishes nothing.

   ```bash
   scripts/release.sh --dry-run /tmp/wake-dry
   ```

2. Release. The version is the next patch after the newest that has been
   published, unless one is given. The notes are what Sparkle shows in the
   prompt to update. `--notes-file FILE` reads the notes from a file.

   ```bash
   scripts/release.sh --notes "What is new."
   scripts/release.sh 1.2.0 --notes "What is new."
   ```

3. Publish the release on the site, as the next section describes.

4. When the site serves the release, put the new cask in the Homebrew tap.
   The release folder is a checkout of the `releases` branch.

   ```bash
   git worktree add /tmp/wake-releases origin/releases
   go run -C ../vero/cmd/vero-repo . publish --homebrew --app "$PWD/vero-app.toml" --site /tmp/wake-releases
   git worktree remove /tmp/wake-releases
   ```

The command `scripts/release.sh --help` prints the full setup and every
option. The release folder holds `appcast.xml`, where every installed copy
checks for updates, `macos/` with the disk image and the installer package,
`latest.json` with the newest version, and `index.html`, the folder's own
install page.

### Host the site

`cmd/server` serves the app's page, the privacy page, the release folder
under `/releases/`, `/download`, which redirects to the newest installer
package, and `/healthz`. It keeps nothing, has no accounts and no database,
and listens on localhost only, so a web server in front of it must
terminate TLS.

1. Build the server, on the host or for it.

   ```bash
   GOOS=linux GOARCH=amd64 go build -o wake-site ./cmd/server
   ```

2. Clone the `releases` branch on the host. The server serves this folder.

   ```bash
   git clone --branch releases --single-branch --depth 1 https://github.com/imclaren/wake /srv/wake/releases
   ```

3. Put a `.env` file in the folder that holds the binary, or set the same
   variables in its environment, which take precedence over the file.

   ```
   PORT=8011
   BASE_URL=https://wake.example.com
   RELEASES_DIR=/srv/wake/releases
   ```

   | Variable | Meaning | Default |
   | --- | --- | --- |
   | `PORT` | The port on 127.0.0.1 on which the server listens. | `8011` |
   | `BASE_URL` | The site's address. It must be the address to which `site` and `feed` in `vero-app.toml` point, since every installed copy checks there for updates. | `http://127.0.0.1:8011` |
   | `RELEASES_DIR` | The release folder, with the installers, `appcast.xml` and `latest.json`. | `releases` |

4. Run the binary as a service, with systemd or the host's equivalent, and
   proxy the site's domain to `127.0.0.1:8011` from nginx or Caddy, with TLS.

5. After each release, bring the clone up to date and restart the service.
   The branch is force-pushed as a single commit each time, so a plain
   `git pull` cannot update the clone.

   ```bash
   git -C /srv/wake/releases fetch --depth 1 origin releases
   git -C /srv/wake/releases reset --hard origin/releases
   ```

To try the site on a Mac, with the release folder in `./releases`, run the
following command and open http://127.0.0.1:8011.

```bash
go run ./cmd/server
```

## Testing

Test and check the worker and the site with the following commands, from
the repository's root.

    go test ./...
    go vet ./...

The tests of the worker cover its settings, its phases and its messages,
and the parsing of the output of `ioreg` and `pmset`. They write a rule for
`sudo` only to a folder of their own, as the user, and never change the
Mac's sleep settings. The tests of the site cover the home page, the
download link and the small pages.

Check that the Mac app builds with the following command. The Swift package
has no tests.

    cd macos && ./build.sh

The following commands from vero's instructions in `AGENTS.md` were not run
for this README, because they need the `vero` command or a checkout of vero
with its virtual machines:

- `vero gen --check`, which checks that the generated requests are current;
- `vero ship --plan`, and vero's `scripts/test-all.sh --app vero-app.toml`,
  which install and test the app on other systems;
- `scripts/release.sh --dry-run DIR`, which builds an unsigned release.

## Limitations

- **The rule for `sudo` stays until it is removed.** The rule is written to
  `/private/etc/sudoers.d/wake-<uid>`, one file for each account. Removing
  the app does not remove it, so the account can still run
  `pmset -a disablesleep 1`, `pmset -a disablesleep 0` and `pmset sleepnow`
  as root without a password until the file is deleted.
- **Sleep is disabled for the whole Mac.** `SleepDisabled` is a setting of
  the system, not of the app. If the helper is killed while the lid is open,
  for example with `kill -9`, it cannot enable sleep again, and the Mac then
  does not sleep when its lid closes until `sudo pmset -a disablesleep 0` is
  run or wake is turned on and off again.
- **A remembered switch without a timer never lets the Mac sleep.** The
  worker turns wake on again at each login and does not restore the timer.
- **The worker checks the lid once a second, and the helper twice a
  second.** Sleep is enabled again about half a second after the lid
  closes, and the panel shows a change up to a second late.
- **A MacBook with a closed lid keeps using its battery.** wake does not
  watch the battery, so the Mac runs until it is turned off at the menu
  bar, its timer ends or its battery runs out.
- **The debug build cannot open at login or update itself.** Both need an
  app bundle, which `vero install` or a release makes.
- **The signing key cannot be replaced.** Installed copies accept only
  updates signed with the key whose public half is in `vero-app.toml`, so a
  lost key means that those copies never update again.
- **The server does not serve TLS.** It listens on 127.0.0.1 only and needs
  a web server in front of it.

## Licence

`README.md` and `vero-app.toml` have described the app as released under the
MIT licence, but the repository has no `LICENSE` file that states the
terms.
