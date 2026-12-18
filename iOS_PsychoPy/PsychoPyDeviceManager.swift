import Combine
import CoreBluetooth
import Foundation
import MuseKit

enum PsychoPyDeviceKind: String {
    case muse
    case mendi
    case mendiSereniBrain

    var displayName: String {
        switch self {
        case .muse: "Muse-Athena"
        case .mendi: "Mendi"
        case .mendiSereniBrain: "Mendi-SereniBrain"
        }
    }
}

struct PsychoPyAvailableDevice: Identifiable {
    let id: String
    let kind: PsychoPyDeviceKind
    let name: String
    let rssi: Int
    let museDevice: MuseDevice?
    let mendiPeripheral: CBPeripheral?
    let eegPeripheral: CBPeripheral?
}

struct AlternateChannelQuality: Identifiable {
    let id: String
    let modality: String
    let value: Double
    let unit: String
    let level: MuseSignalQualityLevel
}

struct AlternateSignalQualityReport {
    let kind: PsychoPyDeviceKind
    let channels: [AlternateChannelQuality]
    let ambientRatio: Double?
    let eegStandardDeviation: Double?
    let eegLevel: MuseSignalQualityLevel?
    let passed: Bool
    let allExcellent: Bool

    fileprivate static func evaluate(
        kind: PsychoPyDeviceKind,
        nirsSamples: [MendiSample],
        eegSamples: [SereniEEGSample]
    ) -> AlternateSignalQualityReport? {
        guard nirsSamples.count > 2 else { return nil }

        let sampleRate = MendiSample.estimatedRate(nirsSamples)
        let siteSamples: [(String, Int, Int)] = [
            ("Left", 0, 1),
            ("Right", 2, 3),
            ("Short separation", 4, 5),
        ]
        let channels = siteSamples.map { name, firstIndex, secondIndex -> AlternateChannelQuality in
            let firstWavelength = nirsSamples.map { Double($0.corrected[firstIndex]) }
            let secondWavelength = nirsSamples.map { Double($0.corrected[secondIndex]) }
            let snr = max(
                cardiacSNR(firstWavelength, sampleRate: sampleRate),
                cardiacSNR(secondWavelength, sampleRate: sampleRate)
            )
            let level: MuseSignalQualityLevel = snr >= 25 ? .excellent : snr >= 15 ? .good : .poor
            return AlternateChannelQuality(
                id: "nirs-\(firstIndex)",
                modality: name,
                value: snr,
                unit: "dB",
                level: level
            )
        }

        let ambientRatio = ambientContaminationRatio(nirsSamples)
        let eegStats = eegSamples.isEmpty ? nil : statistics(eegSamples.map(\.value))
        let eegLevel: MuseSignalQualityLevel? = eegStats.map { stats in
            if stats.standardDeviation < 10 || stats.peakToPeak < 32 { return .poor }
            if eegSamples.contains(where: { $0.value.isNaN || !$0.value.isFinite }) { return .poor }
            if hasEEGArtifact(eegSamples) { return .poor }
            return stats.standardDeviation < 500 ? .excellent : stats.standardDeviation < 2_000 ? .good : .poor
        }

        let ambientPassed = ambientRatio.map { $0 < 0.04 } ?? false
        let nirsPassed = channels.allSatisfy { $0.level.isAcceptable }
        let allExcellent = nirsPassed
            && channels.allSatisfy { $0.level == .excellent }
            && (ambientRatio.map { $0 < 0.04 } ?? false)
            && (eegLevel == nil || eegLevel == .excellent)
        return AlternateSignalQualityReport(
            kind: kind,
            channels: channels,
            ambientRatio: ambientRatio,
            eegStandardDeviation: eegStats?.standardDeviation,
            eegLevel: eegLevel,
            passed: ambientPassed && nirsPassed,
            allExcellent: allExcellent
        )
    }

    private static func cardiacSNR(_ values: [Double], sampleRate: Double) -> Double {
        guard values.count > 32, sampleRate.isFinite, sampleRate > 0 else { return 0 }
        let nyquist = sampleRate / 2
        guard 2.5 < nyquist else { return 0 }

        func powers(in range: ClosedRange<Double>) -> [Double] {
            var result: [Double] = []
            var frequency = range.lowerBound
            while frequency <= min(range.upperBound, nyquist - 0.5) {
                if let amplitude = toneAmplitudeRatio(values, sampleRate: sampleRate, frequency: frequency) {
                    result.append(amplitude * amplitude)
                }
                frequency += 0.05
            }
            return result
        }

        let signalPowers = powers(in: 0.7...2.0)
        let noisePowers = powers(in: 2.5...6.0)
        guard let peakPower = signalPowers.max(),
              let noiseFloor = median(noisePowers),
              peakPower > 0,
              noiseFloor > 0
        else { return 0 }
        let snr = 10 * log10(peakPower / noiseFloor)
        return snr.isFinite ? snr : 0
    }

