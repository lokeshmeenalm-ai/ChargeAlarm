#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V11'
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
    ("versionCode 15", "versionCode 16"),
    ("versionName '10.0'", "versionName '11.0'")
])

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String GUIDED_MODE_ENABLED = "guided_mode_enabled";',
        'public static final String GUIDED_MODE_ENABLED = "guided_mode_enabled";\n'
        '    public static final String PROFILE_PERSONAL_VOICE = "profile_personal_voice";\n'
        '    public static final String CUSTOM_PLUG_GREETING = "custom_plug_greeting";\n'
        '    public static final String CUSTOM_UNPLUG_GREETING = "custom_unplug_greeting";\n'
        '    public static final String THEME_PALETTE = "theme_palette";\n'
        '    public static final String AMOLED_DARK_MODE = "amoled_dark_mode";'
    ),
    (
        'if (!p.contains(GUIDED_MODE_ENABLED)) e.putBoolean(GUIDED_MODE_ENABLED, false);',
        'if (!p.contains(GUIDED_MODE_ENABLED)) e.putBoolean(GUIDED_MODE_ENABLED, false);\n'
        '        if (!p.contains(PROFILE_PERSONAL_VOICE)) e.putBoolean(PROFILE_PERSONAL_VOICE, true);\n'
        '        if (!p.contains(CUSTOM_PLUG_GREETING)) e.putString(CUSTOM_PLUG_GREETING, "");\n'
        '        if (!p.contains(CUSTOM_UNPLUG_GREETING)) e.putString(CUSTOM_UNPLUG_GREETING, "");\n'
        '        if (!p.contains(THEME_PALETTE)) e.putInt(THEME_PALETTE, 0);\n'
        '        if (!p.contains(AMOLED_DARK_MODE)) e.putBoolean(AMOLED_DARK_MODE, false);'
    ),
    (
        'SharedPreferences p = get(c);\n'
        '            String raw = p.getString(USER_NAME, "");',
        'SharedPreferences p = get(c);\n'
        '            if (!p.getBoolean(PROFILE_PERSONAL_VOICE, true)) return "";\n'
        '            String raw = p.getString(USER_NAME, "");'
    )
])

va_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java")
va_txt = va_p.read_text(encoding="utf-8")

if "public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {" in va_txt:
    va_txt = va_txt.replace(
        "public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {",
        "public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {\n"
        "        String base = connectedTextBody(c, etaTarget, targetPct, etaFull);\n"
        "        if (c != null && Prefs.get(c).getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true)) {\n"
        "            String custom = Prefs.get(c).getString(Prefs.CUSTOM_PLUG_GREETING, \"\").trim();\n"
        "            if (!custom.isEmpty()) return withGreeting(c, custom);\n"
        "        }\n"
        "        return withGreeting(c, base);\n"
        "    }\n\n"
        "    private static String connectedTextBody(Context c, int etaTarget, int targetPct, int etaFull) {",
        1
    )

va_txt, n_disc = re.subn(
    r'public static String disconnectedText\(Context c\)\s*\{\s*return withGreeting\(c,\s*([^;]+)\);',
    'public static String disconnectedText(Context c) {\n'
    '        if (c != null && Prefs.get(c).getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true)) {\n'
    '            String custom = Prefs.get(c).getString(Prefs.CUSTOM_UNPLUG_GREETING, "").trim();\n'
    '            if (!custom.isEmpty()) return withGreeting(c, custom);\n'
    '        }\n'
    '        return withGreeting(c, \\1);',
    va_txt,
    count=1
)
assert n_disc == 1, "disconnectedText pattern not matched in VoiceAnnouncer.java"
va_p.write_text(va_txt, encoding="utf-8")

ch_p = pathlib.Path("app/src/main/java/com/chargealarm/app/ChargeHistoryStore.java")
ch_txt = ch_p.read_text(encoding="utf-8")
last_brace = ch_txt.rfind("}")
assert last_brace != -1, "ChargeHistoryStore closing brace not found"

