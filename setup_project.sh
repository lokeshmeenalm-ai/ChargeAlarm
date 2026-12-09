#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V12'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:200]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

def ensure_import(path_str, imp_line):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    if imp_line not in txt:
        anchor = "import android.content.Context;"
        if anchor not in txt:
            anchor = "import android.os.Bundle;"
        txt = txt.replace(anchor, anchor + "\n" + imp_line, 1)
        p.write_text(txt, encoding="utf-8")

patch_file("app/build.gradle", [
    ("versionCode 16", "versionCode 17"),
    ("versionName '11.0'", "versionName '12.0'")
])

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String AMOLED_DARK_MODE = "amoled_dark_mode";',
        'public static final String AMOLED_DARK_MODE = "amoled_dark_mode";\n'
        '    public static final String ALARM_VOLUME = "alarm_volume";\n'
        '    public static final String VOICE_VOLUME = "voice_volume";'
    ),
    (
        'if (!p.contains(AMOLED_DARK_MODE)) e.putBoolean(AMOLED_DARK_MODE, false);',
        'if (!p.contains(AMOLED_DARK_MODE)) e.putBoolean(AMOLED_DARK_MODE, false);\n'
        '        if (!p.contains(ALARM_VOLUME)) e.putInt(ALARM_VOLUME, 100);\n'
        '        if (!p.contains(VOICE_VOLUME)) e.putInt(VOICE_VOLUME, 100);'
    ),
    (
        'public static boolean isHindi(Context c) {',
        'public static float getAlarmVolumeFloat(Context c) {\n'
        '        try {\n'
        '            int v = get(c).getInt(ALARM_VOLUME, 100);\n'
        '            return Math.max(0.1f, Math.min(1.0f, v / 100f));\n'
        '        } catch (Exception e) { return 1.0f; }\n'
        '    }\n\n'
        '    public static float getVoiceVolumeFloat(Context c) {\n'
        '        try {\n'
        '            int v = get(c).getInt(VOICE_VOLUME, 100);\n'
        '            return Math.max(0.1f, Math.min(1.0f, v / 100f));\n'
        '        } catch (Exception e) { return 1.0f; }\n'
        '    }\n\n'
        '    public static boolean isHindi(Context c) {'
    )
])

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        '                boolean rising = prefs.getBoolean(Prefs.RISING_VOLUME, true);\n'
        '                if (rising) {\n'
        '                    svcPlayer.setVolume(0.25f, 0.25f);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(0.6f, 0.6f); } catch (Exception ignored) {} }, 2500L);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(1.0f, 1.0f); } catch (Exception ignored) {} }, 5500L);\n'
        '                } else {\n'
        '                    svcPlayer.setVolume(1.0f, 1.0f);\n'
        '                }',
        '                final float maxVol = Prefs.getAlarmVolumeFloat(this);\n'
        '                boolean rising = prefs.getBoolean(Prefs.RISING_VOLUME, true);\n'
        '                if (rising) {\n'
        '                    svcPlayer.setVolume(maxVol * 0.25f, maxVol * 0.25f);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(maxVol * 0.6f, maxVol * 0.6f); } catch (Exception ignored) {} }, 2500L);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(maxVol, maxVol); } catch (Exception ignored) {} }, 5500L);\n'
        '                } else {\n'
        '                    svcPlayer.setVolume(maxVol, maxVol);\n'
        '                }'
    ),
    (
        'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f);',
        'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(this));'
    )
])

aa_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
aa_txt = aa_p.read_text(encoding="utf-8")
aa_txt = re.sub(
    r'(\b(?:player|mp|mediaPlayer)\.setVolume\()([0-9.]+f?)\s*,\s*([0-9.]+f?)\)',
    r'\1(\2) * Prefs.getAlarmVolumeFloat(AlarmActivity.this), (\3) * Prefs.getAlarmVolumeFloat(AlarmActivity.this))',
    aa_txt
)
aa_txt = aa_txt.replace(
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)',
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(AlarmActivity.this))'
)
aa_txt = aa_txt.replace(
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1f)',
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(AlarmActivity.this))'
)
aa_p.write_text(aa_txt, encoding="utf-8")

