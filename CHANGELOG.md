# Changelog

## [2.1.3] - 2026-12-30

### Improvements

- **Notification diagnostics**: Notifications screen shows system permission status with Allow/Refresh and a “Send test” action to verify delivery.
- **In-app toast**: Revamped toast into a full-width top notification bar with dark/light styling and status icon, without close or Undo actions.
- **Future goal contributions**: Goal and emergency fund additions can be dated to a future month and count toward that month's allocation.

### Fixed

- **Local notifications**: Fixed daily reminders not firing by using the device's true IANA timezone (previously defaulted to UTC / offset guessing) and adding required Android scheduled-notification receivers/boot permission. Added startup reschedule so enabled reminders/budget/recurring notifications are restored reliably.
- **Precise reminders without battery exemptions**: Scheduled reminders now request Android's "Alarms & reminders" exact-alarm access and use exact scheduling when allowed (falling back to inexact), so reminders fire on time even while battery optimization stays on.
- **Notification stability**: Notification scheduling is now best-effort (no app crash on permission/device restriction), and avoids redundant reschedules on unrelated settings changes.

## [2.1.2] - 2026-12-26

### Improvements

- **Header polish**: App headers updated with a cleaner nav-style background/border treatment.
- **Dark-mode modal surfaces**: Sheets and dialogs use a pure-black background in dark mode with a subtle border for separation.
- **Consistent card style**: Normal cards across Goals, History, Calendar, Recurring, Lend, Budget, Analytics, and Home now share one centralized surface style (subtle gradient, border, shadow) via `AppCard`; colored/semantic accents are preserved.
- **Budget page polish**: Reduced decorative purple/gradient coloring on budget cards and progress bars in favor of neutral surfaces with semantic over/near-budget colors.
- **Goals urgency card**: Nearest-deadline card toned down to the neutral card style with a neutral icon.
- **Dialog/button consistency**: Dialog action buttons (Cancel/Confirm) and themed outlined/filled buttons now use consistent typography across the app.
- **Dark-mode icon chrome**: Top icon buttons (back/settings/notifications) use a softer dark-mode glass shine.
- **Category icon**: Settings Categories shortcut uses a clearer grid icon.
- **Recurring card**: Removed the Active/Paused text label and softened the green toggle track for a calmer, less noisy card.
- **Shared PDF report template**: Analytics reports and Lend/Borrow statements now use one reusable editorial PDF layout (`PdfReportTemplate`) with a Spendly masthead lockup, consistent header, equal-height KPI cards, bars, aligned tables, section rhythm, page numbers and footer, plus true Semibold headings, print-grade gain/loss contrast, PDF document metadata and pagination-safe tables that repeat headers on continuation chunks.
- **PDF typography**: Exports use General Sans Regular/Semibold across headings, figures, tables and footers with larger minimum text sizes, clearer line spacing, darker semantic green/red text for readability, and breathing room around running headers and footers.
- **Lend/Borrow statement**: Person statements redesigned with net/lent/borrowed/settlement summary cards, balance mix bar, open and closed entry tables, settlement-to-entry mapping, takeaways and a clean empty state; exported through "Share statement".
- **Analytics report**: Added an in-app report preview with "Share PDF report" and rebuilt the PDF around outflow composition, category breakdown, spending rhythm, payment mix, budget check and takeaways.
- **Analytics charts**: Rhythm chart now supports `Weekly | Daily` (month view) with a Groww-style scrub (drag/tap anywhere to select a point), a fixed selected-point header (amount + delta + day/week context) and `View` drill-down to filtered transactions. Outflow trend tooltip is positioned above bars and can be triggered by tapping anywhere in a bar column.
- **Dialog consistency**: Dialogs across Settings, Lend/Borrow, Categories, Recurring, Goals, and app update now share one styled dialog shell (`AppDialog`) for consistent shape, spacing, and actions.
- **Home section header**: "Recent Transactions" / "View all" typography toned down for a calmer hierarchy.

### Fixed