alerts_store_code = """
    private static final String KEY_ALERTS = "security_alerts";

    public void addSecurityAlert(String type, int batteryPct) {
        try {
            JSONArray oldArr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            JSONArray newArr = new JSONArray();
            JSONObject obj = new JSONObject();
            obj.put("t", System.currentTimeMillis());
            obj.put("type", type == null ? "alert" : type);
            obj.put("pct", batteryPct);
            newArr.put(obj);
            int limit = Math.min(oldArr.length(), 79);
            for (int i = 0; i < limit; i++) {
                newArr.put(oldArr.get(i));
            }
            prefs.edit().putString(KEY_ALERTS, newArr.toString()).apply();
        } catch (Exception ignored) {}
    }

    public int securityAlertCount() {
        try {
            return new JSONArray(prefs.getString(KEY_ALERTS, "[]")).length();
        } catch (Exception e) {
            return 0;
        }
    }

    public java.util.List<String> formattedSecurityAlerts(Context c) {
        java.util.List<String> out = new java.util.ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            boolean hi = Prefs.isHindi(c);
            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("dd MMM, hh:mm a", java.util.Locale.getDefault());
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long ts = o.optLong("t", 0L);
                String type = o.optString("type", "alert");
                int pct = o.optInt("pct", -1);
                String label;
                if ("motion".equals(type)) {
                    label = hi ? "📱 मोशन डिटेक्शन अलर्ट (फोन हिलाया गया)" : "📱 Motion Detection Alert (Phone moved)";
                } else if ("theft".equals(type)) {
                    label = hi ? "🚨 एंटी-थेफ्ट अलर्ट (चार्जर हटाया गया)" : "🚨 Anti-Theft Alert (Charger unplugged)";
                } else if ("wrong_pin".equals(type)) {
                    label = hi ? "🔐 गलत पिन / अनलॉक प्रयास" : "🔐 Wrong PIN / Unlock Attempt";
                } else if ("temp".equals(type)) {
                    label = hi ? "🌡️ बैटरी ओवरहीट चेतावनी" : "🌡️ Battery Overheat Warning";
                } else if ("slow".equals(type)) {
                    label = hi ? "🐢 स्लो चार्जर / केबल अलर्ट" : "🐢 Slow Charger / Cable Alert";
                } else {
                    label = hi ? "🛡️ सुरक्षा अलर्ट" : "🛡️ Security Alert";
                }
                String pctStr = pct >= 0 ? (" • " + pct + "%") : "";
                String timeStr = ts > 0 ? sdf.format(new java.util.Date(ts)) : "";
                out.add(label + "\\n" + timeStr + pctStr);
            }
        } catch (Exception ignored) {}
        return out;
    }

    public void clearSecurityAlerts() {
        prefs.edit().remove(KEY_ALERTS).apply();
    }
"""
ch_txt = ch_txt[:last_brace] + alerts_store_code + "\n}\n"
ch_p.write_text(ch_txt, encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "        startServiceAlarmPlayback(type, value, quiet);",
        "        if (\"motion\".equals(type) || \"theft\".equals(type) || \"temp\".equals(type) || \"slow\".equals(type)) {\n"
        "            try { if (history != null) history.addSecurityAlert(type, BatteryInfo.read(this).percent); } catch (Exception ignored) {}\n"
        "        }\n"
        "        startServiceAlarmPlayback(type, value, quiet);"
    )
])

aa_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
aa_txt = aa_p.read_text(encoding="utf-8")
if "IntruderSelfieManager.capture(" in aa_txt:
    aa_txt = aa_txt.replace(
        "IntruderSelfieManager.capture(",
        "try { new ChargeHistoryStore(this).addSecurityAlert(\"wrong_pin\", BatteryInfo.read(this).percent); } catch (Exception ignored) {}\n            IntruderSelfieManager.capture(",
        1
    )
    aa_p.write_text(aa_txt, encoding="utf-8")

vg_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceGuideManager.java")
vg_txt = vg_p.read_text(encoding="utf-8")
vg_txt = vg_txt.replace("v10.0", "v11.0")
vg_txt = vg_txt.replace(
    "हिस्ट्री टैब में साप्ताहिक चार्ट, 30 दिनों का मासिक विश्लेषण और आइडल डिस्चार्ज रेट दिखता है।",
    "हिस्ट्री टैब अब दो भागों में है: चार्जिंग सेशन और डिटेक्शन व सुरक्षा अलर्ट।"
)
vg_txt = vg_txt.replace(
    "The History tab shows your weekly chart, 30-day monthly analysis, and idle discharge rate.",
    "The History tab is now split into two sections: Charging Sessions and Detection & Security Alerts."
)
vg_txt = vg_txt.replace(
    "सेटिंग्स टैब में आप अपना नाम और संबोधन सेव कर सकते हैं, ताकि हर अलर्ट आपके नाम से बोले।",
    "सेटिंग्स टैब में आप प्रोफ़ाइल फ़ोटो, नाम, कस्टम चार्जिंग संदेश, 6 कलर पैलेट और प्योर ब्लैक AMOLED डार्क मोड चुन सकते हैं।"
)
vg_txt = vg_txt.replace(
    "In Settings, you can save your User Profile name and salutation for personalized voice alerts.",
    "In Settings, you can set a Profile Photo, custom charging messages, 6 color palettes, and Pure Black AMOLED dark mode."
)
vg_p.write_text(vg_txt, encoding="utf-8")

ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import androidx.activity.result.ActivityResultLauncher;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import androidx.activity.result.contract.ActivityResultContracts;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.graphics.Bitmap;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.graphics.BitmapFactory;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.graphics.Outline;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.view.ViewOutlineProvider;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import android.widget.ImageView;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import java.io.File;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import java.io.FileOutputStream;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import java.io.InputStream;")

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private TextView profileSummaryLabel;",
        "private TextView profileSummaryLabel;\n"
        "    private ImageView profileAvatarView, monitorAvatarView;\n"
        "    private TextView monitorGreetingBanner;\n"
        "    private LinearLayout monitorProfileBar;\n"
        "    private MaterialButton removePhotoBtn;\n"
        "    private LinearLayout histChargingContainer, histAlertsContainer, alertsListBox;\n"
        "    private TextView histSegChargingBtn, histSegAlertsBtn, alertsCountLabel;\n"
        "    private int activeHistorySubTab = 0;\n"
        "    private final ActivityResultLauncher<String> profilePhotoPicker =\n"
        "            registerForActivityResult(new ActivityResultContracts.GetContent(), uri -> {\n"
        "                if (uri != null) saveProfilePhotoFromUri(uri);\n"
        "            });"
    ),
    (
        "Material You v10.0",
        "Material You v11.0"
    )
])

ma_txt = ma_p.read_text(encoding="utf-8")

