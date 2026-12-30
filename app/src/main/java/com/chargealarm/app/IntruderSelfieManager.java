package com.chargealarm.app;

import android.Manifest;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.ImageFormat;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.Image;
import android.media.ImageReader;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.media.MediaScannerConnection;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import java.io.OutputStream;
import android.os.Handler;
import android.os.HandlerThread;
import android.util.Size;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.ByteBuffer;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.atomic.AtomicBoolean;

public final class IntruderSelfieManager {

    private static final String PREF_NAME = "intruder_log";
    private static final String KEY_ENTRIES = "entries";
    private static final int MAX_ENTRIES = 25;
    private static volatile long lastCaptureMs = 0L;

    public static final class Entry {
        public final long timestamp;
        public final String filePath;
        public final String reasonHi;
        public final String reasonEn;

        public Entry(long timestamp, String filePath, String reasonHi, String reasonEn) {
            this.timestamp = timestamp;
            this.filePath = filePath;
            this.reasonHi = reasonHi;
            this.reasonEn = reasonEn;
        }

        public String formattedTime() {
            return new SimpleDateFormat("dd MMM yyyy, hh:mm:ss a", Locale.getDefault())
                    .format(new Date(timestamp));
        }
    }

    public static boolean hasCameraPermission(Context ctx) {
        return ContextCompat.checkSelfPermission(ctx, Manifest.permission.CAMERA)
                == PackageManager.PERMISSION_GRANTED;
    }

    public static void captureSilently(Context context, String reasonHi, String reasonEn) {
        Context appCtx = context.getApplicationContext();
        if (!Prefs.get(appCtx).getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)) return;
        if (!hasCameraPermission(appCtx)) return;

        long now = System.currentTimeMillis();
        if (now - lastCaptureMs < 3500L) return;
        lastCaptureMs = now;

