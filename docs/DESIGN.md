# Design notes

Why the app is built the way it is. Written on 2026-12-30 against Connect IQ SDK 9.3.0 and the buyer glance
contract (the document the Crossly Shop watch apps are written against; its example answers are in
[`fixtures/`](../fixtures)). The memory numbers are the ones measured for
[Crossly for Garmin](https://github.com/crossly-dev/crossly-garmin/blob/main/docs/DESIGN.md), the seller's app.

## One request

```
GET <apiBase>/v1/buyer/glance?orders=<n>&limit=<m>
Authorization: Bearer <token>
Accept: application/json
```

The answer has everything the watch shows: a headline, the orders on the way, the offers waiting on the buyer, the
price drops and the unread messages count. Every screen is drawn from the one answer, so the screens cannot
disagree, and opening a list or a detail costs no request.

The route is not live on crossly.net yet (2026-12-30: it answers `404`). The app treats a `404` like any server
error: it keeps the token and says "Crossly couldn't load this right now". Nothing has to change when the route
goes live.

## Does the answer fit a watch?

Yes, with room to spare. That is the difference from the seller's app, whose order rows are about 3 KB each.

- A web request goes from the watch over Bluetooth to the Garmin Connect app on the phone, which makes the HTTPS
  call and sends the JSON back. The watch receives it already parsed into a dictionary. The whole response must fit
  in memory, twice for a moment.
- Garmin documents no fixed response limit, only the errors `-402 NETWORK_RESPONSE_TOO_LARGE` and
  `-403 NETWORK_RESPONSE_OUT_OF_MEMORY`. Developers report failures from about 17 to 25 KB on some watches. Garmin's
  FAQ quotes a Bluetooth transfer speed of 400 to 800 bytes per second.
- The contract gives the sizes: about 0.4 KB for an empty account, about 2 KB with `orders=3&limit=2`, about 3.3 KB
  with the defaults (`orders=5&limit=3`) on a busy account, about 6.5 KB at the maximum (`orders=10&limit=5`). Text
  is clipped on the server (titles 64 characters, the carrier's line 80), so those ceilings hold.

| Who asks | Parameters | Size | Why |
| --- | --- | --- | --- |
| The app | `orders=5&limit=3` | about 3.3 KB | Far under the smallest failure size reported, and 4 to 8 seconds at the slowest quoted Bluetooth speed |
| The app, after `-402` or `-403` | `orders=3&limit=2` | about 2 KB | The contract's own advice for a watch with 32 KB |
| The app, after a second one | `orders=0&limit=0` | about 0.5 KB | The headline and the counts alone still make Today, the sections and the glance |
| The background refresh | `orders=0&limit=0` | about 0.5 KB | It keeps only the headline and the four counts, for the glance |

The maximum (`orders=10&limit=5`) is not asked for: twice the bytes over Bluetooth for rows a wrist does not need.
When the api counts more than it listed, the list ends with "Showing 5 of 8. See the rest in Crossly Shop on your
phone."

What the watch keeps: the response is reduced at once to small objects (an order is 9 fields, an offer 8, a price
drop 7) and released. Between launches only the headline and the four counts are stored (`Application.Storage`,
under 200 bytes), with the hash code of the token they belong to.

### Supported watches

The same 73 watches as the seller's app: Connect IQ 5 or newer, a glance for apps, at least 512 KB for a watch app.
With an answer this small the 96 to 128 KB watches (Instinct 2, Forerunner 55, fēnix 6) could hold the data, but
the compiled app with its menus is the larger part, the older ones have no glance for apps, and nothing has been
measured on them. They are left out until someone can measure.

## Reading the answer

The contract is additive: fields and enumeration values may be added, nothing is removed. The app reads leniently,
and every rule below is a unit test.

| The answer carries | The watch |
| --- | --- |
| a field it does not know | ignores it |
| a `stage` it does not know | draws it as "On its way" |
| an offer `kind` it does not know | leaves that entry out; the counts stay |
| a `headline.kind` it does not know | shows the headline's `text` (it shows `text` for every kind: the app is English only) |
| a price drop `source` it does not know | treats it as a watched item |
| a section that is `null` or of the wrong type | shows `--` for its count, and its list says the token may not read it |
| an entry with no `id` / `slug` | drops that entry, keeps the rest |
| NaN, infinity, a negative count | reads it as missing; a count beyond 99,999 is held there |
| an amount with no `currency`, or a code that is not three letters A to Z | shows no amount: nothing assumes dollars |
| an object with none of the glance's fields | fails the read ("Crossly sent something this watch could not read"), not an empty account |

Money is integer minor units next to the row's own `currency`. `USD` is written `$52.00`; any other code goes in
front (`EUR 52.00`). The minor digits come from the currency: none for JPY, KRW and the other zero-decimal
currencies, three for KWD, BHD and the like, two otherwise. Amounts are never rounded and never added up.

## Errors

| Answer | The watch |
| --- | --- |
| `401` | Signed out. The app cannot erase a setting on the phone, so it stores the hash code of the rejected token, drops everything loaded with it and shows Not connected until another token is pasted |
| `403` | Keeps the token. "This token isn't allowed to read that", with the permission the api named (`error.required`) when the watch was given the body |
| `429` | Keeps the last answer. Waits `retryAfter` seconds from the body (a minute when absent) before asking again: Connect IQ does not show an app the `Retry-After` header. `error` is a string on that body, so nothing reads `error.code` before the status |
| `404`, `5xx`, anything else | Keeps the last answer and says how old it is ("Not updated since 2:05 PM") |
| `-402`, `-403` | Asks again for less (the table above) |
| No phone, no network | Keeps the last answer; says which of the two it is |

## Things a small Garmin makes awkward

- **The ellipsis.** The api ends a clipped text with one U+2026 character. Garmin's fonts differ per watch and not
  all have that glyph, so the app writes three full stops instead (`Txt.plain`).
- **Other scripts.** A title in a script the watch's font lacks is drawn with missing glyphs. The app cannot detect
  that, and the api has no transliterated title. No title outside ASCII has been tried, in the simulator or on a
  watch.
- **Dates.** Connect IQ has no locale-aware date formatter worth the memory, so days are worded in English:
  "today", "tomorrow", "yesterday", else "Jan 2". An arrival day is a calendar day with no zone and is compared
  with the watch's own date. Instants are shown in the watch's zone and clock style (12 or 24 hour).
- **Text width in lists.** The lists are system menus. A row's first line holds about 20 characters and scrolls
  only while focused on a button watch; on a touch watch nothing scrolls and a long line is cut at both ends. The
  second line holds about 22 characters on the smallest round watch and never scrolls. So rows are short, and
  shorter than the wording of the phone and Wear OS apps: "On its way, tomorrow" (no "arrives"),
  "$52.00, Pay by Dec 31" (the time only when the deadline is today), "Showing 3 of 4" / "More on your phone",
  "No orders" / "on the way", "Can't read this" / the permission's name, and an offer's status is "To answer" or
  "Accepted, to pay". Titles (up to 64 characters) are cut
  by the menu. The full facts are always one tap further, where each value is a row's first line.
- **The glance** has two lines of about 14 characters. The headline is split at its colon: what happened on the
  first line ("Out for delivery"), the item on the second, cut with "...". The four counts show on the second line
  only when the headline names no item ("Nothing new", "2 unread messages"), and then as many as fit, orders
  first.
- **A stale answer on Today.** "Not updated since Dec 30, 2:05 PM" is wider than a round screen is near its top,
  so it is two lines: "Not updated" and "since 2:05 PM".
- **The headline on Today** is up to 80 characters. It is wrapped in the middle band of the screen and steps down
  through four font sizes; on the smallest round screen the longest headlines end in the system's own truncation.
- **No time zone name.** Not needed here: the answer has no "today" sum.

## Token in settings

The app reads a Personal Access Token from its settings (`Application.Properties`, edited in the Connect IQ Store
app or Garmin Connect, with `onSettingsChanged` telling the running app). It is the same mechanism as the seller's
app, with the buyer's four read permissions: `buyer:orders:read`, `buyer:offers:read`, `buyer:wishlist:read`,
`buyer:profile:read`. `Prefs.token()` is the only place the token is read, so a move to an OAuth sign-in later is a
contained change.

There is no currency setting (the seller's app has one): every amount arrives with its currency.

## App type, glance and background

- **Watch app with a glance**, as the seller's app: one build, no separate widget.
- **The glance reads a stored summary** and makes no request. Its first line is the headline (the app's name when
  there is nothing new), its second the counts.
- **Background refresh.** A temporal event loads `orders=0&limit=0` and returns the summary with
  `Background.exit` (under 200 bytes; about 8 KB are allowed). It waits `refreshAfterSeconds` from the last answer
  (900 today), never less than the system's 5 minutes, and is registered only while a token is set and has not been
  rejected.
- The app itself reloads when Today is shown and the answer is older than two minutes: the api reuses one answer per
  person for 120 seconds, so asking sooner brings nothing new.
