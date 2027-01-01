package dev.turnia.turnia

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var integrations: IntegrationBridge? = null
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (integrations?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }
    companion object { @Volatile var visible = false }
    override fun onNewIntent(intent: android.content.Intent) { super.onNewIntent(intent); setIntent(intent) }
    override fun onResume() { visible = true; super.onResume() }
    override fun onPause() { visible = false; super.onPause() }
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        integrations = IntegrationBridge(this, engine.dartExecutor.binaryMessenger, this)
        MethodChannel(engine.dartExecutor.binaryMessenger, "turnia/automation").setMethodCallHandler { call, result ->
            if(call.method=="launchDay"){result.success(intent.getStringExtra("turnia_day"));intent.removeExtra("turnia_day")}
            else if(call.method=="notificationSettings"){
                startActivity(android.content.Intent("android.settings.APP_NOTIFICATION_SETTINGS").putExtra("android.provider.extra.APP_PACKAGE",packageName));result.success(null)
            } else if (call.method == "schedule") {
                val scheduler = getSystemService(JobScheduler::class.java)
                val job = JobInfo.Builder(301, ComponentName(this, AutomationJob::class.java))
                    .setPeriodic(15 * 60 * 1000L).setPersisted(true).build()
                if (scheduler.schedule(job) == JobScheduler.RESULT_SUCCESS) result.success(null)
                else result.error("schedule", "Android no pudo programar la actualización", null)
            } else result.notImplemented()
        }
    }
}