- **Analytics goal transfer**: `GOAL TRANSFER (NET)` now shows the net transfer (contributions minus withdrawals) for both monthly and yearly views, with withdrawn amount shown beside it in brackets when present, so the year total reconciles with the months. The outflow card and PDF report keep using the same net goal transfer so available-to-spend stays accurate.
- **Recurring edit date**: Editing a recurring rule's date now updates the next due date shown on the card (instead of keeping the old next-due value).
- **Home KPI overflow**: "Spent this month" KPI footer made resilient to prevent a 1px overflow on Android screens.
- **Analytics PDF export**: Report PDF now includes investments, goal contributions, and payment-mix data (previously omitted from the share/export payload).
- **Lend/Borrow statement direction**: Statement wording is now recipient-facing for sharing ("Lent to you" / "Borrowed from you" / "You owe" / "Owed to you").
- **Export JSON dialog**: Action button text/size normalized to match other dialog actions.
- **Update check cadence**: Automatic update check cache interval reduced from 24h to 12h (manual check still forces).
- **Old-style card leftovers**: Calendar empty state, Activity recent activity, Lend/Borrow person history, Categories, Notifications, and Analytics report cards now use the shared card style.
- **Activity timeline**: Recent Activity uses a vertical stepper timeline for clearer event flow.
- **Notification card density**: Notification card icon and text sizes reduced to match Settings styling.
- **Amount/percent formatting**: Percentage decimals are no longer shrunk in mixed signal text; currency decimals still shrink as intended.
- **Add-transaction lag**: Defers the amount→details step build so the Continue tap responds immediately.

## [2.1.1] - 2026-12-23

### Improvements

- **Frosted glass controls**: Circular glass icon buttons (back/settings/notifications/close/calendar) and a matching frosted-glass `+` FAB across Home/Recurring/Lend/Categories, with theme-aware styling and a consistent light-glass add button.
- **Bottom nav polish**: Nav bar and add button aligned to the same height, reduced blur, and restored colored active nav icons.
- **Home KPI cards**: Refactored the 4 dashboard summary cards into a horizontal 1x4 scroll strip with calmer theme-aware styling, smaller typography, placeholder goal/investment cards when empty, and clearer Remaining/Invested footer labels.
- **Amount readability**: Decimal/paisa digits now render slightly smaller than rupee digits across amount displays (with full-size decimals kept where needed).
- **Home card polish**: Recent Transactions header/"View all" moved inside the card, recurring card redesigned with a calendar-badge layout, and Spend Snapshot amount/chart tuned (future data included, zero-spend dips smoothed).
- **Sheet/nav behavior**: Modal sheets open above the floating navbar (`useRootNavigator`) to prevent actions like Save from being covered.
- **Fixes**: Goal ring shows the actual percentage (no duplicate % label), corrupted KPI symbols fixed, and the Invested card no longer navigates to Goals.

## [2.1.0] - 2026-12-23

### Added

- **Mono appearance**: New optional always-dark monochrome theme in Settings → Appearance. Uses dedicated grayscale chrome tokens plus a luminance-preserving desaturation layer so hero glows, charts, category badges, avatars, and illustrations all render in silver/ink without changing layout or contrast hierarchy. Saved with the existing `themeMode` setting; older builds safely fall back to System when reading `mono`.

## [2.0.2] - 2026-12-23

### Improvements

- **Floating glass bottom navigation**: Replaced the full-width bar with a floating dark-glass pill — soft backdrop blur, translucent gradient fill, hairline highlight rim, a rounded active-tab pill, and a separate circular add button beside it. Shell pages add scroll clearance for the floating bar so content still clears it, and the add button keeps Home's quick-add long-press while opening goal / emergency-fund creation on the Goals tab.
- **Settings label cleanup**: Fixed the corrupted `Last backup` label glyph in the backup card and repaired mangled fallback placeholders in the tracking stats card.

## [2.0.1] - 2026-12-22

### Improvements