    private static func ambientContaminationRatio(_ samples: [MendiSample]) -> Double? {
        let sampleRate = MendiSample.estimatedRate(samples)
        guard sampleRate.isFinite, sampleRate > 0 else { return nil }

        let nyquist = sampleRate / 2
        let series = (0..<6).map { index in
            samples.map { Double($0.uncorrected[index]) }
        }
        let flickerFrequencies = [120.0, 100.0]
        var strongestRatio: Double?
        for flicker in flickerFrequencies {
            let alias = abs(flicker - (flicker / sampleRate).rounded() * sampleRate)
            guard alias > 0.5, alias < nyquist - 0.5 else { continue }

            let ratios = series.compactMap { values -> Double? in
                var peak: Double?
                var frequency = max(0.5, alias - 0.9)
                while frequency <= min(alias + 0.9, nyquist - 0.5) {
                    if let ratio = toneAmplitudeRatio(values, sampleRate: sampleRate, frequency: frequency) {
                        peak = max(peak ?? ratio, ratio)
                    }
                    frequency += 0.05
                }
                return peak
            }
            guard let ratio = median(ratios) else { continue }
            strongestRatio = max(strongestRatio ?? ratio, ratio)
        }
        return strongestRatio
    }

    private static func toneAmplitudeRatio(
        _ values: [Double],
        sampleRate: Double,
        frequency: Double
    ) -> Double? {
        guard values.count > 8 else { return nil }
        let mean = values.reduce(0, +) / Double(values.count)
        guard mean.isFinite, mean != 0 else { return nil }

        let omega = 2 * Double.pi * frequency / sampleRate
        let coefficient = 2 * cos(omega)
        var s1 = 0.0
        var s2 = 0.0
        for value in values {
            let s0 = (value - mean) + coefficient * s1 - s2
            s2 = s1
            s1 = s0
        }
        let power = s1 * s1 + s2 * s2 - coefficient * s1 * s2
        guard power > 0 else { return nil }
        let amplitude = 2 * sqrt(power) / Double(values.count)
        let ratio = amplitude / abs(mean)
        return ratio.isFinite ? ratio : nil
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2
        }
        return sorted[middle]
    }

    private static func statistics(_ values: [Double]) -> (standardDeviation: Double, peakToPeak: Double) {
        guard !values.isEmpty else { return (0, 0) }
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + pow($1 - mean, 2) } / Double(values.count)
        return (sqrt(variance), (values.max() ?? 0) - (values.min() ?? 0))
    }

    private static func hasEEGArtifact(_ samples: [SereniEEGSample]) -> Bool {
        let windowSize = max(1, Int(250.12))
        guard samples.count >= windowSize else { return false }
        for start in stride(from: 0, to: samples.count - windowSize + 1, by: windowSize) {
            let values = samples[start..<(start + windowSize)].map(\.value)
            let stats = statistics(values)
            if stats.standardDeviation >= 2_000 || stats.peakToPeak >= 10_000 { return true }
        }
        return false
    }
}

fileprivate struct MendiSample {
    let time: Double
    let uncorrected: [Float]
    let corrected: [Float]
    let ambient: [Float]

    static func estimatedRate(_ samples: [MendiSample]) -> Double {
        guard let first = samples.first, let last = samples.last, last.time > first.time else { return 31.16 }
        return Double(samples.count - 1) / (last.time - first.time)
    }
}

fileprivate struct SereniEEGSample {
    let time: Double
    let value: Double
    let counter: UInt16
}

private enum MendiPacketDecoder {
    private enum Value {
        case integer(UInt64)
        case float(Float)
        case double(Double)
        case message([Int: Value])
        case bytes(Data)
        case string(String)
    }

    enum DecodeError: LocalizedError {
        case malformedPacket

        var errorDescription: String? {
            "The Mendi device sent a malformed optical data packet."
        }
    }

    static func decode(_ data: Data, at time: Double) throws -> MendiSample {
        let fields = try decodeMessage(data, depth: 0)
        var values = [Double](repeating: 0, count: 16)
        for key in 1...16 {
            switch fields[key] {
            case .float(let value): values[key - 1] = Double(value)
            case .integer(let value): values[key - 1] = Double(Int64(bitPattern: value))
            default: break
            }
        }

        let uncorrected = [
            values[7], values[8], values[10], values[11], values[13], values[14]
        ].map(Float.init)
        let ambient = [values[9], values[12], values[15]].map(Float.init)
        let corrected = [
            max(uncorrected[0] - ambient[0], 1),
            max(uncorrected[1] - ambient[0], 1),
            max(uncorrected[2] - ambient[1], 1),
            max(uncorrected[3] - ambient[1], 1),
            max(uncorrected[4] - ambient[2], 1),
            max(uncorrected[5] - ambient[2], 1),
        ]
        return MendiSample(time: time, uncorrected: uncorrected, corrected: corrected, ambient: ambient)
    }

