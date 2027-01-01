package dev.turnia.turnia

import android.accounts.Account
import android.app.Activity
import android.content.Context
import android.content.Intent
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.AuthorizationResult
import com.google.android.gms.auth.api.identity.ClearTokenRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.auth.api.identity.RevokeAccessRequest
import com.google.android.gms.common.api.Scope
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Tokens remain in Play Services / process memory, never in SQLite or a backup. */
class IntegrationBridge(private val context: Context, messenger: BinaryMessenger, private val activity: Activity? = null) {
    companion object { const val AUTH = 7301; const val PHOTO = 7302 }
    private val scopes = listOf(
        Scope("https://www.googleapis.com/auth/calendar.app.created"),
        Scope("https://www.googleapis.com/auth/calendar.calendarlist.readonly"),
        Scope("https://www.googleapis.com/auth/userinfo.email")
    )
    private val client = Identity.getAuthorizationClient(context)
    private var pending: MethodChannel.Result? = null
    init {
        MethodChannel(messenger, "turnia/integrations").setMethodCallHandler { call, result ->
            when (call.method) {
                "authorize" -> {
                    if (pending != null) { result.error("busy", "Ya hay una autorización pendiente.", null); return@setMethodCallHandler }
                    val builder = AuthorizationRequest.builder().setRequestedScopes(scopes)
                    val email = call.argument<String>("email") ?: ""
                    if (email.isNotEmpty()) builder.setAccount(Account(email, "com.google"))
                    client.authorize(builder.build()).addOnSuccessListener { auth ->
                        if (auth.hasResolution()) {
                            if (activity == null || call.argument<Boolean>("interactive") != true) {
                                result.error("consent", "Vuelve a conectar Google Calendar para renovar el permiso.", null)
                            } else {
                                pending = result
                                try { activity.startIntentSenderForResult(auth.pendingIntent!!.intentSender, AUTH, null, 0, 0, 0) }
                                catch (_: Exception) { pending = null; result.error("oauth", "No se pudo abrir el permiso de Google.", null) }
                            }
                        } else complete(auth, result)
                    }.addOnFailureListener { result.error("oauth", "Google no autorizó el acceso. Comprueba la conexión, Google Play Services y el cliente OAuth Android (paquete y SHA-1).", null) }
                }
                "clearToken" -> {
                    val token = call.argument<String>("token")
                    if (token.isNullOrEmpty()) result.success(null)
                    else client.clearToken(ClearTokenRequest.builder().setToken(token).build())
                        .addOnSuccessListener { result.success(null) }
                        .addOnFailureListener { result.error("token", "No se pudo renovar el token de Google.", null) }
                }
                "revoke" -> {
                    val email = call.argument<String>("email") ?: ""
                    if (email.isEmpty()) result.success(null)
                    else client.revokeAccess(RevokeAccessRequest.builder().setAccount(Account(email, "com.google")).setScopes(scopes).build())
                        .addOnSuccessListener { result.success(null) }
                        .addOnFailureListener { result.error("revoke", "La sincronización local está desactivada. Revoca también el acceso en tu cuenta Google cuando tengas conexión.", null) }
                }
                "photo" -> {
                    if (activity == null) result.error("activity", "Abre Turnia para importar una fotografía.", null)
                    else if (pending != null) result.error("busy", "Hay otra operación abierta.", null)
                    else {
                        pending = result
                        try { activity.startActivityForResult(Intent(activity, SchedulePhotoActivity::class.java).putExtra("source", call.argument<String>("source")).putExtra("dark", call.argument<Boolean>("dark") ?: false), PHOTO) }
                        catch (_: Exception) { pending = null; result.error("photo", "No se pudo abrir el selector de fotografías.", null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    private fun complete(auth: AuthorizationResult, result: MethodChannel.Result) {
        if (!auth.grantedScopes.containsAll(scopes.map { it.scopeUri }) || auth.accessToken.isNullOrEmpty())
            result.error("scope", "Debes conceder los permisos solicitados para conectar Calendar.", null)
        else result.success(auth.accessToken)
    }
    fun onActivityResult(request: Int, code: Int, data: Intent?): Boolean {
        if (request != AUTH && request != PHOTO) return false
        val result = pending ?: return true
        pending = null
        if (request == PHOTO) {
            if (code == Activity.RESULT_OK) result.success(data?.getStringExtra("text"))
            else if (data?.hasExtra("error") == true) result.error("photo", data.getStringExtra("error"), null)
            else result.success(null)
        } else if (code != Activity.RESULT_OK || data == null) result.error("cancelled", "No se autorizó la conexión con Google.", null)
        else try { complete(client.getAuthorizationResultFromIntent(data), result) }
        catch (_: Exception) { result.error("oauth", "Google no completó la autorización. Revisa el cliente Android de Google Cloud.", null) }
        return true
    }
}
