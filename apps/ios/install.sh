#!/bin/bash
# Puts Remi Studio on the iPhone or iPad that is plugged into this Mac.   ./install.sh
# Or builds the small app for this Mac itself:                            ./install.sh mac
# It checks what is missing first, and says it. It changes nothing on this Mac but this folder (and, with "mac", Applications).
# Another team than the one it takes by itself:                           TEAM=ABCDE12345 ./install.sh
cd "$(dirname "$0")" || exit 1
APP="Remi Studio.app"
ID="tech.ghostchat.remi"
LOG="$PWD/build.log"
[ "$1" != "mac" ] || APP="Remi Studio Small.app" # its own name, id and shelf: the big Remi Studio for the Mac stays where it is

stop() { echo; echo "Not yet: $1"; shift; for line in "$@"; do echo "  $line"; done; echo; echo "Then start this again: ./install.sh"; exit 1; }

# --- what is needed ---
[ "$(uname)" = "Darwin" ] || stop "this only works on a Mac." "Copy the folder to a Mac and start it there."
[ -f page/index.html ] || stop "the folder 'page' is missing here." "Unpack the whole zip again and start install.sh in the new folder."
case "$(xcode-select -p 2>/dev/null)" in
  *.app/Contents/Developer) ;;
  *) if [ -d /Applications/Xcode.app ]; then stop "the Mac does not know yet that it shall use Xcode." "Type this, then your Mac's password: sudo xcode-select -s /Applications/Xcode.app"
     else stop "Xcode is missing." "Get it from the App Store (it is free and large), then open it once."; fi ;;
esac
SAID="$(xcodebuild -version 2>&1)" || stop "Xcode wants to be opened once." "Open Xcode, read and answer what it asks, and let it finish." "Xcode said: $(echo "$SAID" | tail -n 1)"
command -v xcodegen >/dev/null 2>&1 || stop "the small tool xcodegen is missing." "With Homebrew, type: brew install xcodegen" "Without Homebrew: get it first from https://brew.sh"

echo "Everything is here. I make the project."
xcodegen generate --quiet || stop "the project could not be made." "Send us the lines above."

build() { # build <scheme> <more words for xcodebuild>
  echo "I build the app. The first time takes a few minutes."
  scheme="$1"; shift
  xcodebuild -project RemiStudio.xcodeproj -scheme "$scheme" -configuration Release -derivedDataPath build "$@" build >"$LOG" 2>&1
}

# --- the app for this Mac ---
if [ "$1" = "mac" ]; then
  build RemiStudioMac || { grep -E "error:" "$LOG" | sort -u | head -n 5; stop "the app could not be built." "Send us the file $LOG"; }
  TO="/Applications"; [ -w "$TO" ] || { TO="$HOME/Applications"; mkdir -p "$TO"; }
  if [ -e "${TO:?}/${APP:?}" ]; then # an older one goes to the bin, it is not wiped out
    mv "${TO:?}/${APP:?}" "$HOME/.Trash/Remi Studio Small $(date +%Y-%m-%d-%H%M%S).app" || stop "the older Remi Studio Small in $TO is in the way." "Close it, and pull it into the bin."
  fi
  ditto "build/Build/Products/Release/$APP" "$TO/$APP" || stop "the app could not be copied to $TO."
  echo "Done. Remi Studio Small lies in $TO."
  echo "It has a shelf of its own. A game from the big Remi Studio or from the browser: there Keep, Save the file, and here Keep, Open a file."
  open "$TO/$APP"
  exit 0
fi

# --- iPhone or iPad ---
LIST="$(mktemp)"
xcrun devicectl list devices --json-output "$LIST" >/dev/null 2>&1 || stop "this Xcode is too old to speak with your device." "Get the newest one from the App Store."
ask() { plutil -extract "result.devices.$1.$2" raw -o - "$LIST" 2>/dev/null || true; }
N=0; PLUGGED=""; WIFI=""
while [ -n "$(ask $N identifier)" ] && [ $N -lt 50 ]; do
  case "$(ask $N hardwareProperties.deviceType)" in iPhone|iPad)
    if [ "$(ask $N hardwareProperties.reality)" != "virtual" ]; then
      case "$(ask $N connectionProperties.transportType)" in
        wired) [ -n "$PLUGGED" ] || PLUGGED="$N" ;;
        localNetwork) WIFI="$N" ;;
      esac
    fi ;;
  esac
  N=$((N + 1))
