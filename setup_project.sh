#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V13'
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
    ("versionCode 17", "versionCode 18"),
    ("versionName '12.0'", "versionName '13.0'")
])

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v12.0", "Material You v13.0")

ma_txt = ma_txt.replace(
    "DeviceCompat.isLowSpecDevice(this) ? dp(156) : dp(182)",
    "DeviceCompat.isLowSpecDevice(this) ? dp(126) : dp(142)",
    1
)
ma_txt = ma_txt.replace(
    "        LinearLayout dashCard = addCard(col, dp(14), dp(10), dp(8));\n"
    "        TextView dashTitle = new TextView(this);\n"
    "        dashTitle.setText(tr(\"एक्टिव स्टेटस डैशबोर्ड\", \"Active Status Dashboard\"));\n"
    "        dashTitle.setTextSize(13f);\n"
    "        dashTitle.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        dashTitle.setTextColor(accentPrimary);\n"
    "        dashCard.addView(dashTitle);\n"
    "        activeDashSafety = new TextView(this);\n"
    "        activeDashSafety.setTextSize(11.5f); activeDashSafety.setTextColor(textPrimary);\n"
    "        activeDashSafety.setPadding(0, dp(4), 0, dp(1));\n"
    "        dashCard.addView(activeDashSafety);\n"
    "        activeDashAlarms = new TextView(this);\n"
    "        activeDashAlarms.setTextSize(11.5f); activeDashAlarms.setTextColor(textPrimary);\n"
    "        activeDashAlarms.setPadding(0, dp(1), 0, dp(1));\n"
    "        dashCard.addView(activeDashAlarms);\n"
    "        activeDashVoice = new TextView(this);\n"
    "        activeDashVoice.setTextSize(11.5f); activeDashVoice.setTextColor(textSub);\n"
    "        activeDashVoice.setPadding(0, dp(1), 0, 0);",
    "        LinearLayout dashCard = addCard(col, dp(10), dp(6), dp(5));\n"
    "        TextView dashTitle = new TextView(this);\n"
    "        dashTitle.setText(tr(\"एक्टिव स्टेटस डैशबोर्ड\", \"Active Status Dashboard\"));\n"
    "        dashTitle.setTextSize(12f);\n"
    "        dashTitle.setTypeface(Typeface.DEFAULT_BOLD);\n"
    "        dashTitle.setTextColor(accentPrimary);\n"
    "        dashCard.addView(dashTitle);\n"
    "        activeDashSafety = new TextView(this);\n"
    "        activeDashSafety.setTextSize(10.5f); activeDashSafety.setTextColor(textPrimary);\n"
    "        activeDashSafety.setPadding(0, dp(2), 0, 0);\n"
    "        dashCard.addView(activeDashSafety);\n"
    "        activeDashAlarms = new TextView(this);\n"
    "        activeDashAlarms.setTextSize(10.5f); activeDashAlarms.setTextColor(textPrimary);\n"
    "        activeDashAlarms.setPadding(0, dp(1), 0, 0);\n"
    "        dashCard.addView(activeDashAlarms);\n"
    "        activeDashVoice = new TextView(this);\n"
    "        activeDashVoice.setTextSize(10.5f); activeDashVoice.setTextColor(textSub);\n"
    "        activeDashVoice.setPadding(0, dp(1), 0, 0);",
    1
)
ma_txt = ma_txt.replace(
    "        monitorProfileBar.setPadding(dp(4), dp(2), dp(4), dp(6));\n"
    "        monitorAvatarView = createCircularAvatarView(dp(32));\n"
    "        LinearLayout.LayoutParams maLp = new LinearLayout.LayoutParams(dp(32), dp(32));",
    "        monitorProfileBar.setPadding(dp(2), dp(0), dp(2), dp(3));\n"
    "        monitorAvatarView = createCircularAvatarView(dp(26));\n"
    "        LinearLayout.LayoutParams maLp = new LinearLayout.LayoutParams(dp(26), dp(26));",
    1
)

bm_start = ma_txt.index("private View buildMonitorTab()")
bm_end = ma_txt.index("updateProfileAvatarViews();", bm_start)
bm_chunk = ma_txt[bm_start:bm_end]
bm_chunk = re.sub(
    r'col\.setPadding\(dp\(\d+\),\s*dp\(\d+\),\s*dp\(\d+\),\s*dp\(\d+\)\);',
    'col.setPadding(dp(10), dp(4), dp(10), dp(6));',
    bm_chunk,
    count=1
)
bm_chunk = bm_chunk.replace("bottomMargin = dp(12)", "bottomMargin = dp(5)")
bm_chunk = bm_chunk.replace("bottomMargin = dp(10)", "bottomMargin = dp(5)")
bm_chunk = bm_chunk.replace("topMargin = dp(10)", "topMargin = dp(4)")
bm_chunk = bm_chunk.replace("topMargin = dp(12)", "topMargin = dp(4)")
ma_txt = ma_txt[:bm_start] + bm_chunk + ma_txt[bm_end:]

