#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V17'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:200]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 1. app/build.gradle: versionCode 21 -> 22, versionName '16.0' -> '17.0'
patch_file("app/build.gradle", [
    ("versionCode 21", "versionCode 22"),
    ("versionName '16.0'", "versionName '17.0'")
])

# 2. MainActivity.java:
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

# 2a. Version bump & add profileNameHeading field
ma_txt = ma_txt.replace("Material You v16.0", "Material You v17.0")
assert "private TextView profileSummaryLabel;" in ma_txt, "profileSummaryLabel field not found"
ma_txt = ma_txt.replace(
    "private TextView profileSummaryLabel;",
    "private TextView profileSummaryLabel, profileNameHeading;",
    1
)

# 2c. Clean Top Header Bar: ONLY App Name (left) + Prominent User Profile Avatar (right)
#     Remove statusPill (standby dot) & testTopBtn (Test button) from topBar!
m_top = re.search(
    r'        statusPill = new TextView\(this\);.*?topBar\.addView\(topProfileAvatar, tpaLp\);\s*\n\s*shell\.addView\(topBar\);',
    ma_txt,
    re.S
)
assert m_top is not None, "topBar right controls block not found"

clean_top_right = """        statusPill = null;

        topProfileAvatar = createCircularAvatarView(dp(38));
        topProfileAvatar.setContentDescription(tr("प्रोफ़ाइल और सभी सेटिंग्स", "Profile & All Settings"));
        topProfileAvatar.setOnClickListener(v -> {
            if (currentTabId == R.id.nav_settings) {
                returnFromSettingsTab();
            } else {
                openSettingsTab();
            }
        });
        LinearLayout.LayoutParams tpaLp = new LinearLayout.LayoutParams(dp(38), dp(38));
        tpaLp.leftMargin = dp(8);
        topBar.addView(topProfileAvatar, tpaLp);
        shell.addView(topBar);"""

ma_txt = ma_txt[:m_top.start()] + clean_top_right + ma_txt[m_top.end():]

# Tighten topBar padding for zero wasted space
ma_txt = ma_txt.replace(
    "topBar.setPadding(dp(16), dp(8), dp(16), dp(4));",
    "topBar.setPadding(dp(16), dp(6), dp(16), dp(2));",
    1
)

# Guard statusPill in refreshStats() so null statusPill never throws NPE
m_pill_ref = re.search(
    r'(        statusPill\.setBackground\(pillBg\);\s*\n\s*boolean devModePill = .*?statusPill\.setTextColor\([^;]+;\s*\n\s*\})',
    ma_txt,
    re.S
)
assert m_pill_ref is not None, "statusPill refreshStats block not found"
ma_txt = ma_txt[:m_pill_ref.start()] + "        if (statusPill != null) {\n" + m_pill_ref.group(1) + "\n        }" + ma_txt[m_pill_ref.end():]

# 2d. Home Screen (Monitor Tab) Google Material You Redesign:
#     - Eliminate top empty space
#     - Put circular BatteryGaugeView inside a crisp Google Material You Hero Card (proper size & centered)
#     - Remove speedBanner from Monitor Tab (move it to Safety Tab!)
#     - Keep Target: 80% slider cleanly at the bottom!
m_mon_sb = re.search(
    r'        // Compact Fast Charging Side Indicator[^\n]*\n\s*speedBanner = new TextView\(this\);.*?speedBanner\.setVisibility\(View\.GONE\);\s*\n',
    ma_txt,
    re.S
)
assert m_mon_sb is not None, "speedBanner init in buildMonitorTab not found"
ma_txt = ma_txt[:m_mon_sb.start()] + ma_txt[m_mon_sb.end():]

m_gw = re.search(
    r'        FrameLayout gaugeWrap = new FrameLayout\(this\);.*?col\.addView\(gaugeWrap\);',
    ma_txt,
    re.S
)
assert m_gw is not None, "gaugeWrap block in buildMonitorTab not found"

new_hero_gauge = """        LinearLayout heroCard = addCard(col, dp(12), dp(8), dp(6));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        int gSize = DeviceCompat.isLowSpecDevice(this) ? dp(146) : dp(164);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, gSize));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setThemeColors(isDark, accentPrimary, textPrimary, textSub, bgTile);
        gaugeWrap.addView(gaugeView, new LinearLayout.LayoutParams(gSize, gSize));
        heroCard.addView(gaugeWrap);"""