done
[ -n "$PLUGGED" ] || PLUGGED="$WIFI"
[ -n "$PLUGGED" ] || stop "I see no iPhone or iPad." "Plug it in with its cable and unlock it." "If it asks whether to trust this computer: tap Trust."
NAME="$(ask "$PLUGGED" deviceProperties.name)"; DEVICE="$(ask "$PLUGGED" identifier)"; UDID="$(ask "$PLUGGED" hardwareProperties.udid)"
echo "Found: $NAME"
[ "$(ask "$PLUGGED" connectionProperties.pairingState)" = "paired" ] || stop "$NAME does not trust this Mac yet." "Unlock it, pull the cable out and put it in again, and tap Trust."
[ "$(ask "$PLUGGED" deviceProperties.developerModeStatus)" != "disabled" ] || stop "$NAME has Developer Mode off." "On it: Settings, Privacy & Security, all the way down, Developer Mode, switch it on." "It starts anew and asks once more: say Turn On. (No such line there? Open Xcode once while it is plugged in.)"

# The team of your Apple account stands in the certificate that Xcode made. Only those count that are good today and have their key on this Mac.
# teams: one line for each, "ABCDE12345 since Dec 24 10:00:00 2026 GMT, Name"
teams() {
  good="$(security find-identity -v -p codesigning 2>/dev/null | grep "Apple Development" | grep -v CSSMERR)"
  pem=""
  security find-certificate -a -c "Apple Development" -p 2>/dev/null | while IFS= read -r line; do
    pem="$pem$line
"
    case "$line" in *"END CERTIFICATE"*) ;; *) continue ;; esac
    print="$(printf '%s' "$pem" | openssl x509 -noout -fingerprint -sha1 2>/dev/null | sed 's/.*=//; s/://g')"
    facts="$(printf '%s' "$pem" | openssl x509 -noout -subject -startdate -nameopt multiline,-esc_msb,utf8 2>/dev/null)"
    pem=""
    case "$good" in *"${print:-none}"*) ;; *) continue ;; esac
    fact() { printf '%s\n' "$facts" | sed -n "s/^ *$1 *= *//p" | head -n 1; }
    echo "$(fact organizationalUnitName) since $(fact notBefore), $(fact organizationName)"
  done | grep -E '^[A-Z0-9]{10} ' | sort | awk '!seen[$1]++'
}
if [ -z "$TEAM" ]; then
  TEAMS="$(teams)"
  TEAM="$(echo "$TEAMS" | cut -c1-10)"
  if [ "$(echo "$TEAMS" | wc -l)" -gt 1 ]; then
    echo "This Mac knows more than one Apple team:"
    echo "$TEAMS" | sed 's/^/  /'
    echo "The one of a paid account stands at developer.apple.com/account, Membership details, Team ID. With the other one the app works for 7 days only."
    printf "Type the ten letters of the one to take, then Enter: "
    read -r PICK; echo
    PICK="$(echo "$PICK" | tr -d ' ' | tr '[:lower:]' '[:upper:]')"
    TEAM="$(echo "$TEAMS" | cut -c1-10 | grep -Fx -- "${PICK:-none}")"
    [ -n "$TEAM" ] || stop "I do not know which team to take." "Type one of the lines above, or say it at the start: TEAM=ABCDE12345 ./install.sh"
  fi
fi
[ -n "$TEAM" ] || stop "Xcode has no certificate of your Apple account that is good today." "In Xcode: menu Xcode, Settings, Accounts. Add your Apple account." "Still there: Manage Certificates, the + below, Apple Development. A free account will do." "You know your team already? Then: TEAM=ABCDE12345 ./install.sh"
echo "I sign it for the team $TEAM."

if ! build RemiStudio -destination "id=$UDID" -allowProvisioningUpdates "DEVELOPMENT_TEAM=$TEAM"; then
  grep -E "error:" "$LOG" | sort -u | head -n 5
  if grep -q "is not installed\|Unable to find a destination" "$LOG"; then stop "Xcode has not got what it needs for this iOS version." "In Xcode: Settings, Components, get the newest iOS."; fi
  if grep -qi "provisioning profile\|No Account for Team\|requires a development team" "$LOG"; then stop "Apple does not let this account sign the app yet." "Open RemiStudio.xcodeproj in Xcode, click RemiStudio, Signing & Capabilities, and look what it says there." "I took the team $TEAM. Is that not the one of your paid account? Then say the right one: TEAM=ABCDE12345 ./install.sh" "It stands at developer.apple.com/account, Membership details, Team ID."; fi
  stop "the app could not be built." "Send us the file $LOG"
fi
echo "I put it on $NAME. Keep it unlocked."
xcrun devicectl device install app --device "$DEVICE" "build/Build/Products/Release-iphoneos/$APP" >>"$LOG" 2>&1 || stop "it did not get onto $NAME." "Unlock it, pull the cable out and put it in again." "It said: $(tail -n 2 "$LOG")"
echo "Done. Remi Studio is on $NAME."
if ! xcrun devicectl device process launch --device "$DEVICE" "$ID" >>"$LOG" 2>&1; then
  echo "The first time $NAME wants to know whether it may trust you:"
  echo "  Settings, General, VPN & Device Management, tap your Apple account, tap Trust. Then open Remi Studio."
fi
echo "With a free Apple account the app works for 7 days, then start this again. Your games stay. With a developer account it is a year."