    private static func decodeMessage(_ data: Data, depth: Int) throws -> [Int: Value] {
        guard depth < 4 else { throw DecodeError.malformedPacket }
        let bytes = [UInt8](data)
        var cursor = 0
        var fields: [Int: Value] = [:]

        while cursor < bytes.count {
            guard let tag = readVarint(bytes, cursor: &cursor), tag > 0 else {
                throw DecodeError.malformedPacket
            }
            let field = Int(tag >> 3)
            switch tag & 7 {
            case 0:
                guard let value = readVarint(bytes, cursor: &cursor) else { throw DecodeError.malformedPacket }
                fields[field] = .integer(value)
            case 1:
                guard cursor + 8 <= bytes.count else { throw DecodeError.malformedPacket }
                var bits: UInt64 = 0
                for offset in 0..<8 { bits |= UInt64(bytes[cursor + offset]) << (offset * 8) }
                cursor += 8
                fields[field] = .double(Double(bitPattern: bits))
            case 2:
                guard let length = readVarint(bytes, cursor: &cursor),
                      length <= UInt64(bytes.count - cursor)
                else { throw DecodeError.malformedPacket }
                let end = cursor + Int(length)
                let slice = Data(bytes[cursor..<end])
                cursor = end
                if let nested = try? decodeMessage(slice, depth: depth + 1), !nested.isEmpty {
                    fields[field] = .message(nested)
                } else if let string = String(data: slice, encoding: .utf8) {
                    fields[field] = .string(string)
                } else {
                    fields[field] = .bytes(slice)
                }
            case 5:
                guard cursor + 4 <= bytes.count else { throw DecodeError.malformedPacket }
                var bits: UInt32 = 0
                for offset in 0..<4 { bits |= UInt32(bytes[cursor + offset]) << (offset * 8) }
                cursor += 4
                fields[field] = .float(Float(bitPattern: bits))
            default:
                throw DecodeError.malformedPacket
            }
        }
        return fields
    }

    private static func readVarint(_ bytes: [UInt8], cursor: inout Int) -> UInt64? {
        var value: UInt64 = 0
        var shift: UInt64 = 0
        while cursor < bytes.count, shift < 64 {
            let byte = bytes[cursor]
            cursor += 1
            value |= UInt64(byte & 0x7f) << shift
            if byte & 0x80 == 0 { return value }
            shift += 7
        }
        return nil
    }
}

@MainActor
final class PsychoPyDeviceManager: NSObject, ObservableObject {
    @Published private(set) var discoveredDevices: [PsychoPyAvailableDevice] = []
    @Published private(set) var alternateConnectionState: MuseConnectionState = .idle
    @Published private(set) var selectedKind: PsychoPyDeviceKind?
    @Published private(set) var alternateDeviceName: String?
    @Published private(set) var isAlternateRecording = false
    @Published private(set) var alternateBatteryPercent: Double?
    @Published private(set) var alternateSignalQualityReport: AlternateSignalQualityReport?
    @Published private(set) var alternateFNIRSSamples: [MuseFNIRSRealtimeSample] = []
    @Published private(set) var alternateEEGSamples: [MuseEEGBandPowerSample] = []
    @Published private(set) var alternateAccelSamples: [MuseAccelRealtimeSample] = []
    @Published private(set) var alternateEventSamples: [MuseEventRegressorSample] = []
    @Published private(set) var alternateGLMSamples: [MuseGLMSample] = []
    @Published private(set) var dataError: String?

    let museManager = MuseManager()

    var connectionState: MuseConnectionState {
        selectedKind == .muse ? museManager.connectionState : alternateConnectionState
    }
    var connectedDeviceName: String? {
        selectedKind == .muse ? museManager.connectedDeviceName : alternateDeviceName
    }
    var isDeviceReady: Bool {
        let passedSignalCheck = selectedKind == .muse ? museManager.isDeviceReady : alternateConnectionState == .ready
        return passedSignalCheck || (isPoorSignalOverrideAccepted && connectionState == .connected)
    }

    /// Number of completed signal checks that must fail before the user may continue anyway.
    static let failedSignalChecksBeforeOverride = 3

    /// Completed-but-failed signal checks for the current device connection.
    @Published private(set) var failedSignalCheckCount = 0
    /// Set when the user chooses to continue with data collection despite failing signal checks.
    @Published private(set) var isPoorSignalOverrideAccepted = false

    var canOverridePoorSignal: Bool {
        failedSignalCheckCount >= Self.failedSignalChecksBeforeOverride
    }

    func continueDespitePoorSignal() {
        guard canOverridePoorSignal, connectionState == .connected else { return }
        isPoorSignalOverrideAccepted = true
    }
    var isRecording: Bool {
        selectedKind == .muse ? museManager.isRecording : isAlternateRecording
    }
    var batteryPercent: Double? {
        selectedKind == .muse ? museManager.batteryPercent : alternateBatteryPercent
    }
    var lastSignalQualityReport: MuseSignalQualityReport? {
        selectedKind == .muse ? museManager.lastSignalQualityReport : nil
    }
    var fnirsRealtimeSamples: [MuseFNIRSRealtimeSample] {
        selectedKind == .muse ? museManager.fnirsRealtimeSamples : alternateFNIRSSamples
    }
    var eegBandPowerSamples: [MuseEEGBandPowerSample] {
        selectedKind == .muse ? museManager.eegBandPowerSamples : alternateEEGSamples
    }
    var accelRealtimeSamples: [MuseAccelRealtimeSample] {
        selectedKind == .muse ? museManager.accelRealtimeSamples : alternateAccelSamples
    }
    var eventRegressorSamples: [MuseEventRegressorSample] {
        selectedKind == .muse ? museManager.eventRegressorSamples : alternateEventSamples
    }
    var glmSamples: [MuseGLMSample] {
        selectedKind == .muse ? museManager.glmSamples : alternateGLMSamples
    }
    var activeTaskConfiguration: MuseTaskConfiguration {
        selectedKind == .muse ? museManager.activeTaskConfiguration : alternateTaskConfiguration
    }
    var isRealtimeProcessingEnabled: Bool {
        selectedKind == .muse ? museManager.isRealtimeProcessingEnabled : alternateTaskConfiguration.enableRealtimeProcessing
    }

