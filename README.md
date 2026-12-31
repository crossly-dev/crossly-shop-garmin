<p align="center">
  <a href="https://crossly.net/shop"><img src="brand/icon-1024.png" alt="Crossly Shop" height="64"></a>
</p>
<h1 align="center">Crossly Shop for Garmin</h1>
<p align="center">Connect IQ watch app for Crossly Shop: orders on the way, offers waiting on you, price drops and unread messages on your Garmin watch, for shoppers.</p>
<p align="center">
  <a href="https://crossly.net"><img src="https://raw.githubusercontent.com/crossly-dev/.github/main/badges/official-integration.svg" alt="Official Crossly integration" height="28"></a><br>
  <a href="https://github.com/crossly-dev/crossly-shop-garmin/actions/workflows/ci.yml"><img src="https://github.com/crossly-dev/crossly-shop-garmin/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/crossly-dev/crossly-shop-garmin/releases"><img src="https://img.shields.io/github/v/release/crossly-dev/crossly-shop-garmin" alt="Release"></a>
  <a href="https://developer.garmin.com/connect-iq/"><img src="https://img.shields.io/badge/Connect%20IQ-SDK%209.3-007cc3" alt="Connect IQ SDK"></a>
  <a href="https://github.com/crossly-dev/crossly-shop-garmin/blob/main/LICENSE"><img src="https://img.shields.io/github/license/crossly-dev/crossly-shop-garmin" alt="License"></a>
</p>
<p align="center">
  <a href="https://crossly.net/shop">Crossly Shop</a> ·
  <a href="https://crossly.net/shop/docs">Buyer API docs</a> ·
  <a href="https://github.com/crossly-dev/crossly-garmin">The seller's watch app</a> ·
  <a href="https://github.com/crossly-dev">All Crossly repos</a>
</p>

> **Status: not in the Connect IQ Store yet, and not usable yet.** The app compiles for every supported watch and
> its unit tests pass in the Connect IQ simulator on every push, but it has not run on a real watch, and the one api
> route it reads (`GET /v1/buyer/glance`) is not live on crossly.net yet: until it is, a connected watch shows
> "Crossly couldn't load this right now". Nothing in the app has to change when the route goes live. See
> [TESTING.md](TESTING.md) for what is and is not covered, and [STORE.md](STORE.md) for what is left before a store
> release.

This is the buyer's app. Sellers want [Crossly for Garmin](https://github.com/crossly-dev/crossly-garmin). The two
are separate apps with separate tokens, and both can be on one watch.

## What it shows

A small read-only companion to Crossly Shop on your phone. It cannot buy, pay, answer an offer or mark anything
read, and it shows less than the phone, never more: no address, no name, no tracking number.

| Screen | What it shows |
| --- | --- |
| Glance | The one line that matters most, on two short lines ("Out for delivery" / the item), in the watch's glance list, without opening the app. When that line names no item, the second line is the counts, as many as fit |
| Today | The same line, then orders on the way, offers waiting on you, price drops and unread messages as counts |
| Sections | The four counts with their full names. Pick one to open its list |
| Orders | The next orders, most pressing first: the item, where it is and the day it should arrive |
| Order | Status, arrival day, carrier, the carrier's latest line, when it shipped or was delivered, the order number |
| Offers | Offers where the next move is yours: the item, the price, and the time to pay or answer by |
| Offer | Price, whether it waits for your answer or for payment, the deadline, the listed price, how many items |
| Price drops | Saved items that got cheaper: the price now and the price when you saved it |
| Price drop | Now, was, and the watchlist or wishlist it is saved in |
| Not connected | How to connect the watch |

Everything comes from **one request**, so the screens cannot disagree with each other:

```
GET https://crossly.net/api/v1/buyer/glance?orders=5&limit=3      Authorization: Bearer <your token>
```

Every amount is shown in the currency its own row carries: `$52.00` for US dollars, the code in front for anything
else (`EUR 52.00`, `JPY 5,200`). A row without a currency shows no amount; nothing assumes dollars and nothing is
added up across rows.

Controls:

- **Today**: Select, a tap or a swipe up opens the sections. A swipe down (or the Up button) refreshes. So does Menu.
- **Sections**: pick Orders, Offers or Price drops to open its list. The last row is **Refresh**.
- **A list**: pick an entry to see its details.
- **Back** goes back one screen.

A list row on a watch holds about twenty characters, so rows are short: "On its way, tomorrow",
"$52.00, Pay by Dec 31". The entry's own screen has every fact in full.

