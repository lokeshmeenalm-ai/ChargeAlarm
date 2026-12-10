#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V20'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:240]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 1. Bump version to v20.0 (versionCode 26)
patch_file("app/build.gradle", [
    ("versionCode 25", "versionCode 26"),
    ("versionName '19.0'", "versionName '20.0'")
])

# 2. Patch MainActivity.java for v20.0
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v19.0", "Material You v20.0")

assert "private int activeHistorySubTab = 0;" in ma_txt, "activeHistorySubTab field not found"
ma_txt = ma_txt.replace(
    "private int activeHistorySubTab = 0;",
    "private int activeHistorySubTab = 0;\n    private Runnable activeSubPageCloseAction = null;",
    1
)

oncreate_anchor = "        Prefs.ensureDefaults(this);"
assert oncreate_anchor in ma_txt, "oncreate_anchor not found"
back_callback_code = """        getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (activeSubPageCloseAction != null) {
                    Runnable close = activeSubPageCloseAction;
                    activeSubPageCloseAction = null;
                    close.run();
                } else if (currentTabId == R.id.nav_settings) {
                    returnFromSettingsTab();
                } else {
                    setEnabled(false);
                    getOnBackPressedDispatcher().onBackPressed();
                    setEnabled(true);
                }
            }
        });
        Prefs.ensureDefaults(this);"""
ma_txt = ma_txt.replace(oncreate_anchor, back_callback_code, 1)

old_mon_top = """        col.setPadding(dp(12), dp(0), dp(12), dp(6));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        LinearLayout heroCard = addCard(col, dp(12), dp(8), dp(6));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        int gSize = DeviceCompat.isLowSpecDevice(this) ? dp(146) : dp(164);"""
assert old_mon_top in ma_txt, "old_mon_top not found"

new_mon_top = """        col.setPadding(dp(12), dp(0), dp(12), dp(4));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        LinearLayout heroCard = addCard(col, dp(10), dp(4), dp(4));
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        int gSize = DeviceCompat.isLowSpecDevice(this) ? dp(116) : dp(132);"""
ma_txt = ma_txt.replace(old_mon_top, new_mon_top, 1)

ma_txt = ma_txt.replace(
    "LinearLayout dashCard = addCard(col, dp(10), dp(6), dp(5));",
    "LinearLayout dashCard = addCard(col, dp(10), dp(4), dp(4));",
    1
)
ma_txt = ma_txt.replace(
    "activeDashSafety.setTextSize(10.5f); activeDashSafety.setTextColor(textPrimary);",
    "activeDashSafety.setTextSize(10f); activeDashSafety.setTextColor(textPrimary);",
    1
)
ma_txt = ma_txt.replace(
    "activeDashAlarms.setTextSize(10.5f); activeDashAlarms.setTextColor(textPrimary);",
    "activeDashAlarms.setTextSize(10f); activeDashAlarms.setTextColor(textPrimary);",
    1
)
ma_txt = ma_txt.replace(
    "activeDashVoice.setTextSize(10.5f); activeDashVoice.setTextColor(textSub);",
    "activeDashVoice.setTextSize(10f); activeDashVoice.setTextColor(textSub);",
    1
)
ma_txt = ma_txt.replace("elp.bottomMargin = dp(8);", "elp.bottomMargin = dp(4);", 1)
ma_txt = ma_txt.replace("r1lp.bottomMargin = dp(8);", "r1lp.bottomMargin = dp(4);", 1)
ma_txt = ma_txt.replace("r2lp.bottomMargin = dp(8);", "r2lp.bottomMargin = dp(4);", 1)
ma_txt = ma_txt.replace(
    "LinearLayout targetCard = addCard(col, dp(16), dp(10), 0);",
    "LinearLayout targetCard = addCard(col, dp(12), dp(5), 0);",
    1
)
ma_txt = ma_txt.replace("targetLabel.setTextSize(14.5f);", "targetLabel.setTextSize(13.5f);", 1)

old_make_tile = """        box.setPadding(dp(14), dp(9), dp(14), dp(9));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(22));"""
assert old_make_tile in ma_txt, "old_make_tile not found"
new_make_tile = """        box.setPadding(dp(12), dp(6), dp(12), dp(6));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(18));"""
ma_txt = ma_txt.replace(old_make_tile, new_make_tile, 1)
ma_txt = ma_txt.replace("valTv.setTextSize(16);", "valTv.setTextSize(14.5f);", 1)
ma_txt = ma_txt.replace("subTv.setTextSize(11);", "subTv.setTextSize(10f);", 1)