vg_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceGuideManager.java")
vg_txt = vg_p.read_text(encoding="utf-8")
vg_txt = vg_txt.replace("v11.0", "v12.0")
vg_txt = vg_txt.replace(
    'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f);',
    'params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(appCtx));'
)
vg_p.write_text(vg_txt, encoding="utf-8")

va_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java")
va_txt = va_p.read_text(encoding="utf-8")
m_va_ctx = re.search(r'final\s+Context\s+(\w+)\s*=', va_txt)
va_ctx_var = m_va_ctx.group(1) if m_va_ctx else "app"
if not m_va_ctx:
    m_va_ctx2 = re.search(r'public static void speak(?:Now|Once)?\(\s*Context\s+(\w+)', va_txt)
    if m_va_ctx2:
        va_ctx_var = m_va_ctx2.group(1)

va_txt = va_txt.replace(
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)',
    f'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat({va_ctx_var}))'
)
va_txt = va_txt.replace(
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1f)',
    f'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat({va_ctx_var}))'
)
if 'KEY_PARAM_VOLUME' not in va_txt and '.speak(' in va_txt:
    va_txt = re.sub(
        r'(\w+)\.speak\(([^,]+),\s*TextToSpeech\.QUEUE_FLUSH,\s*null,\s*([^)]+)\)',
        rf'{{ android.os.Bundle _vb = new android.os.Bundle(); _vb.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat({va_ctx_var})); \1.speak(\2, TextToSpeech.QUEUE_FLUSH, _vb, \3); }}',
        va_txt
    )
va_p.write_text(va_txt, encoding="utf-8")

ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.content.res.ColorStateList;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import com.google.android.material.slider.Slider;")

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v11.0", "Material You v12.0")

ma_txt = ma_txt.replace(
    "DeviceCompat.isLowSpecDevice(this) ? dp(176) : dp(210)",
    "DeviceCompat.isLowSpecDevice(this) ? dp(156) : dp(182)",
    1
)

ma_txt = ma_txt.replace(
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)',
    'putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(MainActivity.this))'
)
ma_txt = re.sub(
    r'(\b\w*[Tt]ts\w*\.speak\()([^,]+),\s*(TextToSpeech\.QUEUE_FLUSH),\s*null,\s*([^)]+)\)',
    r'\1\2, \3, makeVoiceVolumeBundle(), \4)',
    ma_txt
)

m_rising = re.search(
    r'(addSwitchRow\(\s*(\w+)\s*,[^;]*?Prefs\.RISING_VOLUME[^;]*?\);)',
    ma_txt,
    re.S
)
assert m_rising is not None, "RISING_VOLUME switch not found in MainActivity.java"
alarm_card_var = m_rising.group(2)
alarm_vol_code = (
    m_rising.group(1)
    + f'\n        addPercentSliderRow({alarm_card_var}, tr("🔊 अलार्म वॉल्यूम", "🔊 Alarm Volume"), Prefs.ALARM_VOLUME, 100);'
)
ma_txt = ma_txt[:m_rising.start()] + alarm_vol_code + ma_txt[m_rising.end():]

bs_idx = ma_txt.index("private View buildSettingsTab()")
m_pitch = re.search(r'(?:Prefs\.[A-Z_]*PITCH\b|"पिच|"Pitch)', ma_txt[bs_idx:])
assert m_pitch is not None, "Pitch anchor not found in buildSettingsTab"
vp_pos = bs_idx + m_pitch.start()
m_vadd = re.search(r'(\w+)\.addView\([^;]+;\s*\n', ma_txt[vp_pos:vp_pos + 1500])
assert m_vadd is not None, "Voice card addView after Pitch not found"
voice_card_var = m_vadd.group(1)
ins_pos = vp_pos + m_vadd.end()
m_vadd2 = re.search(rf'\b{re.escape(voice_card_var)}\.addView\([^;]+;\s*\n', ma_txt[ins_pos:ins_pos + 800])
if m_vadd2 and ("Slider" in ma_txt[ins_pos:ins_pos + m_vadd2.end()] or "createSlider" in ma_txt[ins_pos:ins_pos + m_vadd2.end()]):
    ins_pos = ins_pos + m_vadd2.end()
