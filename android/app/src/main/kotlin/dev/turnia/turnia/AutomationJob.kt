package dev.turnia.turnia

import android.app.job.JobParameters
import android.app.job.JobService
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

class AutomationJob : JobService() {
    private var engine: FlutterEngine? = null
    override fun onStartJob(params: JobParameters): Boolean {
        if (MainActivity.visible) return false
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(applicationContext)
        loader.ensureInitializationComplete(applicationContext, null)
        val current = FlutterEngine(applicationContext)
        engine = current
        IntegrationBridge(applicationContext, current.dartExecutor.binaryMessenger)
        MethodChannel(current.dartExecutor.binaryMessenger, "turnia/automation").setMethodCallHandler { call, result ->
            if (call.method == "finished") {
                result.success(null)
                android.os.Handler(mainLooper).post {
                    engine?.destroy()
                    engine = null
                    jobFinished(params, false)
                }
            } else result.notImplemented()
        }
        current.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint(
            loader.findAppBundlePath(),
            "package:turnia/features/automation/background.dart",
            "automationBackground"
        ))
        return true
    }
    override fun onStopJob(params: JobParameters): Boolean {
        engine?.destroy()
        engine = null
        return true
    }
}
