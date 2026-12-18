package diatar.eu

import android.media.MediaRouter
import android.view.Display

/** Identifies the presentation display exposed by Android's active Wi-Fi Display route. */
internal object MiracastPresentationDisplay {
    fun fromRoute(defaultRoute: MediaRouter.RouteInfo, route: MediaRouter.RouteInfo): Display? {
        if (!matchesWirelessVideoRoute(
                isDefault = route === defaultRoute,
                isInSystemCategory = route.category === defaultRoute.category,
                isEnabled = route.isEnabled,
                supportedTypes = route.supportedTypes,
                playbackType = route.playbackType,
            )
        ) return null

        return route.presentationDisplay?.takeIf(::isUsable)
    }

    fun fromDefaultRoute(
        defaultRoute: MediaRouter.RouteInfo,
        route: MediaRouter.RouteInfo,
        registeredDisplays: Array<out Display>,
    ): Display? {
        val display = route.presentationDisplay ?: return null
        if (!matchesDefaultVideoRoute(
                isDefault = route === defaultRoute,
                isEnabled = route.isEnabled,
                supportedTypes = route.supportedTypes,
                isRegisteredPresentation = registeredDisplays.any { it.displayId == display.displayId },
            )
        ) return null
        return display.takeIf(::isUsable)
    }

    private fun isUsable(display: Display): Boolean =
        canShowPresentation(display.isValid, display.displayId, display.state, display.flags) &&
            display.mode.physicalWidth > 0 &&
            display.mode.physicalHeight > 0

    internal fun matchesDefaultVideoRoute(
        isDefault: Boolean,
        isEnabled: Boolean,
        supportedTypes: Int,
        isRegisteredPresentation: Boolean,
    ): Boolean =
        isDefault && isEnabled && supportedTypes and MediaRouter.ROUTE_TYPE_LIVE_VIDEO != 0 &&
            isRegisteredPresentation

    internal fun matchesWirelessVideoRoute(
        isDefault: Boolean,
        isInSystemCategory: Boolean,
        isEnabled: Boolean,
        supportedTypes: Int,
        playbackType: Int,
    ): Boolean =
        !isDefault && isInSystemCategory && isEnabled &&
            supportedTypes and MediaRouter.ROUTE_TYPE_LIVE_VIDEO != 0 &&
            playbackType == MediaRouter.RouteInfo.PLAYBACK_TYPE_REMOTE

    internal fun canShowPresentation(
        isValid: Boolean,
        displayId: Int,
        state: Int,
        flags: Int,
    ): Boolean =
        isValid && displayId != Display.DEFAULT_DISPLAY && state == Display.STATE_ON &&
            flags and Display.FLAG_PRESENTATION != 0 && flags and Display.FLAG_PRIVATE == 0
}