ma_txt = ma_txt[:m_gw.start()] + new_hero_gauge + ma_txt[m_gw.end():]

# Tighten Monitor tab col top padding to 0dp so hero card starts cleanly right below the top bar
ma_txt = ma_txt.replace(
    "col.setPadding(dp(12), dp(2), dp(12), dp(6));",
    "col.setPadding(dp(12), dp(0), dp(12), dp(6));",
    1
)

# 2e. Move speedBanner ('⚡ फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें') into Safety Tab!
bsaf_anchor = "        col.addView(sqHsv, sqbLp);"
assert bsaf_anchor in ma_txt, "buildSafetyTab sqHsv anchor not found"
safety_speed_banner = """        col.addView(sqHsv, sqbLp);

        speedBanner = new TextView(this);
        speedBanner.setTextSize(12f);
        speedBanner.setTypeface(Typeface.DEFAULT_BOLD);
        speedBanner.setGravity(Gravity.CENTER);
        speedBanner.setPadding(dp(12), dp(8), dp(12), dp(8));
        LinearLayout.LayoutParams sblp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sblp.bottomMargin = dp(8);
        speedBanner.setLayoutParams(sblp);
        speedBanner.setVisibility(View.GONE);
        col.addView(speedBanner);"""
ma_txt = ma_txt.replace(bsaf_anchor, safety_speed_banner, 1)

# 2f. Alarms Tab: Completely remove 'दिन 85%', 'रात 80%', 'फुल 100%' preset chips (keep clean header + Expand All)
m_ap = re.search(
    r'        LinearLayout alarmPresetBar = new LinearLayout\(this\);.*?col\.addView\(apHsv, apbLp\);',
    ma_txt,
    re.S
)
assert m_ap is not None, "alarmPresetBar block not found in buildAlarmsTab"

clean_alarms_bar = """        LinearLayout alarmHeaderRow = new LinearLayout(this);
        alarmHeaderRow.setOrientation(LinearLayout.HORIZONTAL);
        alarmHeaderRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams ahrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ahrLp.bottomMargin = dp(6);
        TextView alarmSecTitle = new TextView(this);
        alarmSecTitle.setText(tr("अलार्म नियंत्रण", "Alarm Controls"));
        alarmSecTitle.setTextSize(12.5f);
        alarmSecTitle.setTypeface(Typeface.DEFAULT_BOLD);
        alarmSecTitle.setTextColor(textSub);
        alarmHeaderRow.addView(alarmSecTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        alarmHeaderRow.addView(makeExpandToggleChip(col));
        col.addView(alarmHeaderRow, ahrLp);"""

ma_txt = ma_txt[:m_ap.start()] + clean_alarms_bar + ma_txt[m_ap.end():]

# 2g. Profile Section: Big, Prominent User Name Banner at top + Test Alarm button shifted from Top Header
old_prof_hdr = """        LinearLayout profHeaderRow = new LinearLayout(this);
        profHeaderRow.setOrientation(LinearLayout.HORIZONTAL);
        profHeaderRow.setGravity(Gravity.CENTER_VERTICAL);
        profHeaderRow.setPadding(0, dp(2), 0, dp(10));

        profileAvatarView = createCircularAvatarView(dp(56));
        profileAvatarView.setOnClickListener(v -> pickProfilePhoto());
        LinearLayout.LayoutParams avLp = new LinearLayout.LayoutParams(dp(56), dp(56));
        avLp.rightMargin = dp(12);
        profHeaderRow.addView(profileAvatarView, avLp);

        profileSummaryLabel = new TextView(this);
        profileSummaryLabel.setTextSize(13f);
        profileSummaryLabel.setTextColor(accentPrimary);
        profHeaderRow.addView(profileSummaryLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        profileCard.addView(profHeaderRow);"""

