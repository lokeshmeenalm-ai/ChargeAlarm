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

    private static final int BG_DARK = 0xFF0B1120;
    private static final int NAV_BG = 0xFF0F172A;
    private static final int CARD_BG = 0xFF131C31;
    private static final int TILE_BG = 0xFF0F172A;
    private static final int STROKE_CLR = 0xFF1E2D4A;
    private static final int TEXT_PRIMARY = 0xFFF8FAFC;
    private static final int TEXT_SUB = 0xFF94A3B8;
    private static final int ACCENT_CYAN = 0xFF38BDF8;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private TextView statusPill, ramStatusText, capacityText;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory;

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
        askNotificationPermission();
        syncServiceWithChargerState();
        buildUi();

        ContextCompat.registerReceiver(this, closeAppReceiver,
                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
        closeReceiverRegistered = true;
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
        shell.setBackgroundColor(BG_DARK);

        // Fixed Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(18), dp(14), dp(18), dp(10));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText("ChargeAlarm");
        appTitle.setTextSize(21);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(TEXT_PRIMARY);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText("Zero-RAM Auto Guard • v4.0");
        appSub.setTextSize(11.5f);
        appSub.setTextColor(TEXT_SUB);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(10), dp(5), dp(10), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        testTopBtn.setText("Test");
        testTopBtn.setTextSize(12);
        testTopBtn.setTextColor(ACCENT_CYAN);
        testTopBtn.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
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

        // Tab Content Container (fills remaining height cleanly)
        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        tabMonitor = buildMonitorTab();
        tabAlarms = buildAlarmsTab();
        tabSafety = buildSafetyTab();
        tabHistory = buildHistoryTab();

        tabAlarms.setVisibility(View.GONE);
        tabSafety.setVisibility(View.GONE);
        tabHistory.setVisibility(View.GONE);

        content.addView(tabMonitor);
        content.addView(tabAlarms);
        content.addView(tabSafety);
        content.addView(tabHistory);
        shell.addView(content);

        // Fixed Modern Bottom Navigation Bar
        View divider = new View(this);
        divider.setBackgroundColor(STROKE_CLR);
        shell.addView(divider, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));

        BottomNavigationView nav = new BottomNavigationView(this);
        nav.setBackgroundColor(NAV_BG);
        nav.inflateMenu(R.menu.bottom_nav_menu);
        nav.setLabelVisibilityMode(NavigationBarView.LABEL_VISIBILITY_LABELED);
        int[][] states = new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}};
        int[] colors = new int[]{ACCENT_CYAN, TEXT_SUB};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(0x2238BDF8));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            tabMonitor.setVisibility(id == R.id.nav_monitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(id == R.id.nav_alarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(id == R.id.nav_safety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(id == R.id.nav_history ? View.VISIBLE : View.GONE);
            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) updatePermissionButtons();
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        setContentView(shell);
    }

    // TAB 1: Zero-Scroll Live Monitor Dashboard
    private View buildMonitorTab() {
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(4), dp(16), dp(10));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        // Gauge Area (flexible weight so it never overflows any screen)
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        gaugeView = new BatteryGaugeView(this);
        gaugeWrap.addView(gaugeView);
        col.addView(gaugeWrap);

        // Compact 2x2 Telemetry Grid
        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.bottomMargin = dp(8);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile("TEMP", tempVal, tempSub, dp(4), 0));
        row1.addView(makeTile("POWER", powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(10);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile("VOLTAGE", voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile("HEALTH", healthVal, healthSub, 0, dp(4)));
        col.addView(row2);

        // Compact Target Card right on Dashboard
        LinearLayout targetCard = addCard(col, dp(14), dp(12), 0);

        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText("Alarm at " + curTarget + "%");
        targetLabel.setTextSize(15);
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
            chip.setChipMinHeight(dp(28));
            chip.setEnsureMinTouchTargetSize(false);
            chip.setChipBackgroundColor(ColorStateList.valueOf(TILE_BG));
            chip.setChipStrokeColor(ColorStateList.valueOf(STROKE_CLR));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(TEXT_PRIMARY);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText("Alarm at " + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        topTarget.addView(presets);
        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText("Alarm at " + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        return col;
    }

    // TAB 2: Alarms & Sound Controls
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
        sv.addView(col);

        LinearLayout rulesCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(rulesCard, "Charging Alerts", "चार्जिंग के दौरान स्मार्ट अलर्ट्स");
        addSwitchRow(rulesCard, "Target Charge Alarm", "तय % पर पहुँचते ही अलार्म बजे", Prefs.MONITOR_ENABLED);
        addSwitchRow(rulesCard, "Full Charge (100%) Alarm", "100% पूरा होने पर अलग अलर्ट", Prefs.FULL_CHARGE_ALARM);
        addSwitchRow(rulesCard, "Overcharge Reminder", "टारगेट से +5% ज़्यादा होने पर याद दिलाए", Prefs.OVERCHARGE_REMINDER);
        addSwitchRow(rulesCard, "Slow Charger Alert", "केबल/एडॉप्टर धीमा हो (<450mA) तो चेतावनी", Prefs.SLOW_CHARGER_ALERT);
        addSwitchRow(rulesCard, "Quiet Hours (11 PM – 7 AM)", "रात में तेज़ सायरन की जगह शांत वाइब्रेशन", Prefs.QUIET_HOURS_ENABLED);

        LinearLayout expCard = addCard(col, dp(16), dp(14), 0);
        addCardHeader(expCard, "Sound & Experience", "अलार्म टोन, वॉइस और वाइब्रेशन");

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(TEXT_SUB);
        updateRingtoneLabel();
        expCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton("🎵 Custom Alarm Tone चुनें");
        pickTone.setOnClickListener(v -> pickRingtone());
        expCard.addView(pickTone);

        addSwitchRow(expCard, "Voice Announcement (TTS)", "अलार्म के साथ बैटरी लेवल बोलकर बताए", Prefs.VOICE_ANNOUNCE_ENABLED);
        addSwitchRow(expCard, "Vibration", "तेज़ वाइब्रेशन पैटर्न", Prefs.VIBRATE_ENABLED);
        addSwitchRow(expCard, "Rising Volume", "आवाज़ धीरे-धीरे तेज़ हो", Prefs.RISING_VOLUME);
        addSwitchRow(expCard, "Flashlight Blink", "कैमरा फ्लैशलाइट ब्लिंक करे", Prefs.FLASHLIGHT_ENABLED);
        addSliderRow(expCard, "Auto-Stop", Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, "Snooze", Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        return sv;
    }

    // TAB 3: Zero-RAM Engine, Auto-Launch & Safety
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
        sv.addView(col);

        // Zero-RAM Auto Engine Card
        LinearLayout autoCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(autoCard, "Zero-RAM Auto Engine", "चार्जर लगते ही चालू, हटते ही बंद — बैकग्राउंड RAM = 0");

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setTextColor(ACCENT_GREEN);
        ramStatusText.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(10));
        ramStatusText.setBackground(rbg);
        autoCard.addView(ramStatusText);

        addSwitchRow(autoCard, "Auto-Open on Charger Plug-in", "चार्जर लगाते ही ऐप अपने-आप खुले", Prefs.AUTO_OPEN_ON_PLUG);
        addSwitchRow(autoCard, "Auto-Close on Unplug", "चार्जर हटाते ही ऐप और सर्विस तुरंत बंद हो", Prefs.AUTO_CLOSE_ON_UNPLUG);

        overlayBtn = makeOutlinedButton("Enable Auto-Open Permission (Android 10+)");
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        battOptBtn = makeOutlinedButton("Battery Optimization बंद करें");
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        // Safety & Anti-Theft Card
        LinearLayout safeCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(safeCard, "Thermal & Anti-Theft", "ओवरहीट और चार्जर चोरी से सुरक्षा");
        addSwitchRow(safeCard, "Overheat Warning", "बैटरी ज़्यादा गरम होने पर अलार्म", Prefs.TEMP_WARNING_ENABLED);
        addSliderRow(safeCard, "Temp Limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");
        addSwitchRow(safeCard, "Anti-Theft Charger Guard", "चार्जर निकलते ही PIN-लॉक अलार्म", Prefs.ANTITHEFT_ENABLED);

        MaterialButton pinBtn = makeOutlinedButton("Change Anti-Theft PIN (Default: 1234)");
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);

        // Battery Capacity Diagnostics
        LinearLayout capCard = addCard(col, dp(16), dp(14), 0);
        addCardHeader(capCard, "Battery Diagnostics", "हार्डवेयर से अनुमानित बैटरी क्षमता");
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(TEXT_PRIMARY);
        capCard.addView(capacityText);

        return sv;
    }

    // TAB 4: History & Insights
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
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
        kpiRow.addView(makeKpi("SESSIONS", kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi("AVG GAIN", kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi("AVG TIME", kpiAvgTime, 0, dp(4)));
        col.addView(kpiRow);

        LinearLayout histCard = addCard(col, dp(16), dp(14), 0);
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText("Recent Sessions");
        hTitle.setTextSize(16);
        hTitle.setTypeface(Typeface.DEFAULT_BOLD);
        hTitle.setTextColor(TEXT_PRIMARY);
        histHead.addView(hTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        MaterialButton clearBtn = new MaterialButton(this, null, com.google.android.material.R.attr.borderlessButtonStyle);
        clearBtn.setText("Clear");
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

    private View makeKpi(String label, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(8), dp(12), dp(8), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(CARD_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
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
        l.setTextColor(TEXT_SUB);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(CARD_BG);
        card.setStrokeColor(STROKE_CLR);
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
        t.setTextColor(TEXT_PRIMARY);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(TEXT_SUB);
        s.setPadding(0, dp(2), 0, dp(8));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(CARD_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(TEXT_SUB);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(16.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(TEXT_PRIMARY);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11);
        subTv.setTextColor(ACCENT_CYAN);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key) {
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
        t.setTextColor(TEXT_PRIMARY);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(TEXT_SUB);
        textCol.addView(s);
        row.addView(textCol);

        MaterialSwitch sw = new MaterialSwitch(this);
        sw.setChecked(prefs.getBoolean(key, false));
        sw.setOnCheckedChangeListener((b, checked) -> prefs.edit().putBoolean(key, checked).apply());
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
        slider.setTrackInactiveTintList(ColorStateList.valueOf(0xFF1E293B));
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
        b.setTextColor(TEXT_PRIMARY);
        b.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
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
                .setTitle("Anti-Theft PIN")
                .setMessage("चार्जर निकलने पर अलार्म बंद करने के लिए नया PIN सेट करें:")
                .setView(input)
                .setPositiveButton("Save", (d, w) -> {
                    String pin = input.getText().toString().trim();
                    if (pin.length() >= 4) {
                        prefs.edit().putString(Prefs.ANTITHEFT_PIN, pin).apply();
                        Toast.makeText(this, "PIN अपडेट हो गया", Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(this, "कम से कम 4 अंकों का PIN डालें", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void pickRingtone() {
        Intent i = new Intent(RingtoneManager.ACTION_RINGTONE_PICKER);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Alarm Tone चुनें");
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        if (!cur.isEmpty()) i.putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(cur));
        ringtoneLauncher.launch(i);
    }

    private void updateRingtoneLabel() {
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        String name = "System Default Alarm";
        if (cur != null && !cur.isEmpty()) {
            try {
                Ringtone r = RingtoneManager.getRingtone(this, Uri.parse(cur));
                if (r != null) name = r.getTitle(this);
            } catch (Exception ignored) {}
        }
        ringtoneLabel.setText("Selected Tone: " + name);
    }

    private void renderHistory() {
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        kpiSessions.setText(String.valueOf(store.count()));
        kpiGain.setText("+" + store.averageGain() + "%");
        kpiAvgTime.setText(store.averageMinutes() + "m");

        historyContainer.removeAllViews();
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("अभी कोई सेशन नहीं है। चार्जर कनेक्ट और डिस्कनेक्ट करने पर सेशन अपने-आप सेव होंगे।");
            empty.setTextSize(12.5f);
            empty.setTextColor(TEXT_SUB);
            empty.setPadding(0, dp(8), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(12.5f);
            row.setTextColor(TEXT_PRIMARY);
            row.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(TILE_BG);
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
        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);
        int eta = b.estimatedMinutesToTarget(target);
        String sub = eta > 0 ? ("~" + eta + " min to " + target + "%")
                : (b.charging ? ("Target: " + target + "%") : "Zero-RAM Idle Mode");
        gaugeView.update(b.percent, target, b.charging, sub);

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(16));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : STROKE_CLR);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "⚡ ACTIVE" : "0 RAM");
        statusPill.setTextColor(active ? ACCENT_GREEN : TEXT_SUB);

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? "● Charger Connected: Monitoring Active"
                    : "✓ Unplugged: Background Service STOPPED (0 RAM)");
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
                    ? ("Estimated Full Capacity: ~" + estCap + " mAh\nHealth: " + b.healthText() + " • Temp: " + String.format(Locale.US, "%.1f°C", b.temperatureExactC))
                    : ("Health: " + b.healthText() + " • Plug in charger to estimate full mAh capacity."));
        }
    }

    private void updatePermissionButtons() {
        if (overlayBtn != null) {
            if (PowerReceiver.canAutoLaunch(this)) {
                overlayBtn.setText("✓ Auto-Open on Plug-in Ready");
                overlayBtn.setTextColor(ACCENT_GREEN);
            } else {
                overlayBtn.setText("Enable Auto-Open Permission (Recommended)");
                overlayBtn.setTextColor(ACCENT_AMBER);
            }
        }
        if (battOptBtn != null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
                battOptBtn.setText("✓ Battery Optimization Exempted");
                battOptBtn.setTextColor(ACCENT_GREEN);
            } else {
                battOptBtn.setText("Battery Optimization बंद करें");
                battOptBtn.setTextColor(TEXT_PRIMARY);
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
            // Strict Zero-RAM enforcement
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
}