tts_vol_code = (
    f'        addPercentSliderRow({voice_card_var}, tr("🔊 आवाज़ का वॉल्यूम (टीटीएस वॉल्यूम)", "🔊 Voice Volume (TTS Volume)"), Prefs.VOICE_VOLUME, 100);\n'
)
ma_txt = ma_txt[:ins_pos] + tts_vol_code + ma_txt[ins_pos:]

m_addcard = re.search(
    r'(private LinearLayout addCard\(LinearLayout (\w+),\s*int (\w+),\s*int (\w+),\s*int (\w+)\)\s*\{)',
    ma_txt
)
assert m_addcard is not None, "addCard signature not found"
p_h, p_v, m_b = m_addcard.group(3), m_addcard.group(4), m_addcard.group(5)
compact_guard = (
    m_addcard.group(1)
    + f'\n        {p_h} = Math.min({p_h}, dp(14));'
    + f'\n        {p_v} = Math.min({p_v}, dp(11));'
    + f'\n        {m_b} = Math.min({m_b}, dp(8));'
)
ma_txt = ma_txt[:m_addcard.start()] + compact_guard + ma_txt[m_addcard.end():]

m_hdr = re.search(
    r'private void addCardHeader\(LinearLayout \w+,\s*String \w+,\s*String \w+\)\s*\{.*?\n    \}',
    ma_txt,
    re.S
)
assert m_hdr is not None, "addCardHeader method not found"
new_add_card_header = """private void addCardHeader(LinearLayout card, String title, String sub) {
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setTag("CARD_HEADER");
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);
        headerRow.setPadding(0, dp(1), 0, dp(2));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        if (sub != null && !sub.isEmpty()) {
            TextView s = new TextView(this);
            s.setText(sub);
            s.setTextSize(11.5f);
            s.setTextColor(textSub);
            s.setPadding(0, dp(1), 0, 0);
            textCol.addView(s);
        }

        headerRow.addView(textCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView arrow = new TextView(this);
        arrow.setTag("CARD_ARROW");
        arrow.setText("▾");
        arrow.setTextSize(18f);
        arrow.setTypeface(Typeface.DEFAULT_BOLD);
        arrow.setTextColor(accentPrimary);
        arrow.setPadding(dp(10), 0, dp(2), 0);
        arrow.setVisibility(View.GONE);
        headerRow.addView(arrow);

        card.addView(headerRow, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
    }"""
ma_txt = ma_txt[:m_hdr.start()] + new_add_card_header + ma_txt[m_hdr.end():]

def inject_collapsible_before_return(src, method_sig, container_expr, default_expanded):
    m_start = src.find(method_sig)
    assert m_start != -1, f"{method_sig} not found"
    ret_pat = "        sv.addView(col);\n        return sv;"
    r_pos = src.find(ret_pat, m_start)
    if r_pos == -1:
        ret_pat = "        return sv;"
        r_pos = src.find(ret_pat, m_start)
    assert r_pos != -1, f"return sv not found in {method_sig}"
    call_line = f"        applyCollapsibleLayout({container_expr}, {default_expanded});\n"
    return src[:r_pos] + call_line + src[r_pos:]

ma_txt = inject_collapsible_before_return(ma_txt, "private View buildAlarmsTab()", "col", 1)
ma_txt = inject_collapsible_before_return(ma_txt, "private View buildSafetyTab()", "col", 1)
ma_txt = inject_collapsible_before_return(ma_txt, "private View buildHistoryTab()", "histChargingContainer", 1)
ma_txt = inject_collapsible_before_return(ma_txt, "private View buildSettingsTab()", "col", 1)

