# Changelog

All notable changes to Crossly Shop for Garmin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - not released yet

First version. Not published to the Connect IQ Store, not yet run on a real watch, and written before the api route
it reads (`GET /v1/buyer/glance`) went live.

### Added

- Today: the one line that matters most, then orders on the way, offers waiting on you, price drops and unread
  messages as counts.
- Orders: the next orders, most pressing first, with where each is and the day it should arrive. Order detail:
  status, arrival day, carrier, the carrier's latest line, shipped, delivered and the order number.
- Offers: offers waiting for your answer or for payment, with the price and the deadline. Offer detail: the listed
  price and how many items it covers.
- Price drops: saved items that got cheaper, with the price now and before, and where each is saved.
- Every amount in the currency of its own row. No amount when a row has no currency.
- Not connected: how to paste a Crossly Shop token, and a clear message when a token is rejected.
- A glance with the headline and the four counts, refreshed in the background as often as the api asks (15 minutes
  today).
- Settings in the Connect IQ phone app: Crossly Shop token, API address.
- A missing token permission shows `--` for that count. A response that is too large for the watch is asked again
  with fewer entries, down to the counts alone. A failed refresh keeps the last answer and says how old it is.
- Support for 73 watches with Connect IQ 5 or newer.
