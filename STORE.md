# Connect IQ Store: listing and submission

Nothing here has been submitted. No Garmin developer account was created for this repo. This file is what the
account owner needs to publish the app.

Crossly Shop for Garmin is its **own store entry**, apart from Crossly for Garmin (the seller's app): its own app
id (`74884166-f064-4e62-a9b8-048297d23dd4` in `manifest.xml`), its own title and its own listing. Both can be
uploaded by the same developer account and signed with the same developer key.

Sources: Garmin's [submit an app](https://developer.garmin.com/connect-iq/submit-an-app/),
[publishing](https://developer.garmin.com/connect-iq/core-topics/publishing-to-the-store/),
[beta apps](https://developer.garmin.com/connect-iq/core-topics/beta-apps/),
[app review guidelines](https://developer.garmin.com/connect-iq/app-review-guidelines/) and
[brand guidelines](https://developer.garmin.com/brand-guidelines/connect-iq/). Limits that Garmin does not publish
are marked "check in the form".

## Before anything else: the route must be live

The app reads one api route, `GET https://crossly.net/api/v1/buyer/glance`. On 2026-12-30 it was not deployed
(crossly.net answers `404`), so a reviewer with a perfect token would see "Crossly couldn't load this right now".
Do not submit before the route is live and the hand checklist in [TESTING.md](TESTING.md) has been run against it.

## What the account owner must do

1. **Create the developer account** (or use the one made for Crossly for Garmin). Sign in at
   <https://apps.garmin.com/developer> with a Garmin account that belongs to Crossly (not a personal one: the app
   is tied to it), and accept the developer agreement. The account is free. The app is free and takes no payments,
   so the EU trader verification for paid apps should not apply, but the form asks: answer it as a business.
2. **Create the developer key, once, and keep it forever** (or reuse the seller app's key). The store ties the app
   to the key that signed its first upload. Every update must be signed with the same key. Losing it means
   publishing a new app.

   ```bash
   openssl genrsa -out developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
   ```

   Store both files in the company password manager. Then add the key to this repo as the Actions secret
   `GARMIN_DEVELOPER_KEY` (**Settings → Secrets and variables → Actions**), base64 encoded:

   ```bash
   base64 -w0 developer_key.der        # macOS: base64 -i developer_key.der
   ```

3. **Test on a real watch first.** Run the checklist at the end of [TESTING.md](TESTING.md), ideally as a store
   beta (TESTING.md section 5), on at least one button watch and one touch watch.
4. **Build the package.** Push a tag that matches the version in `manifest.xml`:

   ```bash
   git tag v1.0.0 && git push origin v1.0.0
   ```

   The Release workflow builds `crossly-shop-garmin-1.0.0.iq`, signed with the secret, and attaches it to a GitHub
   release. (The `.iq` from a normal CI run is signed with a throwaway key: do not upload that one.)
5. **Upload** the `.iq` at <https://apps.garmin.com/developer/upload>, fill in the listing below and submit.
6. **Review.** Garmin says reviews are usually done within 72 hours. A rejection arrives by email with the reason.
7. **Updates.** Raise `version` in `manifest.xml`, add a CHANGELOG entry, tag, upload the new `.iq` under the same
   app. Keep the app `id` in `manifest.xml` unchanged forever.

## Submission checklist: every asset

| Asset | Size and format | Status |
| --- | --- | --- |
| App package | `.iq`, built by the Release workflow, signed with the developer key | Workflow ready, key missing |
| Store icon | 500 x 500 px PNG, sRGB (forum reports a 300 KB limit) | Ready: [`store/icon-500.png`](store/icon-500.png), the Crossly Shop mark |
| Hero / cover image | 1440 x 720 px (brand guidelines) | In the listings repository, made from two simulator screenshots |
| Screenshots | At least one, taken in the simulator at the watch's native size, PNG (forum reports a 150 KB limit each; count limit: check in the form) | In the listings repository: real simulator output of the demo build, from CI |
| Launcher icon | In the package, drawn at each watch's size (38 to 70 px) | Ready: `resources-icons/` |
| App title | Short text (limit: check in the form) | Below |
| Description | Long text (limit: check in the form) | Below |
| What's new | Per version | Below |
| Category | Pick in the form | Suggested below |
| Languages | English | In the manifest |
| Supported devices | Read from the package | 73 watches |
| Permissions | Read from the package: Communications, Background | Explained below |
| Price | Free, no payments | |
| Privacy policy URL | Required when personal data is processed | `https://crossly.net/privacy` (check that the policy covers the watch app) |
| Support contact | Email or URL | `support@crossly.net` |
| Source code URL (optional) | | `https://github.com/crossly-dev/crossly-shop-garmin` |

The listing's images live in <https://github.com/crossly-dev/crossly-store-listings> under `garmin-connect-iq/`
(`SHOP-LISTING.md` and `assets/shop-*`).

### Screenshots

Use the demo build, so no customer data appears:

```bash
monkeyc -f monkey.demo.jungle -d venu3 -o bin/crossly-shop-demo-venu3.prg -y developer_key.der
connectiq && monkeydo bin/crossly-shop-demo-venu3.prg venu3
# in the simulator: File → Save Screenshot, on Today, Orders, an order, Offers and Price drops
```

Every CI run also uploads raw simulator screenshots as an artifact (`screens-<commit>`): the listing's screenshots
are cut from those.

## Listing copy

**Title**

```
Crossly Shop
```

**Short description / tagline**

```
Your Crossly Shop orders, offers and price drops at a glance.
```

**Description**

```
Crossly Shop for Garmin keeps your shopping on your wrist.

Crossly Shop is where you buy secondhand fashion, sneakers, collectibles and more from independent resellers. This app is its read-only watch companion: it shows what is coming and what is waiting on you.

WHAT YOU SEE
- Today: the one thing that matters most right now, such as "Out for delivery" or "Offer accepted".
- Orders on the way: where each parcel is, the day it should arrive, the carrier and the carrier's latest update.
- Offers waiting on you: a seller's offer to answer, or an accepted offer to pay, with the price and the deadline.
- Price drops: items you saved that got cheaper, with the old and the new price.
- Unread messages, as a count.
- A glance with the headline and the counts, so you do not even have to open the app.

HOW TO CONNECT
1. On crossly.net, open Settings, then API & developers, then Personal Access Tokens.
2. Create a token with the four read permissions: Your orders, Your offers, Your wishlists and Your profile.
3. Open this app's settings in the Connect IQ Store app or Garmin Connect and paste the token.
4. Open Crossly Shop on your watch.

GOOD TO KNOW
- You need a free Crossly account (crossly.net).
- The app needs your phone: it loads data through the Garmin Connect app over Bluetooth.
- It is read-only. It cannot buy, pay, answer an offer or change anything. To act, open Crossly Shop on your phone.
- It shows no address, no name and no tracking number.
- Your token stays in the app settings and is sent only to crossly.net.
- Every price is shown in its own currency.

Questions: support@crossly.net
```

**What's new (1.0.0)**

```
First release: Today, orders on the way, offers waiting on you, price drops, unread messages and a glance.
```

**Category**: the closest shopping or lifestyle category the form offers, else productivity (the app is not a
fitness app).

**Keywords / tags** (if the form has them): shopping, orders, delivery, parcel tracking, offers, price drops,
secondhand, resale, wishlist.

## What reviewers and users will see

- **Permissions.** The store shows what the app asks for. "Communications" lets it send web requests through the
  phone. "Background" lets it refresh the glance about every 15 minutes. It uses nothing else: no sensors, no
  position, no user profile, no fitness data.
- **Requires a phone connection.** Everything comes from the Crossly api through Garmin Connect on the paired
  phone. Without the phone nearby the app shows the last headline and counts and says since when. The description
  says so, as the review guidelines ask for dependencies to be disclosed.
- **Requires an account.** The app is useless without a Crossly account and a token. The description says so. Give
  the reviewer a way to test: put a **demo token** for a demo buyer account in the review notes, or the app will
  only ever show Not connected to them. The token holds the four read permissions only, is created by the owner at
  submission time and deleted after approval. It is never written in a repository.
- **Payment.** Mark the app as free with no in-app payment. Nothing can be bought through the watch.
- **Trademarks.** The contract's example names products by brand, the way a listing title would. The demo build
  (the one the screenshots are taken from) shows the same example with plain item titles instead: the map is
  `fixtures/demo-titles.json`, applied by `scripts/generate.mjs` to the demo data only. Store images must come
  from a CI run at or after that change.

## Before the first submission

- [ ] `GET /v1/buyer/glance` is live on crossly.net
- [ ] Developer account created under a Crossly-owned Garmin login (or the seller app's account reused)
- [ ] Developer key generated, backed up, added as `GARMIN_DEVELOPER_KEY`
- [ ] TESTING.md hand checklist done on a real watch (or a store beta)
- [ ] README status note updated, CHANGELOG date set
- [ ] Privacy policy covers the watch app
- [ ] Demo token for the reviewer ready
- [ ] Tag pushed, `.iq` downloaded from the GitHub release, uploaded, listing filled in, submitted