ma_txt = ma_txt.replace(
    "LinearLayout monAdv = addAdvancedDrawer(dashCard);",
    "LinearLayout monAdv = addAdvancedDrawer(dashCard, true);",
    1
)
ma_txt = ma_txt.replace(
    "LinearLayout tgtAdv = addAdvancedDrawer(targetCard);",
    "LinearLayout tgtAdv = addAdvancedDrawer(targetCard, true);",
    1
)

old_hist_card_hdr = """        LinearLayout histCard = addCard(histChargingContainer, dp(18), dp(16), dp(12));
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
        histCard.addView(histHead);"""
assert old_hist_card_hdr in ma_txt, "old_hist_card_hdr not found"

new_hist_card_hdr = """        LinearLayout histCard = addCard(histChargingContainer, dp(18), dp(16), dp(12));
        addCardHeader(histCard,
                tr("पिछले चार्जिंग सेशन", "Recent Charging Sessions"),
                tr("सभी पुराने चार्जिंग सेशन का पूरा रिकॉर्ड और क्लियर विकल्प", "Full log of past charging sessions"));
        MaterialButton clearBtn = makePillOutlinedButton(tr("🗑️ सेशन हिस्ट्री साफ़ करें", "🗑️ Clear Session History"));
        clearBtn.setTextColor(ACCENT_RED);
        clearBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clear();
            renderHistory();
        });
        histCard.addView(clearBtn);"""
ma_txt = ma_txt.replace(old_hist_card_hdr, new_hist_card_hdr, 1)

old_adv_drawer = """    private LinearLayout addAdvancedDrawer(LinearLayout parentCard) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams wlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        wlp.topMargin = dp(8);

        TextView toggle = new TextView(this);
        toggle.setText(tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
        toggle.setTextSize(12f);
        toggle.setTypeface(Typeface.DEFAULT_BOLD);
        toggle.setTextColor(accentPrimary);
        toggle.setGravity(Gravity.CENTER_VERTICAL);
        toggle.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable tbg = new GradientDrawable();
        tbg.setColor(bgTile);
        tbg.setCornerRadius(dp(14));
        tbg.setStroke(dp(1), strokeClr);
        toggle.setBackground(tbg);

        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setVisibility(View.GONE);
        content.setPadding(dp(10), dp(10), dp(10), dp(8));
        GradientDrawable cbg = new GradientDrawable();
        cbg.setColor(bgTile);
        cbg.setCornerRadius(dp(16));
        content.setBackground(cbg);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.topMargin = dp(6);

        toggle.setOnClickListener(v -> {
            try {
                if (DeviceCompat.isSafeForTransitions(this)) {
                    android.transition.TransitionManager.beginDelayedTransition(wrap);
                }
            } catch (Exception ignored) {}
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("⚙️ एडवांस सेटिंग्स  ▴", "⚙️ Advanced Settings  ▴")
                    : tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
        });

        wrap.addView(toggle, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.addView(content, clp);
        parentCard.addView(wrap, wlp);
        return content;
    }"""
assert old_adv_drawer in ma_txt, "old_adv_drawer not found"

new_adv_drawer = """    private LinearLayout addAdvancedDrawer(LinearLayout parentCard) {
        return addAdvancedDrawer(parentCard, false);
    }

    private LinearLayout addAdvancedDrawer(LinearLayout parentCard, boolean compact) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams wlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        wlp.topMargin = compact ? dp(3) : dp(12);

        TextView toggle = new TextView(this);
        toggle.setText(tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
        toggle.setTextSize(compact ? 10.5f : 13f);
        toggle.setTypeface(Typeface.DEFAULT_BOLD);
        toggle.setTextColor(accentPrimary);
        toggle.setGravity(Gravity.CENTER_VERTICAL);
        toggle.setPadding(dp(12), compact ? dp(4) : dp(10), dp(12), compact ? dp(4) : dp(10));
        GradientDrawable tbg = new GradientDrawable();
        tbg.setColor(bgTile);
        tbg.setCornerRadius(dp(14));
        tbg.setStroke(dp(1), strokeClr);
        toggle.setBackground(tbg);

        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setVisibility(View.GONE);
        content.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable cbg = new GradientDrawable();
        cbg.setColor(bgTile);
        cbg.setCornerRadius(dp(16));
        content.setBackground(cbg);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.topMargin = dp(6);

        toggle.setOnClickListener(v -> {
            try {
                if (DeviceCompat.isSafeForTransitions(this)) {
                    android.transition.TransitionManager.beginDelayedTransition(wrap);
                }
            } catch (Exception ignored) {}
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("⚙️ एडवांस सेटिंग्स  ▴", "⚙️ Advanced Settings  ▴")
                    : tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (open && animMs > 0) {
                content.setAlpha(0f);
                content.setTranslationY(-dp(6));
                content.animate()
                        .alpha(1f)
                        .translationY(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                content.setAlpha(1f);
                content.setTranslationY(0f);
            }
        });

        wrap.addView(toggle, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.addView(content, clp);
        parentCard.addView(wrap, wlp);
        return content;
    }"""