- **Home goals card clarity**: Home now shows a Goals card when there are goal contributions (including emergency-fund-only cases) with a clear `saved this month` label/chip, without exposing emergency-fund balances on Home.
- **Home layout polish**: Spend Snapshot goal-allocation clutter removed, card amount sizing aligned across Today/Remaining/Goals/Invested, and compact spacing adjusted to prevent small overflows.
- **Spend Snapshot chart bounds**: The green spending chart/dot now stays inside the card (safe padding + clipping), including end-of-month values.
- **Activity & Screen Time revamp**: Updated the Activity screen with an editorial screen-time hero and cleaner recent-activity timeline styling.
- **Budget layout fix**: Moved the Category limits summary card above the Categories section label for clearer hierarchy.
- **Settings polish**: Styled the Google Drive Disconnect action consistently with other cloud actions and fixed the corrupted `Checking...` update label.

## [2.0.0] - 2026-12-21

### Improvements

- **Premium editorial UI revamp**: Refreshed key screens with a consistent, darker editorial hero style and cleaner surface cards for a more premium, scanable feel.
- **Budget page redesign**: New monthly budget hero (spent vs budget, status, safe-to-spend/day, daily average, days left), clearer category budget cards with progress/ring indicators, allocation summary, and a polished budget editor sheet.
- **Goals page redesign**: New savings overview hero, refined goal/emergency-fund cards, clearer progress/status/deadline details, and improved empty/urgency states while keeping goal actions intact.
- **Recurring page redesign**: New recurring summary hero (monthly commitment, active/due counts) and cleaner rule cards with clearer due/paused status and toggles.
- **Lend & Borrow redesign**: New net-balance hero and premium people cards, plus a matching person-detail balance hero for consistency.
- **Home Spend Snapshot**: Updated the top Spend Snapshot card to the same always-dark editorial hero treatment for a stronger home anchor.
- **Consistent category icons**: Budget category icons/colors now use the same shared resolver/badge as Home, History, and Analytics (including stored category colors).
- **Shared UI foundation**: Centralized reusable editorial hero components and compact currency formatting for consistent visuals across revamped screens.

## [1.11.0] - 2026-12-13

### Fixed

- **Date pickers use `dd/MM/yyyy`**: Numeric dates in every date picker now read day-first (`05/12/2026`) via one shared locale in the date-picker theme, instead of falling back to `MM/DD/YYYY`. Month-name labels such as `05 Dec 2026` are unchanged.
- **Date pickers can reach any year**: Every date picker now starts at 1900 instead of 2000 (analytics was capped at 2020), so users can pick any year for backdated or imported activity. Analytics uses the standard picker in both monthly and yearly views, and previous-month navigation is clamped at the same floor.
- **Goals summary monthly figure updates with contributions**: The `Total saved` card's `Monthly` chip now shows the current amount you still need to add each month — the same `Need ₹X/mo` shown per goal — instead of the original planned contribution. Adding or withdrawing funds lowers or raises the figure immediately.

## [1.10.0] - 2026-12-05

### Added

- **In-app update check for sideloaded builds**: Spendly now checks its public GitHub release feed once a day and shows a quiet, dismissible update strip on Home when a newer APK is available. The version footer in Settings gains **Check for updates** beside the version, separated by a pipe, and dismissing a release stops it from prompting again. If Google Drive backup is connected, starting an update refreshes the cloud backup first; a failure offers Retry / Update anyway / Cancel. The check uses no token, backend, account, or analytics, and fails silently when offline.

## [1.9.0] - 2026-12-05

### Added

- **Goal contributions can be assigned to a month**: Add funds and Withdraw now include a month picker (`This month`, `Last month`, or `Pick month`) so a correction can be recorded against the month it actually happened. The dialog states which month's available-to-spend will change before you confirm.
- **Contribution history shows the effective month**: History rows use the chosen month's date, and opening balances / balance adjustments are labelled by source instead of looking like ordinary contributions.

### Improvements