        try {
            CameraManager manager = (CameraManager) appCtx.getSystemService(Context.CAMERA_SERVICE);
            if (manager == null) return;

            String frontId = null;
            int sensorOrientation = 270;
            Size chosenSize = new Size(640, 480);

            for (String id : manager.getCameraIdList()) {
                CameraCharacteristics ch = manager.getCameraCharacteristics(id);
                Integer facing = ch.get(CameraCharacteristics.LENS_FACING);
                if (facing != null && facing == CameraCharacteristics.LENS_FACING_FRONT) {
                    frontId = id;
                    Integer orient = ch.get(CameraCharacteristics.SENSOR_ORIENTATION);
                    if (orient != null) sensorOrientation = orient;
                    StreamConfigurationMap map = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
                    if (map != null) {
                        Size[] sizes = map.getOutputSizes(ImageFormat.JPEG);
                        if (sizes != null && sizes.length > 0) {
                            chosenSize = pickBestSize(sizes);
                        }
                    }
                    break;
                }
            }
            if (frontId == null) return;

            final int finalOrientation = sensorOrientation;
            final HandlerThread thread = new HandlerThread("IntruderSelfieCam");
            thread.start();
            final Handler handler = new Handler(thread.getLooper());
            final ImageReader reader = ImageReader.newInstance(
                    chosenSize.getWidth(), chosenSize.getHeight(), ImageFormat.JPEG, 2);
            final AtomicBoolean finished = new AtomicBoolean(false);
            final CameraDevice[] deviceHolder = new CameraDevice[1];
            final CameraCaptureSession[] sessionHolder = new CameraCaptureSession[1];

            final Runnable cleanup = () -> {
                if (!finished.compareAndSet(false, true)) return;
                try { if (sessionHolder[0] != null) sessionHolder[0].close(); } catch (Exception ignored) {}
                try { if (deviceHolder[0] != null) deviceHolder[0].close(); } catch (Exception ignored) {}
                try { reader.close(); } catch (Exception ignored) {}
                try { thread.quitSafely(); } catch (Exception ignored) {}
            };

            handler.postDelayed(cleanup, 6000L);

            reader.setOnImageAvailableListener(r -> {
                Image img = null;
                try {
                    img = r.acquireLatestImage();
                    if (img != null) {
                        ByteBuffer buf = img.getPlanes()[0].getBuffer();
                        byte[] bytes = new byte[buf.remaining()];
                        buf.get(bytes);
                        saveLocalPhoto(appCtx, bytes, now, reasonHi, reasonEn);
                    }
                } catch (Exception ignored) {
                } finally {
                    if (img != null) try { img.close(); } catch (Exception ignored) {}
                    cleanup.run();
                }
            }, handler);

            manager.openCamera(frontId, new CameraDevice.StateCallback() {
                @Override
                public void onOpened(@NonNull CameraDevice camera) {
                    deviceHolder[0] = camera;
                    try {
                        camera.createCaptureSession(
                                Collections.singletonList(reader.getSurface()),
                                new CameraCaptureSession.StateCallback() {
                                    @Override
                                    public void onConfigured(@NonNull CameraCaptureSession session) {
                                        sessionHolder[0] = session;
                                        try {
                                            CaptureRequest.Builder req = camera.createCaptureRequest(
                                                    CameraDevice.TEMPLATE_STILL_CAPTURE);
                                            req.addTarget(reader.getSurface());
                                            req.set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO);
                                            req.set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON);
                                            req.set(CaptureRequest.JPEG_ORIENTATION, finalOrientation);
                                            req.set(CaptureRequest.JPEG_QUALITY, (byte) 80);
                                            session.capture(req.build(), null, handler);
                                        } catch (Exception e) {
                                            cleanup.run();
                                        }
                                    }

                                    @Override
                                    public void onConfigureFailed(@NonNull CameraCaptureSession session) {
                                        cleanup.run();
                                    }
                                },
                                handler);
                    } catch (Exception e) {
                        cleanup.run();
                    }
                }

                @Override
                public void onDisconnected(@NonNull CameraDevice camera) { cleanup.run(); }

                @Override
                public void onError(@NonNull CameraDevice camera, int error) { cleanup.run(); }
            }, handler);
        } catch (Exception ignored) {
        }
    }

    private static Size pickBestSize(Size[] sizes) {
        Size best = sizes[0];
        int bestDiff = Integer.MAX_VALUE;
        for (Size s : sizes) {
            if (s.getWidth() >= 320 && s.getWidth() <= 1280) {
                int diff = Math.abs(s.getWidth() - 640);
                if (diff < bestDiff) {
                    bestDiff = diff;
                    best = s;
                }
            }
        }
        return best;
    }

    private static synchronized void saveLocalPhoto(Context ctx, byte[] jpegBytes, long ts,
                                                    String reasonHi, String reasonEn) {
        try {
            File dir = new File(ctx.getFilesDir(), "intruder_logs");
            if (!dir.exists()) dir.mkdirs();
            File outFile = new File(dir, "intruder_" + ts + ".jpg");
            try (FileOutputStream fos = new FileOutputStream(outFile)) {
                fos.write(jpegBytes);
            }
            saveToGallery(ctx, jpegBytes, ts);

            SharedPreferences sp = ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
            JSONArray oldArr = new JSONArray(sp.getString(KEY_ENTRIES, "[]"));
            JSONArray newArr = new JSONArray();

            JSONObject obj = new JSONObject();
            obj.put("ts", ts);
            obj.put("file", outFile.getAbsolutePath());
            obj.put("rHi", reasonHi);
            obj.put("rEn", reasonEn);
            newArr.put(obj);

            for (int i = 0; i < oldArr.length(); i++) {
                JSONObject item = oldArr.optJSONObject(i);
                if (item == null) continue;
                if (newArr.length() < MAX_ENTRIES) {
                    newArr.put(item);
                } else {
                    String oldPath = item.optString("file", "");
                    if (!oldPath.isEmpty()) {
                        try { new File(oldPath).delete(); } catch (Exception ignored) {}
                    }
                }
            }
            sp.edit().putString(KEY_ENTRIES, newArr.toString()).apply();
        } catch (Exception ignored) {
        }
    }

    public static synchronized void pruneOldEntries(Context ctx) {
        if (ctx == null) return;
        try {
            int days = Prefs.get(ctx).getInt(Prefs.INTRUDER_AUTO_CLEAN_DAYS, 30);
            if (days <= 0) return;
            long cutoff = System.currentTimeMillis() - (days * 86_400_000L);
            SharedPreferences sp = ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
            JSONArray oldArr = new JSONArray(sp.getString(KEY_ENTRIES, "[]"));
            JSONArray kept = new JSONArray();
            boolean changed = false;
            for (int i = 0; i < oldArr.length(); i++) {
                JSONObject o = oldArr.optJSONObject(i);
                if (o == null) continue;
                long ts = o.optLong("ts", 0L);
                if (ts > 0L && ts < cutoff) {
                    String path = o.optString("file", "");
                    if (!path.isEmpty()) {
                        try { new File(path).delete(); } catch (Exception ignored) {}
                    }
                    changed = true;
                } else {
                    kept.put(o);
                }
            }
            if (changed) sp.edit().putString(KEY_ENTRIES, kept.toString()).apply();
        } catch (Exception ignored) {}
    }

    public static List<Entry> getEntries(Context ctx) {
        pruneOldEntries(ctx);
        List<Entry> list = new ArrayList<>();
        try {
            SharedPreferences sp = ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
            JSONArray arr = new JSONArray(sp.getString(KEY_ENTRIES, "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o == null) continue;
                String path = o.optString("file", "");
                if (!path.isEmpty() && new File(path).exists()) {
                    list.add(new Entry(
                            o.optLong("ts", 0L),
                            path,
                            o.optString("rHi", "छेड़छाड़ का प्रयास"),
                            o.optString("rEn", "Tamper attempt")
                    ));
                }
            }
        } catch (Exception ignored) {
        }
        return list;
    }

    public static int count(Context ctx) {
        return getEntries(ctx).size();
    }

    public static synchronized void clearAll(Context ctx) {
        try {
            File dir = new File(ctx.getFilesDir(), "intruder_logs");
            if (dir.exists() && dir.isDirectory()) {
                File[] files = dir.listFiles();
                if (files != null) {
                    for (File f : files) {
                        try { f.delete(); } catch (Exception ignored) {}
                    }
                }
            }
            ctx.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                    .edit().remove(KEY_ENTRIES).apply();
        } catch (Exception ignored) {
        }
    }

    public static Bitmap loadScaledBitmap(String path, int maxDim) {
        try {
            BitmapFactory.Options opts = new BitmapFactory.Options();
            opts.inJustDecodeBounds = true;
            BitmapFactory.decodeFile(path, opts);
            int inSample = 1;
            int maxSide = Math.max(opts.outWidth, opts.outHeight);
            while (maxSide / inSample > maxDim * 2) {
                inSample *= 2;
            }
            opts.inJustDecodeBounds = false;
            opts.inSampleSize = inSample;
            return BitmapFactory.decodeFile(path, opts);
        } catch (Exception e) {
            return null;
        }
    }

    private static void saveToGallery(Context ctx, byte[] jpegBytes, long ts) {
        String fileName = "ChargeAlarm_Intruder_" + ts + ".jpg";
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ContentValues values = new ContentValues();
                values.put(MediaStore.Images.Media.DISPLAY_NAME, fileName);
                values.put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg");
                values.put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ChargeAlarm");
                values.put(MediaStore.Images.Media.IS_PENDING, 1);
                ContentResolver resolver = ctx.getContentResolver();
                Uri uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values);
                if (uri != null) {
                    try (OutputStream os = resolver.openOutputStream(uri)) {
                        if (os != null) os.write(jpegBytes);
                    }
                    values.clear();
                    values.put(MediaStore.Images.Media.IS_PENDING, 0);
                    resolver.update(uri, values, null, null);
                }
            } else {
                File pubDir = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "ChargeAlarm");
                if (!pubDir.exists()) pubDir.mkdirs();
                File pubFile = new File(pubDir, fileName);
                try (FileOutputStream fos = new FileOutputStream(pubFile)) {
                    fos.write(jpegBytes);
                }
                MediaScannerConnection.scanFile(ctx, new String[]{pubFile.getAbsolutePath()}, new String[]{"image/jpeg"}, null);
            }
        } catch (Exception ignored) {
        }
    }

}