The glance is refreshed in the background about every 15 minutes (the api says how long to wait) while the watch is
connected to your phone, and every time you open the app.

## Supported watches

73 watches: every Garmin watch that runs Connect IQ 5 or newer, has glances for apps and gives an app at least
512 KB of memory. The same list as Crossly for Garmin.

| Family | Models |
| --- | --- |
| fēnix, epix, Enduro | fēnix 7 and 7 Pro (all sizes), fēnix 8 and 8 Pro, fēnix 9 and 9 Pro, fēnix E, epix (Gen 2) and epix Pro, Enduro 3, Enduro 4 |
| Forerunner | 70, 165, 170, 255, 265, 570, 955, 965, 970 (with their S and Music versions) |
| Venu, vívoactive | Venu 2, 2S, 2 Plus, Venu 3, 3S, Venu 4, Venu Sq 2, Venu X1, vívoactive 5, vívoactive 6 |
| Instinct | Instinct 3 AMOLED, Instinct Crossover AMOLED |
| MARQ, D2, Descent, Approach | MARQ (Gen 2), MARQ 3, D2 Air X10, D2 Mach 1, D2 Mach 2, Descent G2, Descent Mk3, Approach S50, S70, S72 |

The exact list is [`devices.json`](devices.json), and CI checks it against Garmin's device files on every push.
Whether older and smaller watches could be added (the answer this app reads is only about 3 KB) is discussed in
[`docs/DESIGN.md`](docs/DESIGN.md).

## Connect your watch

You need a Crossly account, the watch paired with the Garmin Connect app on your phone, and the Connect IQ Store
app on the same phone.

