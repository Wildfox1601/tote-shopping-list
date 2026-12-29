package app.tote.tote;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.view.Display;
import android.view.WindowManager;
import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class MainActivity extends FlutterActivity {
    private static final int EXPORT = 7801;
    private static final int IMPORT = 7802;
    private static final int MAX_BYTES = 32 * 1024 * 1024;
    private final ExecutorService files = Executors.newSingleThreadExecutor();
    private MethodChannel.Result pending;
    private byte[] backup;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "tote/storage")
            .setMethodCallHandler((call, result) -> {
                switch (call.method) {
                    case "directory":
                        result.success(getNoBackupFilesDir().getAbsolutePath());
                        break;
                    case "export":
                        chooseFile(EXPORT, call.argument("name"), call.argument("bytes"), result);
                        break;
                    case "import":
                        chooseFile(IMPORT, null, null, result);
                        break;
                    default:
                        result.notImplemented();
                }
            });
    }

    // The system can still lower the refresh rate for battery or display policies.
    @Override
    public void onWindowFocusChanged(boolean focused) {
        super.onWindowFocusChanged(focused);
        if (!focused) return;
        Display display = getWindow().getDecorView().getDisplay();
        if (display == null) return;
        Display.Mode current = display.getMode();
        float preferred = current.getRefreshRate();
        for (Display.Mode mode : display.getSupportedModes()) {
            if (mode.getPhysicalWidth() == current.getPhysicalWidth()
                    && mode.getPhysicalHeight() == current.getPhysicalHeight()) {
                preferred = Math.max(preferred, mode.getRefreshRate());
            }
        }
        WindowManager.LayoutParams params = getWindow().getAttributes();
        float request = preferred > 60.1f ? preferred : 0f;
        if (params.preferredRefreshRate != request) {
            params.preferredRefreshRate = request;
            getWindow().setAttributes(params);
        }
    }

    private void chooseFile(int request, String name, byte[] bytes, MethodChannel.Result result) {
        if (pending != null) {
            result.error("busy", "A file picker is already open.", null);
            return;
        }
        Intent intent = new Intent(request == IMPORT
                ? Intent.ACTION_OPEN_DOCUMENT : Intent.ACTION_CREATE_DOCUMENT);
        intent.addCategory(Intent.CATEGORY_OPENABLE);
        intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true);
        intent.setType(request == IMPORT ? "*/*" : "application/json");
        if (name != null) intent.putExtra(Intent.EXTRA_TITLE, name);
        pending = result;
        backup = bytes;
        try {
            startActivityForResult(intent, request);
        } catch (RuntimeException ex) {
            pending = null;
            backup = null;
            result.error("picker", "Cannot open the file picker.", null);
        }
    }

    @Override
    protected void onActivityResult(int request, int status, Intent data) {
        if ((request != IMPORT && request != EXPORT) || pending == null) {
            super.onActivityResult(request, status, data);
            return;
        }
        MethodChannel.Result reply = pending;
        byte[] content = backup;
        pending = null;
        backup = null;
        if (status != Activity.RESULT_OK) {
            reply.success(null);
            return;
        }
        Uri uri = data != null ? data.getData() : null;
        if (uri == null || !"content".equals(uri.getScheme())) {
            reply.error("file", "No local document selected.", null);
            return;
        }
        files.execute(() -> {
            try {
                Object result;
                if (request == EXPORT) {
                    try (OutputStream out = getContentResolver().openOutputStream(uri, "wt")) {
                        if (out == null) throw new IOException();
                        out.write(content);
                    }
                    result = true;
                } else {
                    try (InputStream in = getContentResolver().openInputStream(uri)) {
                        if (in == null) throw new IOException();
                        ByteArrayOutputStream buffer = new ByteArrayOutputStream();
                        byte[] block = new byte[8192];
                        int count;
                        while ((count = in.read(block)) != -1) {
                            if (buffer.size() + count > MAX_BYTES) {
                                runOnUiThread(() -> reply.error("size", "File too large.", null));
                                return;
                            }
                            buffer.write(block, 0, count);
                        }
                        result = buffer.toByteArray();
                    }
                }
                runOnUiThread(() -> reply.success(result));
            } catch (IOException | RuntimeException ex) {
                runOnUiThread(() -> reply.error("file", "Cannot access the document.", null));
            }
        });
    }

    @Override
    protected void onDestroy() {
        files.shutdown();
        super.onDestroy();
    }
}
