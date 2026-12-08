package com.chargealarm.app;

import android.Manifest;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.navigation.NavigationBarView;
import com.google.android.material.slider.Slider;

import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private int bgMain, bgNav, bgCard, bgTile, strokeClr, textPrimary, textSub;
    private static final int ACCENT_CYAN = 0xFF0EA5E9;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private boolean isDark, isHi;
    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private HealthChartView healthChartView;
    private TextView statusPill, ramStatusText, capacityText, speedBanner, adviceText, schedSummaryText;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel, vibPatternLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private ChipGroup customAlertsGroup;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory, tabSettings;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;
    private boolean closeReceiverRegistered = false;

    private final BroadcastReceiver closeAppReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (Prefs.ACTION_CLOSE_APP.equals(intent.getAction())) {
                finishAndRemoveTask();
            }
        }
    };

    private final ActivityResultLauncher<Intent> ringtoneLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null) {
                    Uri uri = res.getData().getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI);
                    String val = uri != null ? uri.toString() : "";
                    prefs.edit().putString(Prefs.ALARM_RINGTONE_URI, val).apply();
                    updateRingtoneLabel();
                }
            });

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        isDark = Prefs.isDark(this);
        isHi = Prefs.isHindi(this);
        applyPalette();
        askNotificationPermission();
        syncServiceWithChargerState();
        BatteryCheckReceiver.syncSchedule(this);

        BatteryInfo b = BatteryInfo.read(this);
        new ChargeHistoryStore(this).recordHealthSnapshot(
                BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);

        buildUi();

        ContextCompat.registerReceiver(this, closeAppReceiver,
                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
        closeReceiverRegistered = true;
    }

    private void applyPalette() {
        if (isDark) {
            bgMain = 0xFF0B1120;
            bgNav = 0xFF0F172A;
            bgCard = 0xFF131C31;
            bgTile = 0xFF0F172A;
            strokeClr = 0xFF1E2D4A;
            textPrimary = 0xFFF8FAFC;
            textSub = 0xFF94A3B8;
        } else {
            bgMain = 0xFFF1F5F9;
            bgNav = 0xFFFFFFFF;
            bgCard = 0xFFFFFFFF;
            bgTile = 0xFFF8FAFC;
            strokeClr = 0xFFCBD5E1;
            textPrimary = 0xFF0F172A;
            textSub = 0xFF475569;
        }
        getWindow().setStatusBarColor(bgMain);
        getWindow().setNavigationBarColor(bgNav);
        WindowInsetsControllerCompat ctrl = new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        ctrl.setAppearanceLightStatusBars(!isDark);
        ctrl.setAppearanceLightNavigationBars(!isDark);
    }

    private String tr(String hi, String en) {
        return isHi ? hi : en;
    }

    @Override
    protected void onDestroy() {
        if (closeReceiverRegistered) {
            try { unregisterReceiver(closeAppReceiver); } catch (Exception ignored) {}
            closeReceiverRegistered = false;
        }
        super.onDestroy();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        LinearLayout shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);
        shell.setBackgroundColor(bgMain);

        // 1. Fixed Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(18), dp(14), dp(18), dp(8));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText(tr("चार्ज अलार्म", "ChargeAlarm"));
        appTitle.setTextSize(21);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(textPrimary);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText(tr("ज़ीरो-रैम ऑटो गार्ड • v6.0", "Zero-RAM Auto Guard • v6.0"));
        appSub.setTextSize(11.5f);
        appSub.setTextColor(textSub);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(10), dp(5), dp(10), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        testTopBtn.setText(tr("टेस्ट", "Test"));
        testTopBtn.setTextSize(12);
        testTopBtn.setTextColor(ACCENT_CYAN);
        testTopBtn.setStrokeColor(ColorStateList.valueOf(strokeClr));
        testTopBtn.setCornerRadius(dp(16));
        testTopBtn.setMinWidth(0);
        testTopBtn.setMinimumWidth(0);
        testTopBtn.setPadding(dp(12), dp(4), dp(12), dp(4));
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, dp(34));
        tlp.leftMargin = dp(8);
        testTopBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        topBar.addView(testTopBtn, tlp);
        shell.addView(topBar);

        // 2. Tab Content Container
        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        tabMonitor = buildMonitorTab();
        tabAlarms = buildAlarmsTab();
        tabSafety = buildSafetyTab();
        tabHistory = buildHistoryTab();
        tabSettings = buildSettingsTab();

        tabAlarms.setVisibility(View.GONE);
        tabSafety.setVisibility(View.GONE);
        tabHistory.setVisibility(View.GONE);
        tabSettings.setVisibility(View.GONE);

        content.addView(tabMonitor);
        content.addView(tabAlarms);
        content.addView(tabSafety);
        content.addView(tabHistory);
        content.addView(tabSettings);
        shell.addView(content);

        // 3. Fixed Modern 5-Tab Bottom Navigation Bar
        View divider = new View(this);
        divider.setBackgroundColor(strokeClr);
        shell.addView(divider, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));

        BottomNavigationView nav = new BottomNavigationView(this);
        nav.setBackgroundColor(bgNav);
        nav.inflateMenu(R.menu.bottom_nav_menu);
        nav.getMenu().findItem(R.id.nav_monitor).setTitle(tr("मॉनिटर", "Monitor"));
        nav.getMenu().findItem(R.id.nav_alarms).setTitle(tr("अलार्म", "Alarms"));
        nav.getMenu().findItem(R.id.nav_safety).setTitle(tr("सुरक्षा", "Safety"));
        nav.getMenu().findItem(R.id.nav_history).setTitle(tr("हिस्ट्री", "History"));
        nav.getMenu().findItem(R.id.nav_settings).setTitle(tr("सेटिंग्स", "Settings"));

        nav.setLabelVisibilityMode(NavigationBarView.LABEL_VISIBILITY_LABELED);
        int[][] states = new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}};
        int[] colors = new int[]{ACCENT_CYAN, textSub};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(0x220EA5E9));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            tabMonitor.setVisibility(id == R.id.nav_monitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(id == R.id.nav_alarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(id == R.id.nav_safety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(id == R.id.nav_history ? View.VISIBLE : View.GONE);
            tabSettings.setVisibility(id == R.id.nav_settings ? View.VISIBLE : View.GONE);
            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) { updatePermissionButtons(); updateScheduleSummary(); }
            if (id == R.id.nav_settings) { updateRingtoneLabel(); updateVibLabel(); }
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(18), dp(12) + sb.top, dp(18), dp(8));
            nav.setPadding(0, 0, 0, sb.bottom);
            return insets;
        });

        setContentView(shell);
    }

    // TAB 1: Zero-Scroll Monitor Dashboard + Fast Charging Detector Banner
    private View buildMonitorTab() {
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(2), dp(16), dp(10));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        // Fast Charging Detector Live Banner
        speedBanner = new TextView(this);
        speedBanner.setTextSize(12);
        speedBanner.setTypeface(Typeface.DEFAULT_BOLD);
        speedBanner.setGravity(Gravity.CENTER);
        speedBanner.setPadding(dp(12), dp(6), dp(12), dp(6));
        LinearLayout.LayoutParams sblp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sblp.bottomMargin = dp(4);
        col.addView(speedBanner, sblp);

        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setDarkTheme(isDark);
        gaugeWrap.addView(gaugeView);
        col.addView(gaugeWrap);

        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.bottomMargin = dp(8);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile(tr("तापमान", "TEMP"), tempVal, tempSub, dp(4), 0));
        row1.addView(makeTile(tr("पावर", "POWER"), powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(8);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile(tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile(tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));
        col.addView(row2);

        LinearLayout targetCard = addCard(col, dp(14), dp(10), 0);
        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(14.5f);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(ACCENT_CYAN);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        ChipGroup presets = new ChipGroup(this);
        presets.setChipSpacingHorizontal(dp(4));
        int[] presetVals = {80, 85, 90, 100};
        for (int pv : presetVals) {
            Chip chip = new Chip(this);
            chip.setText(pv + "%");
            chip.setTextSize(11.5f);
            chip.setChipMinHeight(dp(26));
            chip.setEnsureMinTouchTargetSize(false);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(strokeClr));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(textPrimary);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText(tr("टारगेट: ", "Target: ") + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        topTarget.addView(presets);
        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        return col;
    }
    // TAB 2: Alarms, Low Battery, Custom % & Respectful Hindi Voice (Every feature has On/Off toggle!)
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout rulesCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(rulesCard, tr("चार्जिंग अलार्म कंट्रोल", "Charging Alarm Controls"),
                tr("हर फीचर के लिए अलग ऑन/ऑफ स्विच", "Dedicated On/Off toggle for every alert"));
        addSwitchRow(rulesCard, tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"),
                tr("तय % पर पहुँचते ही सम्मानजनक अलार्म बजे", "Alert when target % is reached"), Prefs.MONITOR_ENABLED, null);
        addSwitchRow(rulesCard, tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                tr("100% पूरा होने पर सुरक्षित अलर्ट", "Alert when battery reaches 100%"), Prefs.FULL_CHARGE_ALARM, null);
        addSwitchRow(rulesCard, tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                tr("टारगेट से +5% ज़्यादा होने पर याद दिलाए", "Remind at +5% past target"), Prefs.OVERCHARGE_REMINDER, null);
        addSwitchRow(rulesCard, tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"),
                tr("केबल धीमा हो (<450mA) तो चेतावनी", "Warn if charging current <450mA"), Prefs.SLOW_CHARGER_ALERT, null);
        addSwitchRow(rulesCard, tr("क्वाइट आवर्स (11 PM – 7 AM)", "Quiet Hours (11 PM – 7 AM)"),
                tr("रात में तेज़ सायरन की जगह शांत वाइब्रेशन", "Gentle vibration during sleep hours"), Prefs.QUIET_HOURS_ENABLED, null);

        // Low Battery Alert Card
        LinearLayout lowCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(lowCard, tr("लो बैटरी चार्जिंग अलर्ट", "Low Battery Charging Alert"),
                tr("तय न्यूनतम % पर पहुँचते ही चार्ज लगाने का विनम्र अलर्ट", "Respectful voice & notification when battery is low"));
        addSwitchRow(lowCard, tr("लो बैटरी अलर्ट चालू रखें", "Enable Low Battery Alert"),
                tr("चार्जर न लगे होने पर तय स्तर से नीचे अलर्ट", "Alert when battery drops below limit"),
                Prefs.LOW_BATTERY_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));
        addSliderRow(lowCard, tr("न्यूनतम बैटरी स्तर", "Low Battery Level"), Prefs.LOW_BATTERY_PERCENT, 5, 40, 1, "%");

        // Custom Percentage Milestone Alerts Card (with On/Off toggle!)
        LinearLayout customCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(customCard, tr("कस्टम प्रतिशत अलर्ट", "Custom % Alerts"),
                tr("10%, 50%, 60% या किसी भी स्तर पर वॉइस/अलार्म अलर्ट", "Alerts at any custom battery %"));
        addSwitchRow(customCard, tr("कस्टम प्रतिशत अलर्ट चालू रखें", "Enable Custom % Alerts"),
                tr("नीचे चुने गए सभी % स्तरों पर अलर्ट", "Trigger alerts at levels below"), Prefs.CUSTOM_ALERTS_ENABLED, null);

        customAlertsGroup = new ChipGroup(this);
        customAlertsGroup.setChipSpacingHorizontal(dp(6));
        customCard.addView(customAlertsGroup);
        renderCustomAlertChips();

        MaterialButton addCustomBtn = makeOutlinedButton(tr("+ नया कस्टम % जोड़ें", "+ Add Custom % Level"));
        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());
        customCard.addView(addCustomBtn);

        // Respectful Voice, Sound & Sliders Card
        LinearLayout expCard = addCard(col, dp(16), dp(14), dp(16));
        addCardHeader(expCard, tr("सम्मानजनक हिंदी वॉयस और साउंड", "Respectful Voice & Sound"),
                tr("आदरपूर्ण हिंदी अनाउंसमेंट, वाइब्रेशन और टाइमर", "Polite TTS announcements, vibration & timers"));
        addSwitchRow(expCard, tr("सम्मानजनक वॉयस अनाउंसमेंट (TTS)", "Respectful Voice Alerts (TTS)"),
                tr("अलार्म के साथ विनम्र हिंदी/अंग्रेज़ी में बोलकर बताए", "Polite spoken alerts for all events"), Prefs.VOICE_ANNOUNCE_ENABLED, null);
        addSwitchRow(expCard, tr("चार्जर जोड़ने/हटाने पर वॉयस", "Plug / Unplug Voice Greeting"),
                tr("चार्जर जुड़ने पर 'नमस्ते' व ETA और हटाने पर सूचना", "Polite greeting with ETA on connect/disconnect"), Prefs.PLUG_VOICE_ENABLED, null);
        addSwitchRow(expCard, tr("वाइब्रेशन", "Vibration"),
                tr("अलार्म के साथ वाइब्रेट करे", "Vibrate during alarm"), Prefs.VIBRATE_ENABLED, null);
        addSwitchRow(expCard, tr("धीरे-धीरे तेज़ आवाज़", "Rising Volume"),
                tr("आवाज़ धीरे-धीरे बढ़े", "Gradually increase volume"), Prefs.RISING_VOLUME, null);
        addSwitchRow(expCard, tr("फ्लैशलाइट ब्लिंक", "Flashlight Blink"),
                tr("अलार्म के समय कैमरा फ्लैश ब्लिंक करे", "Blink camera torch on alarm"), Prefs.FLASHLIGHT_ENABLED, null);
        addSliderRow(expCard, tr("ऑटो-स्टॉप टाइमर", "Auto-Stop"), Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, tr("स्नूज़ समय", "Snooze"), Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        return sv;
    }

    // TAB 3: Auto & Safe (Zero-RAM, Auto BG Control, Fast Charge Detector, Standby Drain, Scheduler, Motion & Anti-Theft)
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        // Zero-RAM & Auto Optimization Card
        LinearLayout autoCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(autoCard, tr("ज़ीरो-रैम और ऑटो कंट्रोल", "Zero-RAM & Auto Controls"),
                tr("चार्जर लगते ही चालू, हटते ही बंद — 0 बैकग्राउंड RAM", "Starts on plug-in, shuts down on unplug"));

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(10));
        ramStatusText.setBackground(rbg);
        autoCard.addView(ramStatusText);

        addSwitchRow(autoCard, tr("चार्जर लगते ही ऑटो-ओपन", "Auto-Open on Plug-in"),
                tr("चार्जर कनेक्ट होते ही ऐप स्क्रीन खुले", "Open app automatically when plugged in"), Prefs.AUTO_OPEN_ON_PLUG, null);
        addSwitchRow(autoCard, tr("चार्जर हटाते ही ऑटो-बंद", "Auto-Close on Unplug"),
                tr("अनप्लग होते ही ऐप और सर्विस पूरी तरह बंद", "Close app & service immediately on unplug"), Prefs.AUTO_CLOSE_ON_UNPLUG, null);
        addSwitchRow(autoCard, tr("ऑटो बैकग्राउंड टास्क कंट्रोल", "Auto Background Task Control"),
                tr("चार्जर जुड़ते ही अनावश्यक बैकग्राउंड प्रोसेस बंद करे", "Clean background processes on plug-in for faster charge"), Prefs.AUTO_BG_CLEAN_ENABLED, null);
        addSwitchRow(autoCard, tr("फास्ट चार्जिंग डिटेक्टर", "Fast Charging Detector"),
                tr("डैशबोर्ड पर Fast / Slow चार्जिंग की लाइव पहचान", "Show live Fast / Slow charger detector banner"),
                Prefs.FAST_CHARGE_DETECTOR_ENABLED, this::refreshStats);
        addSwitchRow(autoCard, tr("स्टैंडबाय ड्रेन अलर्ट", "Standby Drain Alert"),
                tr("स्क्रीन बंद होने पर बैटरी तेज़ी से घटे तो तुरंत अलर्ट", "Alert if battery drains abnormally while screen is off"),
                Prefs.STANDBY_DRAIN_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));

        overlayBtn = makeOutlinedButton(tr("ऑटो-ओपन परमिशन चालू करें", "Enable Auto-Open Permission"));
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        battOptBtn = makeOutlinedButton(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        // Smart Charging Scheduler Card
        LinearLayout schedCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(schedCard, tr("स्मार्ट चार्जिंग शेड्यूलर", "Smart Charging Scheduler"),
                tr("अपनी रोज़ाना दिनचर्या के अनुसार चार्जिंग समय और % तय करें", "Schedule charging target based on your daily routine"));
        addSwitchRow(schedCard, tr("स्मार्ट शेड्यूलर चालू रखें", "Enable Smart Scheduler"),
                tr("तय समय पर अपने-आप शेड्यूल्ड टारगेट % लागू होगा", "Auto-apply scheduled target % during set hours"),
                Prefs.SCHEDULER_ENABLED, this::updateScheduleSummary);

        schedSummaryText = new TextView(this);
        schedSummaryText.setTextSize(12.5f);
        schedSummaryText.setTextColor(ACCENT_CYAN);
        schedSummaryText.setPadding(0, dp(4), 0, dp(4));
        updateScheduleSummary();
        schedCard.addView(schedSummaryText);

        MaterialButton editSchedBtn = makeOutlinedButton(tr("📅 शेड्यूल समय और % बदलें", "📅 Edit Schedule Hours & Target"));
        editSchedBtn.setOnClickListener(v -> showSchedulerDialog());
        schedCard.addView(editSchedBtn);

        // Security, Motion Sensor & Thermal Card
        LinearLayout safeCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(safeCard, tr("सुरक्षा और ओवरहीट गार्ड", "Security & Thermal Guard"),
                tr("मोशन सेंसर, एंटी-थेफ्ट PIN और नाइट प्रोटेक्शन", "Motion guard, anti-theft PIN & overheat protection"));

        addSwitchRow(safeCard, tr("मोशन सेंसर अलार्म (PIN लॉक)", "Motion Sensor Alarm (PIN)"),
                tr("चार्जर लगे होने पर भी फोन हिलाने पर अलार्म बजे", "Rings with PIN lock if phone is moved while charging"), Prefs.MOTION_ALARM_ENABLED, null);
        addSwitchRow(safeCard, tr("एंटी-थेफ्ट चार्जर गार्ड (PIN लॉक)", "Anti-Theft Unplug Guard (PIN)"),
                tr("चार्जर निकलते ही PIN-लॉक अलार्म बजे", "Rings with PIN lock if charger is unplugged"), Prefs.ANTITHEFT_ENABLED, null);

        MaterialButton pinBtn = makeOutlinedButton(tr("सुरक्षा PIN बदलें (डिफ़ॉल्ट: 1234)", "Change Security PIN (Default: 1234)"));
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);

        addSwitchRow(safeCard, tr("स्मार्ट नाइट लिमिट (80% ऑटो-कट अलर्ट)", "Smart Overnight Limit (80%)"),
                tr("रात 10 PM – 7 AM में 80% पर सुरक्षा अलर्ट", "Protects battery overnight at 80% cap"), Prefs.SMART_NIGHT_LIMIT, null);
        addSwitchRow(safeCard, tr("ओवरहीट चेतावनी", "Overheat Warning"),
                tr("बैटरी ज़्यादा गरम होने पर अलार्म", "Alert when battery gets too hot"), Prefs.TEMP_WARNING_ENABLED, null);
        addSliderRow(safeCard, tr("तापमान सीमा", "Temp Limit"), Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        LinearLayout capCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(capCard, tr("बैटरी डायग्नोस्टिक्स", "Battery Diagnostics"),
                tr("हार्डवेयर से अनुमानित क्षमता", "Hardware capacity readout"));
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(textPrimary);
        capCard.addView(capacityText);

        return sv;
    }

    // TAB 4: History, Weekly Battery Health Chart + Smart Suggestions Panel
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout kpiRow = new LinearLayout(this);
        kpiRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams klp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        klp.bottomMargin = dp(12);
        kpiRow.setLayoutParams(klp);

        kpiSessions = new TextView(this);
        kpiGain = new TextView(this);
        kpiAvgTime = new TextView(this);
        kpiRow.addView(makeKpi(tr("कुल सेशन", "SESSIONS"), kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi(tr("औसत गेन", "AVG GAIN"), kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi(tr("औसत समय", "AVG TIME"), kpiAvgTime, 0, dp(4)));
        col.addView(kpiRow);

        // Weekly Battery Health Chart Card
        LinearLayout chartCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(chartCard, tr("साप्ताहिक बैटरी हेल्थ चार्ट", "Weekly Battery Health Chart"),
                tr("पिछले 7 दिनों/सेशन का बैटरी स्वास्थ्य स्कोर", "Battery health score trend across recent sessions"));
        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        chartCard.addView(healthChartView);

        // NEW: Smart Suggestions Panel (right below Weekly Battery Health Chart!)
        LinearLayout adviceCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(adviceCard, tr("💡 स्मार्ट सुझाव पैनल", "💡 Smart Suggestions"),
                tr("आपकी पिछली चार्जिंग आदतों का विश्लेषण", "Personalized insights from your charging history"));
        adviceText = new TextView(this);
        adviceText.setTextSize(13);
        adviceText.setTextColor(textPrimary);
        adviceText.setLineSpacing(dp(3), 1f);
        adviceCard.addView(adviceText);

        // Recent Charging Sessions Card
        LinearLayout histCard = addCard(col, dp(16), dp(14), dp(12));
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText(tr("पिछले चार्जिंग सेशन", "Recent Sessions"));
        hTitle.setTextSize(16);
        hTitle.setTypeface(Typeface.DEFAULT_BOLD);
        hTitle.setTextColor(textPrimary);
        histHead.addView(hTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        MaterialButton clearBtn = new MaterialButton(this, null, com.google.android.material.R.attr.borderlessButtonStyle);
        clearBtn.setText(tr("क्लियर", "Clear"));
        clearBtn.setTextColor(ACCENT_RED);
        clearBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clear();
            renderHistory();
        });
        histHead.addView(clearBtn);
        histCard.addView(histHead);

        historyContainer = new LinearLayout(this);
        historyContainer.setOrientation(LinearLayout.VERTICAL);
        histCard.addView(historyContainer);
        renderHistory();

        return sv;
    }

    // TAB 5: Settings Tab
    private View buildSettingsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout appearCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(appearCard, tr("भाषा और थीम", "Language & Appearance"),
                tr("हिंदी / English और डार्क / लाइट मोड चुनें", "Switch language and Dark / Light mode"));

        LinearLayout langRow = new LinearLayout(this);
        langRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton hiBtn = makeOutlinedButton("हिंदी (Hindi)");
        hiBtn.setTextColor(isHi ? ACCENT_CYAN : textPrimary);
        hiBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "hi").apply();
            recreate();
        });
        LinearLayout.LayoutParams l1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l1.rightMargin = dp(6);
        langRow.addView(hiBtn, l1);

        MaterialButton enBtn = makeOutlinedButton("English");
        enBtn.setTextColor(!isHi ? ACCENT_CYAN : textPrimary);
        enBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "en").apply();
            recreate();
        });
        LinearLayout.LayoutParams l2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l2.leftMargin = dp(6);
        langRow.addView(enBtn, l2);
        appearCard.addView(langRow);

        LinearLayout themeRow = new LinearLayout(this);
        themeRow.setOrientation(LinearLayout.HORIZONTAL);
        themeRow.setGravity(Gravity.CENTER_VERTICAL);
        themeRow.setPadding(0, dp(14), 0, dp(4));

        LinearLayout tCol = new LinearLayout(this);
        tCol.setOrientation(LinearLayout.VERTICAL);
        tCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tt = new TextView(this);
        tt.setText(tr("डार्क मोड", "Dark Mode"));
        tt.setTextSize(14.5f);
        tt.setTypeface(Typeface.DEFAULT_BOLD);
        tt.setTextColor(textPrimary);
        tCol.addView(tt);
        TextView ts = new TextView(this);
        ts.setText(tr("बंद करने पर लाइट मोड चालू होगा", "Turn off for clean Light Mode"));
        ts.setTextSize(11.5f);
        ts.setTextColor(textSub);
        tCol.addView(ts);
        themeRow.addView(tCol);

        MaterialSwitch darkSw = new MaterialSwitch(this);
        darkSw.setChecked(isDark);
        darkSw.setOnCheckedChangeListener((b, checked) -> {
            prefs.edit().putBoolean(Prefs.DARK_MODE, checked).apply();
            recreate();
        });
        themeRow.addView(darkSw);
        appearCard.addView(themeRow);

        LinearLayout custCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(custCard, tr("कस्टमाइज़ेशन", "Customization"),
                tr("डिफ़ॉल्ट अलार्म टोन, वाइब्रेशन पैटर्न और नोटिफिकेशन", "Default tone, vibration pattern & notifications"));

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(textSub);
        updateRingtoneLabel();
        custCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton(tr("🎵 डिफ़ॉल्ट अलार्म टोन चुनें", "🎵 Pick Default Alarm Tone"));
        pickTone.setOnClickListener(v -> pickRingtone());
        custCard.addView(pickTone);

        vibPatternLabel = new TextView(this);
        vibPatternLabel.setTextSize(12.5f);
        vibPatternLabel.setTextColor(textSub);
        vibPatternLabel.setPadding(0, dp(12), 0, 0);
        updateVibLabel();
        custCard.addView(vibPatternLabel);

        MaterialButton vibBtn = makeOutlinedButton(tr("📳 वाइब्रेशन पैटर्न बदलें", "📳 Change Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        custCard.addView(vibBtn);

        MaterialButton notifBtn = makeOutlinedButton(tr("🔔 नोटिफिकेशन कंट्रोल खोलें", "🔔 Open Notification Controls"));
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        custCard.addView(notifBtn);

        return sv;
    }
    private void showSchedulerDialog() {
        String[] presets = isHi
                ? new String[]{
                    "नाइट सेफ रूटीन (22:00 – 07:00 → 80%)",
                    "सुबह ऑफिस रूटीन (06:00 – 09:00 → 90%)",
                    "दिन का संतुलित रूटीन (09:00 – 21:00 → 85%)",
                    "फुल ट्रैवल रूटीन (05:00 – 08:00 → 100%)"
                }
                : new String[]{
                    "Night Safe Routine (22:00 – 07:00 → 80%)",
                    "Morning Office Routine (06:00 – 09:00 → 90%)",
                    "Day Balanced Routine (09:00 – 21:00 → 85%)",
                    "Travel Full Routine (05:00 – 08:00 → 100%)"
                };
        new AlertDialog.Builder(this)
                .setTitle(tr("चार्जिंग शेड्यूल चुनें", "Choose Charging Schedule"))
                .setItems(presets, (d, which) -> {
                    int s = 22, e = 7, t = 80;
                    if (which == 1) { s = 6; e = 9; t = 90; }
                    else if (which == 2) { s = 9; e = 21; t = 85; }
                    else if (which == 3) { s = 5; e = 8; t = 100; }
                    prefs.edit()
                            .putBoolean(Prefs.SCHEDULER_ENABLED, true)
                            .putInt(Prefs.SCHED_START_HOUR, s)
                            .putInt(Prefs.SCHED_END_HOUR, e)
                            .putInt(Prefs.SCHED_TARGET_PERCENT, t)
                            .apply();
                    updateScheduleSummary();
                    Toast.makeText(this, tr("शेड्यूल सेव हो गया", "Schedule saved"), Toast.LENGTH_SHORT).show();
                })
                .show();
    }

    private void updateScheduleSummary() {
        if (schedSummaryText == null) return;
        boolean on = prefs.getBoolean(Prefs.SCHEDULER_ENABLED, false);
        int s = prefs.getInt(Prefs.SCHED_START_HOUR, 22);
        int e = prefs.getInt(Prefs.SCHED_END_HOUR, 7);
        int t = prefs.getInt(Prefs.SCHED_TARGET_PERCENT, 80);
        String window = String.format(Locale.US, "%02d:00 – %02d:00 → %d%%", s, e, t);
        schedSummaryText.setText(on
                ? (tr("सक्रिय शेड्यूल: ", "Active Schedule: ") + window)
                : (tr("शेड्यूल बंद है (", "Schedule Off (") + window + ")"));
    }

    private void renderCustomAlertChips() {
        customAlertsGroup.removeAllViews();
        List<Integer> levels = Prefs.getCustomAlertLevels(this);
        for (int lvl : levels) {
            Chip chip = new Chip(this);
            chip.setText(lvl + "%  ✕");
            chip.setTextSize(12.5f);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(ACCENT_CYAN));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(textPrimary);
            chip.setOnClickListener(v -> {
                List<Integer> cur = Prefs.getCustomAlertLevels(this);
                cur.remove(Integer.valueOf(lvl));
                Prefs.setCustomAlertLevels(this, cur);
                renderCustomAlertChips();
            });
            customAlertsGroup.addView(chip);
        }
    }

    private void showAddCustomAlertDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER);
        input.setHint(tr("उदाहरण: 50 या 60", "Example: 50 or 60"));
        new AlertDialog.Builder(this)
                .setTitle(tr("नया कस्टम % अलर्ट जोड़ें", "Add Custom % Alert"))
                .setMessage(tr("5 से 99 के बीच कोई भी बैटरी प्रतिशत डालें:", "Enter any battery percentage between 5 and 99:"))
                .setView(input)
                .setPositiveButton(tr("जोड़ें", "Add"), (d, w) -> {
                    try {
                        int val = Integer.parseInt(input.getText().toString().trim());
                        if (val >= 5 && val <= 99) {
                            List<Integer> cur = Prefs.getCustomAlertLevels(this);
                            if (!cur.contains(val)) {
                                cur.add(val);
                                Prefs.setCustomAlertLevels(this, cur);
                                renderCustomAlertChips();
                            }
                        } else {
                            Toast.makeText(this, tr("5 से 99 के बीच संख्या डालें", "Enter a number between 5 and 99"), Toast.LENGTH_SHORT).show();
                        }
                    } catch (Exception ignored) {}
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showVibPatternDialog() {
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int cur = prefs.getInt(Prefs.VIBRATION_PATTERN, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("वाइब्रेशन पैटर्न चुनें", "Select Vibration Pattern"))
                .setSingleChoiceItems(names, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.VIBRATION_PATTERN, which).apply();
                    updateVibLabel();
                    d.dismiss();
                })
                .show();
    }

    private void updateVibLabel() {
        if (vibPatternLabel == null) return;
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int idx = clamp(prefs.getInt(Prefs.VIBRATION_PATTERN, 0), 0, 3);
        vibPatternLabel.setText(tr("वाइब्रेशन पैटर्न: ", "Vibration Pattern: ") + names[idx]);
    }

    private View makeKpi(String label, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(8), dp(12), dp(8), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        val.setText("0");
        val.setTextSize(18);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(ACCENT_CYAN);
        box.addView(val);

        TextView l = new TextView(this);
        l.setText(label);
        l.setTextSize(10);
        l.setTextColor(textSub);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        card.setStrokeColor(strokeClr);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(18));
        card.setCardElevation(0);

        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.bottomMargin = bottomMargin;
        card.setLayoutParams(clp);

        LinearLayout inner = new LinearLayout(this);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(padH, padV, padH, padV);
        card.addView(inner);
        parent.addView(card);
        return inner;
    }

    private void addCardHeader(LinearLayout parent, String title, String sub) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(16.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(textSub);
        s.setPadding(0, dp(2), 0, dp(8));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(9), dp(12), dp(9));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(16);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11);
        subTv.setTextColor(ACCENT_CYAN);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key, Runnable onToggle) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(6), 0, dp(6));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(10);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(textSub);
        textCol.addView(s);
        row.addView(textCol);

        MaterialSwitch sw = new MaterialSwitch(this);
        sw.setChecked(prefs.getBoolean(key, false));
        sw.setOnCheckedChangeListener((b, checked) -> {
            prefs.edit().putBoolean(key, checked).apply();
            if (onToggle != null) onToggle.run();
        });
        row.addView(sw);
        parent.addView(row);
    }

    private interface IntConsumer { void accept(int v); }

    private Slider createSlider(int min, int max, int step, int current, IntConsumer onChange) {
        int clamped = clamp(current, min, max);
        int snapped = min + ((clamped - min) / step) * step;
        Slider slider = new Slider(this);
        slider.setValueFrom(min);
        slider.setValueTo(max);
        slider.setStepSize(step);
        slider.setValue(snapped);
        slider.setTrackActiveTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(isDark ? 0xFF1E293B : 0xFFCBD5E1));
        slider.setThumbTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13);
        tv.setTextColor(ACCENT_CYAN);
        tv.setPadding(0, dp(4), 0, 0);
        parent.addView(tv);

        parent.addView(createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        }));
    }

    private MaterialButton makeOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13);
        b.setCornerRadius(dp(12));
        b.setTextColor(textPrimary);
        b.setStrokeColor(ColorStateList.valueOf(strokeClr));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(6);
        b.setLayoutParams(lp);
        return b;
    }

    private void showPinDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        input.setHint("4-digit PIN");
        input.setText(prefs.getString(Prefs.ANTITHEFT_PIN, "1234"));
        new AlertDialog.Builder(this)
                .setTitle(tr("सुरक्षा PIN", "Security PIN"))
                .setMessage(tr("एंटी-थेफ्ट और मोशन अलार्म बंद करने के लिए 4+ अंकों का PIN डालें:",
                        "Set a 4+ digit PIN to unlock Anti-Theft & Motion alarms:"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    String pin = input.getText().toString().trim();
                    if (pin.length() >= 4) {
                        prefs.edit().putString(Prefs.ANTITHEFT_PIN, pin).apply();
                        Toast.makeText(this, tr("PIN अपडेट हो गया", "PIN updated"), Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(this, tr("कम से कम 4 अंक डालें", "Enter at least 4 digits"), Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void pickRingtone() {
        Intent i = new Intent(RingtoneManager.ACTION_RINGTONE_PICKER);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, tr("अलार्म टोन चुनें", "Select Alarm Tone"));
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        if (!cur.isEmpty()) i.putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(cur));
        ringtoneLauncher.launch(i);
    }

    private void updateRingtoneLabel() {
        if (ringtoneLabel == null) return;
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        String name = tr("सिस्टम डिफ़ॉल्ट अलार्म", "System Default Alarm");
        if (cur != null && !cur.isEmpty()) {
            try {
                Ringtone r = RingtoneManager.getRingtone(this, Uri.parse(cur));
                if (r != null) name = r.getTitle(this);
            } catch (Exception ignored) {}
        }
        ringtoneLabel.setText(tr("चुनी हुई टोन: ", "Selected Tone: ") + name);
    }

    private void renderHistory() {
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        kpiSessions.setText(String.valueOf(store.count()));
        kpiGain.setText("+" + store.averageGain() + "%");
        kpiAvgTime.setText(store.averageMinutes() + "m");

        if (healthChartView != null) {
            healthChartView.setData(store.getHealthLabels(), store.getHealthScores());
        }
        if (adviceText != null) {
            adviceText.setText(store.generateSmartAdvice(this));
        }

        historyContainer.removeAllViews();
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी कोई सेशन नहीं है। चार्जर कनेक्ट और डिस्कनेक्ट करने पर सेशन अपने-आप सेव होंगे।",
                    "No sessions yet. Plug and unplug charger to log sessions."));
            empty.setTextSize(12.5f);
            empty.setTextColor(textSub);
            empty.setPadding(0, dp(8), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(12.5f);
            row.setTextColor(textPrimary);
            row.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(10));
            row.setBackground(bg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = dp(6);
            historyContainer.addView(row, lp);
        }
    }
    @Override
    protected void onResume() {
        super.onResume();
        updatePermissionButtons();
        updateScheduleSummary();
        statsTicker = new Runnable() {
            @Override public void run() {
                refreshStats();
                handler.postDelayed(this, 2000);
            }
        };
        handler.post(statsTicker);
    }

    @Override
    protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
    }

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int target = Prefs.effectiveTargetPercent(this);
        int eta = b.estimatedMinutesToTarget(target);
        String schedTag = Prefs.isInScheduleWindow(this) ? " 📅" : "";
        String sub = eta > 0 ? ("~" + eta + " min → " + target + "%" + schedTag)
                : (b.charging ? (tr("टारगेट: ", "Target: ") + target + "%" + schedTag) : tr("ज़ीरो-रैम आइडल मोड", "Zero-RAM Idle"));
        gaugeView.update(b.percent, target, b.charging, sub);

        // Fast Charging Detector Live Banner
        if (speedBanner != null) {
            if (prefs.getBoolean(Prefs.FAST_CHARGE_DETECTOR_ENABLED, true)) {
                speedBanner.setVisibility(View.VISIBLE);
                GradientDrawable sbg = new GradientDrawable();
                sbg.setCornerRadius(dp(12));
                if (!b.charging) {
                    sbg.setColor(0x1894A3B8);
                    sbg.setStroke(dp(1), strokeClr);
                    speedBanner.setText(tr("⚡ फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें", "⚡ Fast Charging Detector Ready — Plug In"));
                    speedBanner.setTextColor(textSub);
                } else if (b.wattageW >= 25.0) {
                    sbg.setColor(0x2610B981);
                    sbg.setStroke(dp(1), ACCENT_GREEN);
                    speedBanner.setText(tr("⚡ सुपर फास्ट चार्जिंग चालू है", "⚡ Super Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(ACCENT_GREEN);
                } else if (b.wattageW >= 12.0 || b.currentNowMa >= 2200) {
                    sbg.setColor(0x260EA5E9);
                    sbg.setStroke(dp(1), ACCENT_CYAN);
                    speedBanner.setText(tr("⚡ फास्ट चार्जिंग चालू है", "⚡ Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(ACCENT_CYAN);
                } else if (b.wattageW >= 5.0 || b.currentNowMa >= 900) {
                    sbg.setColor(0x26F59E0B);
                    sbg.setStroke(dp(1), ACCENT_AMBER);
                    speedBanner.setText(tr("● सामान्य चार्जिंग", "● Normal Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(ACCENT_AMBER);
                } else {
                    sbg.setColor(0x26EF4444);
                    sbg.setStroke(dp(1), ACCENT_RED);
                    speedBanner.setText(tr("⚠ धीमी चार्जिंग — कृपया केबल/एडॉप्टर जाँचें", "⚠ Slow Charging — Check Cable/Adapter"));
                    speedBanner.setTextColor(ACCENT_RED);
                }
                speedBanner.setBackground(sbg);
            } else {
                speedBanner.setVisibility(View.GONE);
            }
        }

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(16));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : strokeClr);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "⚡ ACTIVE" : "0 RAM");
        statusPill.setTextColor(active ? ACCENT_GREEN : textSub);

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? tr("● चार्जर कनेक्ट: मॉनिटरिंग चालू है", "● Charger Connected: Monitoring Active")
                    : tr("✓ अनप्लग: बैकग्राउंड सर्विस बंद (0 RAM)", "✓ Unplugged: Background Service STOPPED (0 RAM)"));
            ramStatusText.setTextColor(active ? ACCENT_CYAN : ACCENT_GREEN);
        }

        tempVal.setText(String.format(Locale.US, "%.1f°C", b.temperatureExactC));
        tempSub.setText(b.tempBadge());
        tempSub.setTextColor(b.temperatureExactC >= 43 ? ACCENT_RED : (b.temperatureExactC >= 37 ? ACCENT_AMBER : ACCENT_GREEN));

        powerVal.setText(b.wattageW > 0.1 ? String.format(Locale.US, "%.1f W", b.wattageW) : (b.currentNowMa + " mA"));
        powerSub.setText(b.speedLabel());

        voltVal.setText(String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));
        voltSub.setText(b.plugText());

        healthVal.setText(b.healthText());
        int estCap = b.estimatedFullCapacityMah();
        healthSub.setText(estCap > 0 ? ("~" + estCap + " mAh") : "Optimal");
        healthSub.setTextColor("Good".equals(b.healthText()) ? ACCENT_GREEN : ACCENT_AMBER);

        if (capacityText != null) {
            capacityText.setText(estCap > 0
                    ? (tr("अनुमानित क्षमता: ~", "Estimated Capacity: ~") + estCap + " mAh\n"
                    + tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + String.format(Locale.US, "%.1f°C", b.temperatureExactC))
                    : (tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + tr("क्षमता मापने के लिए चार्जर लगाएं।", "Plug in charger to estimate mAh.")));
        }
    }

    private void updatePermissionButtons() {
        if (overlayBtn != null) {
            if (PowerReceiver.canAutoLaunch(this)) {
                overlayBtn.setText(tr("✓ ऑटो-ओपन परमिशन चालू है", "✓ Auto-Open on Plug-in Ready"));
                overlayBtn.setTextColor(ACCENT_GREEN);
            } else {
                overlayBtn.setText(tr("ऑटो-ओपन परमिशन चालू करें (ज़रूरी)", "Enable Auto-Open Permission (Recommended)"));
                overlayBtn.setTextColor(ACCENT_AMBER);
            }
        }
        if (battOptBtn != null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
                battOptBtn.setText(tr("✓ बैटरी ऑप्टिमाइज़ेशन बंद है", "✓ Battery Optimization Exempted"));
                battOptBtn.setTextColor(ACCENT_GREEN);
            } else {
                battOptBtn.setText(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
                battOptBtn.setTextColor(textPrimary);
            }
        }
    }

    private int clamp(int v, int min, int max) {
        return Math.max(min, Math.min(max, v));
    }

    private void askNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
                ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                        != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this,
                    new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
        }
    }

    private void syncServiceWithChargerState() {
        if (BatteryInfo.read(this).charging) {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
        } else {
            stopService(new Intent(this, BatteryMonitorService.class));
            prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        }
    }

    private void openOverlaySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                Intent i = new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:" + getPackageName()));
                startActivity(i);
            } catch (Exception ignored) {}
        }
    }

    private void openBatterySettings() {
        try {
            Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
            i.setData(Uri.parse("package:" + getPackageName()));
            startActivity(i);
        } catch (Exception e) {
            startActivity(new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS));
        }
    }

    private void openNotificationSettings() {
        try {
            Intent i = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS);
            i.putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName());
            startActivity(i);
        } catch (Exception ignored) {}
    }
}
