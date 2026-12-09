#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V15'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:200]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

patch_file("app/build.gradle", [
    ("versionCode 19", "versionCode 20"),
    ("versionName '14.0'", "versionName '15.0'")
])

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";',
        'public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";\n'
        '    public static final String DND_MAX_VOLUME = "dnd_max_volume";'
    ),
    (
        'if (!p.contains(LOCKSCREEN_WIDGET_ENABLED)) e.putBoolean(LOCKSCREEN_WIDGET_ENABLED, true);',
        'if (!p.contains(LOCKSCREEN_WIDGET_ENABLED)) e.putBoolean(LOCKSCREEN_WIDGET_ENABLED, true);\n'
        '        if (!p.contains(DND_MAX_VOLUME)) e.putInt(DND_MAX_VOLUME, 25);'
    ),
    (
        '    public static float getAlarmVolumeFloat(Context c) {',
        '    public static boolean isDndSyncedQuiet(Context c) {\n'
        '        try {\n'
        '            return get(c).getBoolean(QUIET_AUTO_SYNC_DND, true) && isSystemDndOrSleepActive(c);\n'
        '        } catch (Exception e) { return false; }\n'
        '    }\n\n'
        '    public static float getDndMaxVolumeFloat(Context c) {\n'
        '        try {\n'
        '            int v = get(c).getInt(DND_MAX_VOLUME, 25);\n'
        '            return Math.max(0.05f, Math.min(0.60f, v / 100f));\n'
        '        } catch (Exception e) { return 0.25f; }\n'
        '    }\n\n'
        '    public static float getEffectiveAlarmVolumeFloat(Context c) {\n'
        '        float base = getAlarmVolumeFloat(c);\n'
        '        return isDndSyncedQuiet(c) ? Math.min(base, getDndMaxVolumeFloat(c)) : base;\n'
        '    }\n\n'
        '    public static float getEffectiveVoiceVolumeFloat(Context c) {\n'
        '        float base = getVoiceVolumeFloat(c);\n'
        '        return isDndSyncedQuiet(c) ? Math.min(base, getDndMaxVolumeFloat(c)) : base;\n'
        '    }\n\n'
        '    public static float getAlarmVolumeFloat(Context c) {'
    )
])

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        '    private void startServiceAlarmPlayback(String type, int value, boolean quiet) {\n'
        '        stopServiceAlarmPlayback();\n'
        '        if (quiet) return;',
        '    private void startServiceAlarmPlayback(String type, int value, boolean quiet) {\n'
        '        stopServiceAlarmPlayback();\n'
        '        final boolean dndQuiet = Prefs.isDndSyncedQuiet(this);\n'
        '        if (quiet && !dndQuiet) return;'
    ),
    (
        '                final float maxVol = Prefs.getAlarmVolumeFloat(this);\n'
        '                boolean rising = prefs.getBoolean(Prefs.RISING_VOLUME, true);',
        '                final float maxVol = Prefs.getEffectiveAlarmVolumeFloat(this);\n'
        '                boolean rising = !dndQuiet && prefs.getBoolean(Prefs.RISING_VOLUME, true);'
    ),
    (
        'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(this));',
        'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getEffectiveVoiceVolumeFloat(this));'
    )
])

aa_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
aa_txt = aa_p.read_text(encoding="utf-8")
aa_txt = aa_txt.replace("Prefs.getAlarmVolumeFloat(AlarmActivity.this)", "Prefs.getEffectiveAlarmVolumeFloat(AlarmActivity.this)")
aa_txt = aa_txt.replace("Prefs.getVoiceVolumeFloat(AlarmActivity.this)", "Prefs.getEffectiveVoiceVolumeFloat(AlarmActivity.this)")
aa_p.write_text(aa_txt, encoding="utf-8")

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v14.0", "Material You v15.0")

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private BottomNavigationView bottomNavView;",
        "private BottomNavigationView bottomNavView;\n"
        "    private int lastMainTabId = R.id.nav_monitor;"
    )
])
ma_txt = ma_p.read_text(encoding="utf-8")

old_top_profile = """        topProfileAvatar = createCircularAvatarView(dp(32));
        topProfileAvatar.setOnClickListener(v -> openSettingsTab());
        LinearLayout.LayoutParams tpaLp = new LinearLayout.LayoutParams(dp(32), dp(32));
        tpaLp.rightMargin = dp(6);
        topBar.addView(topProfileAvatar, tpaLp);

        MaterialButton testTopBtn = new MaterialButton(this);"""

assert old_top_profile in ma_txt, "old_top_profile not found"
ma_txt = ma_txt.replace(old_top_profile, "        MaterialButton testTopBtn = new MaterialButton(this);", 1)

