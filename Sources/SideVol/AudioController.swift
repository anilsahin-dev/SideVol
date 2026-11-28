import Foundation
import CoreAudio
import AudioToolbox
import Combine

@MainActor
final class AudioController: ObservableObject {
    @Published private(set) var volume: Float = 0.5
    @Published private(set) var isMuted: Bool = false
    @Published private(set) var outputDeviceName: String = "System Output"

    private var currentDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var defaultDeviceListenerBlock: AudioObjectPropertyListenerBlock?
    private var volumeListenerBlock: AudioObjectPropertyListenerBlock?
    private var muteListenerBlock: AudioObjectPropertyListenerBlock?

    init() {
        refreshOutputDevice()
        installDefaultOutputDeviceListener()
    }

    func refreshOutputDevice() {
        removeDeviceListeners()
        currentDeviceID = getDefaultOutputDeviceID()
        outputDeviceName = getDeviceName(deviceID: currentDeviceID)
        volume = readVolume(deviceID: currentDeviceID)
        isMuted = readMute(deviceID: currentDeviceID)
        installDeviceListeners(for: currentDeviceID)
    }

    func setVolume(_ newVolume: Float, showHUD: Bool = false) {
        let clamped = max(0.0, min(1.0, newVolume))
        guard currentDeviceID != kAudioObjectUnknown else { return }

        if clamped > 0 && isMuted {
            writeMute(false, deviceID: currentDeviceID)
            isMuted = false
        }

        writeVolume(clamped, deviceID: currentDeviceID)
        volume = clamped

        if showHUD {
            VolumeHUDController.shared.show(volume: volume, isMuted: isMuted)
        }
    }

    func adjustVolume(by delta: Float, showHUD: Bool = true) {
        let current = readVolume(deviceID: currentDeviceID)
        let target = max(0.0, min(1.0, current + delta))

        if delta > 0 && readMute(deviceID: currentDeviceID) {
            writeMute(false, deviceID: currentDeviceID)
            isMuted = false
        }

        writeVolume(target, deviceID: currentDeviceID)
        volume = target

        if target <= 0.001 {
            isMuted = readMute(deviceID: currentDeviceID)
        }

        if showHUD {
            VolumeHUDController.shared.show(volume: volume, isMuted: isMuted)
        }
    }

    func toggleMute(showHUD: Bool = true) {
        guard currentDeviceID != kAudioObjectUnknown else { return }
        let newMute = !readMute(deviceID: currentDeviceID)
        writeMute(newMute, deviceID: currentDeviceID)
        isMuted = newMute

        if showHUD {
            VolumeHUDController.shared.show(volume: volume, isMuted: isMuted)
        }
    }

    var menuBarSymbolName: String {
        if isMuted || volume <= 0.001 {
            return "speaker.slash.fill"
        } else if volume < 0.34 {
            return "speaker.wave.1.fill"
        } else if volume < 0.67 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }

    // MARK: - CoreAudio Helpers