    private var central: CBCentralManager!
    private var cancellables = Set<AnyCancellable>()
    private var mendiPeripherals: [UUID: (CBPeripheral, Int)] = [:]
    private var eegPeripherals: [UUID: (CBPeripheral, Int)] = [:]
    private var connectedPeripheralIDs = Set<UUID>()
    private var selectedMendiPeripheral: CBPeripheral?
    private var selectedEEGPeripheral: CBPeripheral?
    private var mendiDataCharacteristic: CBCharacteristic?
    private var mendiCommandCharacteristic: CBCharacteristic?
    private var eegDataCharacteristic: CBCharacteristic?
    private var eegCommandCharacteristic: CBCharacteristic?
    private var eegBatteryCharacteristic: CBCharacteristic?
    private var alternateState: MuseConnectionState = .idle {
        didSet { alternateConnectionState = alternateState }
    }
    private var scanActive = false
    private var signalCheckTimer: Timer?
    private var signalCheckCompletion: ((Bool) -> Void)?
    private var signalSecondsRemaining = 20
    private var isAlternateCheckingSignal = false
    private var signalMendiSamples: [MendiSample] = []
    private var signalEEGSamples: [SereniEEGSample] = []
    private var mendiBaseline: [Double]?
    private var recordingWriter: MuseRecordingWriter?
    private var alternateTaskConfiguration: MuseTaskConfiguration = .default
    private var alternateAcquisitionActive = false
    private var alternateTimeOffset: Double?
    private var glmTimer: Timer?
    private var eegCounterWrap: UInt64 = 0
    private var previousEEGCounter: UInt16?
    private var eegTimeAnchor: Double?
    private var eegFilter = MuseStreamingBandpass(fs: 250.12, lowCutoffHz: 0.1, highCutoffHz: 50)
    private var eegWindow: [Double] = []
    private let eegFFT = MuseFFTBandPowerAnalyzer(windowSize: 256, fs: 250.12)
    private var eegSampleCounter = 0
    private var nirsFilters: [MuseStreamingBiquad] = (0..<6).map { _ in
        .lowpass(fs: 31.16, cutoffHz: 2.0)
    }
    private var nirsDecimationCounter = 0
    private let realtimeProcessor = MuseRealtimeProcessor()
    private let glmProcessor = MuseKalmanGLMProcessor()

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
        museManager.objectWillChange
            .sink { [weak self] _ in
                self?.refreshDiscoveredDevices()
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
        realtimeProcessor.onEventRegressorSample = { [weak self] sample in
            guard let self else { return }
            self.alternateEventSamples.append(sample)
            self.trim(&self.alternateEventSamples)
        }
        glmProcessor.onSample = { [weak self] sample in
            guard let self else { return }
            self.alternateGLMSamples.append(sample)
            self.trim(&self.alternateGLMSamples)
        }
    }

