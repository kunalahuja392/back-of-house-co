package com.backofhouseco.ordering;

import android.app.Activity;
import android.app.DownloadManager;
import android.content.ActivityNotFoundException;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.provider.MediaStore;
import android.util.Base64;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.CookieManager;
import android.webkit.JavascriptInterface;
import android.webkit.URLUtil;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;

/** Back of House Co ordering portal as an Android app. */
public class MainActivity extends Activity {
    private static final String HOME = "https://ordering.backofhouseco.in/";
    private static final int FILE_REQ = 41;

    private WebView web;
    private ProgressBar bar;
    private LinearLayout offline;
    private ValueCallback<Uri[]> fileCb;
    private WebView printView; // kept so it is not collected while printing

    // Makes bill downloads, printing and outside links work inside the app.
    private static final String BRIDGE_JS =
        "(function(){if(window.__bohApp)return;window.__bohApp=1;" +
        "function save(b,n){var r=new FileReader();r.onload=function(){BOHApp.saveFile(String(r.result).split(',')[1],n||'download',b.type||'application/octet-stream')};r.readAsDataURL(b)}" +
        "function grab(a){if(a&&a.href&&/^(blob|data):/.test(a.href)){fetch(a.href).then(function(x){return x.blob()}).then(function(b){save(b,a.download)});return true}return false}" +
        "var oc=HTMLAnchorElement.prototype.click;HTMLAnchorElement.prototype.click=function(){if(grab(this))return;return oc.call(this)};" +
        "var od=EventTarget.prototype.dispatchEvent;EventTarget.prototype.dispatchEvent=function(e){if(this instanceof HTMLAnchorElement&&e&&e.type==='click'&&grab(this))return false;return od.call(this,e)};" +
        "document.addEventListener('click',function(e){var a=e.target&&e.target.closest&&e.target.closest('a[download]');if(a&&grab(a))e.preventDefault()},true);" +
        "window.open=function(u){if(!u||u==='about:blank'){var buf='';return{document:{write:function(s){buf+=s},writeln:function(s){buf+=s+'\\n'},close:function(){BOHApp.printHtml(buf,document.title||'Bill')},open:function(){}},close:function(){},focus:function(){},print:function(){}}}BOHApp.openUrl(new URL(u,location.href).href);return null};" +
        "window.print=function(){BOHApp.printPage(document.title||'Back of House Co')};" +
        "})();";

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.WHITE);

        web = new WebView(this);
        root.addView(web, new FrameLayout.LayoutParams(-1, -1));

        bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        bar.setMax(100);
        bar.setProgressTintList(android.content.res.ColorStateList.valueOf(Color.parseColor("#E8A43C")));
        root.addView(bar, new FrameLayout.LayoutParams(-1, dp(4), Gravity.TOP));

        offline = buildOfflineView();
        offline.setVisibility(View.GONE);
        root.addView(offline, new FrameLayout.LayoutParams(-1, -1));
        setContentView(root);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setLoadWithOverviewMode(true);
        s.setUseWideViewPort(true);
        s.setSupportZoom(false);
        s.setMediaPlaybackRequiresUserGesture(true);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setUserAgentString(s.getUserAgentString() + " BOHApp/1.0");
        CookieManager.getInstance().setAcceptCookie(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(web, true);
        web.addJavascriptInterface(new Bridge(), "BOHApp");

        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest req) {
                Uri u = req.getUrl();
                String scheme = u.getScheme() == null ? "" : u.getScheme();
                String host = u.getHost() == null ? "" : u.getHost();
                if ((scheme.equals("https") || scheme.equals("http")) && host.endsWith("backofhouseco.in")) return false;
                openExternal(u.toString());
                return true;
            }
            @Override
            public void onPageFinished(WebView v, String url) {
                v.evaluateJavascript(BRIDGE_JS, null);
                bar.setVisibility(View.GONE);
            }
            @Override
            public void onReceivedError(WebView v, WebResourceRequest req, WebResourceError err) {
                if (req.isForMainFrame()) offline.setVisibility(View.VISIBLE);
            }
        });

        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public void onProgressChanged(WebView v, int p) {
                bar.setVisibility(p < 100 ? View.VISIBLE : View.GONE);
                bar.setProgress(p);
            }
            @Override
            public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams params) {
                if (fileCb != null) fileCb.onReceiveValue(null);
                fileCb = cb;
                try {
                    startActivityForResult(params.createIntent(), FILE_REQ);
                } catch (ActivityNotFoundException e) {
                    fileCb = null;
                    toast("No app found to pick a file");
                    return false;
                }
                return true;
            }
        });

        web.setDownloadListener((url, ua, disposition, mime, length) -> {
            if (url.startsWith("blob:") || url.startsWith("data:")) return; // handled by BRIDGE_JS
            try {
                DownloadManager.Request r = new DownloadManager.Request(Uri.parse(url));
                String name = URLUtil.guessFileName(url, disposition, mime);
                r.setMimeType(mime);
                r.addRequestHeader("Cookie", CookieManager.getInstance().getCookie(url));
                r.setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED);
                r.setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, name);
                ((DownloadManager) getSystemService(Context.DOWNLOAD_SERVICE)).enqueue(r);
                toast("Downloading " + name);
            } catch (Exception e) {
                openExternal(url);
            }
        });

        if (saved != null) web.restoreState(saved);
        else {
            Uri data = getIntent() == null ? null : getIntent().getData();
            web.loadUrl(data != null ? data.toString() : HOME);
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        if (intent != null && intent.getData() != null) web.loadUrl(intent.getData().toString());
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    protected void onPause() {
        super.onPause();
        CookieManager.getInstance().flush();
    }

    // Back closes an open window in the portal first, then goes back a page, then leaves the app.
    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        if (offline.getVisibility() == View.VISIBLE) { super.onBackPressed(); return; }
        web.evaluateJavascript(
            "(function(){var m=document.querySelectorAll('.modal-bg');if(m.length){var t=m[m.length-1],x=t.querySelector('.x');if(x)x.click();else t.remove();return true}return false})()",
            v -> {
                if ("true".equals(v)) return;
                if (web.canGoBack()) web.goBack();
                else finish();
            });
    }

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        super.onActivityResult(req, res, data);
        if (req == FILE_REQ && fileCb != null) {
            fileCb.onReceiveValue(WebChromeClient.FileChooserParams.parseResult(res, data));
            fileCb = null;
        }
    }

    private LinearLayout buildOfflineView() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setGravity(Gravity.CENTER);
        l.setPadding(dp(32), dp(32), dp(32), dp(32));
        l.setBackgroundColor(Color.WHITE);
        l.setClickable(true);

        TextView t = new TextView(this);
        t.setText("No internet connection");
        t.setTextSize(20);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(Color.parseColor("#1F4D3A"));
        t.setGravity(Gravity.CENTER);
        l.addView(t);

        TextView s = new TextView(this);
        s.setText("Check your mobile data or Wi-Fi, then try again. Your cart is kept on this phone.");
        s.setTextSize(15);
        s.setTextColor(Color.parseColor("#555555"));
        s.setGravity(Gravity.CENTER);
        s.setPadding(0, dp(8), 0, dp(20));
        l.addView(s);

        Button b = new Button(this);
        b.setText("Try again");
        b.setTextColor(Color.WHITE);
        b.setBackgroundColor(Color.parseColor("#1F4D3A"));
        b.setOnClickListener(v -> {
            offline.setVisibility(View.GONE);
            String u = web.getUrl();
            if (u == null || u.startsWith("data:") || u.startsWith("about:")) web.loadUrl(HOME);
            else web.reload();
        });
        l.addView(b, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return l;
    }

    private void openExternal(String url) {
        try {
            Intent i = url.startsWith("intent:") ? Intent.parseUri(url, Intent.URI_INTENT_SCHEME) : new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            i.addCategory(Intent.CATEGORY_BROWSABLE);
            startActivity(i);
        } catch (Exception e) {
            toast("No app found to open this link");
        }
    }

    private void toast(String m) { Toast.makeText(this, m, Toast.LENGTH_SHORT).show(); }
    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    private static String safeName(String n) {
        String s = n == null ? "" : n.replaceAll("[\\\\/:*?\"<>|]", "_").trim();
        return s.isEmpty() ? "download" : s;
    }

    /** Called from the portal page. */
    private class Bridge {
        @JavascriptInterface
        public void saveFile(String base64, String name, String mime) {
            final byte[] bytes;
            try { bytes = Base64.decode(base64, Base64.DEFAULT); } catch (Exception e) { runOnUiThread(() -> toast("Could not save the file")); return; }
            final String fname = safeName(name);
            runOnUiThread(() -> {
                try {
                    Uri uri;
                    if (Build.VERSION.SDK_INT >= 29) {
                        ContentValues cv = new ContentValues();
                        cv.put(MediaStore.MediaColumns.DISPLAY_NAME, fname);
                        cv.put(MediaStore.MediaColumns.MIME_TYPE, mime);
                        cv.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Back of House Co");
                        uri = getContentResolver().insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, cv);
                        try (OutputStream os = getContentResolver().openOutputStream(uri)) { os.write(bytes); }
                        toast("Saved to Downloads: " + fname);
                        Intent view = new Intent(Intent.ACTION_VIEW);
                        view.setDataAndType(uri, mime);
                        view.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                        try { startActivity(view); } catch (ActivityNotFoundException ignored) { }
                    } else {
                        File dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
                        File f = new File(dir, fname);
                        try (FileOutputStream os = new FileOutputStream(f)) { os.write(bytes); }
                        toast("Saved: " + f.getAbsolutePath());
                    }
                } catch (Exception e) {
                    toast("Could not save the file");
                }
            });
        }

        @JavascriptInterface
        public void printHtml(String html, String title) {
            final String clean = html == null ? "" : html.replaceAll("(?is)<script.*?</script>", "");
            runOnUiThread(() -> {
                printView = new WebView(MainActivity.this);
                printView.setWebViewClient(new WebViewClient() {
                    @Override
                    public void onPageFinished(WebView v, String url) { print(v, title); }
                });
                printView.loadDataWithBaseURL(HOME, clean, "text/html", "UTF-8", null);
            });
        }

        @JavascriptInterface
        public void printPage(String title) { runOnUiThread(() -> print(web, title)); }

        @JavascriptInterface
        public void openUrl(String url) { runOnUiThread(() -> openExternal(url)); }
    }

    private void print(WebView v, String title) {
        PrintManager pm = (PrintManager) getSystemService(Context.PRINT_SERVICE);
        String job = (title == null || title.isEmpty()) ? "Back of House Co" : title;
        pm.print(job, v.createPrintDocumentAdapter(job),
            new PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build());
    }
}
