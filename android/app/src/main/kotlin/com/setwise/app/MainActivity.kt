package com.setwise.app

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * A FlutterFragmentActivity because the health plugin requests Health Connect permissions
 * through registerForActivityResult.
 */
class MainActivity : FlutterFragmentActivity() {
    /**
     * Health Connect's permission screen opens the app to explain what it does with the data.
     * Those launches start on the privacy screen; every other launch uses the router's default.
     */
    override fun getInitialRoute(): String? = when (intent?.action) {
        ACTION_SHOW_PERMISSIONS_RATIONALE, Intent.ACTION_VIEW_PERMISSION_USAGE -> "/health/privacy"
        else -> super.getInitialRoute()
    }

    private companion object {
        const val ACTION_SHOW_PERMISSIONS_RATIONALE = "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"
    }
}