old_settings_btn = """        topBar.addView(testTopBtn, tlp);

        settingsTopBtn = new MaterialButton(this);
        settingsTopBtn.setText("⚙");
        settingsTopBtn.setTextSize(15f);
        settingsTopBtn.setBackgroundTintList(ColorStateList.valueOf(bgTile));
        settingsTopBtn.setTextColor(textPrimary);
        settingsTopBtn.setCornerRadius(dp(20));
        settingsTopBtn.setMinWidth(0);
        settingsTopBtn.setMinimumWidth(0);
        settingsTopBtn.setPadding(dp(10), dp(2), dp(10), dp(2));
        settingsTopBtn.setContentDescription(tr("सेटिंग्स", "Settings"));
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(dp(38), dp(36));
        slp.leftMargin = dp(6);
        settingsTopBtn.setOnClickListener(v -> openSettingsTab());
        topBar.addView(settingsTopBtn, slp);
        shell.addView(topBar);"""

new_google_avatar = """        topBar.addView(testTopBtn, tlp);

        topProfileAvatar = createCircularAvatarView(dp(36));
        topProfileAvatar.setContentDescription(tr("प्रोफ़ाइल और सभी सेटिंग्स", "Profile & All Settings"));
        topProfileAvatar.setOnClickListener(v -> {
            if (currentTabId == R.id.nav_settings) {
                returnFromSettingsTab();
            } else {
                openSettingsTab();
            }
        });
        LinearLayout.LayoutParams tpaLp = new LinearLayout.LayoutParams(dp(36), dp(36));
        tpaLp.leftMargin = dp(8);
        topBar.addView(topProfileAvatar, tpaLp);
        shell.addView(topBar);"""

assert old_settings_btn in ma_txt, "old_settings_btn not found"
ma_txt = ma_txt.replace(old_settings_btn, new_google_avatar, 1)

ma_txt = ma_txt.replace(
    "            int id = item.getItemId();\n            currentTabId = id;",
    "            int id = item.getItemId();\n            currentTabId = id;\n            if (id != R.id.nav_settings) lastMainTabId = id;",
    1
)

old_upd_style = """    private void updateSettingsTopBtnStyle(boolean active) {
        if (settingsTopBtn == null) return;
        settingsTopBtn.setBackgroundTintList(ColorStateList.valueOf(active ? primaryContainer : bgTile));
        settingsTopBtn.setTextColor(active ? onPrimaryContainer : textPrimary);
    }"""

new_upd_style = """    private void returnFromSettingsTab() {
        int target = (lastMainTabId == R.id.nav_settings) ? R.id.nav_monitor : lastMainTabId;
        if (bottomNavView != null) {
            bottomNavView.setSelectedItemId(target);
        }
    }

    private void updateSettingsTopBtnStyle(boolean active) {
        if (topProfileAvatar == null) return;
        GradientDrawable bg = new GradientDrawable();
        bg.setShape(GradientDrawable.OVAL);
        bg.setColor(primaryContainer);
        bg.setStroke(active ? dp(2) : dp(1), active ? accentPrimary : strokeClr);
        topProfileAvatar.setBackground(bg);
    }"""

assert old_upd_style in ma_txt, "old_upd_style not found"
ma_txt = ma_txt.replace(old_upd_style, new_upd_style, 1)

dnd_sw_anchor = "Prefs.QUIET_AUTO_SYNC_DND, this::refreshStats);"
assert dnd_sw_anchor in ma_txt, "dnd_sw_anchor not found"
m_dnd_card = re.search(r'addSwitchRow\(\s*(\w+)\s*,[^;]*?Prefs\.QUIET_AUTO_SYNC_DND,\s*this::refreshStats\);', ma_txt, re.S)
assert m_dnd_card is not None, "m_dnd_card not found"
dnd_card_var = m_dnd_card.group(1)
dnd_slider_insert = (
    m_dnd_card.group(0)
    + f'\n        addRangePercentSliderRow({dnd_card_var},\n'
    + '                tr("🔉 DND / स्लीप मोड अधिकतम अलार्म वॉल्यूम", "🔉 DND / Sleep Mode Max Alarm Volume"),\n'
    + '                Prefs.DND_MAX_VOLUME, 5, 60, 5, 25);\n'
    + f'        TextView dndLiveHint = new TextView(this);\n'
    + '        dndLiveHint.setTextSize(11f);\n'
    + '        dndLiveHint.setTextColor(Prefs.isSystemDndOrSleepActive(this) ? accentPrimary : textSub);\n'
    + '        dndLiveHint.setPadding(0, 0, 0, dp(4));\n'
    + '        dndLiveHint.setText(Prefs.isSystemDndOrSleepActive(this)\n'
    + '                ? tr("🌙 फोन DND / स्लीप मोड अभी सक्रिय है — अलार्म धीमे वॉल्यूम पर ही बजेगा", "🌙 Phone DND / Sleep Mode is currently ACTIVE — alarm stays capped at low volume")\n'
    + '                : tr("ℹ️ DND चालू होने पर अलार्म धीरे से बढ़कर तेज़ नहीं होगा, चुने गए % पर ही सीमित रहेगा", "ℹ️ When DND is ON, alarm will NOT ramp up and stays capped at your selected %"));\n'
    + f'        {dnd_card_var}.addView(dndLiveHint);'
)
ma_txt = ma_txt[:m_dnd_card.start()] + dnd_slider_insert + ma_txt[m_dnd_card.end():]

