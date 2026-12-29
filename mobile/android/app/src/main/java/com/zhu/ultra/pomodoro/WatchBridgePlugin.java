package com.zhu.ultra.pomodoro;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.xiaomi.xms.wearable.Wearable;
import com.xiaomi.xms.wearable.auth.AuthApi;
import com.xiaomi.xms.wearable.auth.Permission;
import com.xiaomi.xms.wearable.message.MessageApi;
import com.xiaomi.xms.wearable.message.OnMessageReceivedListener;
import com.xiaomi.xms.wearable.node.Node;
import com.xiaomi.xms.wearable.node.NodeApi;
import com.xiaomi.xms.wearable.tasks.OnFailureListener;
import com.xiaomi.xms.wearable.tasks.OnSuccessListener;

import java.nio.charset.StandardCharsets;
import java.util.List;

/**
 * 手表桥：用小米穿戴 SDK（xms-wearable-lib 1.4）和「专注一下」Vela 快应用通信。
 * 包名 com.zhu.ultra.pomodoro 与 rpk 的 package 一致、且两者同一张证书签名，interconnect 才能建立。
 */
@CapacitorPlugin(name = "WatchBridge")
public class WatchBridgePlugin extends Plugin {
    private final Handler main = new Handler(Looper.getMainLooper());
    private NodeApi nodeApi;
    private MessageApi messageApi;
    private AuthApi authApi;
    private OnMessageReceivedListener listener;

    private boolean wanted = false;
    private boolean listening = false;
    private String nodeId = null;
    private String nodeName = "";
    private String lastError = "";

    @Override
    public void load() {
        try {
            Context ctx = getContext().getApplicationContext();
            nodeApi = Wearable.getNodeApi(ctx);
            messageApi = Wearable.getMessageApi(ctx);
            authApi = Wearable.getAuthApi(ctx);
        } catch (Throwable t) {
            lastError = "小米穿戴 SDK 初始化失败：" + msg(t);
        }
        listener = new OnMessageReceivedListener() {
            @Override
            public void onMessageReceived(String did, byte[] message) {
                if (message == null) return;
                final String raw = new String(message, StandardCharsets.UTF_8);
                main.post(new Runnable() {
                    @Override public void run() {
                        JSObject ev = new JSObject();
                        ev.put("nodeId", nodeId == null ? "" : nodeId);
                        ev.put("raw", raw);
                        notifyListeners("message", ev);
                    }
                });
            }
        };
    }

    private static String msg(Throwable t) {
        return t == null ? "未知错误" : (t.getMessage() == null ? t.getClass().getSimpleName() : t.getMessage());
    }

    private JSObject status() {
        JSObject o = new JSObject();
        o.put("wanted", wanted);
        o.put("connected", listening && nodeId != null);
        o.put("nodeId", nodeId == null ? "" : nodeId);
        o.put("deviceName", nodeName == null ? "" : nodeName);
        o.put("error", lastError == null ? "" : lastError);
        return o;
    }

    @PluginMethod
    public void start(PluginCall call) {
        wanted = true;
        refresh(call);
    }

    @PluginMethod
    public void status(PluginCall call) {
        if (wanted) refresh(call);
        else call.resolve(status());
    }

    private void refresh(final PluginCall call) {
        if (nodeApi == null) {
            if (lastError.isEmpty()) lastError = "小米穿戴 SDK 不可用";
            call.resolve(status());
            return;
        }
        try {
            nodeApi.getConnectedNodes()
                .addOnSuccessListener(new OnSuccessListener<List<Node>>() {
                    @Override public void onSuccess(List<Node> nodes) {
                        if (nodes == null || nodes.isEmpty()) {
                            lastError = "没找到已连接的手表：确认装了小米运动健康、手表已连上手机";
                            String old = nodeId;
                            if (old != null && messageApi != null) {
                                try { messageApi.removeListener(old); } catch (Throwable ignored) {}
                            }
                            nodeId = null;
                            nodeName = "";
                            listening = false;
                            call.resolve(status());
                            return;
                        }
                        Node n = nodes.get(0);
                        boolean changed = nodeId == null || !nodeId.equals(n.id);
                        nodeId = n.id;
                        nodeName = n.name == null ? "" : n.name;
                        if (changed || !listening) attach(call);
                        else call.resolve(status());
                    }
                })
                .addOnFailureListener(new OnFailureListener() {
                    @Override public void onFailure(Exception e) {
                        lastError = "查询已连接设备失败：" + msg(e);
                        call.resolve(status());
                    }
                });
        } catch (Throwable t) {
            lastError = "查询已连接设备出错：" + msg(t);
            call.resolve(status());
        }
    }