monitor_start = "    private View buildMonitorTab() {\n        LinearLayout col = new LinearLayout(this);"
assert monitor_start in ma_txt, "buildMonitorTab start anchor not found"
ma_txt = ma_txt.replace(
    monitor_start,
    "    private View buildMonitorTab() {\n"
    "        ScrollView sv = new ScrollView(this);\n"
    "        sv.setFillViewport(true);\n"
    "        sv.setVerticalScrollBarEnabled(false);\n"
    "        LinearLayout col = new LinearLayout(this);\n"
    "        col.setClipToPadding(false);",
    1
)

bm_idx = ma_txt.index("private View buildMonitorTab()")
bm_end = ma_txt.index("targetCard.addView(targetSlider);", bm_idx)
bm_chunk = ma_txt[bm_idx:bm_end]

new_bm_chunk, n_gw = re.subn(
    r'new LinearLayout\.LayoutParams\(\s*LinearLayout\.LayoutParams\.MATCH_PARENT\s*,\s*0\s*,\s*1f\s*\)',
    'new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, DeviceCompat.isLowSpecDevice(this) ? dp(176) : dp(210))',
    bm_chunk,
    count=1
)
assert n_gw == 1, "gaugeWrap weight LayoutParams not found in buildMonitorTab"

m_gw = re.search(r'(        (?:FrameLayout|LinearLayout)\s+gaugeWrap\s*=)', new_bm_chunk)
if m_gw:
    mini_bar = (
        "        monitorProfileBar = new LinearLayout(this);\n"
        "        monitorProfileBar.setOrientation(LinearLayout.HORIZONTAL);\n"
        "        monitorProfileBar.setGravity(Gravity.CENTER_VERTICAL);\n"
        "        monitorProfileBar.setPadding(dp(4), dp(2), dp(4), dp(6));\n"
        "        monitorAvatarView = createCircularAvatarView(dp(32));\n"
        "        LinearLayout.LayoutParams maLp = new LinearLayout.LayoutParams(dp(32), dp(32));\n"
        "        maLp.rightMargin = dp(10);\n"
        "        monitorProfileBar.addView(monitorAvatarView, maLp);\n"
        "        monitorGreetingBanner = new TextView(this);\n"
        "        monitorGreetingBanner.setTextSize(13f);\n"
        "        monitorGreetingBanner.setTypeface(Typeface.DEFAULT_BOLD);\n"
        "        monitorGreetingBanner.setTextColor(textPrimary);\n"
        "        monitorProfileBar.addView(monitorGreetingBanner);\n"
        "        col.addView(monitorProfileBar);\n\n"
    )
    new_bm_chunk = new_bm_chunk[:m_gw.start()] + mini_bar + new_bm_chunk[m_gw.start():]

ma_txt = ma_txt[:bm_idx] + new_bm_chunk + ma_txt[bm_end:]

ret_anchor = "        targetCard.addView(targetSlider);\n\n        return col;\n    }"
assert ret_anchor in ma_txt, "buildMonitorTab return anchor not found"
ma_txt = ma_txt.replace(
    ret_anchor,
    "        targetCard.addView(targetSlider);\n\n"
    "        updateProfileAvatarViews();\n"
    "        sv.addView(col);\n"
    "        return sv;\n    }",
    1
)

bh_idx = ma_txt.index("private View buildHistoryTab()")
bh_end = ma_txt.index("renderHistory();", bh_idx)
bh_chunk = ma_txt[bh_idx:bh_end]

kpi_anchor = "        LinearLayout kpiRow = new LinearLayout(this);"
assert kpi_anchor in bh_chunk, "kpiRow anchor not found in buildHistoryTab"