ba_idx = ma_txt.index("private View buildAlarmsTab()")
m_ba = re.search(r'\n([ \t]*LinearLayout \w+ = addCard\(col,)', ma_txt[ba_idx:ba_idx + 1500])
assert m_ba is not None, "First addCard(col, not found in buildAlarmsTab"
ba_ins = ba_idx + m_ba.start() + 1
alarms_quick_bar = """
        LinearLayout alarmPresetBar = new LinearLayout(this);
        alarmPresetBar.setOrientation(LinearLayout.HORIZONTAL);
        alarmPresetBar.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams apbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        apbLp.bottomMargin = dp(8);

        alarmPresetBar.addView(makeQuickChip(tr("☀️ दिन 85%", "☀️ Day 85%"), v -> {
            prefs.edit()
                    .putInt(Prefs.TARGET_PERCENT, 85)
                    .putInt(Prefs.ALARM_VOLUME, 100)
                    .putBoolean(Prefs.MONITOR_ENABLED, true)
                    .apply();
            Toast.makeText(this, tr("दिन मोड लागू (टारगेट 85%, फुल वॉल्यूम)", "Day preset applied (Target 85%, Full Vol)"), Toast.LENGTH_SHORT).show();
            recreate();
        }));
        alarmPresetBar.addView(makeQuickChip(tr("🌙 रात 80%", "🌙 Night 80%"), v -> {
            prefs.edit()
                    .putInt(Prefs.TARGET_PERCENT, 80)
                    .putBoolean(Prefs.QUIET_AUTO_SYNC_DND, true)
                    .putInt(Prefs.DND_MAX_VOLUME, 20)
                    .apply();
            Toast.makeText(this, tr("रात सुरक्षित मोड लागू (80% • DND मैक्स 20%)", "Night Safe preset applied (80% • DND Max 20%)"), Toast.LENGTH_SHORT).show();
            recreate();
        }));
        alarmPresetBar.addView(makeQuickChip(tr("🔋 फुल 100%", "🔋 Full 100%"), v -> {
            prefs.edit()
                    .putInt(Prefs.TARGET_PERCENT, 100)
                    .putBoolean(Prefs.FULL_CHARGE_ALARM, true)
                    .apply();
            Toast.makeText(this, tr("फुल 100% मोड लागू", "Full 100% preset applied"), Toast.LENGTH_SHORT).show();
            recreate();
        }));
        alarmPresetBar.addView(makeExpandToggleChip(col));
        android.widget.HorizontalScrollView apHsv = new android.widget.HorizontalScrollView(this);
        apHsv.setHorizontalScrollBarEnabled(false);
        apHsv.addView(alarmPresetBar);
        col.addView(apHsv, apbLp);
"""
ma_txt = ma_txt[:ba_ins] + alarms_quick_bar + ma_txt[ba_ins:]

