package cash.fliq.app

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import androidx.annotation.RequiresApi
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.math.BigInteger
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec

/**
 * This phone's own P-256 key for dollar sends, made in the Android Keystore so it never leaves the phone, like the
 * iPhone's Secure Enclave key. The passkey approves it once; after that each send asks for the fingerprint or screen
 * lock inside the signing itself, and Turnkey checks its stamp as it checks the passkey's.
 *
 * Android 11 and up only: before that the Keystore can't tie a key to either a fingerprint or the screen lock for
 * each use, so older phones keep signing with the passkey.
 */
class DeviceSendKey(private val activity: FragmentActivity) : MethodChannel.MethodCallHandler {
    private companion object {
        const val ALIAS = "cash.fliq.device-send-key"
        const val AUTHENTICATORS = BiometricManager.Authenticators.BIOMETRIC_STRONG or
            BiometricManager.Authenticators.DEVICE_CREDENTIAL
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(isAvailable())
            "publicKey" -> try {
                result.success(
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && isAvailable()) publicKeyHex() else null,
                )
            } catch (error: Exception) {
                result.error("unavailable", error.javaClass.simpleName, null)
            }
            "sign" -> sign(call.argument<String>("body") ?: "", call.argument<String>("reason") ?: "", result)
            "forget" -> {
                forget()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun isAvailable(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            BiometricManager.from(activity).canAuthenticate(AUTHENTICATORS) == BiometricManager.BIOMETRIC_SUCCESS

    private fun keyStore(): KeyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun forget() {
        try {
            keyStore().deleteEntry(ALIAS)
        } catch (_: Exception) {
        }
    }

    /** The saved key's public half, or a new key's. Compressed, in hex, as Turnkey stores API keys. */
    @RequiresApi(Build.VERSION_CODES.R)
    private fun publicKeyHex(): String {
        val store = keyStore()
        val certificate = store.getCertificate(ALIAS) ?: run {
            create()
            store.getCertificate(ALIAS)
        }
        return compressed(certificate.publicKey as ECPublicKey)
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun create() {
        try {
            generate(strongBox = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
        } catch (_: StrongBoxUnavailableException) {
            generate(strongBox = false)
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun generate(strongBox: Boolean) {
        val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)
            .apply {
                // Zero seconds: every signature needs its own fingerprint or screen lock.
                setUserAuthenticationParameters(
                    0,
                    KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL,
                )
                if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) setIsStrongBoxBacked(true)
            }
            .build()
        KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore").apply {
            initialize(spec)
            generateKeyPair()
        }
    }

    /** Asks for the fingerprint or screen lock, then signs the exact body. Returns the DER signature in hex. */
    private fun sign(body: String, reason: String, result: MethodChannel.Result) {
        if (!isAvailable()) return result.error("missing", "No fingerprint or screen lock", null)
        val signature: Signature
        try {
            val key = keyStore().getKey(ALIAS, null) as? PrivateKey
                ?: return result.error("missing", "No key on this phone", null)
            signature = Signature.getInstance("SHA256withECDSA").apply { initSign(key) }
        } catch (_: KeyPermanentlyInvalidatedException) {
            // A new fingerprint was added: the key is gone for good, and the passkey signs instead.
            forget()
            return result.error("missing", "The key was invalidated", null)
        } catch (error: Exception) {
            return result.error("failed", error.javaClass.simpleName, null)
        }

        val prompt = BiometricPrompt(
            activity,
            ContextCompat.getMainExecutor(activity),
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(outcome: BiometricPrompt.AuthenticationResult) {
                    try {
                        val signer = outcome.cryptoObject?.signature ?: signature
                        signer.update(body.toByteArray(Charsets.UTF_8))
                        result.success(signer.sign().toHex())
                    } catch (error: Exception) {
                        result.error("failed", error.javaClass.simpleName, null)
                    }
                }

                override fun onAuthenticationError(code: Int, message: CharSequence) {
                    result.error("cancelled", message.toString(), code)
                }
            },
        )
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(reason)
            .setAllowedAuthenticators(AUTHENTICATORS)
            .build()
        prompt.authenticate(info, BiometricPrompt.CryptoObject(signature))
    }

    private fun compressed(key: ECPublicKey): String {
        val x = key.w.affineX.toFixedBytes(32)
        val prefix: Byte = if (key.w.affineY.testBit(0)) 0x03 else 0x02
        return (byteArrayOf(prefix) + x).toHex()
    }

    private fun BigInteger.toFixedBytes(size: Int): ByteArray {
        val raw = toByteArray()
        return when {
            raw.size == size -> raw
            raw.size > size -> raw.copyOfRange(raw.size - size, raw.size)
            else -> ByteArray(size - raw.size) + raw
        }
    }

    private fun ByteArray.toHex(): String = joinToString("") { "%02x".format(it) }
}