1. On the web, open **crossly.net → Settings → API & developers → Personal Access Tokens** and create a token.
   [This link](https://crossly.net/settings/api/tokens/new?name=Crossly%20Shop%20watch&scopes=buyer:orders:read,buyer:offers:read,buyer:wishlist:read,buyer:profile:read)
   opens the form with the name and the four permissions already ticked.
2. Give it these four read permissions and nothing else:

   | Permission | Shown on the form as | Used for |
   | --- | --- | --- |
   | `buyer:orders:read` | Your orders — read | orders on the way |
   | `buyer:offers:read` | Your offers — read | offers waiting on you |
   | `buyer:wishlist:read` | Your wishlists — read | price drops |
   | `buyer:profile:read` | Your profile — read | the unread messages count |

3. Copy the token. It starts with `crossly_pat_` and is shown only once.
4. On your phone, open the **Connect IQ Store** app, go to **My Device → My Apps → Crossly Shop → Settings**.
   (In Garmin Connect the same screen is under your device → **Activities & Apps** → **Crossly Shop** →
   **Settings**. Garmin moves these menus now and then: look for the app's settings under your device's installed
   apps.)
5. Paste the token into **Crossly Shop token** and save.
6. Open Crossly Shop on the watch. Today loads in a few seconds.

One more setting, **API address**: leave it as it is. It exists for testing against another environment.

To disconnect, clear the token field, or delete the token on crossly.net. The watch goes back to Not connected at
the next refresh.

A token with fewer permissions still works: the count it cannot read shows `--`, and its list says which permission
is missing. A token with none of the four is refused by the api ("This token isn't allowed to read that").

## Privacy

- The token is stored by Garmin's app settings: on your watch, and in the Garmin app on your phone where you typed
  it. This app does not copy it anywhere else and never writes it to a log.
- The token is sent only to `https://crossly.net/api` (or to the API address you set yourself), over HTTPS, as an
  `Authorization: Bearer` header. Requests travel through the Garmin Connect app on your phone, which is how every
  Connect IQ app reaches the internet.
- The watch keeps the headline and the four counts on the watch so the glance can show them. It keeps the lists
  (orders, offers, price drops) only in memory while the app is open. Nothing is sent to Crossly except the one
  read request above, and nothing is sent to anyone else.
- The api sends a watch no address, no recipient name, no phone number, no payment detail and no tracking number,
  so none of them can be on the watch.
- The app is read-only. Use a token with only the four read permissions, so that it could not change anything even
  if it leaked.

## Troubleshooting

| You see | What to do |
| --- | --- |
| **Not connected**, with paste instructions | No token is set. Follow "Connect your watch" above. |
| **Not connected**, "Crossly did not accept this token" | The token was deleted, expired or mistyped. Create a new one and paste it again. |
| **No phone connection** | The watch cannot reach the Garmin Connect app. Open Garmin Connect on your phone, check Bluetooth, keep the phone nearby. |
| **Can't reach Crossly** | The phone has no internet connection, or the request timed out. Try again. |
| **Crossly couldn't load this right now** | Crossly answered with an error. Until the watch route is live on crossly.net this is what every connected watch shows. |
| A count shows `--` | The token lacks that permission: `buyer:orders:read` for orders, `buyer:offers:read` for offers, `buyer:wishlist:read` for price drops, `buyer:profile:read` for unread messages. |
| **This token isn't allowed to read that** | The token has none of the four permissions, or not the one for that list. Create a token with all four. |
| **Not updated**, since 2:05 PM | The last refresh failed. The numbers on screen are from that time. In the sections, pick the **Not updated** row to read why. Pick **Refresh**, or swipe down on Today, to try again. |
| **Too many requests** | Wait a minute. The watch waits as long as Crossly asked before it tries again. |
| **That is too much data for this watch** | Even the counts alone did not fit. Please open an issue with your watch model. |
| **The API address in the settings must start with https** | Reset the API address setting to `https://crossly.net/api`. |
| An amount is missing next to an offer or a price drop | The api sent that row without a currency. The watch never guesses one. |
| The glance shows an old line | The background refresh runs about every 15 minutes, and only while the phone is connected. Open the app to refresh now. |
| The app is missing from the glance list | Add it: on the watch, scroll to the end of the glance list and choose to add a glance. |

## Build it yourself

You do not need a Garmin account to build or test: CI uses the community image
[`matco/connectiq-tester`](https://github.com/matco/connectiq-tester), which holds the SDK, Garmin's device files
and the simulator.

```bash
# everything CI does: compile, unit tests in the simulator, store package (needs Docker)
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

The builds land in `bin/`. [TESTING.md](TESTING.md) has every way to test, with exact commands, and
[STORE.md](STORE.md) has the store listing and the submission checklist.

### Layout

```
manifest.xml               app id, type (watch-app), permissions, supported watches
monkey.jungle              the build as it ships         (generated)
monkey.test.jungle         the build plus tests/         (generated)
monkey.demo.jungle         demo data, for screenshots    (generated)
devices.json               the supported watches and their launcher icon sizes
fixtures/*.json            the example answers of the api's contract, verbatim
fixtures/demo-titles.json  plain item titles the demo build (screenshots) shows instead of brand names
source/
  ShopApp.mc               entry point: app, glance and background refresh
  Api.mc                   the GET client and the meaning of every response code
  Summary.mc               the headline and the four counts, and what one response means
  ShopData.mc              orders, offers and price drops as small objects; the request plan and the loader
  Model.mc                 the state behind the screens
  MainView.mc              Today, Not connected, loading and error states
  Screens.mc               the sections, the three lists and their details
  GlanceView.mc            the glance
  RefreshService.mc        the background refresh
  Prefs.mc  Cache.mc       app settings, and what is kept between launches
  Json.mc  Txt.mc  Fmt.mc  IsoTime.mc   pure helpers: parsing, text, money, days and times
  Ui.mc                    drawing helpers and the wording of stages, days, deadlines and failures
demo/                      the contract's busy example as data for the demo build (DemoFixture.mc is generated)
tests/                     Toybox.Test unit tests (Fixtures.mc is generated from fixtures/*.json)
resources/                 strings (English), settings, properties, the fallback launcher icon
resources-icons/           the launcher icon at each size the watches ask for (generated)
brand/icon-1024.png        the Crossly Shop mark the icons are made from
scripts/generate.mjs       makes the icons, the jungle files, the manifest's product list and the Monkey C fixtures
scripts/ci.sh              the build and test script CI runs
scripts/screens.sh         runs the app in the simulator and saves a screenshot of every screen
scripts/check_devices.py   checks devices.json against the SDK's device files
```

The screens are drawn in code from the screen size and the watch's own fonts, and the lists are system menus, so
there are no per-device layout files: one set of screens fits round and rectangular watches from 218 to 480 pixels.

After changing `devices.json`, the brand icon or a fixture, run `node scripts/generate.mjs` (Node 18 or newer, no
packages to install) and commit the result. CI fails when the committed files are stale.

## License

[MIT](LICENSE). Garmin and Connect IQ are trademarks of Garmin Ltd. or its subsidiaries.