bsaf_idx = ma_txt.index("private View buildSafetyTab()")
m_bsaf = re.search(r'\n([ \t]*LinearLayout \w+ = addCard\(col,)', ma_txt[bsaf_idx:bsaf_idx + 1500])
assert m_bsaf is not None, "First addCard(col, not found in buildSafetyTab"
bsaf_ins = bsaf_idx + m_bsaf.start() + 1
safety_quick_bar = """
        LinearLayout safetyQuickBar = new LinearLayout(this);
        safetyQuickBar.setOrientation(LinearLayout.HORIZONTAL);
        safetyQuickBar.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams sqbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sqbLp.bottomMargin = dp(8);

        boolean pubOn = prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);
        safetyQuickBar.addView(makeQuickChip(
                pubOn ? tr("🛡️ पब्लिक गार्ड: चालू ✓", "🛡️ Public Guard: ON ✓") : tr("🛡️ पब्लिक गार्ड चालू करें", "🛡️ Enable Public Guard"),
                v -> {
                    boolean nextOn = !(prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false) && prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false));
                    prefs.edit()
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, nextOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, nextOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .apply();
                    Toast.makeText(this,
                            nextOn ? tr("पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन + लॉक-ओनली)", "Public Guard ON (Anti-Theft + Motion + Lock-Only)")
                                   : tr("पब्लिक गार्ड बंद किया गया", "Public Guard turned OFF"),
                            Toast.LENGTH_SHORT).show();
                    recreate();
                }));
        safetyQuickBar.addView(makeExpandToggleChip(col));
        android.widget.HorizontalScrollView sqHsv = new android.widget.HorizontalScrollView(this);
        sqHsv.setHorizontalScrollBarEnabled(false);
        sqHsv.addView(safetyQuickBar);
        col.addView(sqHsv, sqbLp);
"""
ma_txt = ma_txt[:bsaf_ins] + safety_quick_bar + ma_txt[bsaf_ins:]

bh_idx = ma_txt.index("private View buildHistoryTab()")
bh_kpi_add = ma_txt.find("histChargingContainer.addView(kpiRow", bh_idx)
assert bh_kpi_add != -1, "histChargingContainer.addView(kpiRow not found"
bh_kpi_end = ma_txt.find(";\n", bh_kpi_add) + 2
hist_quick_bar = """        LinearLayout histQuickRow = new LinearLayout(this);
        histQuickRow.setOrientation(LinearLayout.HORIZONTAL);
        histQuickRow.setGravity(Gravity.END | Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams hqrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hqrLp.bottomMargin = dp(6);
        TextView histSecLabel = new TextView(this);
        histSecLabel.setText(tr("विश्लेषण और सेशन रिपोर्ट", "Analytics & Session Reports"));
        histSecLabel.setTextSize(12f);
        histSecLabel.setTypeface(Typeface.DEFAULT_BOLD);
        histSecLabel.setTextColor(textSub);
        histQuickRow.addView(histSecLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        histQuickRow.addView(makeExpandToggleChip(histChargingContainer));
        histChargingContainer.addView(histQuickRow, hqrLp);
"""
ma_txt = ma_txt[:bh_kpi_end] + hist_quick_bar + ma_txt[bh_kpi_end:]

bset_idx = ma_txt.index("private View buildSettingsTab()")
m_bset = re.search(r'\n([ \t]*LinearLayout \w+ = addCard\(col,)', ma_txt[bset_idx:bset_idx + 1500])
assert m_bset is not None, "First addCard(col, not found in buildSettingsTab"
bset_ins = bset_idx + m_bset.start() + 1
settings_header_bar = """
        LinearLayout setTopRow = new LinearLayout(this);
        setTopRow.setOrientation(LinearLayout.HORIZONTAL);
        setTopRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams strLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        strLp.bottomMargin = dp(8);

        setTopRow.addView(makeQuickChip(tr("← वापस", "← Back"), v -> returnFromSettingsTab()));
        TextView setTitle = new TextView(this);
        setTitle.setText(tr("प्रोफ़ाइल और सभी सेटिंग्स", "Profile & All Settings"));
        setTitle.setTextSize(14f);
        setTitle.setTypeface(Typeface.DEFAULT_BOLD);
        setTitle.setTextColor(textPrimary);
        setTitle.setPadding(dp(6), 0, dp(6), 0);
        setTopRow.addView(setTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        setTopRow.addView(makeExpandToggleChip(col));
        col.addView(setTopRow, strLp);
"""
ma_txt = ma_txt[:bset_ins] + settings_header_bar + ma_txt[bset_ins:]