seg_header_code = """        LinearLayout segWrap = new LinearLayout(this);
        segWrap.setOrientation(LinearLayout.HORIZONTAL);
        segWrap.setPadding(dp(4), dp(4), dp(4), dp(4));
        GradientDrawable segBg = new GradientDrawable();
        segBg.setColor(bgTile);
        segBg.setCornerRadius(dp(20));
        segBg.setStroke(dp(1), strokeClr);
        segWrap.setBackground(segBg);
        LinearLayout.LayoutParams segWrapLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        segWrapLp.bottomMargin = dp(12);

        histSegChargingBtn = new TextView(this);
        histSegChargingBtn.setGravity(Gravity.CENTER);
        histSegChargingBtn.setPadding(dp(8), dp(10), dp(8), dp(10));
        histSegChargingBtn.setTextSize(12.5f);
        histSegChargingBtn.setTypeface(Typeface.DEFAULT_BOLD);
        histSegChargingBtn.setOnClickListener(v -> switchHistorySubTab(0));
        segWrap.addView(histSegChargingBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        histSegAlertsBtn = new TextView(this);
        histSegAlertsBtn.setGravity(Gravity.CENTER);
        histSegAlertsBtn.setPadding(dp(8), dp(10), dp(8), dp(10));
        histSegAlertsBtn.setTextSize(12.5f);
        histSegAlertsBtn.setTypeface(Typeface.DEFAULT_BOLD);
        histSegAlertsBtn.setOnClickListener(v -> switchHistorySubTab(1));
        segWrap.addView(histSegAlertsBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        col.addView(segWrap, segWrapLp);

        histChargingContainer = new LinearLayout(this);
        histChargingContainer.setOrientation(LinearLayout.VERTICAL);
        col.addView(histChargingContainer, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        histAlertsContainer = new LinearLayout(this);
        histAlertsContainer.setOrientation(LinearLayout.VERTICAL);
        histAlertsContainer.setVisibility(View.GONE);
        col.addView(histAlertsContainer, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        LinearLayout alertsCard = addCard(histAlertsContainer, dp(18), dp(16), dp(14));
        addCardHeader(alertsCard,
                tr("🛡️ डिटेक्शन और सुरक्षा अलर्ट", "🛡️ Detection & Security Alerts"),
                tr("मोशन सेंसर, एंटी-थेफ्ट, गलत पिन, ओवरहीट और स्लो चार्जर का अलग रिकॉर्ड",
                   "Dedicated log for Motion, Anti-Theft, Wrong PIN, Overheat & Slow Charger alerts"));
        alertsCountLabel = new TextView(this);
        alertsCountLabel.setTextSize(12f);
        alertsCountLabel.setTextColor(accentPrimary);
        alertsCountLabel.setTypeface(Typeface.DEFAULT_BOLD);
        alertsCountLabel.setPadding(0, 0, 0, dp(8));
        alertsCard.addView(alertsCountLabel);

        alertsListBox = new LinearLayout(this);
        alertsListBox.setOrientation(LinearLayout.VERTICAL);
        alertsCard.addView(alertsListBox);

        MaterialButton clearAlertsBtn = makePillOutlinedButton(tr("अलर्ट इतिहास साफ़ करें", "Clear Alert Log"));
        clearAlertsBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clearSecurityAlerts();
            renderHistory();
            Toast.makeText(this, tr("सुरक्षा अलर्ट साफ़ किए गए", "Security alerts cleared"), Toast.LENGTH_SHORT).show();
        });
        LinearLayout.LayoutParams caLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        caLp.topMargin = dp(10);
        alertsCard.addView(clearAlertsBtn, caLp);

"""

pre_kpi, post_kpi = bh_chunk.split(kpi_anchor, 1)
post_kpi_fixed = post_kpi.replace("addCard(col,", "addCard(histChargingContainer,")
post_kpi_fixed = post_kpi_fixed.replace("col.addView(kpiRow", "histChargingContainer.addView(kpiRow")
new_bh_chunk = pre_kpi + seg_header_code + kpi_anchor + post_kpi_fixed
ma_txt = ma_txt[:bh_idx] + new_bh_chunk + ma_txt[bh_end:]

ma_txt = ma_txt.replace(
    "        renderIdleAndMonthlyAnalytics(store);",
    "        renderIdleAndMonthlyAnalytics(store);\n        renderSecurityAlerts(store);\n        switchHistorySubTab(activeHistorySubTab);",
    1
)

old_profile_block_start = "        // 0. User Profile & Personalized Greeting Card"
old_profile_block_end = "        // 0b. Interactive Guided Tutorial Mode Card"
assert old_profile_block_start in ma_txt and old_profile_block_end in ma_txt, "Profile card anchors not found"
p_start_i = ma_txt.index(old_profile_block_start)
p_end_i = ma_txt.index(old_profile_block_end)

new_profile_card = """        // 0. User Profile (Photo, Name, Salutation & Charging Messages)
        LinearLayout profileCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(profileCard,
                tr("यूज़र प्रोफ़ाइल और व्यक्तिगत सेटिंग्स", "User Profile & Personal Settings"),
                tr("अपनी फ़ोटो, नाम और चार्जिंग वॉइस संदेश कस्टमाइज़ करें",
                   "Customize your photo, name, and personal charging voice messages"));

        LinearLayout profHeaderRow = new LinearLayout(this);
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
        profileCard.addView(profHeaderRow);

        LinearLayout photoBtns = new LinearLayout(this);
        photoBtns.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton pickPhotoBtn = makePillOutlinedButton(tr("📷 फ़ोटो चुनें / बदलें", "📷 Add / Change Photo"));
        pickPhotoBtn.setOnClickListener(v -> pickProfilePhoto());
        LinearLayout.LayoutParams ph1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        ph1Lp.rightMargin = dp(6);
        photoBtns.addView(pickPhotoBtn, ph1Lp);

        removePhotoBtn = makePillOutlinedButton(tr("फ़ोटो हटाएँ", "Remove Photo"));
        removePhotoBtn.setOnClickListener(v -> removeProfilePhoto());
        LinearLayout.LayoutParams ph2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        ph2Lp.leftMargin = dp(6);
        photoBtns.addView(removePhotoBtn, ph2Lp);
        profileCard.addView(photoBtns);

        LinearLayout profBtns = new LinearLayout(this);
        profBtns.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams pbRowLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        pbRowLp.topMargin = dp(8);
        MaterialButton editNameBtn = makePillOutlinedButton(tr("नाम दर्ज करें / बदलें", "Set / Edit Name"));
        editNameBtn.setOnClickListener(v -> showUserNameDialog());
        LinearLayout.LayoutParams pnLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        pnLp.rightMargin = dp(6);
        profBtns.addView(editNameBtn, pnLp);

        MaterialButton salBtn = makePillOutlinedButton(tr("संबोधन चुनें", "Salutation"));
        salBtn.setOnClickListener(v -> showSalutationDialog());
        LinearLayout.LayoutParams psLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        psLp.leftMargin = dp(6);
        profBtns.addView(salBtn, psLp);
        profileCard.addView(profBtns, pbRowLp);

        addSwitchRow(profileCard,
                tr("व्यक्तिगत नाम व कस्टम वॉइस अलर्ट", "Personal Name & Custom Voice Alerts"),
                tr("चालू होने पर चार्जिंग अलर्ट आपके नाम और कस्टम संदेश के साथ बोलेंगे",
                   "Include your name and custom greetings in charging voice alerts"),
                Prefs.PROFILE_PERSONAL_VOICE, () -> {
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                });

        MaterialButton customMsgBtn = makePillOutlinedButton(tr("💬 कस्टम प्लग-इन / अनप्लग संदेश", "💬 Custom Plug-in / Unplug Messages"));
        customMsgBtn.setOnClickListener(v -> showCustomGreetingsDialog());
        profileCard.addView(customMsgBtn);

        updateProfileSummaryLabel();
        updateProfileAvatarViews();

"""
ma_txt = ma_txt[:p_start_i] + new_profile_card + ma_txt[p_end_i:]

