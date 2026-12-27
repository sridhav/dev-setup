# browser/

Brave on every machine, applied by `sh/steps/18-browser.sh` (`make browser`).
Check the result at `brave://policy`; after editing these files, re-run
`make browser` and press "Reload policies" there.

| File | Level | What |
| --- | --- | --- |
| `policies.json` | locked | Shields blocks ads (built in, so no uBlock: a second blocker only costs memory); sleeping tabs (Memory Saver, Balanced), background tabs frozen and Battery Saver on battery; no background running after close; Rewards, Wallet, VPN, Leo AI, News, Talk, Playlist, Wayback, Tor windows, telemetry and promotions off; Google search, Linux only (locked: Brave's own first-run choice overrides a mere default; on a Mac without MDM, Brave blocks this policy outright) |
| `policies-macos.json` | locked, macOS only | Apple Passwords (iCloud Passwords extension, Touch ID); Brave's own password saving off so the two don't both offer to save |
| `prefs.json` | profile | Vertical tabs; plain new tab (no sponsored backgrounds). No policy exists for these, so they are written only while Brave is closed |

Once per machine (marker files in `~/.cache/dev-setup/`, so an OS change you
make later is never undone): ask to be the default browser (macOS shows its
own confirmation) and pin to the Dock (macOS), dock favourites (Ubuntu GNOME)
or panel (Mint Cinnamon). Delete `brave-default-asked` / `brave-pinned` there
to redo.

Apple Passwords needs macOS 15+. macOS ships the extension's helper for
Chrome only; the step links it into Brave's `NativeMessagingHosts`. Linux has
no Apple Passwords: Brave's own password manager stays on there.

Light/dark: Brave follows the OS by default, which is what `make light` /
`make dark` flip, so nothing is set here.

Extensions: add `"ExtensionInstallForcelist": ["<id>;https://clients2.google.com/service/update2/crx"]`
to `policies.json` (the id is in the Chrome Web Store URL).

Where they go: Linux `/etc/brave/policies/managed/dev-setup.json`; macOS
`/Library/Managed Preferences/com.brave.Browser.plist` (skipped if MDM already
owns it).

## Gotchas and workarounds

| Gotcha | Workaround |
| --- | --- |
| A site breaks (login popup, payment, embedded video) | Lion icon → Shields down for that site. For a site every machine needs, add it to `"BraveShieldsDisabledForUrls": ["[*.]example.com"]` here |
| Crypto, Rewards, VPN, Leo nags | Turned off in `policies.json` |
| Telemetry (P3A, Web Discovery, stats ping) | Turned off in `policies.json` |
| Brave Search is the default | Linux: Google locked in `policies.json`. Mac: Brave blocks search-engine policies unless the Mac is in MDM, so pick Google once in `brave://settings/search` (Brave Sync carries it to your other Macs) |
| No Google-account sync | Brave Sync: Settings → Sync → start a chain, enter its code on each machine; keep the code somewhere safe |
| "Managed by your organization" in the menu | Expected: it's these policies |
| Netflix / Spotify on Linux | Accept Brave's Widevine prompt (x86_64 only) |
| Missing a uBlock filter list | Shields uses the same lists; add more at `brave://settings/shields/filters` |

## Benchmark

`make browser-bench` races Safari (macOS) and Brave (add Firefox with
`browsers=safari,brave,firefox`): Speedometer 3.1, JetStream 2.2, MotionMark 1.3.1, startup, 20 tabs
at once (load time, memory, idle CPU and power), 1080p video (CPU, power), ad
and tracker blocking, and single-site loads. It writes
`/tmp/browser-bench/<time>/report.html` (also `/tmp/browser-bench/latest`) and
opens it. Options: `quick=1` (skip the long benchmarks, ~2 min a browser),
`browsers=brave,firefox`, `runs=2`.

- Unplug the charger to get power figures, and quit the browsers first.
- Safari needs `sudo safaridriver --enable` once.
- Drivers go in `~/.cache/dev-setup/browser-bench/`: geckodriver at
  `GECKODRIVER_VERSION` (`sh/lib.sh`), chromedriver matched to Brave's version.
- If the network's DNS already blocks ads (a Pi-hole or AdGuard router), the
  report says the ad-blocking result is inconclusive.