ma_txt = ma_txt.replace(
    "    private void addPercentSliderRow(LinearLayout parent, String title, String prefKey, int defaultPct) {",
    "    private void addRangePercentSliderRow(LinearLayout parent, String title, String prefKey, int minPct, int maxPct, int step, int defaultPct) {\n"
    "        LinearLayout row = new LinearLayout(this);\n"
    "        row.setOrientation(LinearLayout.HORIZONTAL);\n"
    "        row.setGravity(Gravity.CENTER_VERTICAL);\n"
    "        row.setPadding(0, dp(6), 0, dp(2));\n"
    "        TextView label = new TextView(this);\n"
    "        label.setText(title);\n"
    "        label.setTextSize(12.5f);\n"
    "        label.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        label.setTextColor(textPrimary);\n"
    "        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));\n"
    "        int rawCur = prefs.getInt(prefKey, defaultPct);\n"
    "        int snapped = Math.max(minPct, Math.min(maxPct, Math.round(rawCur / (float) step) * step));\n"
    "        TextView valTv = new TextView(this);\n"
    "        valTv.setText(snapped + \"%\");\n"
    "        valTv.setTextSize(12.5f);\n"
    "        valTv.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        valTv.setTextColor(accentPrimary);\n"
    "        row.addView(valTv);\n"
    "        parent.addView(row);\n"
    "        Slider slider = new Slider(this);\n"
    "        slider.setValueFrom((float) minPct);\n"
    "        slider.setValueTo((float) maxPct);\n"
    "        slider.setStepSize((float) step);\n"
    "        slider.setValue((float) snapped);\n"
    "        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));\n"
    "        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));\n"
    "        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));\n"
    "        slider.addOnChangeListener((s, value, fromUser) -> {\n"
    "            int v = Math.max(minPct, Math.min(maxPct, Math.round(value)));\n"
    "            valTv.setText(v + \"%\");\n"
    "            prefs.edit().putInt(prefKey, v).apply();\n"
    "        });\n"
    "        parent.addView(slider);\n"
    "    }\n\n"
    "    private TextView makeQuickChip(String label, View.OnClickListener onClick) {\n"
    "        TextView tv = new TextView(this);\n"
    "        tv.setText(label);\n"
    "        tv.setTextSize(11f);\n"
    "        tv.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        tv.setTextColor(onPrimaryContainer);\n"
    "        tv.setPadding(dp(10), dp(6), dp(10), dp(6));\n"
    "        GradientDrawable bg = new GradientDrawable();\n"
    "        bg.setCornerRadius(dp(16));\n"
    "        bg.setColor(primaryContainer);\n"
    "        tv.setBackground(bg);\n"
    "        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(\n"
    "                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);\n"
    "        lp.rightMargin = dp(6);\n"
    "        tv.setLayoutParams(lp);\n"
    "        tv.setOnClickListener(onClick);\n"
    "        return tv;\n"
    "    }\n\n"
    "    private TextView makeExpandToggleChip(LinearLayout container) {\n"
    "        final boolean[] allOpen = new boolean[]{false};\n"
    "        TextView tv = new TextView(this);\n"
    "        tv.setText(tr(\"सभी खोलें ▼\", \"Expand All ▼\"));\n"
    "        tv.setTextSize(11f);\n"
    "        tv.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        tv.setTextColor(accentPrimary);\n"
    "        tv.setPadding(dp(10), dp(6), dp(10), dp(6));\n"
    "        GradientDrawable bg = new GradientDrawable();\n"
    "        bg.setCornerRadius(dp(16));\n"
    "        bg.setColor(bgTile);\n"
    "        bg.setStroke(dp(1), strokeClr);\n"
    "        tv.setBackground(bg);\n"
    "        tv.setOnClickListener(v -> {\n"
    "            allOpen[0] = !allOpen[0];\n"
    "            setAllCollapsibleExpanded(container, allOpen[0]);\n"
    "            tv.setText(allOpen[0] ? tr(\"सभी बंद करें ▲\", \"Collapse All ▲\") : tr(\"सभी खोलें ▼\", \"Expand All ▼\"));\n"
    "        });\n"
    "        return tv;\n"
    "    }\n\n"
    "    private void setAllCollapsibleExpanded(LinearLayout container, boolean expand) {\n"
    "        if (container == null) return;\n"
    "        try {\n"
    "            if (DeviceCompat.isSafeForTransitions(this)) {\n"
    "                android.transition.TransitionManager.beginDelayedTransition(container);\n"
    "            }\n"
    "        } catch (Exception ignored) {}\n"
    "        for (int i = 0; i < container.getChildCount(); i++) {\n"
    "            LinearLayout card = findCollapsibleInner(container.getChildAt(i));\n"
    "            if (card == null || card.getChildCount() < 2) continue;\n"
    "            View first = card.getChildAt(0);\n"
    "            View body = card.getChildAt(1);\n"
    "            View arrow = first.findViewWithTag(\"CARD_ARROW\");\n"
    "            body.setVisibility(expand ? View.VISIBLE : View.GONE);\n"
    "            if (arrow instanceof TextView) {\n"
    "                ((TextView) arrow).setText(expand ? \"▲\" : \"▼\");\n"
    "            }\n"
    "        }\n"
    "    }\n\n"
    "    private void addPercentSliderRow(LinearLayout parent, String title, String prefKey, int defaultPct) {",
    1
)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v15.0 Google-Apps UI + DND Capped Volume + Smart UX patches applied cleanly!")
EOF_V15
