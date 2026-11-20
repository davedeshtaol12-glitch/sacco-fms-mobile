package org.saccofms.sacco_fms_mobile

import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec

/**
 * Hosts the Flutter UI and the device-key channel.
 *
 * The device key is an EC P-256 key generated INSIDE the Android Keystore (StrongBox when the phone has
 * one, otherwise the trusted execution environment). It is created non-exportable and with only the SIGN
 * purpose: this code never has the private key bytes and cannot read them; it can only ask the Keystore to
 * sign. Signing and key generation are the platform's own APIs (KeyPairGenerator, Signature "SHA256withECDSA"),
 * not code of ours. The public key is returned as X.509 SubjectPublicKeyInfo (what the SACCO's API expects)
 * and signatures as ASN.1 DER (which the API accepts).
 *
 * The protection level is read back from the key (KeyInfo): STRONGBOX, TEE or SOFTWARE. SOFTWARE means the
 * Keystore holds the key in software (some emulators, very old devices); it is reported honestly, and the
 * SACCO's rule refuses money movement for it.
 */
class MainActivity : FlutterFragmentActivity() {
    private val provider = "AndroidKeyStore"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Banking screens must not appear in screenshots, screen recordings or the recent-apps
        // thumbnail. Debuggable (development) builds stay capturable so testers can document them.
        val debuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (!debuggable) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.saccofms.sacco_fms_mobile/device_key").setMethodCallHandler { call, result ->
            try {
                handle(call, result)
            } catch (e: Exception) {
                result.error("KEY_ERROR", e.javaClass.simpleName, null)
            }
        }
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance(provider).apply { load(null) }

    private fun levelOf(key: PrivateKey): String {
        val info = KeyFactory.getInstance(key.algorithm, provider).getKeySpec(key, KeyInfo::class.java)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            when (info.securityLevel) {
                KeyProperties.SECURITY_LEVEL_STRONGBOX -> "STRONGBOX"
                KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT -> "TEE"
                else -> "SOFTWARE"
            }
        } else {
            @Suppress("DEPRECATION")
            if (info.isInsideSecureHardware) "TEE" else "SOFTWARE"
        }
    }

    private fun describe(alias: String): Map<String, String>? {
        val ks = keyStore()
        val key = ks.getKey(alias, null) as? PrivateKey ?: return null
        val pub = ks.getCertificate(alias).publicKey
        return mapOf("publicKey" to android.util.Base64.encodeToString(pub.encoded, android.util.Base64.NO_WRAP), "level" to levelOf(key))
    }

    private fun generate(alias: String, preferStrongBox: Boolean, challenge: ByteArray? = null): Map<String, String>? {
        fun build(strongBox: Boolean) {
            val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
                .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
                .setDigests(KeyProperties.DIGEST_SHA256)
                .setUserAuthenticationRequired(false) // possession of the device key is one factor; the member's credential is the other
                // Key attestation: the SACCO's server issues the challenge; the platform signs it into the certificate chain of this exact key.
                .apply { if (challenge != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) setAttestationChallenge(challenge) }
                .apply { if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) setIsStrongBoxBacked(true) }
                .build()
            KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, provider).apply { initialize(spec) }.generateKeyPair()
        }
        try {
            build(preferStrongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
        } catch (e: StrongBoxUnavailableException) {
            build(false) // no StrongBox on this phone: the trusted execution environment is next best
        }
        return describe(alias)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val alias = call.argument<String>("alias")
        when (call.method) {
            "status" -> {
                // Probe with a throwaway key so the answer is what a new key would really get.
                val probe = "org.saccofms.probe"
                val d = try { generate(probe, true) } finally { runCatching { keyStore().deleteEntry(probe) } }
                result.success(mapOf("available" to true, "level" to (d?.get("level") ?: "SOFTWARE")))
            }
            "publicKey" -> result.success(describe(alias!!))
            "generate" -> {
                val challenge = call.argument<ByteArray>("challenge")
                // "replace" is used only for a key that was never registered with the SACCO (the app checks); an attested key must be generated with the challenge, so it cannot be an older key.
                if (call.argument<Boolean>("replace") == true) runCatching { keyStore().deleteEntry(alias!!) }
                result.success(describe(alias!!) ?: generate(alias, call.argument<Boolean>("preferStrongBox") ?: true, challenge))
            }
            "attestation" -> {
                // The certificate chain Android issued for this key (leaf first), base64 DER. The server verifies it; the app cannot and does not interpret it.
                val chain = keyStore().getCertificateChain(alias!!)
                result.success(chain?.map { android.util.Base64.encodeToString(it.encoded, android.util.Base64.NO_WRAP) })
            }
            "sign" -> {
                val key = keyStore().getKey(alias!!, null) as? PrivateKey
                if (key == null) {
                    result.error("NO_KEY", "no key", null)
                } else {
                    val sig = Signature.getInstance("SHA256withECDSA").apply { initSign(key); update(call.argument<ByteArray>("data")!!) }.sign()
                    result.success(sig)
                }
            }
            "delete" -> {
                runCatching { keyStore().deleteEntry(alias!!) }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