- **History date headers are lighter**: Date-group headers on the History tab dropped from 18px to 15px, and long dates ellipsize instead of crowding the `Total Spend` label on narrow screens. The swipe-help info control is now a bare icon with no background or border, matching the quieter section headers app-wide.
- **Already-saved money never reduces available to spend**: The `Already saved` field at goal creation and in Edit Goal now records an `opening` / `adjustment` entry that grows the goal without touching any month's available-to-spend. Only real Add / Withdraw movements dated to the current month change today's number.
- **Backdated contributions no longer hit the current month**: "Available to spend" now subtracts only contributions whose effective date falls inside the current month.

### Database

- Schema version 29 → 30: `goalContributions` gained an `effectiveDate` column. Existing rows are backfilled from `createdAt`, so historical data keeps its original month; nothing is lost. Legacy `Initial balance` and `Balance adjustment` rows are reclassified as `opening` / `adjustment` so they stop reducing available-to-spend.
- Backup JSON export/import include `effectiveDate` and the new `opening` / `adjustment` sources. Old backups import cleanly (missing dates fall back to `createdAt`), and new backups stay importable by older app versions.

## [1.8.0] - 2026-11-10

### Improvements

- **Spend snapshot card compacted (188 → 166px)**: The balance block now hugs the label row instead of floating in dead space. The goal-allocation chip sits on the lower-left edge with `Tap for transactions →` on the right edge of the same row.
- **Spend chart now sits in its own zone**: The background chart no longer runs under the bottom row or into the "Available to spend" text — it occupies the free right-hand area (below the label row, above the hint row), taller than before, with its left edge anchored at a fixed inset so it stays clear of the text on every screen width. Every bar from day 1 of the month stays fully visible.
- **Home spend-snapshot "goal allocation" line is now a native pill**: When you have money allocated to goals this month, the black card shows `₹X to goals` as a compact chip — gold dot, bold amount, soft gold tint background. The eye-hide toggle masks the chip amount as before.
- **Recent Transactions grouped in one bordered card**: The home ledger rows are wrapped in a single standard `HomeSurfaceCard` (14px radius, hairline border, small internal row gaps) with hairline dividers between rows, matching the other home cards. The section header and "View all" stay outside the card; scrolling, row taps, and swipe actions are unchanged.
- **New design token**: `AppColors.gold` (`#F5B83D`) for the goal-allocation chip accent.
- **Today's Spend / Remaining cards revamped (170 → 136px)**: Both metric cards are now minimal surfaces — no icon tiles, top accent strip, or watermark ring. They keep the standard card surface fill and hairline border (same as the snapshot and investment cards), and each shows a small uppercase label with a single top-right indicator, a 26px Bricolage amount, and one quiet bottom line. Both label rows are a fixed 30px tall so the labels and amounts sit on the same baseline across the pair. The pair shows the same data and keeps both tap targets (left → Transactions, right → Budget).
- **Remaining percentage moved into a 30px progress ring**: The percentage now sits inside a small ring beside the `REMAINING` label (lavender stroke on a quiet track) instead of a separate watermark. Over budget shows a full red ring with `!`, a red amount, and `over by ₹X`; no budget hides the ring entirely and shows `—` + `Tap to set monthly budget`.
- **Lend & Borrow home card simplified**: Replaced the three nested boxes (two tinted mini-cards + an "active people" tile) with one flat card at the investment card's 14px radius: `LEND & BORROW` plus the people count in the header, and two amounts split by a hairline divider — `TO RECEIVE` (green dot) and `YOU OWE` (red dot). Zero sides render muted; the whole card still opens `/lend`, and the amount-masking toggle still hides both values. Removed the now-unused `_MiniMetricCard` widget.

## [1.7.0] - 2026-11-09

### Added

- **Goal contributions now track their source**: Every goal / emergency fund contribution is recorded as `manual` (money you put in) or `interest` (money the bank paid into the goal). A new **Add Interest** action lives in the goals page "more" sheet alongside Withdraw and History, with interest entries badged in the history sheet and an "Interest earned" total per goal.
- **Interest never touches your spendable balance**: The home screen "allocated to goals this month" amount and the derived *available to spend* now count manual contributions only — interest grows the goal without double-counting against your wallet.