dyn_anchor = "Prefs.DYNAMIC_COLOR_ENABLED, this::recreate);"
assert dyn_anchor in ma_txt, "DYNAMIC_COLOR_ENABLED switch anchor not found"
theme_extras_ui = """Prefs.DYNAMIC_COLOR_ENABLED, this::recreate);

        addSwitchRow(appearCard,
                tr("प्योर ब्लैक (AMOLED) डार्क मोड", "Pure Black (AMOLED) Dark Mode"),
                tr("डार्क मोड में गहरा शुद्ध काला बैकग्राउंड (AMOLED स्क्रीन की बैटरी बचत)",
                   "True #000000 black surfaces in dark mode for AMOLED displays"),
                Prefs.AMOLED_DARK_MODE, () -> {
                    if (prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false) && !prefs.getBoolean(Prefs.DARK_MODE, false)) {
                        prefs.edit().putBoolean(Prefs.DARK_MODE, true).apply();
                    }
                    recreate();
                });

        TextView palLabel = new TextView(this);
        palLabel.setText(tr("कस्टम कलर पैलेट चुनें", "Choose Custom Color Palette"));
        palLabel.setTextSize(13f);
        palLabel.setTypeface(Typeface.DEFAULT_BOLD);
        palLabel.setTextColor(textPrimary);
        palLabel.setPadding(0, dp(10), 0, dp(6));
        appearCard.addView(palLabel);

        LinearLayout palRow = new LinearLayout(this);
        palRow.setOrientation(LinearLayout.HORIZONTAL);
        palRow.setGravity(Gravity.CENTER_VERTICAL);
        final int[] swatchColors = new int[]{
                0xFF1A73E8, 0xFF0F9D58, 0xFF7C3AED, 0xFFD97706, 0xFFE11D48, 0xFF0D9488
        };
        final String[] swatchNamesHi = new String[]{"ओशन ब्लू", "एमराल्ड ग्रीन", "रॉयल वॉयलेट", "सनसेट एम्बर", "क्रिमसन रोज़", "मिंट टील"};
        final String[] swatchNamesEn = new String[]{"Ocean Blue", "Emerald Green", "Royal Violet", "Sunset Amber", "Crimson Rose", "Mint Teal"};
        int activePal = prefs.getInt(Prefs.THEME_PALETTE, 0);
        boolean dynOn = prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S;
        for (int idx = 0; idx < swatchColors.length; idx++) {
            final int chosen = idx;
            View dot = new View(this);
            GradientDrawable gd = new GradientDrawable();
            gd.setShape(GradientDrawable.OVAL);
            gd.setColor(swatchColors[idx]);
            if (!dynOn && activePal == idx) {
                gd.setStroke(dp(3), textPrimary);
            } else {
                gd.setStroke(dp(1), strokeClr);
            }
            dot.setBackground(gd);
            dot.setContentDescription(Prefs.isHindi(this) ? swatchNamesHi[idx] : swatchNamesEn[idx]);
            dot.setOnClickListener(v -> {
                prefs.edit()
                        .putInt(Prefs.THEME_PALETTE, chosen)
                        .putBoolean(Prefs.DYNAMIC_COLOR_ENABLED, false)
                        .apply();
                Toast.makeText(this,
                        tr("थीम पैलेट: " + swatchNamesHi[chosen], "Theme Palette: " + swatchNamesEn[chosen]),
                        Toast.LENGTH_SHORT).show();
                recreate();
            });
            LinearLayout.LayoutParams dlp = new LinearLayout.LayoutParams(dp(36), dp(36));
            dlp.rightMargin = dp(10);
            palRow.addView(dot, dlp);
        }
        appearCard.addView(palRow);

        TextView palActiveHint = new TextView(this);
        palActiveHint.setTextSize(11.5f);
        palActiveHint.setTextColor(textSub);
        palActiveHint.setPadding(0, dp(6), 0, dp(4));
        int safePal = Math.max(0, Math.min(activePal, swatchNamesEn.length - 1));
        palActiveHint.setText(dynOn
                ? tr("सक्रिय: वॉलपेपर डायनेमिक कलर (Material You)", "Active: Wallpaper Dynamic Color (Material You)")
                : tr("सक्रिय पैलेट: " + swatchNamesHi[safePal], "Active Palette: " + swatchNamesEn[safePal]));
        appearCard.addView(palActiveHint);"""

ma_txt = ma_txt.replace(dyn_anchor, theme_extras_ui, 1)

