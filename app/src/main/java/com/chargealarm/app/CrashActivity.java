package com.chargealarm.app;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.os.Bundle;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

public class CrashActivity extends Activity {

    public static final String EXTRA_REPORT = "crash_report";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        String report = getIntent() != null ? getIntent().getStringExtra(EXTRA_REPORT) : null;
        if (report == null || report.trim().isEmpty()) {
            report = "Unknown startup error (no stacktrace available).";
        }
        final String finalReport = report;

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.parseColor("#0B1120"));
        int pad = Math.round(18 * getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad * 2, pad, pad);

        TextView title = new TextView(this);
        title.setText("ChargeAlarm Error Log (Crash Catcher)");
        title.setTextColor(Color.parseColor("#F87171"));
        title.setTextSize(18f);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        root.addView(title);

        TextView sub = new TextView(this);
        sub.setText("इस एरर को कॉपी करके भेजें ताकि तुरंत फिक्स किया जा सके:");
        sub.setTextColor(Color.parseColor("#CBD5E1"));
        sub.setTextSize(13f);
        sub.setPadding(0, pad / 2, 0, pad / 2);
        root.addView(sub);

        LinearLayout btnRow = new LinearLayout(this);
        btnRow.setOrientation(LinearLayout.HORIZONTAL);

        Button copyBtn = new Button(this);
        copyBtn.setText("कॉपी करें (Copy)");
        copyBtn.setOnClickListener(v -> {
            ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
            if (cm != null) {
                cm.setPrimaryClip(ClipData.newPlainText("ChargeAlarm Crash", finalReport));
                Toast.makeText(this, "Error log copied!", Toast.LENGTH_SHORT).show();
            }
        });
        btnRow.addView(copyBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        Button restartBtn = new Button(this);
        restartBtn.setText("रीस्टार्ट (Restart)");
        restartBtn.setOnClickListener(v -> {
            Intent i = new Intent(this, MainActivity.class);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
            startActivity(i);
            finish();
        });
        btnRow.addView(restartBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        root.addView(btnRow);

        ScrollView sv = new ScrollView(this);
        TextView trace = new TextView(this);
        trace.setText(finalReport);
        trace.setTextColor(Color.parseColor("#E2E8F0"));
        trace.setTextSize(11.5f);
        trace.setTypeface(Typeface.MONOSPACE);
        trace.setTextIsSelectable(true);
        trace.setPadding(0, pad / 2, 0, pad);
        sv.addView(trace);
        root.addView(sv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        setContentView(root);
    }
}