    private func getDefaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = kAudioObjectUnknown
        var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &propertySize,
            &deviceID
        )
        return status == noErr ? deviceID : kAudioObjectUnknown
    }

    private func getDeviceName(deviceID: AudioDeviceID) -> String {
        guard deviceID != kAudioObjectUnknown else { return "No Output Device" }
        var name: CFString = "System Output" as CFString
        var propertySize = UInt32(MemoryLayout<CFString>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceNameCFString,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = withUnsafeMutablePointer(to: &name) { ptr in
            AudioObjectGetPropertyData(deviceID, &address, 0, nil, &propertySize, ptr)
        }
        return status == noErr ? (name as String) : "System Output"
    }

    private func readVolume(deviceID: AudioDeviceID) -> Float {
        guard deviceID != kAudioObjectUnknown else { return 0 }

        var vol: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            let status = AudioObjectGetPropertyData(deviceID, &virtualAddress, 0, nil, &size, &vol)
            if status == noErr {
                return max(0, min(1, vol))
            }
        }

        // Fallback to channel 1 scalar volume
        var channelAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: 1
        )
        if AudioObjectHasProperty(deviceID, &channelAddress) {
            let status = AudioObjectGetPropertyData(deviceID, &channelAddress, 0, nil, &size, &vol)
            if status == noErr {
                return max(0, min(1, vol))
            }
        }

        return volume
    }

    private func writeVolume(_ newVolume: Float, deviceID: AudioDeviceID) {
        guard deviceID != kAudioObjectUnknown else { return }

        var vol: Float32 = max(0, min(1, newVolume))
        let size = UInt32(MemoryLayout<Float32>.size)

        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            var isSettable: DarwinBoolean = false
            AudioObjectIsPropertySettable(deviceID, &virtualAddress, &isSettable)
            if isSettable.boolValue {
                AudioObjectSetPropertyData(deviceID, &virtualAddress, 0, nil, size, &vol)
                return
            }
        }

        // Fallback: set channels 1 and 2
        for channel: UInt32 in [1, 2] {
            var channelAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: channel
            )
            if AudioObjectHasProperty(deviceID, &channelAddress) {
                var isSettable: DarwinBoolean = false
                AudioObjectIsPropertySettable(deviceID, &channelAddress, &isSettable)
                if isSettable.boolValue {
                    AudioObjectSetPropertyData(deviceID, &channelAddress, 0, nil, size, &vol)
                }
            }
        }
    }

    private func readMute(deviceID: AudioDeviceID) -> Bool {
        guard deviceID != kAudioObjectUnknown else { return false }

        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if AudioObjectHasProperty(deviceID, &address) {
            let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted)
            if status == noErr {
                return muted != 0
            }
        }
        return false
    }

    private func writeMute(_ mute: Bool, deviceID: AudioDeviceID) {
        guard deviceID != kAudioObjectUnknown else { return }

        var muted: UInt32 = mute ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        if AudioObjectHasProperty(deviceID, &address) {
            var isSettable: DarwinBoolean = false
            AudioObjectIsPropertySettable(deviceID, &address, &isSettable)
            if isSettable.boolValue {
                AudioObjectSetPropertyData(deviceID, &address, 0, nil, size, &muted)
            }
        }
    }

    // MARK: - Listeners

    private func installDefaultOutputDeviceListener() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshOutputDevice()
            }
        }
        defaultDeviceListenerBlock = block

        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            DispatchQueue.main,
            block
        )
    }

    private func installDeviceListeners(for deviceID: AudioDeviceID) {
        guard deviceID != kAudioObjectUnknown else { return }

        var volAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let volBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.volume = self.readVolume(deviceID: self.currentDeviceID)
            }
        }
        volumeListenerBlock = volBlock
        if AudioObjectHasProperty(deviceID, &volAddress) {
            AudioObjectAddPropertyListenerBlock(deviceID, &volAddress, DispatchQueue.main, volBlock)
        }

        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let mBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isMuted = self.readMute(deviceID: self.currentDeviceID)
            }
        }
        muteListenerBlock = mBlock
        if AudioObjectHasProperty(deviceID, &muteAddress) {
            AudioObjectAddPropertyListenerBlock(deviceID, &muteAddress, DispatchQueue.main, mBlock)
        }
    }

    private func removeDeviceListeners() {
        guard currentDeviceID != kAudioObjectUnknown else { return }

        if let volBlock = volumeListenerBlock {
            var volAddress = AudioObjectPropertyAddress(
                mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(currentDeviceID, &volAddress, DispatchQueue.main, volBlock)
            volumeListenerBlock = nil
        }

        if let mBlock = muteListenerBlock {
            var muteAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(currentDeviceID, &muteAddress, DispatchQueue.main, mBlock)
            muteListenerBlock = nil
        }
    }

    private func removeListeners() {
        removeDeviceListeners()
        if let defaultBlock = defaultDeviceListenerBlock {
            var address = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(
                AudioObjectID(kAudioObjectSystemObject),
                &address,
                DispatchQueue.main,
                defaultBlock
            )
            defaultDeviceListenerBlock = nil
        }
    }
}
