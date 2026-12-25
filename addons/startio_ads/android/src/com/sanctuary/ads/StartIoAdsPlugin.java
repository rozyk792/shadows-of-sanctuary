package com.sanctuary.ads;

import android.app.Activity;
import android.content.Context;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;

import com.startapp.sdk.ads.banner.Banner;
import com.startapp.sdk.adsbase.Ad;
import com.startapp.sdk.adsbase.StartAppAd;
import com.startapp.sdk.adsbase.StartAppSDK;
import com.startapp.sdk.adsbase.adlisteners.AdEventListener;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * Godot Android plugin (v2) wrapping the Start.io (StartApp) In-App SDK.
 *
 * Ads are only initialized after GDScript calls {@link #initialize(boolean)}
 * with the user's GDPR choice, so nothing personalized happens by default.
 * Splash ads and return ads are disabled (manifest meta-data + init params);
 * the only formats used are a bottom banner (main menu) and an interstitial
 * requested explicitly from GDScript after the player dies / a mission ends.
 */
public class StartIoAdsPlugin extends GodotPlugin {

    private static final String TAG = "StartIoAds";
    private static final String APP_ID = "211684892";

    private boolean sdkInitialized = false;
    private boolean bannerWanted = false;
    private FrameLayout bannerContainer = null;
    private Banner bannerView = null;
    private StartAppAd interstitial = null;
    private boolean interstitialReady = false;
    private boolean interstitialLoading = false;

    public StartIoAdsPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "StartIoAds";
    }

    /**
     * Initialize the Start.io SDK. Must be called from GDScript once the
     * GDPR consent choice is known.
     *
     * @param personalizedAds true only if the user explicitly agreed to
     *                        personalized ads; false = non-personalized ads.
     */
    @UsedByGodot
    public void initialize(final boolean personalizedAds) {
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                Activity activity = getActivity();
                if (activity == null) {
                    Log.w(TAG, "initialize: no activity yet");
                    return;
                }
                Context context = activity.getApplicationContext();
                // GDPR consent ("pas" = personalized ads) must be set before init.
                StartAppSDK.setUserConsent(context, "pas",
                        System.currentTimeMillis(), personalizedAds);
                if (sdkInitialized) {
                    return;
                }
                sdkInitialized = true;
                StartAppSDK.initParams(context, APP_ID)
                        .setReturnAdsEnabled(false)
                        .setCallback(new Runnable() {
                            @Override
                            public void run() {
                                Log.i(TAG, "Start.io SDK ready");
                                loadInterstitial();
                                if (bannerWanted) {
                                    showBannerInternal();
                                }
                            }
                        })
                        .init();
            }
        });
    }

    /** Show the bottom banner (main menu). Safe to call before init. */
    @UsedByGodot
    public void showBanner() {
        bannerWanted = true;
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (sdkInitialized) {
                    showBannerInternal();
                }
            }
        });
    }

    /** Hide the banner (gameplay). The view stays attached for reuse. */
    @UsedByGodot
    public void hideBanner() {
        bannerWanted = false;
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (bannerContainer != null) {
                    bannerContainer.setVisibility(View.GONE);
                }
            }
        });
    }

    /**
     * Show a preloaded interstitial if one is ready. Returns true if an ad
     * was shown. GDScript decides when this is appropriate (death / mission
     * end, with its own frequency cap) — never during combat.
     */
    @UsedByGodot
    public boolean showInterstitial() {
        if (!sdkInitialized || !interstitialReady || interstitial == null) {
            loadInterstitial();
            return false;
        }
        final StartAppAd ad = interstitial;
        interstitial = null;
        interstitialReady = false;
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                boolean shown = ad.showAd();
                Log.i(TAG, "showInterstitial shown=" + shown);
                loadInterstitial();
            }
        });
        return true;
    }

    @UsedByGodot
    public boolean isInterstitialReady() {
        return interstitialReady;
    }

    private void loadInterstitial() {
        if (!sdkInitialized || interstitialLoading || interstitialReady) {
            return;
        }
        final Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        interstitialLoading = true;
        runOnUiThread(new Runnable() {
            @Override
            public void run() {
                StartAppAd ad = new StartAppAd(activity);
                interstitial = ad;
                ad.loadAd(new AdEventListener() {
                    @Override
                    public void onReceiveAd(Ad receivedAd) {
                        interstitialLoading = false;
                        interstitialReady = true;
                        Log.i(TAG, "Interstitial loaded");
                    }

                    @Override
                    public void onFailedToReceiveAd(Ad failedAd) {
                        interstitialLoading = false;
                        interstitialReady = false;
                        interstitial = null;
                        Log.w(TAG, "Interstitial failed to load");
                    }
                });
            }
        });
    }

    private void showBannerInternal() {
        Activity activity = getActivity();
        if (activity == null) {
            return;
        }
        if (bannerContainer == null) {
            bannerView = new Banner(activity);
            bannerContainer = new FrameLayout(activity);
            FrameLayout.LayoutParams bannerParams = new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
            bannerContainer.addView(bannerView, bannerParams);

            ViewGroup content = activity.findViewById(android.R.id.content);
            FrameLayout.LayoutParams containerParams = new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
            content.addView(bannerContainer, containerParams);
        }
        bannerContainer.setVisibility(View.VISIBLE);
        bannerContainer.bringToFront();
    }

    @Override
    public void onMainPause() {
        if (interstitial != null) {
            interstitial.onPause();
        }
    }

    @Override
    public void onMainResume() {
        if (interstitial != null) {
            interstitial.onResume();
        }
    }

    @Override
    public void onMainDestroy() {
        bannerContainer = null;
        bannerView = null;
        interstitial = null;
        interstitialReady = false;
    }
}