ma_txt = ma_txt.replace(old_adv_drawer, new_adv_drawer, 1)

old_collapsible = """    private void applyCollapsibleLayout(LinearLayout container, int defaultExpandedCount) {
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
                    if (DeviceCompat.isSafeForTransitions(this)) {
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
assert old_collapsible in ma_txt, "old_collapsible not found"

new_subpage_nav = """    private String extractCardTitle(View headerView) {
        if (headerView instanceof android.view.ViewGroup) {
            android.view.ViewGroup vg = (android.view.ViewGroup) headerView;
            for (int i = 0; i < vg.getChildCount(); i++) {
                View c = vg.getChildAt(i);
                if (c instanceof android.view.ViewGroup) {
                    String inner = extractCardTitle(c);
                    if (!inner.isEmpty()) return inner;
                } else if (c instanceof TextView && !"CARD_ARROW".equals(c.getTag())) {
                    CharSequence cs = ((TextView) c).getText();
                    if (cs != null && cs.length() > 0) return cs.toString();
                }
            }
        }
        return "";
    }

    private void scrollParentToTop(View view) {
        android.view.ViewParent p = view.getParent();
        while (p != null) {
            if (p instanceof ScrollView) {
                ((ScrollView) p).scrollTo(0, 0);
                return;
            }
            p = p.getParent();
        }
    }

    private void applyCollapsibleLayout(LinearLayout container, int defaultExpandedCount) {
        if (container == null) return;

        LinearLayout subPageBar = new LinearLayout(this);
        subPageBar.setOrientation(LinearLayout.HORIZONTAL);
        subPageBar.setGravity(Gravity.CENTER_VERTICAL);
        subPageBar.setPadding(dp(2), dp(4), dp(2), dp(8));
        subPageBar.setVisibility(View.GONE);
        LinearLayout.LayoutParams spbLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        spbLp.bottomMargin = dp(8);

        TextView backChip = makeQuickChip(tr("← वापस", "← Back"), v -> {});
        backChip.setTextSize(13f);
        backChip.setPadding(dp(14), dp(8), dp(14), dp(8));
        subPageBar.addView(backChip);

        TextView subPageTitle = new TextView(this);
        subPageTitle.setTextSize(16.5f);
        subPageTitle.setTypeface(Typeface.DEFAULT_BOLD);
        subPageTitle.setTextColor(textPrimary);
        subPageTitle.setPadding(dp(10), 0, dp(4), 0);
        subPageBar.addView(subPageTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        container.addView(subPageBar, 0, spbLp);

        final java.util.List<View> allOriginalChildren = new java.util.ArrayList<>();
        for (int i = 1; i < container.getChildCount(); i++) {
            allOriginalChildren.add(container.getChildAt(i));
        }

        final View[] openedChildRef = new View[]{null};
        final View[] openedBodyRef = new View[]{null};
        final View[] openedArrowRef = new View[]{null};
        final View[] openedHeaderRef = new View[]{null};
        final java.util.Map<View, Integer> savedVisibilities = new java.util.HashMap<>();

        final Runnable closeSubPage = () -> {
            if (openedChildRef[0] == null) return;
            subPageBar.setVisibility(View.GONE);
            if (openedBodyRef[0] != null) openedBodyRef[0].setVisibility(View.GONE);
            if (openedArrowRef[0] != null) openedArrowRef[0].setVisibility(View.VISIBLE);
            if (openedHeaderRef[0] != null) openedHeaderRef[0].setVisibility(View.VISIBLE);
            for (View sib : allOriginalChildren) {
                Integer prevVis = savedVisibilities.get(sib);
                sib.setVisibility(prevVis != null ? prevVis : View.VISIBLE);
            }
            openedChildRef[0] = null;
            openedBodyRef[0] = null;
            openedArrowRef[0] = null;
            openedHeaderRef[0] = null;
            savedVisibilities.clear();
            activeSubPageCloseAction = null;
            scrollParentToTop(container);

            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                container.setAlpha(0f);
                container.setTranslationX(-dp(18));
                container.animate()
                        .alpha(1f)
                        .translationX(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                container.setAlpha(1f);
                container.setTranslationX(0f);
            }
        };

        backChip.setOnClickListener(v -> closeSubPage.run());

        for (View child : allOriginalChildren) {
            LinearLayout card = findCollapsibleInner(child);
            if (card == null) continue;

            card.setPadding(dp(16), dp(14), dp(16), dp(14));
            if (child.getLayoutParams() instanceof LinearLayout.LayoutParams) {
                ((LinearLayout.LayoutParams) child.getLayoutParams()).bottomMargin = dp(10);
            }

            View first = card.getChildAt(0);
            first.setPadding(dp(2), dp(6), dp(2), dp(6));
            String sectionTitle = extractCardTitle(first);

            if (first instanceof android.view.ViewGroup && ((android.view.ViewGroup) first).getChildCount() > 0) {
                View textCol = ((android.view.ViewGroup) first).getChildAt(0);
                if (textCol instanceof android.view.ViewGroup) {
                    android.view.ViewGroup tcg = (android.view.ViewGroup) textCol;
                    if (tcg.getChildCount() > 0 && tcg.getChildAt(0) instanceof TextView) {
                        ((TextView) tcg.getChildAt(0)).setTextSize(15.5f);
                    }
                    if (tcg.getChildCount() > 1 && tcg.getChildAt(1) instanceof TextView) {
                        TextView subTv = (TextView) tcg.getChildAt(1);
                        subTv.setTextSize(12f);
                        subTv.setPadding(0, dp(3), 0, 0);
                    }
                }
            }

            View arrowView = first.findViewWithTag("CARD_ARROW");
            LinearLayout bodyBox = new LinearLayout(this);
            bodyBox.setOrientation(LinearLayout.VERTICAL);
            bodyBox.setPadding(0, dp(4), 0, dp(4));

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

            bodyBox.setVisibility(View.GONE);
            card.addView(bodyBox, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            if (arrowView instanceof TextView) {
                arrowView.setVisibility(View.VISIBLE);
                ((TextView) arrowView).setText("›");
                ((TextView) arrowView).setTextSize(22f);
                ((TextView) arrowView).setPadding(dp(12), dp(2), dp(4), dp(2));
            }

            View.OnClickListener openSubPage = v -> {
                if (openedChildRef[0] == child) return;
                if (activeSubPageCloseAction != null) {
                    activeSubPageCloseAction.run();
                }
                savedVisibilities.clear();
                for (View sib : allOriginalChildren) {
                    savedVisibilities.put(sib, sib.getVisibility());
                    if (sib != child) sib.setVisibility(View.GONE);
                }
                child.setVisibility(View.VISIBLE);
                first.setVisibility(View.GONE);
                if (arrowView != null) arrowView.setVisibility(View.GONE);
                bodyBox.setVisibility(View.VISIBLE);
                subPageTitle.setText(sectionTitle.isEmpty() ? tr("सेटिंग्स", "Settings") : sectionTitle);
                subPageBar.setVisibility(View.VISIBLE);

                openedChildRef[0] = child;
                openedBodyRef[0] = bodyBox;
                openedArrowRef[0] = arrowView;
                openedHeaderRef[0] = first;
                activeSubPageCloseAction = closeSubPage;
                scrollParentToTop(container);

                int animMs = DeviceCompat.tabAnimDurationMs(this);
                if (animMs > 0) {
                    container.setAlpha(0f);
                    container.setTranslationX(dp(26));
                    container.animate()
                            .alpha(1f)
                            .translationX(0f)
                            .setDuration(animMs + 30)
                            .setInterpolator(new android.view.animation.DecelerateInterpolator())
                            .start();
                } else {
                    container.setAlpha(1f);
                    container.setTranslationX(0f);
                }
            };

            first.setClickable(true);
            first.setFocusable(true);
            first.setOnClickListener(openSubPage);
            child.setClickable(true);
            child.setOnClickListener(openSubPage);
        }
    }"""
ma_txt = ma_txt.replace(old_collapsible, new_subpage_nav, 1)

open_set_anchor = "    private void openSettingsTab() {\n        currentTabId = R.id.nav_settings;"
assert open_set_anchor in ma_txt, "open_set_anchor not found"
ma_txt = ma_txt.replace(
    open_set_anchor,
    "    private void openSettingsTab() {\n        if (activeSubPageCloseAction != null) activeSubPageCloseAction.run();\n        currentTabId = R.id.nav_settings;",
    1
)

nav_sel_anchor = "            currentTabId = id;"
assert nav_sel_anchor in ma_txt, "nav_sel_anchor not found"
ma_txt = ma_txt.replace(
    nav_sel_anchor,
    "            if (activeSubPageCloseAction != null) activeSubPageCloseAction.run();\n            currentTabId = id;",
    1
)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v20.0 Zero-Scroll Monitor + Full-Screen Settings Sub-Page Navigation patches applied cleanly!")
EOF_V20
