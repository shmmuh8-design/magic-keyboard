#!/bin/bash
# يربط كل جزء (التطبيق + الكيبورد) ببروفايله بالاسم، ويطبع تقرير واضح
OUT=/tmp/signing.txt; : > $OUT
log(){ echo "$1" | tee -a $OUT; }
PD=~/Library/MobileDevice/Provisioning\ Profiles
log "=== محاولة جلب البروفايلات من أبل ==="
app-store-connect fetch-signing-files com.salemaljabri.magickeyboard.keyboard --platform IOS --type IOS_APP_STORE --create 2>&1 | grep -v "^ *$" | tail -12 | tee -a $OUT || true
mkdir -p "$PD"; cp profiles/*.mobileprovision "$PD"/ 2>/dev/null && log "✅ نسخت بروفايل الكيبورد من المشروع"
log "=== البروفايلات على الجهاز ==="
APP_P=""; KB_P=""; TEAM=""
for f in "$PD"/*.mobileprovision; do
  [ -e "$f" ] || continue
  security cms -D -i "$f" > /tmp/p.plist 2>/dev/null || continue
  N=$(/usr/libexec/PlistBuddy -c 'Print :Name' /tmp/p.plist)
  U=$(/usr/libexec/PlistBuddy -c 'Print :UUID' /tmp/p.plist)
  A=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:application-identifier' /tmp/p.plist)
  T=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' /tmp/p.plist)
  log "• $N | $A"
  case "$A" in
    *.com.salemaljabri.magickeyboard) APP_P=$U; TEAM=$T;;
    *.com.salemaljabri.magickeyboard.keyboard) KB_P=$U; TEAM=$T;;
  esac
done
log "التطبيق: ${APP_P:-❌ ما في بروفايل}"
log "الكيبورد: ${KB_P:-❌ ما في بروفايل — لازم Fetch في Codemagic}"
python3 - "$APP_P" "$KB_P" "$TEAM" <<'PY'
import sys
app, kb, team = sys.argv[1:]
s = open('project.yml').read()
if team: s = s.replace('DEVELOPMENT_TEAM: ""', 'DEVELOPMENT_TEAM: "%s"' % team)
if app: s = s.replace('PRODUCT_BUNDLE_IDENTIFIER: com.salemaljabri.magickeyboard\n',
    'PRODUCT_BUNDLE_IDENTIFIER: com.salemaljabri.magickeyboard\n        PROVISIONING_PROFILE_SPECIFIER: "%s"\n        CODE_SIGN_IDENTITY: "Apple Distribution"\n' % app)
if kb: s = s.replace('PRODUCT_BUNDLE_IDENTIFIER: com.salemaljabri.magickeyboard.keyboard\n',
    'PRODUCT_BUNDLE_IDENTIFIER: com.salemaljabri.magickeyboard.keyboard\n        PROVISIONING_PROFILE_SPECIFIER: "%s"\n        CODE_SIGN_IDENTITY: "Apple Distribution"\n' % kb)
open('project.yml','w').write(s)
PY
xcodegen generate >/dev/null
grep -n "PROVISIONING_PROFILE_SPECIFIER\|DEVELOPMENT_TEAM" project.yml | tee -a $OUT

# ملف التصدير بالبروفايلين
cat > /tmp/export.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store</string>
<key>teamID</key><string>$TEAM</string>
<key>signingStyle</key><string>manual</string>
<key>signingCertificate</key><string>Apple Distribution</string>
<key>uploadSymbols</key><true/>
<key>provisioningProfiles</key><dict>
<key>com.salemaljabri.magickeyboard</key><string>$APP_P</string>
<key>com.salemaljabri.magickeyboard.keyboard</key><string>$KB_P</string>
</dict></dict></plist>
PL
cp /tmp/export.plist ~/export_options.plist
log "✅ ملف التصدير جاهز"
