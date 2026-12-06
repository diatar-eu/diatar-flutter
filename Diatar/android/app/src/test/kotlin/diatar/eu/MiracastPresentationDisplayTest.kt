package diatar.eu

import android.media.MediaRouter
import android.view.Display
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MiracastPresentationDisplayTest {
    private val liveAudio = MediaRouter.ROUTE_TYPE_LIVE_AUDIO
    private val liveVideo = MediaRouter.ROUTE_TYPE_LIVE_VIDEO
    private val remoteDisplay = 1 shl 2
    private val wifiDisplay = liveAudio or liveVideo or remoteDisplay

    @Test
    fun acceptsSystemWifiDisplaySignature() {
        assertTrue(matches())
    }

    @Test
    fun acceptsSystemRemoteVideoWithDifferentRouteFlags() {
        assertTrue(matches(types = liveVideo))
        assertTrue(matches(types = liveAudio or liveVideo))
        assertTrue(matches(types = wifiDisplay or (1 shl 4)))
    }

    @Test
    fun defaultRouteDoesNotQualifyForAutomaticWirelessProjection() {
        assertFalse(matches(isDefault = true))
    }

    @Test
    fun offersRegisteredPresentationOnSamsungDefaultVideoRoute() {
        assertTrue(MiracastPresentationDisplay.matchesDefaultVideoRoute(
            isDefault = true,
            isEnabled = true,
            supportedTypes = liveAudio or liveVideo,
            isRegisteredPresentation = true,
        ))
        assertTrue(isPresentation(id = 10, flags = 268435594))
    }

    @Test
    fun excludesUnregisteredAndAudioOnlyDefaultRoutesFromManualSelection() {
        assertFalse(MiracastPresentationDisplay.matchesDefaultVideoRoute(true, true, liveVideo, false))
        assertFalse(MiracastPresentationDisplay.matchesDefaultVideoRoute(true, true, liveAudio, true))
        assertFalse(MiracastPresentationDisplay.matchesDefaultVideoRoute(true, false, liveVideo, true))
        assertFalse(MiracastPresentationDisplay.matchesDefaultVideoRoute(false, true, liveVideo, true))
    }

    @Test
    fun excludesAudioAndGenericCastRoutes() {
        assertFalse(matches(types = liveAudio))
        assertFalse(matches(types = remoteDisplay))
        assertFalse(matches(isInSystemCategory = false, types = liveVideo or remoteDisplay))
    }

    @Test
    fun excludesAppProvidedUnavailableAndLocalRoutes() {
        assertFalse(matches(isInSystemCategory = false))
        assertFalse(matches(isEnabled = false))
        assertFalse(matches(playbackType = MediaRouter.RouteInfo.PLAYBACK_TYPE_LOCAL))
    }

    @Test
    fun acceptsActiveSeparatePresentation() {
        assertTrue(isPresentation())
    }

    @Test
    fun excludesPrimaryAndNonPresentationDisplays() {
        assertFalse(isPresentation(id = Display.DEFAULT_DISPLAY))
        assertFalse(isPresentation(flags = 0))
        assertFalse(isPresentation(flags = Display.FLAG_PRESENTATION or Display.FLAG_PRIVATE))
    }

    @Test
    fun excludesDisconnectedAndInactiveDisplays() {
        assertFalse(isPresentation(valid = false))
        assertFalse(isPresentation(state = Display.STATE_OFF))
    }

    private fun matches(
        isDefault: Boolean = false,
        isInSystemCategory: Boolean = true,
        isEnabled: Boolean = true,
        types: Int = wifiDisplay,
        playbackType: Int = MediaRouter.RouteInfo.PLAYBACK_TYPE_REMOTE,
    ) = MiracastPresentationDisplay.matchesWirelessVideoRoute(
        isDefault, isInSystemCategory, isEnabled, types, playbackType,
    )

    private fun isPresentation(
        valid: Boolean = true,
        id: Int = 1,
        state: Int = Display.STATE_ON,
        flags: Int = Display.FLAG_PRESENTATION,
    ) = MiracastPresentationDisplay.canShowPresentation(valid, id, state, flags)
}