rm_idx = ma_txt.index("private void resolveMaterial3Colors()")
next_m = re.search(r'\n    private [a-zA-Z0-9_<>\[\]]+ [a-zA-Z0-9_]+\(', ma_txt[rm_idx + 40:])
assert next_m is not None, "End of resolveMaterial3Colors not found"
rm_end = rm_idx + 40 + next_m.start()
rm_chunk = ma_txt[rm_idx:rm_end]

last_rm_brace = rm_chunk.rfind("}")
assert last_rm_brace != -1
palette_and_amoled_code = """
        boolean isDarkModeNow = prefs.getBoolean(Prefs.DARK_MODE, false);
        boolean useDyn = prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S;
        if (!useDyn) {
            int pal = prefs.getInt(Prefs.THEME_PALETTE, 0);
            int[] lightAccent = new int[]{0xFF1A73E8, 0xFF0F9D58, 0xFF7C3AED, 0xFFD97706, 0xFFE11D48, 0xFF0D9488};
            int[] darkAccent  = new int[]{0xFF8AB4F8, 0xFF81C995, 0xFFC4B5FD, 0xFFFCD34D, 0xFFFDA4AF, 0xFF5EEAD4};
            int[] lightCont   = new int[]{0xFFD3E3FD, 0xFFD1FAE5, 0xFFEDE9FE, 0xFFFEF3C7, 0xFFFFE4E6, 0xFFCCFBF1};
            int[] darkCont    = new int[]{0xFF1E3A5F, 0xFF064E3B, 0xFF4C1D95, 0xFF78350F, 0xFF881337, 0xFF134E4A};
            int[] lightOnCont = new int[]{0xFF041E49, 0xFF064E3B, 0xFF2E1065, 0xFF451A03, 0xFF4C0519, 0xFF042F2E};
            int[] darkOnCont  = new int[]{0xFFD3E3FD, 0xFFD1FAE5, 0xFFEDE9FE, 0xFFFEF3C7, 0xFFFFE4E6, 0xFFCCFBF1};
            if (pal >= 0 && pal < lightAccent.length) {
                accentPrimary = isDarkModeNow ? darkAccent[pal] : lightAccent[pal];
                primaryContainer = isDarkModeNow ? darkCont[pal] : lightCont[pal];
                onPrimaryContainer = isDarkModeNow ? darkOnCont[pal] : lightOnCont[pal];
            }
        }
        if (isDarkModeNow && prefs.getBoolean(Prefs.AMOLED_DARK_MODE, false)) {
            bgMain = 0xFF000000;
            bgNav = 0xFF000000;
            bgCard = 0xFF0A0A0A;
            bgTile = 0xFF141414;
            strokeClr = 0xFF222222;
            try {
                getWindow().setStatusBarColor(0xFF000000);
                getWindow().setNavigationBarColor(0xFF000000);
            } catch (Exception ignored) {}
        }
"""
rm_chunk_new = rm_chunk[:last_rm_brace] + palette_and_amoled_code + rm_chunk[last_rm_brace:]
ma_txt = ma_txt[:rm_idx] + rm_chunk_new + ma_txt[rm_end:]

old_prof_helpers_start = "    private void updateProfileSummaryLabel() {"
old_prof_helpers_end = "    private void updateActiveDashboard() {"
assert old_prof_helpers_start in ma_txt and old_prof_helpers_end in ma_txt, "Profile helper anchors not found"
ph_s = ma_txt.index(old_prof_helpers_start)
ph_e = ma_txt.index(old_prof_helpers_end)