ma_txt = re.sub(
    r'(\w+)\s*=\s*Math\.min\(\1,\s*dp\(14\)\);\s*\n\s*(\w+)\s*=\s*Math\.min\(\2,\s*dp\(11\)\);\s*\n\s*(\w+)\s*=\s*Math\.min\(\3,\s*dp\(8\)\);',
    r'\1 = Math.min(\1, dp(12));\n        \2 = Math.min(\2, dp(8));\n        \3 = Math.min(\3, dp(6));',
    ma_txt,
    count=1
)

m_hdr = re.search(
    r'private void addCardHeader\(LinearLayout card, String title, String sub\) \{.*?\n    \}',
    ma_txt,
    re.S
)
assert m_hdr is not None, "addCardHeader not found"
new_hdr = """private void addCardHeader(LinearLayout card, String title, String sub) {
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setTag("CARD_HEADER");
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);
        headerRow.setPadding(0, dp(1), 0, dp(1));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(13.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        if (sub != null && !sub.isEmpty()) {
            TextView s = new TextView(this);
            s.setText(sub);
            s.setTextSize(10.5f);
            s.setTextColor(textSub);
            s.setPadding(0, dp(1), 0, 0);
            textCol.addView(s);
        }

        headerRow.addView(textCol, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView arrow = new TextView(this);
        arrow.setTag("CARD_ARROW");
        arrow.setText("▲");
        arrow.setTextSize(13f);
        arrow.setTypeface(Typeface.DEFAULT_BOLD);
        arrow.setTextColor(accentPrimary);
        arrow.setPadding(dp(10), dp(2), dp(2), dp(2));
        arrow.setVisibility(View.GONE);
        headerRow.addView(arrow);

        card.addView(headerRow, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
    }"""
ma_txt = ma_txt[:m_hdr.start()] + new_hdr + ma_txt[m_hdr.end():]

m_col = re.search(
    r'private void applyCollapsibleLayout\(LinearLayout container, int defaultExpandedCount\) \{.*?\n    \}',
    ma_txt,
    re.S
)
assert m_col is not None, "applyCollapsibleLayout not found"
fixed_collapsible = """private LinearLayout findCollapsibleInner(View child) {
        if (child instanceof LinearLayout) {
            LinearLayout ll = (LinearLayout) child;
            if (ll.getChildCount() >= 2 && ll.getChildAt(0) != null
                    && "CARD_HEADER".equals(ll.getChildAt(0).getTag())) {
                return ll;
            }
        }
        if (child instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) child;
            for (int k = 0; k < vg.getChildCount(); k++) {
                View sub = vg.getChildAt(k);
                if (sub instanceof LinearLayout) {
                    LinearLayout ll = (LinearLayout) sub;
                    if (ll.getChildCount() >= 2 && ll.getChildAt(0) != null
                            && "CARD_HEADER".equals(ll.getChildAt(0).getTag())) {
                        return ll;
                    }
                }
            }
        }
        return null;
    }

    private void applyCollapsibleLayout(LinearLayout container, int defaultExpandedCount) {
        if (container == null) return;
        int collapsibleIdx = 0;
        for (int i = 0; i < container.getChildCount(); i++) {
            View child = container.getChildAt(i);
            LinearLayout card = findCollapsibleInner(child);
            if (card == null) continue;

            View first = card.getChildAt(0);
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
                ((TextView) arrowView).setText(expanded ? "▲" : "▼");
            }
            first.setClickable(true);
            first.setFocusable(true);
            first.setOnClickListener(v -> {
                try {
                    if (!DeviceCompat.isLowSpecDevice(this)) {
                        android.transition.TransitionManager.beginDelayedTransition(container);
                    }
                } catch (Exception ignored) {}
                boolean nowOpen = bodyBox.getVisibility() != View.VISIBLE;
                bodyBox.setVisibility(nowOpen ? View.VISIBLE : View.GONE);
                if (arrowView instanceof TextView) {
                    ((TextView) arrowView).setText(nowOpen ? "▲" : "▼");
                }
            });
        }
    }"""
ma_txt = ma_txt[:m_col.start()] + fixed_collapsible + ma_txt[m_col.end():]

m_sw = re.search(r'(private [^\n]+addSwitchRow\([^\n]+\)\s*\{(?:.|\n){0,400}?setPadding\([^)]+\);)', ma_txt)
if m_sw:
    old_sw = m_sw.group(1)
    new_sw = re.sub(r'setPadding\([^)]+\);', 'setPadding(0, dp(4), 0, dp(4));', old_sw, count=1)
    ma_txt = ma_txt[:m_sw.start()] + new_sw + ma_txt[m_sw.end():]

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v13.0 Collapsible Cards + Single-Screen Monitor + Compact Spacing patches applied cleanly!")
EOF_V13
