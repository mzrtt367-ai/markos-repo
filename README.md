# مستودع تحديثات MARK OS

مستودع apt عام (مجاني) على GitHub Pages. النظام بيضيفه مرة واحدة، وبعد كده أي نسخة جديدة من
مارك / سهم / متجر MARK / حماية MARK بتنزل بـ `apt upgrade` بحجم صغير بدل ما ينزّل صورة كاملة.

الرابط العام: **https://mzrtt367-ai.github.io/markos-repo/**

## 1) سطر المستودع

```bash
sudo tee /etc/apt/sources.list.d/markos.list >/dev/null <<'EOF'
deb [trusted=yes] https://mzrtt367-ai.github.io/markos-repo/ stable main
EOF
```

`[trusted=yes]` معناها apt بيقبل المستودع من غير توقيع GPG. ده أسرع وأبسط في الأول،
بس معناه إن أي حد يقدر يعدّل ملفات المستودع (الحساب محمي، لكن مفيش تحقق تشفيري).
لما نضيف توقيع GPG نشيل `[trusted=yes]` ونسيب `signed-by=/usr/share/keyrings/markos.gpg`.

## 2) التحديث

```bash
sudo apt update
sudo apt upgrade
```

أو حزمة واحدة بس:

```bash
sudo apt install --only-upgrade sahm-layer-brave
```

## الحزم الموجودة

| الحزمة | الوصف | ملاحظات |
|---|---|---|
| `sahm-layer-brave` | طبقة سهم على Brave: مساعد مارك جوه المتصفح، فحص التنزيلات بـClamAV، صفحة البداية | محتاجة `brave-browser` و`clamav` من مستودعاتهم |
| `markshell` | شل مارك بواجهة نوفا | `panel-entry.sh` بيتشغّل يدوي (مش بيلمس البانل لوحده) |
| `markstore` | متجر تطبيقات MARK بثلاث خانات | |
| `markguard` | برنامج الحماية بشكل مارك | محتاج `markguard-runtime` |
| `markguard-runtime` | الرانتايم اللي markguard بيشتغل عليه (Electron 33.4.11، ~77 ميجا) | `amd64` بس |
| `markos-branding` | تغيير أسماء النظام وقائمة البوت لـMARK OS على الجهاز المثبّت | |

الحزم اللي عندها `Depends` على برامج بره المستودع (زي Brave و ClamAV) لازم تكون موجودة في
`/etc/apt/sources.list.d/` على الجهاز، وإلا `apt install` هيرفض.

## 3) إزاي تضيف نسخة جديدة

### الطريقة (أ) — من على جيتهاب نفسه، من غير كمبيوتر

1. افتح https://github.com/mzrtt367-ai/markos-repo/upload/main
2. ارفع ملف `.deb` (اسم الملف لازم يكون بالشكل `package_version_arch.deb`، مثال `markshell_1.0.2_all.deb`)
3. اضغط **Commit changes**
4. GitHub Actions بيشغّل `build-repo.sh` لوحده: ينقل الـ`.deb` لـ `pool/main/`، يبني
   `Packages` و`Packages.gz` و`Release`، ويعمل commit جديد، وبعدها ينشر الموقع
5. استنى دقيقة، وبعدها على النظام: `sudo apt update && sudo apt upgrade`

### الطريقة (ب) — من على جهاز فيه git

```bash
git clone https://github.com/mzrtt367-ai/markos-repo.git
cd markos-repo
cp ~/Downloads/markshell_1.0.2_all.deb .
./build-repo.sh
git add -A
git commit -m "add markshell 1.0.2"
git push
```

سكريبت `build-repo.sh` بيعمل 3 حاجات:

1. بينقل أي `.deb` في جذر المستودع لـ `pool/main/`
2. بيبني `dists/stable/main/binary-amd64/Packages` منه وبيعمل `Packages.gz`
3. بيكتب `dists/stable/Release` بأحجام وبصمات MD5/SHA1/SHA256 للملفين

محتاج `dpkg-dev` (فيه `dpkg-scanpackages`): `sudo apt install dpkg-dev`.

### لو الحزمة أكبر من 25 ميجا

الرفع من على جيتهاب في المتصفح بياخد 25 ميجا للملف الواحد. الأكبر من كده بيترفع مقسّم:

```bash
split -b 19M markguard-runtime_33.4.11_amd64.deb mgr.part-
for f in mgr.part-*; do n=${f##*-}; cp "$f" "markguard-runtime_33.4.11_amd64.deb.part-${n}-of-04"; done
```

ارفع الأجزاء الأربعة في جذر المستودع بنفس الأسماء دي بالظبط، وGitHub Actions هيستنى لحد ما
كل الأجزاء توصل، بعدين يلزّقهم في ملف واحد ويبنى الفهارس.
لو عندك git على جهاز، `git push` بياخد لحد 100 ميجا للملف، فمش محتاج التقسيم.

## 4) إشعارات التحديث في Discover / PackageKit

النظام بيستخدم Plasma Discover، وDiscover بياخد التحديثات من **PackageKit**، وPackageKit بيقرا
قوائم apt نفسها (`/var/lib/apt/lists`). يعني المستودع ده بيظهر فيه تلقائيًا بعد ما قوائم apt تتحدّث.

اللي بيحصل عمليًا على دبيان/أوبونتو:

- `apt-daily.timer` (بيجي مع حزمة apt) بيشغّل `apt update` كل يوم لوحده.
- `packagekit` بيجي مع `/etc/apt/apt.conf.d/20packagekit` و`packagekit.service`، وبيرفع نسخة
  جديدة من القوائم لما يعمل refresh.
- `plasma-discover` بيجي مع الـnotifier (autostart: `/etc/xdg/autostart/org.kde.discover.notifier.desktop`)
  وبلوجن `packagekit-backend.so` — ده اللي بيعمل إشعار "فيه تحديثات" وعدّاد في الشريط.

لو عايز الإشعار يظهر فورًا بعد ما تنشر نسخة جديدة، من غير ما تستنى اليوم كله:

```bash
sudo apt update          # يحدّث قوائم apt
pkcon refresh            # يجبر PackageKit يقرا القوائم من جديد
sudo systemctl restart packagekit
```

وبعدها افتح Discover → Updates. الإشعار نفسه بيطلع من DiscoverNotifier، وده شغال autostart؛
لو مش شغال: `plasma-discover` لازم يكون متثبت، و`org.kde.discover.notifier` مش متعطّل في
System Settings → Autostart.

## 5) ملاحظات

- المستودع `stable/main/binary-amd64` بس. الحزم اللي `Architecture: all` بتظهر فيه عادي،
  لكن مفيش arm64.
- GitHub Pages مجاني، حد أقصى للموقع 1 GB و100 MB للملف الواحد — كافي جدًا لحزمنا.
- مفيش توقيع GPG لحد دلوقتي. لو هنضيفه بعدين: `gpg --armor --detach-sign` على `Release`
  ورفع `Release.gpg` + مفتاح عام في `/usr/share/keyrings/`.