### Database

- Schema version 28 → 29: `goalContributions` gained a `source` column (`manual` | `interest`, default `manual`). Existing data migrates in place; nothing is lost.
- Backup JSON export/import include the contribution source. Old backups import cleanly (missing sources default to `manual`), and new backups stay importable by older app versions.

## [1.6.0] - 2026-09-18

### Removed

- **Split expenses (expense contributors) removed entirely**: The feature was unused, so all contributor logic, the settle/unsettle flow, and the contribution PDF export were stripped out. Expense totals, analytics, calendar, and budget now always count the full amount — no hidden `recoveredAmount` math anywhere.

### Improvements

- **Time-aware greeting**: Header now greets you by the time of day — Good morning (5 AM–12 PM), Good afternoon (12 PM–5 PM), Good evening (5 PM–9 PM), Good night (9 PM–5 AM).

### Bug Fixes

- **Custom date-range filter no longer drops the last day**: Filtering e.g. "Sep 1 – Sep 15" now includes all of Sep 15 instead of stopping at midnight.
- **Calendar no longer clips the month**: The grid was hard-capped at 5 rows, hiding the last days of months that need a 6th row (e.g. a 31-day month starting Friday). It now always renders 6 rows.
- **Lend over-settlement fixed**: Settlements are now capped at the *remaining* balance (`amount − settled`) instead of the full amount, and editing an entry no longer silently inflates its amount to match settled payments.
- **Recurring rules no longer drift**: Rules starting on the 29th–31st (or Feb 29) clamp to the last valid day of each month (e.g. Jan 31 → Feb 28) instead of rolling over to the 1st and drifting forever.
- **Privacy lock gate now renders reliably on slow first launch** (fixed a widget-level state error during boot).

## [1.5.0] - 2026-07-10

### Expense Contributions (Split Expenses)

- **Split expenses with others**: Add contributors when creating an expense — each person gets an equal share by default, with manual override via tappable amounts
- **Include/exclude self toggle**: Optionally include yourself in the split; your share auto-calculates as the remainder
- **Overage prevention**: Save is blocked when total shares exceed the expense amount
- **Settle / unsettle contributions**: Mark individual contributors as paid/unpaid from the settle sheet
- **Effective amount tracking**: All analytics, history totals, calendar, budget, and home screen use `amount - recoveredAmount` for accurate spend visibility
- **Recovery indicator**: Transaction rows show a green `₹X recovered` label below the amount when contributions are settled
- **Contribution PDF export**: Branded invoice PDF with contributor table, settlement status, and summary — follows analytics PDF styling
- **Reactive updates**: Settling/unsettling a contribution instantly refreshes all transaction streams without app restart

### UI Polish & Consistency

- **Balance Masking**: Replaced `******` and `████` block masking with vertical rectangle bars — one bar per digit, with customizable color, width, height, and spacing. Applied consistently across the entire app via new `AmountView` / `AmountMask` widgets.

- **Home Screen**:
  - Added investment card showing monthly investment amount, percentage of income, and progress bar
  - Added recurring transactions banner with upcoming rule title and next due date
  - Reordered layout: investment card → lend & borrow card → recurring banner → recent transactions
  - FAB now uses black background in light mode, white in dark mode

- **Card Border Radii**: Standardized all card radii to `AppRadii.lg` (14) across the app for a tighter, more cohesive look — categories, budget, notifications, transactions, and recurring pages.

- **Notifications Page**: Full revamp with icon-based cards, color-coded badges, tappable notification preferences, and proper dark/light mode support.

- **Icons**: Lend & borrow section header icon changed to `handCoins`; recurring banner uses `repeat` icon; FAB `plus` icon maintained.

- **Categories Page**: Delete button background/border colors now adapt to dark/light mode.

### Bug Fixes

- Fixed gap between lend/borrow card and recurring banner on home screen
