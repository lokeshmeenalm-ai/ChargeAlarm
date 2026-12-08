package com.chargealarm.app;

import android.Manifest;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Switch;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

public class MainActivity extends AppCompatActivity {

    private SharedPreferences prefs;
    private TextView statsView;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        askNotificationPermission();
        startServiceIfCharging();
        buildUi();
    }

    private void buildUi() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(40, 50, 40, 60);
        scroll.addView(root);

        root.addView(header("🔋 Charge Alarm"));

        statsView = new TextView(this);
        statsView.setTextSize(15);
        statsView.setPadding(0, 10, 0, 20);
        root.addView(statsView);

        root.addView(section("Charge alarm"));
        root.addView(seek("इस % पर alarm बजे", Prefs.TARGET_PERCENT, 10, 100, "%"));
        root.addView(sw("Monitoring चालू रखें", Prefs.MONITOR_ENABLED));
        root.addView(sw("Full (100%) charge alarm", Prefs.FULL_CHARGE_ALARM));
        root.addView(sw("Overcharge reminder", Prefs.OVERCHARGE_REMINDER));

        root.addView(section("Low battery"));
        root.addView(sw("Low battery alarm", Prefs.LOW_BATTERY_ENABLED));
        root.addView(seek("Low battery %", Prefs.LOW_BATTERY_PERCENT, 5, 50, "%"));

        root.addView(section("Safety"));
        root.addView(sw("Temperature warning", Prefs.TEMP_WARNING_ENABLED));
        root.addView(seek("Temperature limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, "°C"));
        root.addView(sw("Anti-theft (charger निकले तो alarm)", Prefs.ANTITHEFT_ENABLED));

        root.addView(section("Alarm style"));
        root.addView(sw("Vibration", Prefs.VIBRATE_ENABLED));
        root.addView(sw("आवाज़ धीरे-धीरे बढ़े", Prefs.RISING_VOLUME));
        root.addView(sw("Flashlight blink", Prefs.FLASHLIGHT_ENABLED));
        root.addView(seek("Auto-stop (seconds)", Prefs.AUTO_STOP_SECONDS, 15, 300, "s"));
        root.addView(seek("Snooze (minutes)", Prefs.SNOOZE_MINUTES, 1, 30, "m"));

        root.addView(section("Actions"));
        Button start = new Button(this);
        start.setText("Monitoring अभी शुरू करें");
        start.setOnClickListener(v -> {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
        });
        root.addView(start);

        Button battOpt = new Button(this);
        battOpt.setText("Battery optimization बंद करें");
        battOpt.setOnClickListener(v -> openBatterySettings());
        root.addView(battOpt);

        Button notif = new Button(this);
        notif.setText("Notification settings");
        notif.setOnClickListener(v -> openNotificationSettings());
        root.addView(notif);

        root.addView(section("Charging history"));
        if (new ChargeHistoryStore(this).formatted().isEmpty()) {
            root.addView(para("अभी कोई history नहीं।"));
        } else {
            for (String s : new ChargeHistoryStore(this).formatted()) root.addView(para(s));
        }

        root.addView(para("\nनोट: Android 10+ में background से app अपने-आप पूरा नहीं खुलता, " +
                "इसलिए उन phones पर full-screen alarm notification आता है। Android 9 या पुराने में " +
                "screen सीधे खुल जाती है। सही से चलने के लिए ऊपर battery optimization बंद करें।"));

        setContentView(scroll);
    }

    @Override protected void onResume() {
        super.onResume();
        statsTicker = new Runnable() {
            @Override public void run() {
                refreshStats();
                handler.postDelayed(this, 2000);
            }
        };
        handler.post(statsTicker);
    }

    @Override protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
    }

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int eta = b.estimatedMinutesToTarget(prefs.getInt(Prefs.TARGET_PERCENT, 80));
        String etaText = eta > 0 ? "\nTarget तक: ~" + eta + " min" : "";
        statsView.setText(
                "Battery: " + b.percent + "%   " + (b.charging ? "(charging)" : "(not charging)") +
                "\nSource: " + b.plugText() +
                "\nTemp: " + b.temperatureC + "°C   Voltage: " + (b.voltageMv / 1000.0) + " V" +
                "\nCurrent: " + b.currentNowMa + " mA   Health: " + b.healthText() + etaText);
    }

    private TextView header(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(28); v.setGravity(Gravity.CENTER);
        v.setPadding(0, 0, 0, 10);
        return v;
    }

    private TextView section(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(19); v.setTextColor(0xFF2563EB);
        v.setPadding(0, 35, 0, 10);
        return v;
    }

    private TextView para(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(15); v.setPadding(0, 6, 0, 6);
        return v;
    }

    private View sw(String label, String key) {
        Switch s = new Switch(this);
        s.setText(label); s.setTextSize(16);
        s.setPadding(0, 14, 0, 14);
        s.setChecked(prefs.getBoolean(key, false));
        s.setOnCheckedChangeListener((b, checked) ->
                prefs.edit().putBoolean(key, checked).apply());
        return s;
    }

    private View seek(String label, String key, int min, int max, String suffix) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(0, 14, 0, 14);

        int current = prefs.getInt(key, min);
        TextView tv = new TextView(this);
        tv.setTextSize(16);
        tv.setText(label + ": " + current + suffix);
        box.addView(tv);

        SeekBar bar = new SeekBar(this);
        bar.setMax(max - min);
        bar.setProgress(current - min);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar sb, int p, boolean u) {
                int value = p + min;
                tv.setText(label + ": " + value + suffix);
                prefs.edit().putInt(key, value).apply();
            }
            @Override public void onStartTrackingTouch(SeekBar sb) {}
            @Override public void onStopTrackingTouch(SeekBar sb) {}
        });
        box.addView(bar);
        return box;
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