    func startScanning() {
        disconnect()
        scanActive = true
        mendiPeripherals = [:]
        eegPeripherals = [:]
        museManager.startScanning()
        refreshDiscoveredDevices()
        guard central.state == .poweredOn else {
            alternateState = .failed("Bluetooth is not available. Make sure Bluetooth is turned on.")
            return
        }
        alternateState = .scanning
        central.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])
    }

    func stopScanning() {
        scanActive = false
        central.stopScan()
        museManager.stopScanning()
    }

    func connect(to device: PsychoPyAvailableDevice) {
        stopScanning()
        selectedKind = device.kind
        alternateSignalQualityReport = nil
        failedSignalCheckCount = 0
        isPoorSignalOverrideAccepted = false
        dataError = nil
        if device.kind == .muse, let museDevice = device.museDevice {
            alternateState = .idle
            museManager.connect(to: museDevice)
            return
        }

        museManager.disconnect()
        alternateState = .connecting
        selectedMendiPeripheral = device.mendiPeripheral
        selectedEEGPeripheral = device.eegPeripheral
        guard let mendi = selectedMendiPeripheral else {
            alternateState = .failed("The selected device is missing its Mendi optical sensor.")
            return
        }
        mendi.delegate = self
        central.connect(mendi, options: nil)
        if let eeg = selectedEEGPeripheral {
            eeg.delegate = self
            central.connect(eeg, options: nil)
        }
    }

    func disconnect() {
        stopScanning()
        museManager.disconnect()
        signalCheckTimer?.invalidate()
        signalCheckTimer = nil
        let cancelledSignalCheck = isAlternateCheckingSignal
        let cancelledSignalCheckCompletion = signalCheckCompletion
        signalCheckCompletion = nil
        if isAlternateRecording {
            stopAlternateRecording()
        } else if cancelledSignalCheck {
            stopAlternateStreams()
        }
        isAlternateCheckingSignal = false
        if let selectedMendiPeripheral { central.cancelPeripheralConnection(selectedMendiPeripheral) }
        if let selectedEEGPeripheral { central.cancelPeripheralConnection(selectedEEGPeripheral) }
        selectedMendiPeripheral = nil
        selectedEEGPeripheral = nil
        mendiDataCharacteristic = nil
        mendiCommandCharacteristic = nil
        eegDataCharacteristic = nil
        eegCommandCharacteristic = nil
        eegBatteryCharacteristic = nil
        connectedPeripheralIDs = []
        selectedKind = nil
        alternateDeviceName = nil
        alternateSignalQualityReport = nil
        alternateBatteryPercent = nil
        dataError = nil
        signalMendiSamples = []
        signalEEGSamples = []
        mendiBaseline = nil
        failedSignalCheckCount = 0
        isPoorSignalOverrideAccepted = false
        alternateState = .idle
        if cancelledSignalCheck { cancelledSignalCheckCompletion?(false) }
    }

    func runSignalCheck(duration: TimeInterval = 20, completion: @escaping (Bool) -> Void) {
        isPoorSignalOverrideAccepted = false
        let completion: (Bool) -> Void = { [weak self] passed in
            if let self {
                if passed {
                    self.failedSignalCheckCount = 0
                } else if self.selectedKind != nil, self.connectionState == .connected {
                    // Only count checks that ran to completion, not cancellations/disconnects.
                    self.failedSignalCheckCount += 1
                }
            }
            completion(passed)
        }
        guard selectedKind != .muse else {
            museManager.runSignalCheck(duration: duration, completion: completion)
            return
        }
        guard selectedMendiPeripheral != nil else {
            completion(false)
            return
        }
        signalMendiSamples = []
        signalEEGSamples = []
        isAlternateCheckingSignal = true
        alternateSignalQualityReport = nil
        dataError = nil
        signalCheckCompletion = completion
        signalSecondsRemaining = max(1, Int(duration))
        startAlternateStreams()
        alternateState = .checkingSignal(secondsRemaining: signalSecondsRemaining)
        signalCheckTimer?.invalidate()
        signalCheckTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.signalSecondsRemaining -= 1
                guard self.signalSecondsRemaining > 0 else {
                    self.signalCheckTimer?.invalidate()
                    self.signalCheckTimer = nil
                    self.finishSignalCheck()
                    return
                }
                self.alternateState = .checkingSignal(secondsRemaining: self.signalSecondsRemaining)
            }
        }
    }

    private func finishSignalCheck() {
        stopAlternateStreams()
        isAlternateCheckingSignal = false
        let report = AlternateSignalQualityReport.evaluate(
            kind: selectedKind ?? .mendi,
            nirsSamples: signalMendiSamples,
            eegSamples: signalEEGSamples
        )
        alternateSignalQualityReport = report
        if let first = signalMendiSamples.first, let last = signalMendiSamples.last {
            let count = min(first.corrected.count, last.corrected.count)
            var baseline = [Double](repeating: 0, count: count)
            for sample in signalMendiSamples {
                for index in 0..<count {
                    baseline[index] += Double(sample.corrected[index])
                }
            }
            mendiBaseline = baseline.map { $0 / Double(signalMendiSamples.count) }
        }
        alternateState = report?.passed == true ? .ready : .connected
        let completion = signalCheckCompletion
        signalCheckCompletion = nil
        completion?(report?.passed == true)
    }

    @discardableResult
    func startRecording(taskName: String, configuration: MuseTaskConfiguration = .default) -> URL? {
        guard selectedKind != .muse else {
            return museManager.startRecording(taskName: taskName, configuration: configuration)
        }
        guard isDeviceReady else { return nil }
        do {
            let writer = try MuseRecordingWriter(
                baseDirectory: MuseManager.recordingsDirectory(),
                sessionName: "\(selectedKind?.displayName ?? "Mendi")_\(taskName)"
            )
            writer.enabledSensorTypes = configuration.record.enabledSensorTypes
            recordingWriter = writer
            alternateTaskConfiguration = configuration
            isAlternateRecording = true
            alternateAcquisitionActive = false
            alternateTimeOffset = nil
            alternateFNIRSSamples = []
            alternateEEGSamples = []
            alternateAccelSamples = []
            alternateEventSamples = []
            alternateGLMSamples = []
            eegWindow = []
            eegSampleCounter = 0
            nirsDecimationCounter = 0
            eegCounterWrap = 0
            previousEEGCounter = nil
            eegTimeAnchor = nil
            nirsFilters = (0..<6).map { _ in .lowpass(fs: 31.16, cutoffHz: 2.0) }
            eegFilter = MuseStreamingBandpass(fs: 250.12, lowCutoffHz: 0.1, highCutoffHz: 50)
            realtimeProcessor.reset(
                calibration: nil,
                expectedEvents: configuration.expectedEvents,
                recordFlags: configuration.record
            )
            glmProcessor.reset(expectedEvents: configuration.expectedEvents, Q: configuration.glmQ)
            startAlternateStreams()
            if !configuration.expectedEvents.isEmpty {
                glmTimer?.invalidate()
                glmTimer = Timer.scheduledTimer(withTimeInterval: 1 / MuseRealtimeProcessor.outputRateHz, repeats: true) {
                    [weak self] _ in
                    Task { @MainActor [weak self] in
                        guard let self, let start = self.recordingStartTime else { return }
                        let elapsed = Date().timeIntervalSince(start)
                        self.realtimeProcessor.tickEventRegressor(at: elapsed)
                        self.glmProcessor.tick(
                            at: elapsed,
                            eventValues: self.alternateEventSamples.last?.values ?? [:]
                        )
                    }
                }
            }
            recordingStartTime = Date()
            return writer.sessionDirectoryURL
        } catch {
            dataError = "Could not create the recording folder: \(error.localizedDescription)"
            return nil
        }
    }

    private var recordingStartTime: Date?

    func stopRecording() {
        if selectedKind == .muse {
            museManager.stopRecording()
        } else {
            stopAlternateRecording()
        }
    }

    private func stopAlternateRecording() {
        guard isAlternateRecording else { return }
        stopAlternateStreams()
        glmTimer?.invalidate()
        glmTimer = nil
        recordingStartTime = nil
        alternateAcquisitionActive = false
        alternateTimeOffset = nil
        recordingWriter?.close()
        recordingWriter = nil
        isAlternateRecording = false
    }

    func recordEvent(label: String, type: MuseEventMarkType = .plain) {
        guard selectedKind != .muse else {
            museManager.recordEvent(label: label, type: type)
            return
        }
        guard isAlternateRecording else { return }
        recordingWriter?.recordEvent(label: label, type: type.logDescription)
        switch type {
        case .startAcquisition:
            alternateAcquisitionActive = true
            alternateTimeOffset = nil
        case .stopAcquisition:
            stopAlternateRecording()
        case .start:
            realtimeProcessor.markEventStart(label)
        case .end:
            realtimeProcessor.markEventEnd(label)
        case .duration(let seconds):
            let elapsed = Date().timeIntervalSince(recordingStartTime ?? Date())
            realtimeProcessor.markEventDuration(label, durationSeconds: seconds, at: elapsed)
        case .plain:
            break
        }
    }

    private func refreshDiscoveredDevices() {
        var devices = museManager.discoveredDevices.map {
            PsychoPyAvailableDevice(
                id: "muse-\($0.id.uuidString)",
                kind: .muse,
                name: $0.name,
                rssi: $0.rssi,
                museDevice: $0,
                mendiPeripheral: nil,
                eegPeripheral: nil
            )
        }
        for (id, item) in mendiPeripherals {
            devices.append(PsychoPyAvailableDevice(
                id: "mendi-\(id.uuidString)",
                kind: .mendi,
                name: item.0.name ?? "Mendi",
                rssi: item.1,
                museDevice: nil,
                mendiPeripheral: item.0,
                eegPeripheral: nil
            ))
            for (eegID, eeg) in eegPeripherals {
                devices.append(PsychoPyAvailableDevice(
                    id: "mendi-sereni-\(id.uuidString)-\(eegID.uuidString)",
                    kind: .mendiSereniBrain,
                    name: "Mendi-SereniBrain",
                    rssi: min(item.1, eeg.1),
                    museDevice: nil,
                    mendiPeripheral: item.0,
                    eegPeripheral: eeg.0
                ))
            }
        }
        discoveredDevices = devices.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func startAlternateStreams() {
        guard let command = mendiCommandCharacteristic, let mendi = selectedMendiPeripheral else { return }
        if let data = mendiDataCharacteristic { mendi.setNotifyValue(true, for: data) }
        mendi.writeValue(Data([0x10, 0x1e, 0x1d, 0, 1, 0, 0]), for: command, type: .withResponse)
        if let eeg = selectedEEGPeripheral {
            if let data = eegDataCharacteristic { eeg.setNotifyValue(true, for: data) }
            if let battery = eegBatteryCharacteristic { eeg.setNotifyValue(true, for: battery) }
            if let command = eegCommandCharacteristic {
                eeg.writeValue(Data([0x43, 0x54, 0x52, 0x4c, 0, 3, 0, 3]), for: command, type: .withResponse)
            }
        }
    }

    private func stopAlternateStreams() {
        if let mendi = selectedMendiPeripheral {
            if let command = mendiCommandCharacteristic {
                mendi.writeValue(Data([0x10, 0x1e, 0x1d, 0, 0, 0, 0]), for: command, type: .withResponse)
            }
            if let data = mendiDataCharacteristic { mendi.setNotifyValue(false, for: data) }
        }
        if let eeg = selectedEEGPeripheral {
            if let command = eegCommandCharacteristic {
                eeg.writeValue(Data([0x43, 0x54, 0x52, 0x4c, 0, 3, 0, 3]), for: command, type: .withResponse)
            }
            if let data = eegDataCharacteristic { eeg.setNotifyValue(false, for: data) }
        }
    }

    private func requiredCharacteristicsFound() -> Bool {
        guard selectedMendiPeripheral != nil,
              mendiDataCharacteristic != nil,
              mendiCommandCharacteristic != nil
        else { return false }
        if selectedKind == .mendiSereniBrain {
            return selectedEEGPeripheral != nil
                && eegDataCharacteristic != nil
                && eegCommandCharacteristic != nil
        }
        return true
    }

    private func handleMendi(_ value: Data) {
        do {
            let sample = try MendiPacketDecoder.decode(value, at: Date().timeIntervalSince1970)
            if isAlternateCheckingSignal { signalMendiSamples.append(sample) }
            if isAlternateRecording, alternateAcquisitionActive,
               alternateTaskConfiguration.record.nirs {
                let adjusted = adjustedTime(sample.time)
                let batch = mendiBatch(sample, time: adjusted)
                recordingWriter?.write(batches: [batch])
                if alternateTaskConfiguration.enableRealtimeProcessing {
                    processMendiRealtime(sample, time: adjusted)
                }
            }
        } catch {
            dataError = error.localizedDescription
        }
    }

    private func handleEEG(_ value: Data) {
        let bytes = [UInt8](value)
        guard bytes.count >= 92 else {
            dataError = "The SereniBrain EEG device sent a short packet (\(bytes.count) bytes; expected at least 92)."
            return
        }
        let receivedAt = Date().timeIntervalSince1970
        var decoded: [SereniEEGSample] = []
        for index in 0..<10 {
            let start = 12 + index * 7
            var raw = Int32(bytes[start])
                | (Int32(bytes[start + 1]) << 8)
                | (Int32(bytes[start + 2]) << 16)
            if raw >= 0x800000 { raw -= 0x1000000 }
            let counter = UInt16(bytes[start + 5]) | (UInt16(bytes[start + 6]) << 8)
            if let previousEEGCounter, counter < previousEEGCounter,
               previousEEGCounter - counter > 32_768 {
                eegCounterWrap += 65_536
            }
            previousEEGCounter = counter
            let absoluteCounter = eegCounterWrap + UInt64(counter)
            let anchor = eegTimeAnchor ?? (receivedAt - Double(9 - index) / 250.12)
            if eegTimeAnchor == nil { eegTimeAnchor = anchor - Double(absoluteCounter) / 250.12 }
            let time = (eegTimeAnchor ?? 0) + Double(absoluteCounter) / 250.12
            decoded.append(SereniEEGSample(time: time, value: Double(raw), counter: counter))
        }
        if isAlternateCheckingSignal { signalEEGSamples.append(contentsOf: decoded) }
        guard isAlternateRecording, alternateAcquisitionActive else { return }
        if alternateTaskConfiguration.record.eeg {
            let batch = MuseDecodedBatch(
                sensorType: .eeg,
                channelLabels: ["SERENIBRAIN_EEG_RAW", "SAMPLE_COUNTER"],
                samples: decoded.map {
                    MuseTimestampedSample(
                        time: adjustedTime($0.time),
                        values: [Float($0.value), Float($0.counter)]
                    )
                }
            )
            recordingWriter?.write(batches: [batch])
        }
        if alternateTaskConfiguration.enableRealtimeProcessing && alternateTaskConfiguration.record.eeg {
            processEEGRealtime(decoded)
        }
        if alternateTaskConfiguration.record.accel {
            let axes = (0..<6).map { (Double(bytes[84 + $0]) - 128) / 128 }
            let accelBatch = MuseDecodedBatch(
                sensorType: .accGyro,
                channelLabels: ["ACC_X", "ACC_Y", "ACC_Z", "GYRO_X", "GYRO_Y", "GYRO_Z"],
                samples: [MuseTimestampedSample(time: adjustedTime(receivedAt), values: axes.map(Float.init))]
            )
            recordingWriter?.write(batches: [accelBatch])
            if alternateTaskConfiguration.enableRealtimeProcessing {
                let filtered = (0..<3).map { MuseStreamingBiquad.lowpass(fs: 25, cutoffHz: 2).process(axes[$0]) }
                alternateAccelSamples.append(MuseAccelRealtimeSample(
                    time: adjustedTime(receivedAt), x: filtered[0], y: filtered[1], z: filtered[2]
                ))
                trim(&alternateAccelSamples)
            }
        }
    }

    private func mendiBatch(_ sample: MendiSample, time: Double) -> MuseDecodedBatch {
        let raw = sample.corrected
        let baseline = mendiBaseline ?? raw.map(Double.init)
        let od = zip(raw.indices, raw).map { index, value -> Double in
            guard index < baseline.count, baseline[index] > 0, value > 0 else { return 0 }
            return -log(Double(value) / baseline[index])
        }
        let hemo = Self.mendiHemoglobin(od)
        let labels = [
            "MENDI_LEFT_805", "MENDI_LEFT_660", "MENDI_RIGHT_805", "MENDI_RIGHT_660",
            "MENDI_SHORT_805", "MENDI_SHORT_660", "MENDI_LEFT_HBO", "MENDI_LEFT_HBR",
            "MENDI_RIGHT_HBO", "MENDI_RIGHT_HBR", "MENDI_SHORT_HBO", "MENDI_SHORT_HBR",
            "MENDI_LEFT_AMBIENT", "MENDI_RIGHT_AMBIENT", "MENDI_SHORT_AMBIENT",
        ]
        let values = raw.map { $0 } + hemo.map(Float.init) + sample.ambient
        return MuseDecodedBatch(
            sensorType: .optics,
            channelLabels: labels,
            samples: [MuseTimestampedSample(time: time, values: values)]
        )
    }

    private static func mendiHemoglobin(_ od: [Double]) -> [Double] {
        guard od.count >= 6 else { return [Double](repeating: 0, count: 6) }
        let leftHbo = -7.6605 * od[1] + 33.6893 * od[0]
        let leftHbr = 8.7706 * od[1] - 3.3370 * od[0]
        let rightHbo = -7.6605 * od[3] + 33.6893 * od[2]
        let rightHbr = 8.7706 * od[3] - 3.3370 * od[2]
        let shortHbo = -21.4495 * od[5] + 94.3300 * od[4]
        let shortHbr = 24.5578 * od[5] - 9.3437 * od[4]
        return [leftHbo, leftHbr, rightHbo, rightHbr, shortHbo, shortHbr]
    }

    private func processMendiRealtime(_ sample: MendiSample, time: Double) {
        guard let baseline = mendiBaseline, baseline.count >= 6 else { return }
        var filteredOD = [Double](repeating: 0, count: 6)
        for index in 0..<6 where sample.corrected[index] > 0 && baseline[index] > 0 {
            filteredOD[index] = nirsFilters[index].process(
                -log(Double(sample.corrected[index]) / baseline[index])
            )
        }
        nirsDecimationCounter += 1
        guard nirsDecimationCounter >= 8 else { return }
        nirsDecimationCounter = 0
        let h = Self.mendiHemoglobin(filteredOD)
        let hbo = [MuseFNIRSChannel.leftLong: h[0], .rightLong: h[2], .leftShort: h[4], .rightShort: h[4]]
        let hbr = [MuseFNIRSChannel.leftLong: h[1], .rightLong: h[3], .leftShort: h[5], .rightShort: h[5]]
        let output = MuseFNIRSRealtimeSample(time: time, hbo2: hbo, hbr: hbr)
        alternateFNIRSSamples.append(output)
        trim(&alternateFNIRSSamples)
        glmProcessor.ingestFNIRS(output)
    }

    private func processEEGRealtime(_ samples: [SereniEEGSample]) {
        let bands = MuseEEGBand.allCases
        for sample in samples {
            eegWindow.append(eegFilter.process(sample.value))
            if eegWindow.count > 256 { eegWindow.removeFirst(eegWindow.count - 256) }
            eegSampleCounter += 1
            guard eegWindow.count == 256, eegSampleCounter >= 62 else { continue }
            eegSampleCounter = 0
            let powers = eegFFT.bandPowers(
                signal: eegWindow,
                bands: bands.map(\.range)
            )
            let result = MuseEEGBandPowerSample(
                time: sample.time,
                power: [.af7: Dictionary(uniqueKeysWithValues: zip(bands, powers))]
            )
            alternateEEGSamples.append(result)
            trim(&alternateEEGSamples)
            glmProcessor.ingestEEG(result)
        }
    }

    private func adjustedTime(_ time: Double) -> Double {
        if alternateTimeOffset == nil { alternateTimeOffset = time }
        return time - (alternateTimeOffset ?? time)
    }

    private func trim<T: MuseRealtimeTimestamped>(_ samples: inout [T]) {
        guard let newest = samples.last?.time else { return }
        samples.removeAll { $0.time < newest - 300 }
    }

    private func handleDeviceConnected(_ peripheral: CBPeripheral) {
        connectedPeripheralIDs.insert(peripheral.identifier)
        peripheral.discoverServices(nil)
    }
}

