package com.aiapp.topprompt

import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class TopPromptNativeAdFactory(
    private val layoutInflater: LayoutInflater
) : GoogleMobileAdsPlugin.NativeAdFactory {

    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?
    ): NativeAdView {
        val adView = layoutInflater.inflate(R.layout.native_ad_card, null) as NativeAdView
        val isDark = (customOptions?.get("isDark") as? Boolean) ?: false
        adView.setBackgroundColor(Color.TRANSPARENT)

        val container = adView.findViewById<LinearLayout>(R.id.ad_card_container)
        val iconView = adView.findViewById<ImageView>(R.id.ad_app_icon)
        val badgeView = adView.findViewById<TextView>(R.id.ad_badge)
        val headlineView = adView.findViewById<TextView>(R.id.ad_headline)
        val bodyView = adView.findViewById<TextView>(R.id.ad_body)
        val ctaView = adView.findViewById<Button>(R.id.ad_call_to_action)

        val density = adView.resources.displayMetrics.density

        // Card surface matching AppColors.darkSurface / lightSurface
        container.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 16f * density
            setColor(Color.parseColor(if (isDark) "#1B1B1F" else "#FFFFFF"))
            setStroke((1f * density).toInt().coerceAtLeast(1), Color.parseColor(if (isDark) "#2E2E34" else "#E4E4E7"))
        }

        // Subtle "Ad" badge
        badgeView.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 5f * density
            setColor(Color.parseColor(if (isDark) "#2C2C32" else "#F1F5F9"))
        }
        badgeView.setTextColor(Color.parseColor(if (isDark) "#A1A1AA" else "#64748B"))

        // Text colors
        headlineView.setTextColor(Color.parseColor(if (isDark) "#F4F4F5" else "#18181B"))
        bodyView.setTextColor(Color.parseColor(if (isDark) "#A1A1AA" else "#71717A"))

        // Pill CTA button matching primary button
        ctaView.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 18f * density
            setColor(Color.parseColor(if (isDark) "#F4F4F5" else "#18181B"))
        }
        ctaView.setTextColor(Color.parseColor(if (isDark) "#111111" else "#FFFFFF"))

        // Bind NativeAd assets
        adView.headlineView = headlineView
        adView.bodyView = bodyView
        adView.iconView = iconView
        adView.callToActionView = ctaView

        headlineView.text = nativeAd.headline

        if (nativeAd.body != null) {
            bodyView.visibility = View.VISIBLE
            bodyView.text = nativeAd.body
        } else {
            bodyView.visibility = View.GONE
        }

        if (nativeAd.icon != null) {
            iconView.visibility = View.VISIBLE
            iconView.setImageDrawable(nativeAd.icon?.drawable)
            iconView.clipToOutline = true
        } else {
            iconView.visibility = View.GONE
        }

        if (nativeAd.callToAction != null) {
            ctaView.visibility = View.VISIBLE
            ctaView.text = nativeAd.callToAction
        } else {
            ctaView.visibility = View.GONE
        }

        adView.setNativeAd(nativeAd)
        return adView
    }
}