    /** 先申请 DEVICE_MANAGER（首次会自动授予），再注册消息监听。 */
    private void attach(final PluginCall call) {
        if (authApi == null) { doAttach(call); return; }
        try {
            authApi.requestPermission(nodeId, Permission.DEVICE_MANAGER)
                .addOnSuccessListener(new OnSuccessListener<Permission[]>() {
                    @Override public void onSuccess(Permission[] permissions) { doAttach(call); }
                })
                .addOnFailureListener(new OnFailureListener() {
                    @Override public void onFailure(Exception e) {
                        // 权限没拿到也试一次注册，失败会把真实原因写进 lastError
                        doAttach(call);
                    }
                });
        } catch (Throwable t) {
            doAttach(call);
        }
    }

    private void doAttach(final PluginCall call) {
        final String id = nodeId;
        if (id == null) { call.resolve(status()); return; }
        try {
            messageApi.addListener(id, listener)
                .addOnSuccessListener(new OnSuccessListener<Void>() {
                    @Override public void onSuccess(Void v) {
                        if (id.equals(nodeId)) { listening = true; lastError = ""; }
                        call.resolve(status());
                    }
                })
                .addOnFailureListener(new OnFailureListener() {
                    @Override public void onFailure(Exception e) {
                        if (id.equals(nodeId)) { listening = false; lastError = "注册消息监听失败：" + msg(e); }
                        call.resolve(status());
                    }
                });
        } catch (Throwable t) {
            listening = false;
            lastError = "注册消息监听出错：" + msg(t);
            call.resolve(status());
        }
    }

    @PluginMethod
    public void send(final PluginCall call) {
        final String data = call.getString("data");
        if (data == null || data.isEmpty()) { call.reject("data 不能为空"); return; }
        if (nodeId == null || !listening) {
            JSObject o = new JSObject();
            o.put("ok", false);
            o.put("error", lastError == null || lastError.isEmpty() ? "还没连上手表" : lastError);
            call.resolve(o);
            return;
        }
        try {
            final byte[] bytes = data.getBytes(StandardCharsets.UTF_8);
            messageApi.sendMessage(nodeId, bytes)
                .addOnSuccessListener(new OnSuccessListener<Void>() {
                    @Override public void onSuccess(Void v) {
                        JSObject o = new JSObject();
                        o.put("ok", true);
                        call.resolve(o);
                    }
                })
                .addOnFailureListener(new OnFailureListener() {
                    @Override public void onFailure(Exception e) {
                        lastError = "发送到手表失败：" + msg(e);
                        JSObject o = new JSObject();
                        o.put("ok", false);
                        o.put("error", lastError);
                        call.resolve(o);
                    }
                });
        } catch (Throwable t) {
            lastError = "发送到手表出错：" + msg(t);
            JSObject o = new JSObject();
            o.put("ok", false);
            o.put("error", lastError);
            call.resolve(o);
        }
    }

    @PluginMethod
    public void stop(PluginCall call) {
        wanted = false;
        String id = nodeId;
        if (listening && messageApi != null && id != null) {
            try { messageApi.removeListener(id); } catch (Throwable ignored) {}
        }
        listening = false;
        call.resolve(status());
    }

    @Override
    protected void handleOnDestroy() {
        try { if (listening && messageApi != null && nodeId != null) messageApi.removeListener(nodeId); } catch (Throwable ignored) {}
        listening = false;
        super.handleOnDestroy();
    }
}