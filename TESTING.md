# Testing Crossly Shop for Garmin

Five ways to test, from the fastest to the most real. The first three need no watch and no Garmin account.

| Way | What it proves | Needs |
| --- | --- | --- |
| 1. Unit tests | Reading the api's answer, every rule of its contract, money, days and times, every HTTP status and Garmin error, the request plan, settings and cache | Docker, or the SDK |
| 2. Simulator | The screens, on any watch model, with demo data | The SDK (Garmin account), or CI screenshots |
| 3. CI | 1 and 2 on every push, plus a build for every supported watch | Nothing: it runs on GitHub |
| 4. Sideload | The app on a real watch | A watch, a USB cable |
| 5. Store beta | The real install and settings flow, privately | A Garmin developer account |

> **What has been tested so far:** 1, 2 and 3. In CI the simulator has drawn, on four watches, the glance, Today,
> the sections, Orders, an order, Offers, an offer, Price drops and a price drop (demo data: the contract's "busy
> account" example), Today after a failed refresh ("Not updated"), the screens of a token with one permission
> (`--`, and a list it may not read), an empty account, and Not connected. All were checked by screenshot. Nothing has run on a real watch. **No request has ever succeeded:**
> the route the app reads, `GET /v1/buyer/glance`, is not live on crossly.net yet, so the app has only ever been fed
> the contract's example answers. The background refresh has only been compiled. The list at the end says what to
> check by hand.

## 1. Unit tests

The pure logic lives in modules with no screen code, and is covered by 75 `Toybox.Test` tests in `tests/`:

| File | Tests | Covers |
| --- | --- | --- |
| `TxtTests.mc` | 8 | trimming, token and API address clean-up, joining, currency codes, the ellipsis |
| `JsonTests.mc` | 7 | lenient reading of numbers, strings, booleans, objects and arrays; counts; amounts; NaN and infinity |
| `ApiTests.mc` | 9 | every HTTP status and every `Communications` error code maps to the right failure; the request's parameters; the "ask for less" plan |
| `FmtTests.mc` | 12 | money in dollars, in other currencies, with no and with three decimals, with no currency; counts; days against today; clock times; deadlines; the two halves of a headline |
| `IsoTimeTests.mc` | 4 | ISO 8601 instants and calendar days, and unreadable ones |
| `SummaryTests.mc` | 15 | the headline and the four counts from the empty, busy and orders-only examples; unknown headline kinds; sections of the wrong type; an answer that is not a glance; 401, 403, 429, 404 and their bodies; the refresh interval |
| `ShopDataTests.mc` | 14 | orders, offers and price drops from the examples; unknown stage, offer kind and source; entries without an id; amounts without a currency; odd values; clipped titles |
| `SettingsTests.mc` | 6 | the token and settings through the simulator's real `Application.Properties` and `Application.Storage`; what a failed refresh and a 401 do to the stored summary |

The fixtures are the example answers of the api's contract, kept verbatim as JSON in [`fixtures/`](fixtures).
`scripts/generate.mjs` turns them into `tests/Fixtures.mc` (and the demo build's `demo/DemoFixture.mc`), and CI
fails when the generated files do not match the JSON, so the tests cannot drift from the examples.

A test is a function marked `(:test)` that takes a `Test.Logger` and returns `true` to pass. Tests are compiled in
only with `monkeyc --unit-test` (`-t`), and run inside the simulator with `monkeydo ... -t`.

### With Docker (no Garmin account)

```bash
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

This is exactly what CI runs: see section 3. To run the tests on one watch only:

```bash
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  -e TEST_DEVICES="fr965" -e BUILD_DEVICES="fr965" \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

### With the SDK installed

```bash
# once: a developer key (keep it out of git)
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt

# build with the tests, start the simulator, run them
monkeyc -f monkey.test.jungle -d fenix7 -o bin/test-fenix7.prg -y developer_key.der -t -w -l 2
connectiq                                  # starts the simulator ("simulator" on Linux)
monkeydo bin/test-fenix7.prg fenix7 -t     # all tests
monkeydo bin/test-fenix7.prg fenix7 -t fmtMoneyInDollars   # one test
```

The run ends with a table and a line like `PASSED (passed=75, failed=0, errors=0)`. `monkeydo` does not return a
useful exit code for test runs, so scripts must read that line.

## 2. Simulator

Install the SDK with Garmin's SDK Manager (it needs a free Garmin account to download the device files), then:

```bash
monkeyc -f monkey.jungle -d venu3 -o bin/crossly-shop-venu3.prg -y developer_key.der -w -l 2
connectiq
monkeydo bin/crossly-shop-venu3.prg venu3
```

Useful simulator menus (names can differ a little between SDK versions):

- **File → Edit Persistent Storage → Edit Application.Properties data**: paste a token into `token`. This is the
  simulator's version of the settings screen in the phone app, and it calls `onSettingsChanged` like the phone does.
- **Settings → Connection Type**: Bluetooth on or off. Off gives the "No phone connection" state.
- **Settings → Use Device HTTPS Requirements**: leave it on, so a plain http address fails as it does on a watch.
- **Simulation → Background Events → Temporal Event**: runs the background refresh now.
- **Settings → Glance view** (or start the app from the glance carousel): shows the glance.
- **File → View Memory**: peak memory.
- **File → Save Screenshot**: for the store listing.

The simulator sends web requests straight from your computer. It does **not** enforce a watch's real response size
limit (see `docs/DESIGN.md`).

### Demo build (no account needed)

`monkey.demo.jungle` compiles the contract's example answers in place of the network (`demo/`). The first load is
the "busy account" example. Each refresh by hand (swipe down or the Up button on Today, or the Refresh row) moves
on: a load that fails as if the phone were out of reach (the busy answer stays, marked "Not updated"), the "orders
only" example (a token with one permission), the "empty account" example, and round again. The examples' dates are
moved so that their "today" is the day the demo runs; nothing else is changed. Use it to look at the screens and to
take store screenshots. Never ship it.

```bash
monkeyc -f monkey.demo.jungle -d venu3 -o bin/crossly-shop-demo-venu3.prg -y developer_key.der -w -l 2
monkeydo bin/crossly-shop-demo-venu3.prg venu3
```

### Simulating responses

There is no way to stub `Communications.makeWebRequest` inside the simulator. Three options:

1. **Unit tests**: the response handler takes the response code and the parsed body as plain arguments
   (`Summary.outcome`, `ShopData.parse`), so tests feed them fixtures, including `401`, `403`, `404`, `429`,
   `-402` and `-104`.
2. **A local mock server**: set the `apiBase` property to `http://localhost:3001/api`, turn off **Use Device HTTPS
   Requirements**, and serve a file of `fixtures/` at `/api/v1/buyer/glance`. Good for error statuses and odd
   shapes. This is also the way to see the app load "for real" before the route is live.
3. **A real token** against production, once the route is live: read-only, so it is safe.

## 3. CI (GitHub Actions)

`.github/workflows/ci.yml` runs on every push and pull request, on GitHub's free runners for public repositories.
It uses the community image [`ghcr.io/matco/connectiq-tester`](https://github.com/matco/connectiq-tester)
(SDK 9.3.0, Garmin's device files and fonts, the simulator), pinned by digest, so no Garmin login and no secrets
are needed.

Job **Compile, unit tests, package** (`scripts/ci.sh`):

1. Regenerates the icons, jungle files, product list and Monkey C fixtures and fails if the committed ones are
   stale.
2. Generates a throwaway developer key (`openssl genrsa` 4096, PKCS#8 DER).
3. Checks every watch in `devices.json` against the SDK's device files: it must exist, give a watch app at least
   512 KB, have a 64 KB glance, and ask for the launcher icon size we ship.
4. Compiles the app with `monkeyc -w -l 2` for `fenix7` (round 260, 64 colors), `venu3` (round 454, AMOLED),
   `venusq2` (rectangle 320x360) and `fr255s` (round 218, the smallest screen and the least app memory).
   **Compiler errors fail the build, and so does every warning** not listed in `scripts/allowed-warnings.txt`
   (which is empty).
5. Compiles the demo variant.
6. Compiles the app with the tests (`-t`) and runs them in the headless simulator (Xvfb) on `fenix7`, `venu3` and
   `venusq2`. It fails unless the result line says `PASSED` and all 75 tests ran.
7. Builds the store package (`monkeyc -e -r`): one `.iq` holding a release build for each of the 73 watches.
8. Uploads the `.prg` files, the `.iq` and the logs as artifacts, and writes a summary with the device table.

Job **Run in the simulator, screenshots** (`scripts/screens.sh`): starts the demo build and the normal build
(no token) in the simulator on four watches, clicks from the glance into the app, through the sections and into
each list and one detail of each, then refreshes three times to walk the demo through a failed load, a token with
one permission and an empty account. It saves a screenshot after each of the 30 steps and fails if the app crashed.
Buttons are clicked on button watches; touch-only watches are driven by taps and swipes. The screenshots
are an artifact of every run: open them to review a layout change.

```bash
gh run list -R crossly-dev/crossly-shop-garmin
gh run view <id> -R crossly-dev/crossly-shop-garmin --log-failed
gh run download <id> -R crossly-dev/crossly-shop-garmin        # builds, logs, screenshots
```

`.github/workflows/release.yml` runs on a `v*` tag: it builds the `.iq` signed with the `GARMIN_DEVELOPER_KEY`
secret and attaches it to a GitHub release. Without the secret it prints a warning and builds nothing.

## 4. On a watch (sideload)

1. Download `crossly-shop-<model>.prg` from a CI run (or build it for your exact model with `-d <device id>`).
2. Connect the watch by USB. It mounts as a drive (on macOS use Android File Transfer or OpenMTP).
3. Copy the file to `GARMIN/APPS/` on the watch and unplug. The app appears in the app list.

**Settings do not work for a sideloaded app**: the phone apps only show settings for store installs. To give a
sideloaded build a token, set it in the simulator (section 2), then copy the simulator's settings file to the
watch: `%TEMP%\GARMIN\APPS\SETTINGS\<name>.SET` on Windows (`$TMPDIR/GARMIN/APPS/SETTINGS/` on macOS) into
`GARMIN/APPS/SETTINGS/` on the watch, with the same base name as the `.prg`. A store beta (next section) is easier.

A crash on a watch writes `GARMIN/APPS/LOGS/CIQ_LOG.YML`. The app prints nothing by design (so the token cannot
leak into a log), so add prints locally when you need them.

## 5. Beta in the Connect IQ Store

The closest thing to the real experience, visible only to the developer account that uploaded it.

1. In `manifest.xml`, replace the app `id` with a new UUID (a beta is a separate app; never reuse the production id).
2. Build the package: `monkeyc -f monkey.jungle -e -r -o bin/crossly-shop-beta.iq -y developer_key.der -w -l 2`.
3. Upload it at <https://apps.garmin.com/developer/upload> and tick **Beta App**.
4. Install it from the store on your own watch. Settings now work in the Connect IQ Store app and Garmin Connect.
5. Upload new builds as often as needed. For the public release, switch back to the production id.

## What to check by hand before a release

Nothing below has been done yet. All of it needs the route to be live. Use a buyer account with an order in
transit, a delivered order from yesterday, a seller's counter-offer waiting, an accepted offer not yet paid, a
watched item and a wishlist item whose prices were lowered, and two unread messages. Note first what the account
should show:

```bash
curl -s -H "Authorization: Bearer $TOKEN" "https://crossly.net/api/v1/buyer/glance?orders=5&limit=3"
```

- [ ] First run with no token shows Not connected, on a round and on a rectangular watch.
- [ ] Pasting the token in the phone app while the watch app is open switches to Today without a restart.
- [ ] Today, the sections and every list show what the curl output says, and what Crossly Shop on the phone shows.
- [ ] A token without `buyer:profile:read` shows `--` for unread messages and still shows the other three.
- [ ] A token with one permission only: the other three sections show `--`, and their lists name the permission.
- [ ] A token with none of the four: "This token isn't allowed to read that", with the missing permission if the
      watch is given the 403's body. (Whether Garmin Connect passes the body of an error to the app is not known.)
- [ ] Deleting the token on crossly.net returns the watch to Not connected at the next refresh, and a new token
      recovers.
- [ ] An order shows the right arrival day against the watch's date, and "Pay by" / "Answer by" in the watch's time
      zone and clock style.
- [ ] Bluetooth off: "No phone connection", with the last numbers still on Today and "Not updated since" above
      them. Phone in airplane mode: "Can't reach Crossly".
- [ ] Note the peak memory (simulator: File → View Memory) and whether any watch answers `-402` or `-403`.
- [ ] The glance shows the headline and the counts, and updates after a background refresh (wait 15 minutes, or
      trigger a temporal event in the simulator).
- [ ] A title with an accent, and one in another script: what the watch's font draws.
- [ ] A button watch (Forerunner 255) and a touch watch (Venu 3): every screen can be reached and left.
- [ ] Battery: a day with the background refresh on shows no unusual drain.
- [ ] The launcher icon looks right on a 64 color screen (fēnix 7) and on an AMOLED screen.