new_prof_and_hist_helpers = """    private File getProfileAvatarFile() {
        return new File(getFilesDir(), "profile_avatar.jpg");
    }

    private ImageView createCircularAvatarView(int sizePx) {
        ImageView iv = new ImageView(this);
        iv.setScaleType(ImageView.ScaleType.CENTER_CROP);
        GradientDrawable bg = new GradientDrawable();
        bg.setShape(GradientDrawable.OVAL);
        bg.setColor(primaryContainer);
        bg.setStroke(dp(1), accentPrimary);
        iv.setBackground(bg);
        iv.setClipToOutline(true);
        iv.setOutlineProvider(new ViewOutlineProvider() {
            @Override
            public void getOutline(View view, Outline outline) {
                outline.setOval(0, 0, view.getWidth(), view.getHeight());
            }
        });
        return iv;
    }

    private void pickProfilePhoto() {
        try {
            profilePhotoPicker.launch("image/*");
        } catch (Exception e) {
            Toast.makeText(this, tr("गैलरी खोलने में समस्या आई", "Unable to open gallery"), Toast.LENGTH_SHORT).show();
        }
    }

    private void saveProfilePhotoFromUri(Uri uri) {
        try (InputStream is = getContentResolver().openInputStream(uri)) {
            if (is == null) return;
            Bitmap raw = BitmapFactory.decodeStream(is);
            if (raw == null) return;
            int minSide = Math.min(raw.getWidth(), raw.getHeight());
            int x = (raw.getWidth() - minSide) / 2;
            int y = (raw.getHeight() - minSide) / 2;
            Bitmap sq = Bitmap.createBitmap(raw, x, y, minSide, minSide);
            int target = DeviceCompat.isLowSpecDevice(this) ? 200 : 320;
            Bitmap scaled = Bitmap.createScaledBitmap(sq, target, target, true);
            File out = getProfileAvatarFile();
            try (FileOutputStream fos = new FileOutputStream(out)) {
                scaled.compress(Bitmap.CompressFormat.JPEG, 86, fos);
            }
            if (sq != raw) sq.recycle();
            if (scaled != sq) scaled.recycle();
            raw.recycle();
            updateProfileAvatarViews();
            Toast.makeText(this, tr("प्रोफ़ाइल फ़ोटो सेव हो गई", "Profile photo saved"), Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, tr("फ़ोटो सेव नहीं हो सकी", "Could not save photo"), Toast.LENGTH_SHORT).show();
        }
    }

    private void removeProfilePhoto() {
        try {
            File f = getProfileAvatarFile();
            if (f.exists()) f.delete();
        } catch (Exception ignored) {}
        updateProfileAvatarViews();
        Toast.makeText(this, tr("प्रोफ़ाइल फ़ोटो हटा दी गई", "Profile photo removed"), Toast.LENGTH_SHORT).show();
    }

    private void updateProfileAvatarViews() {
        try {
            File f = getProfileAvatarFile();
            boolean hasPhoto = f.exists() && f.length() > 0;
            Bitmap bmp = hasPhoto ? BitmapFactory.decodeFile(f.getAbsolutePath()) : null;
            if (profileAvatarView != null) {
                if (bmp != null) {
                    profileAvatarView.setImageBitmap(bmp);
                    profileAvatarView.setPadding(0, 0, 0, 0);
                } else {
                    profileAvatarView.setImageResource(android.R.drawable.ic_menu_myplaces);
                    profileAvatarView.setColorFilter(onPrimaryContainer);
                    profileAvatarView.setPadding(dp(12), dp(12), dp(12), dp(12));
                }
                if (bmp != null) profileAvatarView.clearColorFilter();
            }
            if (removePhotoBtn != null) {
                removePhotoBtn.setVisibility(hasPhoto ? View.VISIBLE : View.GONE);
            }
            if (monitorProfileBar != null && monitorAvatarView != null && monitorGreetingBanner != null) {
                String g = Prefs.formatUserGreeting(this);
                if (!hasPhoto && g.isEmpty()) {
                    monitorProfileBar.setVisibility(View.GONE);
                } else {
                    monitorProfileBar.setVisibility(View.VISIBLE);
                    if (bmp != null) {
                        monitorAvatarView.setVisibility(View.VISIBLE);
                        monitorAvatarView.clearColorFilter();
                        monitorAvatarView.setImageBitmap(bmp);
                        monitorAvatarView.setPadding(0, 0, 0, 0);
                    } else {
                        monitorAvatarView.setVisibility(View.GONE);
                    }
                    monitorGreetingBanner.setText(g.isEmpty()
                            ? tr("नमस्ते!", "Hello!")
                            : tr("नमस्ते, " + g, "Hello, " + g));
                }
            }
        } catch (Exception ignored) {}
    }

    private void updateProfileSummaryLabel() {
        if (profileSummaryLabel == null) return;
        String g = Prefs.formatUserGreeting(this);
        boolean pv = prefs.getBoolean(Prefs.PROFILE_PERSONAL_VOICE, true);
        if (!pv) {
            profileSummaryLabel.setText(tr("व्यक्तिगत वॉइस अलर्ट बंद है", "Personal voice alerts are turned off"));
        } else if (g.isEmpty()) {
            profileSummaryLabel.setText(tr("नाम सेट नहीं है — व्यक्तिगत वॉइस अलर्ट के लिए नाम जोड़ें",
                    "No name set — add your name for personalized voice alerts"));
        } else {
            profileSummaryLabel.setText(tr("सक्रिय संबोधन: \"" + g + "\"", "Active greeting: \"" + g + "\""));
        }
    }

    private void showUserNameDialog() {
        EditText input = new EditText(this);
        input.setHint(tr("अपना नाम दर्ज करें", "Enter your name"));
        input.setText(prefs.getString(Prefs.USER_NAME, ""));
        input.setPadding(dp(18), dp(14), dp(18), dp(14));
        new AlertDialog.Builder(this)
                .setTitle(tr("यूज़र का नाम", "Your Name"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    prefs.edit().putString(Prefs.USER_NAME, input.getText().toString().trim()).apply();
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showSalutationDialog() {
        String raw = prefs.getString(Prefs.USER_NAME, "").trim();
        String[] opts = raw.isEmpty()
                ? new String[]{
                        tr("नाम + जी", "Name (Direct)"),
                        tr("सर", "Sir"),
                        tr("मैडम", "Ma'am"),
                        tr("केवल नाम", "Name Only")
                }
                : new String[]{
                        raw + tr(" जी", " (Direct)"),
                        tr(raw + " सर", "Sir " + raw),
                        tr(raw + " मैडम", "Ma'am " + raw),
                        raw
                };
        int cur = prefs.getInt(Prefs.USER_SALUTATION_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("संबोधन चुनें", "Choose Salutation"))
                .setSingleChoiceItems(opts, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.USER_SALUTATION_MODE, which).apply();
                    updateProfileSummaryLabel();
                    updateProfileAvatarViews();
                    refreshStats();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showCustomGreetingsDialog() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(20), dp(12), dp(20), dp(8));

        TextView l1 = new TextView(this);
        l1.setText(tr("चार्जर जोड़ने पर संदेश (खाली छोड़ने पर डिफ़ॉल्ट)", "Plug-in Message (blank = default)"));
        l1.setTextSize(12.5f);
        box.addView(l1);

        EditText plugEt = new EditText(this);
        plugEt.setHint(tr("जैसे: चार्जर जुड़ गया है, सुरक्षित चार्जिंग चालू", "e.g., Charger connected, safe charging started"));
        plugEt.setText(prefs.getString(Prefs.CUSTOM_PLUG_GREETING, ""));
        box.addView(plugEt);

        TextView l2 = new TextView(this);
        l2.setText(tr("चार्जर हटाने पर संदेश (खाली छोड़ने पर डिफ़ॉल्ट)", "Unplug Message (blank = default)"));
        l2.setTextSize(12.5f);
        l2.setPadding(0, dp(10), 0, 0);
        box.addView(l2);

        EditText unplugEt = new EditText(this);
        unplugEt.setHint(tr("जैसे: चार्जर हटा दिया गया है", "e.g., Charger has been disconnected"));
        unplugEt.setText(prefs.getString(Prefs.CUSTOM_UNPLUG_GREETING, ""));
        box.addView(unplugEt);

        new AlertDialog.Builder(this)
                .setTitle(tr("कस्टम चार्जिंग संदेश", "Custom Charging Messages"))
                .setView(box)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    prefs.edit()
                            .putString(Prefs.CUSTOM_PLUG_GREETING, plugEt.getText().toString().trim())
                            .putString(Prefs.CUSTOM_UNPLUG_GREETING, unplugEt.getText().toString().trim())
                            .apply();
                    Toast.makeText(this, tr("कस्टम संदेश सेव हो गए", "Custom messages saved"), Toast.LENGTH_SHORT).show();
                })
                .setNeutralButton(tr("डिफ़ॉल्ट रीसेट", "Reset Default"), (d, w) -> {
                    prefs.edit()
                            .putString(Prefs.CUSTOM_PLUG_GREETING, "")
                            .putString(Prefs.CUSTOM_UNPLUG_GREETING, "")
                            .apply();
                    Toast.makeText(this, tr("डिफ़ॉल्ट संदेश बहाल किए गए", "Default messages restored"), Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void switchHistorySubTab(int subTab) {
        activeHistorySubTab = subTab;
        if (histChargingContainer == null || histAlertsContainer == null) return;
        histChargingContainer.setVisibility(subTab == 0 ? View.VISIBLE : View.GONE);
        histAlertsContainer.setVisibility(subTab == 1 ? View.VISIBLE : View.GONE);
        boolean isDarkModeNow = prefs.getBoolean(Prefs.DARK_MODE, false);
        int alertCnt = new ChargeHistoryStore(this).securityAlertCount();
        if (histSegChargingBtn != null) {
            histSegChargingBtn.setText(tr("⚡ चार्जिंग सेशन", "⚡ Charging Sessions"));
            GradientDrawable bg0 = new GradientDrawable();
            bg0.setCornerRadius(dp(16));
            bg0.setColor(subTab == 0 ? accentPrimary : 0x00000000);
            histSegChargingBtn.setBackground(bg0);
            histSegChargingBtn.setTextColor(subTab == 0 ? (isDarkModeNow ? 0xFF000000 : 0xFFFFFFFF) : textPrimary);
        }
        if (histSegAlertsBtn != null) {
            String badge = alertCnt > 0 ? (" (" + alertCnt + ")") : "";
            histSegAlertsBtn.setText(tr("🛡️ डिटेक्शन अलर्ट", "🛡️ Detection Alerts") + badge);
            GradientDrawable bg1 = new GradientDrawable();
            bg1.setCornerRadius(dp(16));
            bg1.setColor(subTab == 1 ? accentPrimary : 0x00000000);
            histSegAlertsBtn.setBackground(bg1);
            histSegAlertsBtn.setTextColor(subTab == 1 ? (isDarkModeNow ? 0xFF000000 : 0xFFFFFFFF) : textPrimary);
        }
    }

    private void renderSecurityAlerts(ChargeHistoryStore store) {
        if (alertsListBox == null) return;
        alertsListBox.removeAllViews();
        java.util.List<String> rows = store.formattedSecurityAlerts(this);
        if (alertsCountLabel != null) {
            alertsCountLabel.setText(tr("कुल रिकॉर्ड किए गए अलर्ट: " + rows.size(), "Total recorded alerts: " + rows.size()));
        }
        if (rows.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी तक कोई सुरक्षा या डिटेक्शन अलर्ट रिकॉर्ड नहीं हुआ है।",
                    "No security or detection alerts recorded yet."));
            empty.setTextSize(13f);
            empty.setTextColor(textSub);
            empty.setPadding(dp(4), dp(8), dp(4), dp(8));
            alertsListBox.addView(empty);
            return;
        }
        for (String r : rows) {
            TextView tv = new TextView(this);
            tv.setText(r);
            tv.setTextSize(12.5f);
            tv.setTextColor(textPrimary);
            tv.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable rowBg = new GradientDrawable();
            rowBg.setColor(bgTile);
            rowBg.setCornerRadius(dp(12));
            tv.setBackground(rowBg);
            LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            rlp.bottomMargin = dp(8);
            alertsListBox.addView(tv, rlp);
        }
    }

"""
ma_txt = ma_txt[:ph_s] + new_prof_and_hist_helpers + ma_txt[ph_e:]
ma_p.write_text(ma_txt, encoding="utf-8")

print("All v11.0 Master Update patches applied cleanly!")
EOF_V11
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
