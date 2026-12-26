package com.ryanheise.audioservice;

import android.content.Context;
import android.content.Intent;

public class MediaButtonReceiver extends androidx.media.session.MediaButtonReceiver {
    public static final String ACTION_NOTIFICATION_DELETE = "com.ryanheise.audioservice.intent.action.ACTION_NOTIFICATION_DELETE";
    /** Added by Renolation Music. */
    static final String ACTION_CUSTOM = "com.ryanheise.audioservice.intent.action.CUSTOM";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent != null
                && ACTION_NOTIFICATION_DELETE.equals(intent.getAction())
                && AudioService.instance != null) {
            AudioService.instance.handleDeleteNotification();
            return;
        }
        // Renolation Music: a custom button of the notification.
        if (intent != null && ACTION_CUSTOM.equals(intent.getAction())) {
            if (AudioService.instance != null && intent.getData() != null) {
                AudioService.instance.handleCustomAction(intent.getData().getSchemeSpecificPart());
            }
            return;
        }
        super.onReceive(context, intent);
    }
}
