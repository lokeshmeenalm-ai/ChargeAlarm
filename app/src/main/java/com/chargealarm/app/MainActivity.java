package com.chargealarm.app;

import android.Manifest;
import android.content.Intent;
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

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.slider.Slider;

import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private static final int BG_DARK = 0xFF0B1120;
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
    private TextView statusPill, tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel;
    private Slider targetSlider;
    private MaterialButton battOptBtn;
    private LinearLayout historyContainer;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;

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
        startServiceIfCharging();
        buildUi();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(BG_DARK);
        scroll.setFillViewport(true);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(18), dp(20), dp(18), dp(36));
        scroll.addView(root);

        // 1. Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(4), 0, dp(4), dp(16));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        titleCol.setLayoutParams(tlp);

        TextView appTitle = new TextView(this);
        appTitle.setText("Charge Alarm");
        appTitle.setTextSize(24);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(TEXT_PRIMARY);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText("Smart Battery Guard • v3.0");
        appSub.setTextSize(12.5f);
        appSub.setTextColor(TEXT_SUB);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(12);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(12), dp(6), dp(12), dp(6));
        topBar.addView(statusPill);
        root.addView(topBar);

        // 2. Hero Battery Card + 2x2 Telemetry Grid
        LinearLayout heroCard = addCard(root);
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);

        gaugeView = new BatteryGaugeView(this);
        heroCard.addView(gaugeView);

        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.topMargin = dp(12);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile("TEMPERATURE", tempVal, tempSub, dp(6), 0));
        row1.addView(makeTile("POWER", powerVal, powerSub, 0, dp(6)));
        heroCard.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.topMargin = dp(10);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile("VOLTAGE", voltVal, voltSub, dp(6), 0));
        row2.addView(makeTile("HEALTH", healthVal, healthSub, 0, dp(6)));
        heroCard.addView(row2);

        // 3. Target & Quick Presets Card
        LinearLayout targetCard = addCard(root);
        addCardHeader(targetCard, "Charge Target", "बैटरी की लंबी लाइफ के लिए 80%–85% बेस्ट है");

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText("Alarm Target: " + curTarget + "%");
        targetLabel.setTextSize(16);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(ACCENT_CYAN);
        targetLabel.setPadding(0, dp(8), 0, dp(4));
        targetCard.addView(targetLabel);

        ChipGroup presets = new ChipGroup(this);
        presets.setChipSpacingHorizontal(dp(8));
        int[] presetVals = {80, 85, 90, 95, 100};
        for (int pv : presetVals) {
            Chip chip = new Chip(this);
            chip.setText(pv + "%");
            chip.setChipBackgroundColor(ColorStateList.valueOf(TILE_BG));
            chip.setChipStrokeColor(ColorStateList.valueOf(STROKE_CLR));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(TEXT_PRIMARY);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText("Alarm Target: " + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        targetCard.addView(presets);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText("Alarm Target: " + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        addSwitchRow(targetCard, "Target Charge Alarm", "तय % पर पहुँचते ही अलार्म बजे", Prefs.MONITOR_ENABLED, null);
        addSwitchRow(targetCard, "Full Charge (100%) Alarm", "100% पूरा होने पर अलग से अलर्ट", Prefs.FULL_CHARGE_ALARM, null);
        addSwitchRow(targetCard, "Overcharge Reminder", "टारगेट से +5% ज़्यादा होने पर याद दिलाए", Prefs.OVERCHARGE_REMINDER, null);
        addSwitchRow(targetCard, "Smart Quiet Hours (11 PM – 7 AM)", "रात में तेज़ सायरन की जगह शांत वाइब्रेशन", Prefs.QUIET_HOURS_ENABLED, null);

        // 4. Battery Safety & Anti-Theft Card
        LinearLayout safetyCard = addCard(root);
        addCardHeader(safetyCard, "Safety & Anti-Theft", "ओवरहीट, लो बैटरी और चार्जर चोरी से सुरक्षा");

        addSwitchRow(safetyCard, "Low Battery Alarm", "बैटरी कम होने पर अलर्ट दे", Prefs.LOW_BATTERY_ENABLED, null);
        addSliderRow(safetyCard, "Low Battery Limit", Prefs.LOW_BATTERY_PERCENT, 5, 50, 1, "%");

        addSwitchRow(safetyCard, "Overheat Warning", "बैटरी ज़्यादा गरम होने पर अलार्म", Prefs.TEMP_WARNING_ENABLED, null);
        addSliderRow(safetyCard, "Temperature Limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        addSwitchRow(safetyCard, "Anti-Theft Charger Guard", "चार्जर निकलते ही PIN-लॉक अलार्म बजे", Prefs.ANTITHEFT_ENABLED, null);

        MaterialButton pinBtn = makeOutlinedButton("Change Anti-Theft PIN (Default: 1234)");
        pinBtn.setOnClickListener(v -> showPinDialog());
        safetyCard.addView(pinBtn);

        // 5. Alarm Experience Card
        LinearLayout alarmCard = addCard(root);
        addCardHeader(alarmCard, "Alarm Experience", "साउंड, वॉइस अनाउंसमेंट और वाइब्रेशन कंट्रोल");

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(13);
        ringtoneLabel.setTextColor(TEXT_SUB);
        ringtoneLabel.setPadding(0, dp(4), 0, dp(8));
        updateRingtoneLabel();
        alarmCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton("🎵 Custom Alarm Tone चुनें");
        pickTone.setOnClickListener(v -> pickRingtone());
        alarmCard.addView(pickTone);

        addSwitchRow(alarmCard, "Voice Announcement (TTS)", "अलार्म के साथ बैटरी लेवल बोलकर बताए", Prefs.VOICE_ANNOUNCE_ENABLED, null);
        addSwitchRow(alarmCard, "Vibration Pattern", "तेज़ वाइब्रेशन अलर्ट", Prefs.VIBRATE_ENABLED, null);
        addSwitchRow(alarmCard, "Rising Volume", "आवाज़ धीरे-धीरे तेज़ हो", Prefs.RISING_VOLUME, null);
        addSwitchRow(alarmCard, "Flashlight Blink", "अलार्म के समय कैमरा फ्लैश ब्लिंक करे", Prefs.FLASHLIGHT_ENABLED, null);
        addSliderRow(alarmCard, "Auto-Stop Timer", Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(alarmCard, "Snooze Duration", Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        // 6. Quick Actions & System Permissions Card
        LinearLayout actionCard = addCard(root);
        addCardHeader(actionCard, "Quick Controls", "बैकग्राउंड सर्विस, टेस्ट अलार्म और परमिशन");

        LinearLayout btnRow = new LinearLayout(this);
        btnRow.setOrientation(LinearLayout.HORIZONTAL);

        MaterialButton startBtn = makeFilledButton("Start Guard", ACCENT_CYAN, 0xFF061523);
        startBtn.setOnClickListener(v -> {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
            Toast.makeText(this, "Battery Guard शुरू हो गया", Toast.LENGTH_SHORT).show();
            handler.postDelayed(this::refreshStats, 400);
        });
        LinearLayout.LayoutParams b1lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b1lp.rightMargin = dp(6);
        btnRow.addView(startBtn, b1lp);

        MaterialButton testBtn = makeFilledButton("Test Alarm", ACCENT_GREEN, 0xFF042016);
        testBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        LinearLayout.LayoutParams b2lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b2lp.leftMargin = dp(6);
        btnRow.addView(testBtn, b2lp);
        actionCard.addView(btnRow);

        battOptBtn = makeOutlinedButton("Battery Optimization बंद करें");
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        actionCard.addView(battOptBtn);

        MaterialButton notifBtn = makeOutlinedButton("Notification Settings");
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        actionCard.addView(notifBtn);

        // 7. Charging History Card
        LinearLayout histCard = addCard(root);
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText("Charging History");
        hTitle.setTextSize(18);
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

        setContentView(scroll);
    }

    private LinearLayout addCard(LinearLayout parent) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(CARD_BG);
        card.setStrokeColor(STROKE_CLR);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(20));
        card.setCardElevation(0);

        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.bottomMargin = dp(14);
        card.setLayoutParams(clp);

        LinearLayout inner = new LinearLayout(this);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(dp(18), dp(16), dp(18), dp(16));
        card.addView(inner);
        parent.addView(card);
        return inner;
    }

    private void addCardHeader(LinearLayout parent, String title, String sub) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(18);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(TEXT_PRIMARY);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12.5f);
        s.setTextColor(TEXT_SUB);
        s.setPadding(0, dp(2), 0, dp(10));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(14), dp(12), dp(14), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(TILE_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10.5f);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(TEXT_SUB);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(18);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(TEXT_PRIMARY);
        valTv.setPadding(0, dp(4), 0, dp(2));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11.5f);
        subTv.setTextColor(ACCENT_CYAN);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key, Runnable onToggle) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(8), 0, dp(8));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(12);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(15);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(TEXT_PRIMARY);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(TEXT_SUB);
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
        slider.setTrackInactiveTintList(ColorStateList.valueOf(0xFF1E293B));
        slider.setThumbTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13.5f);
        tv.setTextColor(ACCENT_CYAN);
        tv.setPadding(0, dp(6), 0, 0);
        parent.addView(tv);

        Slider slider = createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        });
        parent.addView(slider);
    }

    private MaterialButton makeFilledButton(String text, int bgColor, int textColor) {
        MaterialButton b = new MaterialButton(this);
        b.setText(text);
        b.setTextSize(14);
        b.setCornerRadius(dp(14));
        b.setBackgroundTintList(ColorStateList.valueOf(bgColor));
        b.setTextColor(textColor);
        b.setPadding(0, dp(12), 0, dp(12));
        return b;
    }

    private MaterialButton makeOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13.5f);
        b.setCornerRadius(dp(14));
        b.setTextColor(TEXT_PRIMARY);
        b.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(8);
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
        historyContainer.removeAllViews();
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("अभी कोई चार्जिंग हिस्ट्री नहीं है। चार्जर कनेक्ट करने पर सेशन अपने-आप सेव होंगे।");
            empty.setTextSize(13);
            empty.setTextColor(TEXT_SUB);
            empty.setPadding(0, dp(6), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        TextView summary = new TextView(this);
        summary.setText("Sessions: " + store.count() + "  •  Avg Gain: +" + store.averageGain() + "%");
        summary.setTextSize(12.5f);
        summary.setTextColor(ACCENT_GREEN);
        summary.setPadding(0, 0, 0, dp(10));
        historyContainer.addView(summary);

        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(13);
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
        updateBatteryOptButton();
        renderHistory();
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
        String sub = eta > 0 ? ("~" + eta + " min to " + target + "%") : ("Target: " + target + "%");
        gaugeView.update(b.percent, target, b.charging, sub);

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false);
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(20));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : STROKE_CLR);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "● ACTIVE" : "○ STANDBY");
        statusPill.setTextColor(active ? ACCENT_GREEN : TEXT_SUB);

        tempVal.setText(String.format(Locale.US, "%.1f°C", b.temperatureExactC));
        tempSub.setText(b.tempBadge());
        tempSub.setTextColor(b.temperatureExactC >= 43 ? ACCENT_RED : (b.temperatureExactC >= 37 ? ACCENT_AMBER : ACCENT_GREEN));

        powerVal.setText(b.wattageW > 0.1 ? String.format(Locale.US, "%.1f W", b.wattageW) : (b.currentNowMa + " mA"));
        powerSub.setText(b.currentNowMa + " mA");

        voltVal.setText(String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));
        voltSub.setText(b.plugText());

        healthVal.setText(b.healthText());
        healthSub.setText("Good".equals(b.healthText()) ? "Optimal" : "Check Battery");
        healthSub.setTextColor("Good".equals(b.healthText()) ? ACCENT_GREEN : ACCENT_AMBER);
    }

    private void updateBatteryOptButton() {
        PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
        if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
            battOptBtn.setText("✓ Battery Optimization Exempted");
            battOptBtn.setTextColor(ACCENT_GREEN);
        } else {
            battOptBtn.setText("Battery Optimization बंद करें (Recommended)");
            battOptBtn.setTextColor(TEXT_PRIMARY);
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

    private void startServiceIfCharging() {
        if (BatteryInfo.read(this).charging) {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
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
