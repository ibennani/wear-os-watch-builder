package __PACKAGE__;

// "My location": shows where the watch is - place name, coordinates, accuracy.
// Plain Java against the Android framework: no Gradle, no AndroidX, no libraries.
// The layout is built in code (no XML layouts), so the whole app is this one file
// plus the texts in res/values*/strings.xml.

import android.Manifest;
import android.app.Activity;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.location.Address;
import android.location.Geocoder;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class MainActivity extends Activity implements LocationListener {
    private static final String TAG = "WearApp"; // read logs: adb logcat -s WearApp
    private static final int YELLOW = 0xFFFFC83C;
    private static final int GREY = 0xFFAAAAAA;

    private TextView place, city, lat, lon, status;
    private LocationManager lm;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private Location best;
    private Location geocodedAt;
    private boolean geocoding;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        lm = (LocationManager) getSystemService(LOCATION_SERVICE);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setBackgroundColor(Color.BLACK);
        root.setPadding(dp(24), dp(12), dp(24), dp(14));

        Typeface medium = Typeface.create("sans-serif-medium", Typeface.NORMAL);
        root.addView(text(getString(R.string.title), 14, YELLOW, medium));
        place = text("–", 22, Color.WHITE, Typeface.DEFAULT_BOLD);
        city = text("", 16, Color.WHITE, medium);
        root.addView(place);
        root.addView(city);

        View line = new View(this);
        line.setBackgroundColor(0xFF505050);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(130), dp(1));
        lp.setMargins(0, dp(4), 0, dp(4));
        root.addView(line, lp);

        lat = text("", 20, Color.WHITE, Typeface.DEFAULT_BOLD);
        lon = text("", 20, Color.WHITE, Typeface.DEFAULT_BOLD);
        status = text(getString(R.string.searching), 13, GREY, Typeface.DEFAULT);
        root.addView(lat);
        root.addView(lon);
        root.addView(status);

        TextView btn = text(getString(R.string.refresh), 14, Color.BLACK, Typeface.DEFAULT_BOLD);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(YELLOW);
        bg.setCornerRadius(dp(14));
        btn.setBackground(bg);
        btn.setPadding(dp(18), dp(5), dp(18), dp(5));
        btn.setClickable(true);
        btn.setFocusable(true);
        btn.setContentDescription(getString(R.string.refresh_description));
        btn.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { refresh(); }
        });
        LinearLayout.LayoutParams bp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        bp.topMargin = dp(6);
        root.addView(btn, bp);

        ScrollView sv = new ScrollView(this);
        sv.setFillViewport(true);
        sv.setBackgroundColor(Color.BLACK);
        sv.setVerticalScrollBarEnabled(false);
        sv.addView(root, new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        setContentView(sv);
        sv.requestFocus();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (hasPermission()) {
            start(true);
        } else {
            set(status, R.string.need_permission);
            requestPermissions(new String[]{
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION}, 1);
        }
    }

    @Override
    protected void onPause() {
        super.onPause();
        lm.removeUpdates(this);
    }

    @Override
    public void onRequestPermissionsResult(int code, String[] perms, int[] res) {
        if (hasPermission()) start(true);
        else set(status, R.string.permission_denied);
    }

    private boolean hasPermission() {
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                || checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    private void start(boolean useLastKnown) {
        lm.removeUpdates(this);
        List<String> all = lm.getAllProviders();
        Log.i(TAG, "providers=" + all);
        for (String p : new String[]{LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER, "fused"}) {
            if (!all.contains(p)) continue;
            try {
                lm.requestLocationUpdates(p, 2000, 0, this, Looper.getMainLooper());
                if (useLastKnown) consider(lm.getLastKnownLocation(p));
            } catch (SecurityException | IllegalArgumentException e) {
                Log.w(TAG, "provider " + p + ": " + e);
            }
        }
        if (best == null) set(status, R.string.searching);
    }

    private void refresh() {
        best = null;
        geocodedAt = null;
        set(status, R.string.searching);
        if (hasPermission()) start(false);
    }

    @Override
    public void onLocationChanged(Location l) { consider(l); }

    @Override public void onProviderEnabled(String p) {}
    @Override public void onProviderDisabled(String p) {}
    @Override public void onStatusChanged(String p, int s, Bundle b) {}

    private void consider(Location l) {
        if (l == null) return;
        boolean accept = best == null
                || l.getAccuracy() <= best.getAccuracy()
                || l.getTime() - best.getTime() > 10000;
        if (!accept) return;
        best = l;
        show(l);
        if (!geocoding && (geocodedAt == null || geocodedAt.distanceTo(l) > 200)) geocode(l);
    }

    private void show(Location l) {
        double la = l.getLatitude(), lo = l.getLongitude();
        set(lat, String.format(Locale.US, "%.5f° %s", Math.abs(la), getString(la >= 0 ? R.string.north : R.string.south)));
        set(lon, String.format(Locale.US, "%.5f° %s", Math.abs(lo), getString(lo >= 0 ? R.string.east : R.string.west)));
        String src = l.getProvider();
        if ("gps".equals(src)) src = "GPS";
        else if ("network".equals(src)) src = getString(R.string.source_network);
        else if ("fused".equals(src)) src = getString(R.string.source_fused);
        String time = new SimpleDateFormat("HH:mm", Locale.getDefault()).format(new Date(l.getTime()));
        set(status, String.format(Locale.US, "±%d m · %s · %s", Math.round(l.getAccuracy()), src, time));
        Log.i(TAG, "fix " + l.getProvider() + " " + la + "," + lo + " acc=" + l.getAccuracy());
    }

    private void geocode(final Location l) {
        geocoding = true;
        if ("–".contentEquals(place.getText())) set(place, R.string.finding_place);
        new Thread(new Runnable() {
            @Override public void run() {
                String[] r = null;
                String how = "";
                try {
                    if (Geocoder.isPresent()) {
                        @SuppressWarnings("deprecation")
                        List<Address> a = new Geocoder(MainActivity.this, Locale.getDefault())
                                .getFromLocation(l.getLatitude(), l.getLongitude(), 1);
                        if (a != null && !a.isEmpty()) {
                            Address ad = a.get(0);
                            String n = clean(first(ad.getSubLocality(), ad.getLocality(), ad.getFeatureName()));
                            String c = clean(first(ad.getLocality(), ad.getSubAdminArea(), ad.getAdminArea()));
                            if (n != null) { r = new String[]{n, n.equals(c) ? "" : nz(c)}; how = "Geocoder"; }
                        }
                    }
                } catch (Exception e) {
                    Log.w(TAG, "Geocoder: " + e);
                }
                if (r == null) {
                    try { r = nominatim(l); how = "Nominatim"; }
                    catch (Exception e) { Log.w(TAG, "Nominatim: " + e); }
                }
                final String[] res = r;
                final String src = how;
                ui.post(new Runnable() {
                    @Override public void run() {
                        geocoding = false;
                        if (res != null) {
                            set(place, res[0]);
                            set(city, res[1]);
                            geocodedAt = l;
                            Log.i(TAG, "ort via " + src + ": " + res[0] + " / " + res[1]);
                        } else {
                            set(place, R.string.no_place);
                            set(city, "");
                        }
                    }
                });
            }
        }).start();
    }

    private String[] nominatim(Location l) throws Exception {
        URL u = new URL(String.format(Locale.US,
                "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=14&accept-language=%s&lat=%.6f&lon=%.6f",
                Locale.getDefault().getLanguage(), l.getLatitude(), l.getLongitude()));
        HttpURLConnection c = (HttpURLConnection) u.openConnection();
        // OpenStreetMap asks every app to identify itself and to make few requests.
        c.setRequestProperty("User-Agent", "wear-os-watch-builder-location-app/1.0");
        c.setConnectTimeout(8000);
        c.setReadTimeout(8000);
        StringBuilder sb = new StringBuilder();
        try (BufferedReader br = new BufferedReader(new InputStreamReader(c.getInputStream(), "UTF-8"))) {
            String s;
            while ((s = br.readLine()) != null) sb.append(s);
        } finally {
            c.disconnect();
        }
        JSONObject ad = new JSONObject(sb.toString()).getJSONObject("address");
        String n = clean(first(ad.optString("suburb", null), ad.optString("neighbourhood", null),
                ad.optString("quarter", null), ad.optString("city_district", null),
                ad.optString("village", null), ad.optString("hamlet", null),
                ad.optString("town", null), ad.optString("city", null)));
        String cty = clean(first(ad.optString("city", null), ad.optString("town", null),
                ad.optString("municipality", null), ad.optString("county", null)));
        if (n == null) return null;
        return new String[]{n, n.equals(cty) ? "" : nz(cty)};
    }

    /** Sets the text and shrinks the font (down to 60 %) until it fits on one line.
     *  Watches often use large text (font scale 1.3), and long place names or the
     *  status line would otherwise be cut off at the edge. */
    private void set(final TextView t, CharSequence s) {
        if (t.getTag() == null) t.setTag(t.getTextSize());   // remember the original size (px)
        t.setTextSize(TypedValue.COMPLEX_UNIT_PX, (Float) t.getTag());
        t.setText(s);
        t.post(new Runnable() {
            @Override public void run() {
                float max = t.getWidth() - t.getPaddingLeft() - t.getPaddingRight();
                if (max <= 0) return;
                float size = (Float) t.getTag(), min = size * 0.6f;
                String text = t.getText().toString();
                while (t.getPaint().measureText(text) > max && size > min) {
                    size -= 1f;
                    t.setTextSize(TypedValue.COMPLEX_UNIT_PX, size);
                }
            }
        });
    }

    private void set(TextView t, int resId) { set(t, getString(resId)); }

    private static String first(String... v) {
        for (String s : v) if (s != null && !s.isEmpty()) return s;
        return null;
    }

    /** Shortens Swedish admin names: "Farsta distrikt" -> "Farsta", "Stockholms län" -> "Stockholm",
     *  "Solna kommun" -> "Solna". Add rules for your own language here. */
    private static String clean(String s) {
        if (s == null) return null;
        s = s.trim();
        if (s.endsWith(" kommun")) return s.substring(0, s.length() - 7); // "Västerås kommun" keeps its s
        for (String suf : new String[]{" distrikt", " län"}) {
            if (s.endsWith("s" + suf) && s.length() > suf.length() + 3) return s.substring(0, s.length() - suf.length() - 1);
            if (s.endsWith(suf)) return s.substring(0, s.length() - suf.length());
        }
        return s;
    }

    private static String nz(String s) { return s == null ? "" : s; }

    private TextView text(String s, float sp, int color, Typeface tf) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
        t.setTextColor(color);
        t.setTypeface(tf);
        t.setGravity(Gravity.CENTER);
        t.setSingleLine(true);
        t.setIncludeFontPadding(false);
        return t;
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }
}