helper_anchor = "    private File getProfileAvatarFile() {"
assert helper_anchor in ma_txt, "helper_anchor not found in MainActivity.java"
new_v12_helpers = """    private Bundle makeVoiceVolumeBundle() {
        Bundle b = new Bundle();
        b.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Prefs.getVoiceVolumeFloat(this));
        return b;
    }

    private void addPercentSliderRow(LinearLayout parent, String title, String prefKey, int defaultPct) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(8), 0, dp(2));

        TextView label = new TextView(this);
        label.setText(title);
        label.setTextSize(13f);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        label.setTextColor(textPrimary);
        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        int rawCur = prefs.getInt(prefKey, defaultPct);
        int snapped = Math.max(10, Math.min(100, Math.round(rawCur / 5f) * 5));
        TextView valTv = new TextView(this);
        valTv.setText(snapped + "%");
        valTv.setTextSize(13f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(accentPrimary);
        row.addView(valTv);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(10f);
        slider.setValueTo(100f);
        slider.setStepSize(5f);
        slider.setValue((float) snapped);
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.addOnChangeListener((s, value, fromUser) -> {
            int v = Math.max(10, Math.min(100, Math.round(value)));
            valTv.setText(v + "%");
            prefs.edit().putInt(prefKey, v).apply();
        });
        parent.addView(slider);
    }

    private void applyCollapsibleLayout(LinearLayout container, int defaultExpandedCount) {
        if (container == null) return;
        int collapsibleIdx = 0;
        for (int i = 0; i < container.getChildCount(); i++) {
            View child = container.getChildAt(i);
            if (!(child instanceof LinearLayout)) continue;
            LinearLayout card = (LinearLayout) child;
            if (card.getChildCount() < 2) continue;
            View first = card.getChildAt(0);
            if (first == null || !"CARD_HEADER".equals(first.getTag())) continue;

            View arrowView = first.findViewWithTag("CARD_ARROW");
            LinearLayout bodyBox = new LinearLayout(this);
            bodyBox.setOrientation(LinearLayout.VERTICAL);
            bodyBox.setPadding(0, dp(6), 0, 0);

            java.util.List<View> toMove = new java.util.ArrayList<>();
            java.util.List<android.view.ViewGroup.LayoutParams> lps = new java.util.ArrayList<>();
            for (int c = 1; c < card.getChildCount(); c++) {
                View v = card.getChildAt(c);
                toMove.add(v);
                lps.add(v.getLayoutParams());
            }
            for (int c = card.getChildCount() - 1; c >= 1; c--) {
                card.removeViewAt(c);
            }
            for (int k = 0; k < toMove.size(); k++) {
                if (lps.get(k) != null) bodyBox.addView(toMove.get(k), lps.get(k));
                else bodyBox.addView(toMove.get(k));
            }

            boolean expanded = collapsibleIdx < defaultExpandedCount;
            collapsibleIdx++;
            bodyBox.setVisibility(expanded ? View.VISIBLE : View.GONE);
            card.addView(bodyBox, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            if (arrowView instanceof TextView) {
                arrowView.setVisibility(View.VISIBLE);
                ((TextView) arrowView).setText(expanded ? "▾" : "▸");
            }
            first.setClickable(true);
            first.setOnClickListener(v -> {
                boolean nowOpen = bodyBox.getVisibility() != View.VISIBLE;
                bodyBox.setVisibility(nowOpen ? View.VISIBLE : View.GONE);
                if (arrowView instanceof TextView) {
                    ((TextView) arrowView).setText(nowOpen ? "▾" : "▸");
                }
            });
        }
    }

"""
ma_txt = ma_txt.replace(helper_anchor, new_v12_helpers + helper_anchor, 1)
ma_p.write_text(ma_txt, encoding="utf-8")

print("All v12.0 patches applied cleanly!")
EOF_V12