new_prof_banner = """        LinearLayout profHeaderRow = new LinearLayout(this);
        profHeaderRow.setOrientation(LinearLayout.HORIZONTAL);
        profHeaderRow.setGravity(Gravity.CENTER_VERTICAL);
        profHeaderRow.setPadding(dp(14), dp(14), dp(14), dp(14));
        GradientDrawable bannerBg = new GradientDrawable();
        bannerBg.setCornerRadius(dp(18));
        bannerBg.setColor(bgTile);
        bannerBg.setStroke(dp(1), strokeClr);
        profHeaderRow.setBackground(bannerBg);
        LinearLayout.LayoutParams phrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        phrLp.topMargin = dp(4);
        phrLp.bottomMargin = dp(10);

        profileAvatarView = createCircularAvatarView(dp(64));
        profileAvatarView.setOnClickListener(v -> pickProfilePhoto());
        LinearLayout.LayoutParams avLp = new LinearLayout.LayoutParams(dp(64), dp(64));
        avLp.rightMargin = dp(14);
        profHeaderRow.addView(profileAvatarView, avLp);

        LinearLayout nameCol = new LinearLayout(this);
        nameCol.setOrientation(LinearLayout.VERTICAL);

        profileNameHeading = new TextView(this);
        profileNameHeading.setTextSize(20f);
        profileNameHeading.setTypeface(Typeface.DEFAULT_BOLD);
        profileNameHeading.setTextColor(textPrimary);
        profileNameHeading.setOnClickListener(v -> showUserNameDialog());
        nameCol.addView(profileNameHeading);

        profileSummaryLabel = new TextView(this);
        profileSummaryLabel.setTextSize(12.5f);
        profileSummaryLabel.setTextColor(accentPrimary);
        profileSummaryLabel.setPadding(0, dp(3), 0, 0);
        nameCol.addView(profileSummaryLabel);

        profHeaderRow.addView(nameCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        profileCard.addView(profHeaderRow, phrLp);"""

assert old_prof_hdr in ma_txt, "old_prof_hdr not found"
ma_txt = ma_txt.replace(old_prof_hdr, new_prof_banner, 1)

# Add Test Alarm button inside Profile Card right after notifPrefBtn (shifted from Top Header!)
notif_btn_anchor = "        notifPrefBtn.setOnClickListener(v -> showNotificationPreferencesDialog());\n        profileCard.addView(notifPrefBtn);"
assert notif_btn_anchor in ma_txt, "notif_btn_anchor not found"

test_btn_in_profile = """        notifPrefBtn.setOnClickListener(v -> showNotificationPreferencesDialog());
        profileCard.addView(notifPrefBtn);

        MaterialButton testAlarmProfileBtn = makePillOutlinedButton(tr("🔊 अलार्म टेस्ट करें (टेस्ट बटन)", "🔊 Test Alarm Sound & Screen"));
        testAlarmProfileBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        profileCard.addView(testAlarmProfileBtn);"""

ma_txt = ma_txt.replace(notif_btn_anchor, test_btn_in_profile, 1)

# Update updateProfileSummaryLabel() so profileNameHeading shows the user's name in big prominent letters!
old_upd_prof = """    private void updateProfileSummaryLabel() {
        if (profileSummaryLabel == null) return;
        String g = Prefs.formatUserGreeting(this);
        boolean pv = prefs.getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true);
        if (!pv) {
            profileSummaryLabel.setText(tr("व्यक्तिगत वॉइस अलर्ट बंद है", "Personal voice alerts are turned off"));
        } else if (g.isEmpty()) {
            profileSummaryLabel.setText(tr("नाम सेट नहीं है — व्यक्तिगत वॉइस अलर्ट के लिए नाम जोड़ें",
                    "No name set — add your name for personalized voice alerts"));
        } else {
            profileSummaryLabel.setText(tr("सक्रिय संबोधन: " + g, "Active greeting: " + g));
        }
    }"""

new_upd_prof = """    private void updateProfileSummaryLabel() {
        String rawName = prefs.getString(Prefs.USER_NAME, "").trim();
        if (profileNameHeading != null) {
            profileNameHeading.setText(rawName.isEmpty()
                    ? tr("अपना नाम जोड़ें", "Add Your Name")
                    : rawName);
        }
        if (profileSummaryLabel == null) return;
        String g = Prefs.formatUserGreeting(this);
        boolean pv = prefs.getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true);
        if (!pv) {
            profileSummaryLabel.setText(tr("व्यक्तिगत वॉइस अलर्ट बंद है", "Personal voice alerts are turned off"));
        } else if (g.isEmpty()) {
            profileSummaryLabel.setText(tr("नाम जोड़ने के लिए ऊपर टैप करें", "Tap above to set your name"));
        } else {
            profileSummaryLabel.setText(tr("सक्रिय संबोधन: " + g, "Active greeting: " + g));
        }
    }"""

assert old_upd_prof in ma_txt, "old_upd_prof not found"
ma_txt = ma_txt.replace(old_upd_prof, new_upd_prof, 1)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v17.0 Redesign & Cleanup patches applied cleanly!")
EOF_V17
