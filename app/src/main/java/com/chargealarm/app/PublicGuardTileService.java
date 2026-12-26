package com.chargealarm.app;

import android.content.SharedPreferences;
import android.os.Build;
import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
import android.widget.Toast;

import androidx.annotation.RequiresApi;

/**
 * Zero-RAM Quick Settings Tile to toggle Public Guard Mode directly from Android's notification shade.
 * Managed on-demand by Android OS only when the shade is expanded (0 background RAM when idle).
 */
@RequiresApi(api = Build.VERSION_CODES.N)
public class PublicGuardTileService extends TileService {

    @Override
    public void onStartListening() {
        super.onStartListening();
        updateTileState();
    }

    @Override
    public void onClick() {
        super.onClick();
        try {
            Prefs.ensureDefaults(this);
            SharedPreferences p = Prefs.get(this);
            boolean nextOn = !p.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
            SharedPreferences.Editor ed = p.edit()
                    .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, nextOn)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false);
            if (nextOn) {
                ed.putBoolean(Prefs.ANTITHEFT_ENABLED, true)
                        .putBoolean(Prefs.MOTION_ALARM_ENABLED, true)
                        .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);
            }
            ed.apply();
            updateTileState();
            boolean hi = Prefs.isHindi(this);
            Toast.makeText(this,
                    nextOn ? (hi ? "पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन सक्रिय)" : "Public Guard ON (Anti-Theft + Motion Active)")
                           : (hi ? "पब्लिक गार्ड बंद" : "Public Guard OFF"),
                    Toast.LENGTH_SHORT).show();
        } catch (Throwable ignored) {}
    }

    private void updateTileState() {
        try {
            Tile tile = getQsTile();
            if (tile == null) return;
            Prefs.ensureDefaults(this);
            boolean on = Prefs.get(this).getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
            boolean hi = Prefs.isHindi(this);
            tile.setState(on ? Tile.STATE_ACTIVE : Tile.STATE_INACTIVE);
            tile.setLabel(hi ? "पब्लिक गार्ड" : "Public Guard");
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                tile.setSubtitle(on ? (hi ? "चालू" : "Active") : (hi ? "बंद" : "Off"));
            }
            tile.updateTile();
        } catch (Throwable ignored) {}
    }
}
