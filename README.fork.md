# Claude Usage Bar — fork with two-account support

A personal fork of [Blimp-Labs/claude-usage-bar](https://github.com/Blimp-Labs/claude-usage-bar).
Branch `feat/multi-account`, based on commit `c50f2cb`.

Upstream shows the limits of **one** Claude account. This fork shows **two at once** —
gmail and icloud — as two independent menu bar items.

![Ring indicator and legend popover](macos/Resources/demo.png)

The original `README.md` is untouched so changes are easy to send upstream as separate PRs
(only its screenshot `macos/Resources/demo.png` was replaced — the old one showed the bars UI).

---

## Installation

Command Line Tools are enough; full Xcode is **not required**.

```sh
make app       # build the .app
make install   # build and copy into /Applications
```

The first build fetches Sparkle (~2 minutes); after that it rebuilds in a couple of seconds.

Upstream's `build.sh` required `actool`, which ships only with full Xcode. The fork adds a
fallback: when `actool` is missing, the prebuilt `macos/Resources/AppIcon.icns` is used instead,
so Xcode never needs to be installed.

### Updating

There are no auto-updates on purpose: Sparkle only activates when `SU_FEED_URL` is set, and
local builds don't set it — otherwise the fork would get overwritten by the upstream binary.
Update by hand:

```sh
git pull && make install
```

---

## Connecting the second account

Claude's authorization page grants access to whichever account **your default browser is already
signed in to**. So pressing "Sign In…" for the second account will almost certainly connect the
first one again.

The right order:

1. Open **Settings** from either popover — it has "Account 1" and "Account 2" sections.
2. For the account you need, press **Copy Sign-In Link**.
3. Open a **private browser window** (or another profile), paste the link, sign in.
4. Paste the code from the browser into the popover of the matching icon.

One-time only: a refresh token takes over from there.

---

## What lives where

```
~/.config/claude-usage-bar/
├── accounts/1/credentials.json   # first account's tokens (0600)
├── accounts/1/history.json       # 30 days of usage history
├── accounts/2/credentials.json
└── accounts/2/history.json
```

`1` and `2` are stable slots — they don't change when you re-sign-in with a different address.

If a single-account version was installed before, its `credentials.json`, `token` and
`history.json` from the root of `~/.config/claude-usage-bar/` **move into `accounts/1/`
automatically** on first launch. The migration is idempotent, never overwrites an existing file,
and no re-login is needed.

---

## Differences from upstream

**Two accounts at once.** Two `MenuBarExtra` scenes, each with its own `UsageService` and its own
token directory. This turned out cheap because upstream's `UsageService` already accepts a
`StoredCredentialsStore` via `init`.

**Profile endpoint fixed.** Upstream's `/api/oauth/userinfo` returns **404** — the endpoint is
gone. The live one is `/api/oauth/profile`, with the email in `account.email`. Upstream doesn't
notice because it reads the email not from the API but from `~/.claude.json` — Claude Code's
config; with two accounts that would give both the same address. The fallback is disabled and
the email is always resolved from the server. This also appears to be the cause of upstream's
open bug [#38](https://github.com/Blimp-Labs/claude-usage-bar/issues/38).

**Per-account history.** Upstream hardcoded the `history.json` path in a static variable, so the
chart would have mixed both accounts' data. The path is now injected.

**Per-account notifications.** Thresholds are shared between the accounts, but the
"threshold already crossed" state and the banner identifier (`usage-<id>-<window>`) are now
per-account — otherwise the second notification would replace the first. The account's email
was added to the banner title.

**Email in the popover.** The account email is shown under the "Claude Usage" header — otherwise
two identical icons can't be told apart.

**Ring icon.** Instead of the `5h`/`7d` bars — three concentric rings, Apple Watch Activity
style: outside in, Fable (the weekly per-model limit), 7-day, 5-hour. Only the spent share is
drawn, with no background track. The item is 18pt wide versus upstream's 67; both accounts
together take 36pt instead of 134.

**Legend popover.** A colored, magnified copy of the rings (Fable orange, 7-day blue, 5-hour
green), each limit with its percentage and a live time-to-reset. Removed: progress bars, the
per-model section, the history chart, Refresh and Check for Updates — Sign in, Settings and Quit
remain (history keeps recording; Sparkle still checks for updates on its own).

**Shared polling interval.** Changed with a single picker in Settings, applied to both accounts
at once.

---

## Known limitations

**The icons look identical.** A deliberate choice for compactness. Which is which is clear from a
click (the popover shows the email) or from position: macOS remembers item order, and items can
be dragged with Cmd held. Bringing the logo back is easy — the `drawClaudeLogo` function and the
`claude-logo.png` resource are intentionally left unused in `MenuBarIconRenderer.swift`. An
account marker could be a letter derived from the email domain (`gmail.com` → `G`,
`icloud.com` → `I`) — `accountEmail` is already there in `UsageService`.

**A near-zero arc is invisible.** The rings draw only the spent share, so 1–3% on the inner ring
is a fraction of a pixel, and 0% is indistinguishable from "no data". Exact percentages live in
the popover.

**Tests don't run locally.** `swift test` needs `XCTest` from full Xcode; with Command Line
Tools alone it fails with `no such module 'XCTest'`. This is an environment limitation, not one
of the changes — the app target builds without warnings.

**The account count is fixed at two.** Slots are declared statically in `Account.swift`
(`Account.first`, `Account.second`). A third would take one more entry in `Account.all`, one
more `MenuBarExtra` scene and a `UsageService`/`UsageHistoryService` pair.

**Ad-hoc signing.** Builds are signed locally, with no Developer ID or notarization. A copy you
build yourself gets no quarantine flag and launches right away; an `.app` downloaded from
somewhere would need right-click → Open.

---

## Map of changed files

| File | What was done |
|---|---|
| `Sources/ClaudeUsageBar/Account.swift` | **new** — slot model, on-disk paths, migration |
| `Sources/ClaudeUsageBar/ClaudeUsageBarApp.swift` | two `MenuBarExtra` scenes, service wiring |
| `Sources/ClaudeUsageBar/UsageService.swift` | account binding, `/profile` fix, OAuth link copying, `pctFable` |
| `Sources/ClaudeUsageBar/UsageHistoryService.swift` | history path via `init` |
| `Sources/ClaudeUsageBar/NotificationService.swift` | per-account state and identifiers |
| `Sources/ClaudeUsageBar/MenuBarIconRenderer.swift` | concentric-ring rendering, colored popover sample |
| `Sources/ClaudeUsageBar/PopoverView.swift` | legend popover with reset times |
| `Sources/ClaudeUsageBar/SettingsView.swift` | a section per account, sign-in and sign-out |
| `scripts/build.sh` | Xcode-free build via `AppIcon.icns` |

---

## What could go upstream

The `/api/oauth/userinfo` → `/api/oauth/profile` fix is useful on its own, independent of
multi-account: it fixes bug [#38](https://github.com/Blimp-Labs/claude-usage-bar/issues/38).
The `~/.claude.json` fallback could stay as a backup path there.

The `actool` fallback in `build.sh` is self-contained too — it removes the full-Xcode
requirement for building from source.

Multi-account as a whole closes the open
[#37](https://github.com/Blimp-Labs/claude-usage-bar/issues/37), but would need a UI discussion:
upstream may prefer an account switcher over two menu bar items.
