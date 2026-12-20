
#!/usr/bin/env bash
set -e

# 1) توليد مشروع الأندرويد (مش هيمسح lib ولا pubspec)
flutter create . --platforms=android --org com.sonara --project-name sonara
rm -rf test

# 2) رفع minSdk لـ 23
for f in android/app/build.gradle android/app/build.gradle.kts; do
  if [ -f "$f" ]; then
    sed -i 's/flutter\.minSdkVersion/23/g' "$f"
  fi
done

# 3) MainActivity
MAIN=$(find android/app/src/main -name 'MainActivity.kt' | head -n1)
PKG=$(grep -m1 '^package ' "$MAIN" | awk '{print $2}')
cat > "$MAIN" <<EOF
package $PKG

import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
EOF

# 4) تعديل AndroidManifest
python3 - <<'PY'
import re
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()

if 'READ_MEDIA_AUDIO' not in s:
    perms = '''    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
'''
    s = s.replace('<application', perms + '    <application', 1)

    comps = '''        <service
            android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService"/>
            </intent-filter>
        </service>
        <receiver
            android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON"/>
            </intent-filter>
        </receiver>
    '''
    s = s.replace('</application>', comps + '</application>', 1)

s = re.sub(r'android:label="[^"]*"', 'android:label="Sonara"', s, count=1)
open(p, 'w', encoding='utf-8').write(s)
PY

echo "Android project prepared."
