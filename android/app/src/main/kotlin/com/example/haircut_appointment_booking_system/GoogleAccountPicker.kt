package com.example.haircut_appointment_booking_system

import android.content.Intent
import android.provider.Settings
import android.util.Log
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialInterruptedException
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException
import androidx.credentials.exceptions.NoCredentialException
import androidx.lifecycle.lifecycleScope
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch

// Customer login and account deletion request a fresh Google ID token here.
internal class GoogleAccountPicker(private val activity: FlutterActivity) {
    private val manager by lazy { CredentialManager.create(activity) }
    private var picking = false

    fun attach(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kapaltime/google")
            .setMethodCallHandler { call, reply ->
                when (call.method) {
                    "select" -> selectAccount(reply)
                    "clear" -> activity.lifecycleScope.launch {
                        try {
                            manager.clearCredentialState(ClearCredentialStateRequest())
                            reply.success(null)
                        } catch (error: Exception) {
                            reply.error("google-clear", null, null)
                        }
                    }
                    else -> reply.notImplemented()
                }
            }
    }

    // Check the phone's Google services before requesting any credentials.
    private fun selectAccount(reply: MethodChannel.Result) {
        if (picking) {
            reply.error("google-busy", null, null)
            return
        }
        val services = GoogleApiAvailability.getInstance()
        val status = services.isGooglePlayServicesAvailable(activity)
        if (status != ConnectionResult.SUCCESS) {
            Log.i("KapalGoogle", "play-services/$status")
            if (services.isUserResolvableError(status)) {
                services.getErrorDialog(activity, status, 8031)?.show()
            }
            reply.error("google-services-$status", null, null)
            return
        }

        picking = true
        activity.lifecycleScope.launch {
            try {
                val webId = activity.getString(R.string.default_web_client_id).trim()
                if (webId.isEmpty()) {
                    reply.error("google-web-id", null, null)
                    return@launch
                }
                val credential = choose(webId) as? CustomCredential
                if (credential == null ||
                    credential.type != GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL) {
                    reply.error("google-response", null, null)
                    return@launch
                }
                // Only Firebase receives the token. Never log it or save it locally.
                val account = GoogleIdTokenCredential.createFrom(credential.data)
                reply.success(account.idToken)
            } catch (error: Exception) {
                // Keep the SDK status only. Provider messages can contain personal details.
                val statusCode = Regex("""\[(\d{4,6})]""").find(error.message.orEmpty())
                    ?.groupValues?.get(1)
                val code = when (error) {
                    is NoCredentialException -> "google-no-credential"
                    is GetCredentialCancellationException -> "google-closed"
                    is GetCredentialInterruptedException, is CancellationException -> "google-interrupted"
                    is GetCredentialProviderConfigurationException -> "google-provider"
                    else -> "google-android"
                }
                Log.i("KapalGoogle", "$code/${error.javaClass.simpleName}/${statusCode ?: "none"}")
                reply.error(code, null, null)
                if (error is NoCredentialException && !activity.isFinishing && !activity.isDestroyed) {
                    offerAccountSettings()
                }
            } finally {
                picking = false
            }
        }
    }

    private suspend fun choose(webId: String): androidx.credentials.Credential {
        // Include first-time customers. Never silently pick a saved account.
        val accounts = GetGoogleIdOption.Builder()
            .setServerClientId(webId)
            .setFilterByAuthorizedAccounts(false)
            .setAutoSelectEnabled(false)
            .build()
        val request = GetCredentialRequest.Builder().addCredentialOption(accounts).build()
        return try {
            manager.getCredential(context = activity, request = request).credential
        } catch (_: NoCredentialException) {
            // The explicit Google screen can add accounts absent from the sheet.
            // A user dismissal is a different exception and always ends the flow.
            val button = GetSignInWithGoogleOption.Builder(webId).build()
            val full = GetCredentialRequest.Builder().addCredentialOption(button).build()
            manager.getCredential(context = activity, request = full).credential
        }
    }

    private fun offerAccountSettings() {
        android.app.AlertDialog.Builder(activity)
            .setTitle("Check Google accounts")
            .setMessage("Android did not finish sign-in. If an account is missing, check Settings. If you already chose one, check Google Play services and try again.")
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Accounts") { _, _ ->
                try {
                    activity.startActivity(Intent(Settings.ACTION_SYNC_SETTINGS))
                } catch (_: Exception) {
                    android.widget.Toast.makeText(activity, "Open Settings and check Accounts.", android.widget.Toast.LENGTH_LONG).show()
                }
            }
            .show()
    }
}
