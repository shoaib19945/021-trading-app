# Ticker: mock trading app (Flutter)

A small broker-style app with a watchlist, live market prices, a buy/sell ticket and holdings. All prices come from an in-app mock exchange feed; there is no backend.

## Run

```bash
flutter pub get
flutter run
```

Tested on Flutter 3.44 (stable), Dart 3.12. Android and iOS.

```bash
flutter test      # unit + widget tests
flutter analyze
```

## Features

| Tab | What it does |
|---|---|
| **Watchlist** | Multiple lists (create / rename / delete via ⋮ or long-press on a tab). "Search & add" opens the picker. Hold and drag to reorder, swipe left to remove (with undo). Tap a row to open the order ticket. |
| **Market** | All 10 stocks in a dense table. LTP, change, change %, green/red flash on each tick. Header shows measured ticks/sec. |
| **Orders** | Executed order history. |
| **Holdings** | Qty, avg, LTP, current value, P&L (₹ and %), live. Summary on top. Sort by P&L (default), symbol, or current value. |
| **Account** | Margin balance, **tick-rate control (0.5 to 20 ticks/s per stock)**, pause feed, reset account. |

Starting margin is ₹10,00,000.

## Architecture

```
lib/
  core/        money (Decimal helpers), formatting (Indian grouping), theme
  data/
    feed/      MarketFeed: the mock exchange
    models/    Quote, Watchlist, Holding, Order
    order_rules.dart          quantity parsing + funds/holding checks (pure)
    portfolio_repository.dart wallet, holdings, orders (Riverpod Notifier, persisted)
    watchlist_repository.dart watchlists (Riverpod Notifier, persisted)
    providers.dart            SharedPreferences + feed providers
  features/    one folder per screen (watchlist, market, ticket, holdings, orders, account)
```

- **State:** Riverpod for app state (watchlists, portfolio, current tab). Price ticks deliberately do **not** go through Riverpod (see below).
- **Persistence:** `shared_preferences` with versioned JSON keys. Corrupt or unknown data falls back to defaults instead of crashing.

### Mock feed and realtime behaviour

- `MarketFeed` holds one `ValueNotifier<Quote>` **per symbol**. A row subscribes only to its own symbol, so a tick on TCS rebuilds only the TCS cells. Nothing else rebuilds.
- Prices follow a random walk on a ₹0.05 tick size, scaled to price, with a ±10% circuit around the previous close.
- Ticks are spread **round-robin on one timer** (`1 / (rate × 10)` seconds apart) instead of 10 bursts, so frame load stays even. Above 1000 ticks/s, several symbols tick per callback.
- Rows are wrapped in `RepaintBoundary`; on the Market tab, `FlashOnTick` smoothly fades the LTP text color (green up / red down) alongside a directional arrow without rebuilding the text widget on animation frames. No `setState` on the screen.
- It is the single source of truth: screens read `feed.quoteOf()` when they mount, so returning to a tab always shows current prices. Only the visible tab is mounted, so hidden screens cost nothing during ticks.
- The feed pauses when the app is backgrounded and resumes when it comes back.
- Watchlist rows are keyed by `watchlistId/symbol`, so a reordered row keeps its own subscription. The same stock in two lists reads the same notifier, so both show identical prices.

### Money

- Every price, value and balance is a `Decimal` (`decimal` package), stored as a string. Doubles are never used for money.
- A holding stores **total invested** rather than average price. Average = invested / qty, rounded only for display, so repeated buys don't accumulate rounding error.
- A partial sell releases cost basis in proportion, which keeps the average unchanged.
- Order value = qty × LTP **read at the instant of submit**, inside `placeOrder`. Validation runs again at that price, so a price move between typing and tapping can't overdraw the account.

### Holdings

- Rows update their numbers on each tick of their own symbol.
- The summary listens to the merged notifiers of held symbols and computes from the same quote values in the same frame, so **summary = Σ rows** always holds.
- Sort order is re-evaluated every 500 ms and the list only rebuilds if the order actually changed. This gives correct live re-sorting (a row crossing from loss to gain moves) without rebuilding the list 50 times a second.

### Validation (order ticket)

The quantity field doesn't filter keystrokes, so pasted or typed bad input gets a clear message:

| Input | Message |
|---|---|
| empty | Enter a quantity |
| negative | Quantity cannot be negative |
| fractional | Quantity must be a whole number |
| zero | Quantity must be at least 1 |
| over 1,00,000 | Max 1,00,000 shares per order |
| Buy above available funds | Insufficient funds. Need ₹X more (updates live with LTP) |
| Sell above held quantity | You can sell at most N shares |

## Trade-offs / not done

- Prices reset to the base price on restart (there's no persisted market). Wallet, holdings, orders and watchlists all persist.
- Market orders only: no limit orders, brokerage or taxes.
- `shared_preferences` is fine at this data size; a larger order history would move to sqlite or Hive.
