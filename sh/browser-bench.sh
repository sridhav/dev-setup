#!/usr/bin/env bash
# make browser-bench: Safari vs Brave by default (browsers= adds Firefox) on
# speed, tabs, memory, CPU, battery and ad blocking; writes an HTML report to
# /tmp/browser-bench/<time>/report.html and opens it.
#   sh/browser-bench.sh [--quick] [--browsers safari,firefox,brave] [--runs N] [--no-open] [--dry-run]
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

quick="" browsers="safari,brave" runs=1 open_report=1
while (($#)); do
  case "$1" in
    --quick) quick=--quick ;;
    --browsers) browsers="${2:?--browsers needs a list}"; shift ;;
    --runs) runs="${2:?--runs needs a number}"; shift ;;
    --no-open) open_report=0 ;;
    --dry-run) DRY_RUN=1 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

BENCH="$DOTFILES/browser/bench"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/dev-setup/browser-bench"
OUT="/tmp/browser-bench/$(date +%Y%m%d-%H%M%S)"
arch="$(uname -m)"

step "Browser benchmark"
NODE="$(command -v node || mise which node 2>/dev/null || true)"
[[ -n "$NODE" ]] || { warn "node not found (step 09 installs it with mise)"; exit 1; }
run mkdir -p "$CACHE" "$OUT"

# Fetch $1 (url) to $2 unless it is already there.
fetch() {
  if [[ -s "$2" ]]; then skip "$(basename "$2")"; return; fi
  info "downloading $(basename "$2")"
  run curl -fsSL "$1" -o "$2"
}

# --- browsers and their drivers ---
if is_macos; then
  [[ -x /usr/bin/safaridriver ]] && export SAFARIDRIVER=/usr/bin/safaridriver
  FIREFOX_BIN="/Applications/Firefox.app/Contents/MacOS/firefox"
  BRAVE_BIN="$BRAVE_APP/Contents/MacOS/Brave Browser"
  gecko_asset="macos$([[ $arch == arm64 ]] && echo -aarch64)"
  cft_platform="mac-$([[ $arch == arm64 ]] && echo arm64 || echo x64)"
else
  FIREFOX_BIN="$(readlink -f "$(command -v firefox 2>/dev/null || echo /nonexistent)" 2>/dev/null || true)"
  BRAVE_BIN=/opt/brave.com/brave/brave
  gecko_asset="linux$([[ $arch == aarch64 ]] && echo -aarch64 || echo 64)"
  cft_platform=linux64   # Chrome for Testing has no Linux arm64 chromedriver
fi

if [[ ",$browsers," != *,firefox,* ]]; then
  :   # not requested: fetch no driver
elif [[ -d /snap/firefox/current ]] && [[ "$FIREFOX_BIN" == */snap/* || ! -x "$FIREFOX_BIN" ]]; then
  # Ubuntu's snap Firefox only works with the geckodriver it ships.
  export FIREFOX_BIN=/snap/firefox/current/usr/lib/firefox/firefox GECKODRIVER=/snap/bin/geckodriver
elif [[ -x "$FIREFOX_BIN" ]]; then
  export FIREFOX_BIN
  tgz="$CACHE/geckodriver-$GECKODRIVER_VERSION-$gecko_asset.tar.gz"
  fetch "https://github.com/mozilla/geckodriver/releases/download/v$GECKODRIVER_VERSION/geckodriver-v$GECKODRIVER_VERSION-$gecko_asset.tar.gz" "$tgz"
  export GECKODRIVER="$CACHE/geckodriver-$GECKODRIVER_VERSION"
  if [[ ! -x "$GECKODRIVER" ]] && ((!DRY_RUN)); then
    tar -xzf "$tgz" -C "$CACHE" geckodriver && mv "$CACHE/geckodriver" "$GECKODRIVER"
  fi
fi

if [[ ",$browsers," == *,brave,* && -x "$BRAVE_BIN" ]]; then
  export BRAVE_BIN
  # chromedriver must match Brave's Chromium major version.
  major="$("$BRAVE_BIN" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 | cut -d. -f1)"
  export CHROMEDRIVER="$CACHE/chromedriver-$major"
  if [[ -n "$major" && ! -x "$CHROMEDRIVER" ]]; then
    info "downloading chromedriver $major"
    if ((!DRY_RUN)); then
      url="$(curl -fsSL https://googlechromelabs.github.io/chrome-for-testing/latest-versions-per-milestone-with-downloads.json |
        python3 -c "import json,sys;d=json.load(sys.stdin)['milestones'].get('$major',{});print(next((x['url'] for x in d.get('downloads',{}).get('chromedriver',[]) if x['platform']=='$cft_platform'),''))")"
      if [[ -n "$url" ]]; then
        tmp="$(mktemp -d)"; curl -fsSL "$url" -o "$tmp/cd.zip" && unzip -qo "$tmp/cd.zip" -d "$tmp" &&
          mv "$tmp"/chromedriver-*/chromedriver "$CHROMEDRIVER"; rm -rf "$tmp"
      else
        warn "no chromedriver $major for $cft_platform: Brave is skipped"
      fi
    fi
  fi
  [[ -x "$CHROMEDRIVER" ]] && is_macos && xattr -d com.apple.quarantine "$CHROMEDRIVER" 2>/dev/null || true
fi

export ADBLOCK_LIST="$CACHE/adblock_data.json"
fetch https://raw.githubusercontent.com/d3ward/toolz/master/src/data/adblock_data.json "$ADBLOCK_LIST"

# --- fair conditions ---
running=""
pgrep -x Safari >/dev/null 2>&1 && running="$running Safari"
pgrep -x firefox >/dev/null 2>&1 && running="$running Firefox"
pgrep -x "$BRAVE_PROCESS" >/dev/null 2>&1 && running="$running Brave"
[[ -n "$running" ]] && warn "still open:$running (quit them for fair numbers; Firefox may refuse to start alongside itself)"
is_macos && [[ ",$browsers," == *,safari,* ]] && info "Safari needs automation turned on once: sudo safaridriver --enable"
[[ -z "$quick" ]] && info "full run: about 12 minutes per browser per run; leave the machine alone meanwhile"

if ((DRY_RUN)); then
  info "would run: node bench.mjs --out $OUT --browsers $browsers --runs $runs $quick"
  exit 0
fi
"$NODE" "$BENCH/bench.mjs" --out "$OUT" --browsers "$browsers" --runs "$runs" $quick
"$NODE" "$BENCH/report.mjs" "$OUT/results.json" "$OUT/report.html" >/dev/null
ln -sfn "$OUT" /tmp/browser-bench/latest
ok "report: file://$OUT/report.html"
((open_report)) || exit 0
if is_macos; then open "$OUT/report.html"; elif [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then xdg-open "$OUT/report.html" >/dev/null 2>&1 & fi
