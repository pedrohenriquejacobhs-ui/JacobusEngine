package mobile.backend.java;

import android.app.Activity;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import android.provider.OpenableColumns;
import android.util.Base64;

import org.haxe.extension.Extension;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;

/**
 * Native Android file and image picker used by Psych and Jacobus editors.
 * Original authors: LumiCoder (FNF BR) and StarNova (Cream.BR).
 */
public class FileUtils extends Extension {
    private static final int CREATE_FILE_CODE = 1024;
    private static final int PICK_FILE_CODE = 1025;
    private static final int PICK_IMAGE_CODE = 1026;

    private static String contentToSave = "";
    private static String saveFileName = "";
    public static org.haxe.lime.HaxeObject callbackObject;

    public static String getAppStorageDirectory() {
        Activity activity = Extension.mainActivity;
        if (activity == null)
            throw new IllegalStateException("Android activity is not available.");

        File directory = activity.getExternalFilesDir(null);
        if (directory == null)
            directory = activity.getFilesDir();
        return directory.getAbsolutePath();
    }

    public static void saveFile(final String fileName, final String data,
                                final org.haxe.lime.HaxeObject callback) {
        if (data == null || data.isEmpty())
            return;

        contentToSave = data;
        saveFileName = fileName;
        callbackObject = callback;

        new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
                    intent.addCategory(Intent.CATEGORY_OPENABLE);
                    intent.setType("application/json");
                    intent.putExtra(Intent.EXTRA_TITLE, fileName);
                    if (Extension.mainActivity != null)
                        Extension.mainActivity.startActivityForResult(intent, CREATE_FILE_CODE);
                } catch (Exception e) {
                    e.printStackTrace();
                }
            }
        });
    }

    public static void browseFiles(final String mimeType,
                                   final org.haxe.lime.HaxeObject callback) {
        callbackObject = callback;
        new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                    intent.addCategory(Intent.CATEGORY_OPENABLE);
                    intent.setType(mimeType != null ? mimeType : "*/*");
                    if (Extension.mainActivity != null)
                        Extension.mainActivity.startActivityForResult(intent, PICK_FILE_CODE);
                } catch (Exception e) {
                    e.printStackTrace();
                }
            }
        });
    }

    public static void browseImages(final org.haxe.lime.HaxeObject callback) {
        callbackObject = callback;
        new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                    intent.addCategory(Intent.CATEGORY_OPENABLE);
                    intent.setType("image/*");
                    intent.putExtra(Intent.EXTRA_MIME_TYPES, new String[] {
                        "image/png", "image/jpeg", "image/webp"
                    });
                    if (Extension.mainActivity != null)
                        Extension.mainActivity.startActivityForResult(intent, PICK_IMAGE_CODE);
                } catch (Exception e) {
                    e.printStackTrace();
                    notifyCallback("onImageError", new Object[] {});
                }
            }
        });
    }

    @Override
    public boolean onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode == CREATE_FILE_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Uri uri = data.getData();
                if (uri != null)
                    writeFileToUri(uri);
            } else {
                contentToSave = "";
                notifyCallback("onFileCancelled", new Object[] {});
            }
            return true;
        }

        if (requestCode == PICK_FILE_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Uri uri = data.getData();
                if (uri != null)
                    readBytesFromUri(uri);
            } else {
                notifyCallback("onFileCancelled", new Object[] {});
            }
            return true;
        }

        if (requestCode == PICK_IMAGE_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Uri uri = data.getData();
                if (uri != null)
                    readImageFromUri(uri);
            } else {
                notifyCallback("onImageCancelled", new Object[] {});
            }
            return true;
        }

        return false;
    }

    private static void writeFileToUri(final Uri uri) {
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    OutputStream output = Extension.mainActivity.getContentResolver()
                        .openOutputStream(uri);
                    if (output != null) {
                        output.write(contentToSave.getBytes("UTF-8"));
                        output.flush();
                        output.close();
                        contentToSave = "";
                        notifyCallback("onFileSaved", new Object[] { saveFileName });
                    }
                } catch (Exception e) {
                    e.printStackTrace();
                    notifyCallback("onFileError", new Object[] {});
                }
            }
        }).start();
    }

    private static void readBytesFromUri(final Uri uri) {
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    InputStream input = Extension.mainActivity.getContentResolver()
                        .openInputStream(uri);
                    ByteArrayOutputStream buffer = new ByteArrayOutputStream();
                    byte[] chunk = new byte[1024];
                    int length;
                    while ((length = input.read(chunk)) != -1)
                        buffer.write(chunk, 0, length);
                    input.close();

                    String content = new String(buffer.toByteArray(), "UTF-8");
                    String name = getDisplayName(uri);
                    notifyCallback("onFileSelected", new Object[] { content, name });
                    buffer.close();
                } catch (Exception e) {
                    e.printStackTrace();
                    notifyCallback("onFileError", new Object[] {});
                }
            }
        }).start();
    }

    private static void readImageFromUri(final Uri uri) {
        new Thread(new Runnable() {
            @Override
            public void run() {
                try {
                    InputStream input = Extension.mainActivity.getContentResolver()
                        .openInputStream(uri);
                    ByteArrayOutputStream buffer = new ByteArrayOutputStream();
                    byte[] chunk = new byte[4096];
                    int length;
                    while ((length = input.read(chunk)) != -1)
                        buffer.write(chunk, 0, length);
                    input.close();

                    String encoded = Base64.encodeToString(buffer.toByteArray(), Base64.NO_WRAP);
                    notifyCallback("onImageSelected",
                        new Object[] { encoded, getDisplayName(uri) });
                    buffer.close();
                } catch (Exception e) {
                    e.printStackTrace();
                    notifyCallback("onImageError", new Object[] {});
                }
            }
        }).start();
    }

    private static String getDisplayName(Uri uri) {
        Cursor cursor = Extension.mainActivity.getContentResolver().query(
            uri, null, null, null, null);
        if (cursor != null) {
            int index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
            if (cursor.moveToFirst() && index >= 0) {
                String name = cursor.getString(index);
                cursor.close();
                return name != null ? name : "selected-file";
            }
            cursor.close();
        }
        return "selected-file";
    }

    private static void notifyCallback(final String method, final Object[] args) {
        final org.haxe.lime.HaxeObject callback = callbackObject;
        if (callback == null)
            return;

        Extension.callbackHandler.post(new Runnable() {
            @Override
            public void run() {
                if (callbackObject == callback)
                    callback.call(method, args);
            }
        });
    }

    public static boolean downloadFile(String fileURL, String savePath) {
        try {
            URL url = new URL(fileURL);
            HttpURLConnection connection = (HttpURLConnection) url.openConnection();
            connection.setRequestProperty("User-Agent", "Mozilla/5.0");
            connection.setInstanceFollowRedirects(true);

            if (connection.getResponseCode() == HttpURLConnection.HTTP_OK) {
                InputStream input = connection.getInputStream();
                FileOutputStream output = new FileOutputStream(savePath);
                byte[] chunk = new byte[4096];
                int length;
                while ((length = input.read(chunk)) != -1)
                    output.write(chunk, 0, length);
                output.close();
                input.close();
                return true;
            }
            return false;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
}
