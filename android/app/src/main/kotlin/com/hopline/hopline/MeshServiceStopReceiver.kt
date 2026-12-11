package com.hopline.hopline

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class MeshServiceStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        MeshForegroundService.stop(context)
    }
}