extension PsychoPyDeviceManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else {
            if scanActive { alternateState = .failed("Bluetooth is not available.") }
            return
        }
        if scanActive {
            central.scanForPeripherals(withServices: nil, options: [
                CBCentralManagerScanOptionAllowDuplicatesKey: false
            ])
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? ""
        if name == "Mendi" {
            mendiPeripherals[peripheral.identifier] = (peripheral, RSSI.intValue)
        } else if name.contains("TH21A") {
            eegPeripherals[peripheral.identifier] = (peripheral, RSSI.intValue)
        } else {
            return
        }
        refreshDiscoveredDevices()
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        handleDeviceConnected(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        alternateState = .failed(error?.localizedDescription ?? "Failed to connect to the selected device.")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard connectedPeripheralIDs.contains(peripheral.identifier) else { return }
        connectedPeripheralIDs.remove(peripheral.identifier)
        stopRecording()
        alternateState = .failed(error?.localizedDescription ?? "The device disconnected.")
        alternateDeviceName = nil
    }
}

extension PsychoPyDeviceManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else {
            alternateState = .failed(error?.localizedDescription ?? "Could not inspect device services.")
            return
        }
        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil else {
            alternateState = .failed(error?.localizedDescription ?? "Could not inspect device characteristics.")
            return
        }
        for characteristic in service.characteristics ?? [] {
            switch characteristic.uuid {
            case CBUUID(string: "FC3EABB1-C6C4-49E6-922A-6E551C455AF5"):
                mendiDataCharacteristic = characteristic
                peripheral.setNotifyValue(true, for: characteristic)
            case CBUUID(string: "FC3EABB2-C6C4-49E6-922A-6E551C455AF5"):
                mendiCommandCharacteristic = characteristic
            case CBUUID(string: "8653000b-43e6-47b7-9cb0-5fc21d4ae340"):
                eegDataCharacteristic = characteristic
                peripheral.setNotifyValue(true, for: characteristic)
            case CBUUID(string: "8653000c-43e6-47b7-9cb0-5fc21d4ae340"):
                eegCommandCharacteristic = characteristic
            case CBUUID(string: "2A19"):
                eegBatteryCharacteristic = characteristic
                peripheral.readValue(for: characteristic)
                peripheral.setNotifyValue(true, for: characteristic)
            default:
                break
            }
        }
        guard requiredCharacteristicsFound() else { return }
        alternateDeviceName = selectedKind?.displayName
        alternateState = .connected
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let value = characteristic.value else {
            if let error { dataError = error.localizedDescription }
            return
        }
        if characteristic.uuid == CBUUID(string: "FC3EABB1-C6C4-49E6-922A-6E551C455AF5") {
            handleMendi(value)
        } else if characteristic.uuid == CBUUID(string: "8653000b-43e6-47b7-9cb0-5fc21d4ae340") {
            handleEEG(value)
        } else if characteristic.uuid == CBUUID(string: "2A19"), let battery = value.first {
            alternateBatteryPercent = min(Double(battery), 100)
        }
    }
}
