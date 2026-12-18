//
//  LiveNeuroFeedbackView.swift
//  iOS_PsychoPy
//
//  Right-hand panel shown alongside a running PsychoJS task when the active task's JSON
//  sidecar sets `enable_neuro_feedback` to true (see `MuseTaskConfiguration`/`PsychoPyTaskView`).
//  Plots the last N seconds of the real-time fNIRS (HbO2/HbR), EEG band-power, accelerometer,
//  and event-design-matrix streams produced by `MuseManager`'s `MuseRealtimeProcessor` pipeline
//  (see `MuseRealtimeProcessing.swift` in MuseKit). Controlled by a single shared "window (s)"
//  field below the plots.
//
//  This view only reads pre-computed `MuseManager.fnirsRealtimeSamples`/`eegBandPowerSamples`/
//  `accelRealtimeSamples`/`eventRegressorSamples` -- no filtering/analysis happens here, only
//  windowing + plotting.
//

import SwiftUI
import Charts
import MuseKit

struct LiveNeuroFeedbackView: View {
    @EnvironmentObject private var deviceManager: PsychoPyDeviceManager
    @State private var windowSecondsText: String = "30"

    /// EEG bands shown in the power chart. Averaged across all 4 electrodes to keep the chart
    /// readable (4 series instead of 4 electrodes x 7 bands = 28); the full per-electrode/
    /// per-band data remains available in `MuseManager.eegBandPowerSamples` for later use.
    private static let displayedEEGBands: [MuseEEGBand] = [.delta, .theta, .alpha, .betaTotal]

    private var windowSeconds: Double {
        min(max(Double(windowSecondsText) ?? 30, 5), 300)
    }

    var body: some View {
        VStack(spacing: 12) {
            header

            if deviceManager.activeTaskConfiguration.enableRealtimeProcessing {
                ScrollView {
                    VStack(spacing: 20) {
                        fnirsChartSection
                        eegPowerChartSection
                        accelChartSection
                        eventRegressorChartSection
                        glmTstatChartSection
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 4)
                }

                windowControl
            } else {
                Spacer()
                Text("Real-time processing disabled\n(enable_realtime_processing = false in this task's JSON sidecar)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
            }
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.08))
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 4) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 26))
                .foregroundStyle(.tint)
            Text("Live Feedback")
                .font(.headline)
                .foregroundStyle(.white)
            HStack(spacing: 12) {
                if deviceManager.isRecording {
                    Label("\(deviceManager.connectedDeviceName ?? "Device") Streaming", systemImage: "waveform.path.ecg")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                }
                if let batteryPercent = deviceManager.batteryPercent {
                    Label("\(Int(batteryPercent.rounded()))%", systemImage: "battery.100")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
    }

    // MARK: fNIRS chart

    private struct FNIRSPoint: Identifiable {
        let id = UUID()
        let time: Double
        let series: String
        let value: Double
    }

    private var fnirsPoints: [FNIRSPoint] {
        let samples = windowed(deviceManager.fnirsRealtimeSamples)
        guard let t0 = samples.first?.time else { return [] }
        var points: [FNIRSPoint] = []
        for sample in samples {
            for channel in MuseFNIRSChannel.allCases {
                if let hbo2 = sample.hbo2[channel] {
                    points.append(FNIRSPoint(time: sample.time - t0, series: "\(channel.displayName) HbO2", value: hbo2))
                }
                if let hbr = sample.hbr[channel] {
                    points.append(FNIRSPoint(time: sample.time - t0, series: "\(channel.displayName) HbR", value: hbr))
                }
            }
        }
        return points
    }

    private var fnirsChartSection: some View {
        chartSection(title: "fNIRS (HbO2 / HbR)") {
            Chart(fnirsPoints) { point in
                LineMark(
                    x: .value("Time (s)", point.time),
                    y: .value("Δ Hb (a.u.)", point.value)
                )
                .foregroundStyle(by: .value("Channel", point.series))
                .interpolationMethod(.monotone)
            }
            .chartLegend(.hidden)
        }
    }

    // MARK: EEG power chart

    private struct EEGPoint: Identifiable {
        let id = UUID()
        let time: Double
        let band: String
        let value: Double
    }

    private var eegPoints: [EEGPoint] {
        let samples = windowed(deviceManager.eegBandPowerSamples)
        guard let t0 = samples.first?.time else { return [] }
        var points: [EEGPoint] = []
        for sample in samples {
            for band in Self.displayedEEGBands {
                let values = sample.power.values.compactMap { $0[band] }
                guard !values.isEmpty else { continue }
                let average = values.reduce(0, +) / Double(values.count)
                points.append(EEGPoint(time: sample.time - t0, band: band.displayName, value: average))
            }
        }
        return points
    }

    private var eegPowerChartSection: some View {
        chartSection(title: "EEG Band Power (avg. across electrodes)") {
            Chart(eegPoints) { point in
                LineMark(
                    x: .value("Time (s)", point.time),
                    y: .value("Power", point.value)
                )
                .foregroundStyle(by: .value("Band", point.band))
                .interpolationMethod(.monotone)
            }
            .chartLegend(.hidden)
        }
    }

    // MARK: Accelerometer chart

    private struct AccelPoint: Identifiable {
        let id = UUID()
        let time: Double
        let axis: String
        let value: Double
    }

    private var accelPoints: [AccelPoint] {
        let samples = windowed(deviceManager.accelRealtimeSamples)
        guard let t0 = samples.first?.time else { return [] }
        var points: [AccelPoint] = []
        for sample in samples {
            points.append(AccelPoint(time: sample.time - t0, axis: "X", value: sample.x))
            points.append(AccelPoint(time: sample.time - t0, axis: "Y", value: sample.y))
            points.append(AccelPoint(time: sample.time - t0, axis: "Z", value: sample.z))
        }
        return points
    }

    private var accelChartSection: some View {
        chartSection(title: "Accelerometer") {
            Chart(accelPoints) { point in
                LineMark(
                    x: .value("Time (s)", point.time),
                    y: .value("g", point.value)
                )
                .foregroundStyle(by: .value("Axis", point.axis))
                .interpolationMethod(.monotone)
            }
            .chartLegend(.hidden)
        }
    }

    // MARK: Event design-matrix chart

    private struct EventRegressorPoint: Identifiable {
        let id = UUID()
        let time: Double
        let eventName: String
        let value: Double
    }

    private var eventRegressorPoints: [EventRegressorPoint] {
        let samples = windowed(deviceManager.eventRegressorSamples)
        guard let t0 = samples.first?.time else { return [] }
        var points: [EventRegressorPoint] = []
        for sample in samples {
            for (name, value) in sample.values {
                points.append(EventRegressorPoint(time: sample.time - t0, eventName: name, value: value))
            }
        }
        return points
    }

    @ViewBuilder
    private var eventRegressorChartSection: some View {
        if deviceManager.activeTaskConfiguration.expectedEvents.isEmpty {
            EmptyView()
        } else {
            chartSection(title: "Event Design Matrix") {
                Chart(eventRegressorPoints) { point in
                    LineMark(
                        x: .value("Time (s)", point.time),
                        y: .value("On/Off", point.value)
                    )
                    .foregroundStyle(by: .value("Event", point.eventName))
                    .interpolationMethod(.stepEnd)
                }
                .chartYScale(domain: -0.1...1.1)
                .chartLegend(.hidden)
            }
        }
    }

    // MARK: GLM Tstat bar chart

    private struct GLMTstatBar: Identifiable {
        let id = UUID()
        let label: String
        let value: Double
    }

    /// One bar per channel x condition, using the most recent `MuseGLMSample` only (a live
    /// snapshot of the current recursive GLM estimate, not a time series like the other charts).
    /// Plots `activity` (`tstat * design-matrix value`) rather than `beta`/`tstat` directly, so
    /// the bars decay to zero between task blocks -- `beta`/`tstat` are running parameter
    /// estimates of the brain's *response*, not a real-time estimate of activity itself, and
    /// stay non-zero even when the task condition (and its HRF-convolved design-matrix column)
    /// is off.
    private var glmTstatBars: [GLMTstatBar] {
        guard let latest = deviceManager.glmSamples.last else { return [] }
        let activity = latest.activity
        var bars: [GLMTstatBar] = []
        for channel in MuseGLMChannel.allCases {
            guard let conditions = activity[channel] else { continue }
            for name in deviceManager.activeTaskConfiguration.expectedEvents {
                guard let value = conditions[name] else { continue }
                let label = deviceManager.activeTaskConfiguration.expectedEvents.count > 1
                    ? "\(channel.displayName):\(name)"
                    : channel.displayName
                bars.append(GLMTstatBar(label: label, value: value))
            }
        }
        return bars
    }

    @ViewBuilder
    private var glmTstatChartSection: some View {
        if deviceManager.activeTaskConfiguration.expectedEvents.isEmpty {
            EmptyView()
        } else {
            chartSection(title: "Brain Activity (T-stat \u{d7} design matrix)") {
                Chart(glmTstatBars) { bar in
                    BarMark(
                        x: .value("Activity", bar.value),
                        y: .value("Channel", bar.label)
                    )
                    .foregroundStyle(bar.value >= 0 ? .green : .red)
                }
                .chartXScale(domain: -6...6)
            }
        }
    }

    // MARK: Shared helpers


    @ViewBuilder
    private func chartSection<Content: View>(title: String, @ViewBuilder chart: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.white.opacity(0.85))
            chart()
                .frame(height: 130)
        }
    }

    /// Returns only the samples within the trailing `windowSeconds` of the buffer (relative to
    /// its own newest sample's timestamp), for whichever real-time array is passed in.
    private func windowed<T: MuseRealtimeTimestamped>(_ samples: [T]) -> [T] {
        guard let newest = samples.last?.time else { return [] }
        let cutoff = newest - windowSeconds
        return samples.filter { $0.time >= cutoff }
    }

    private var windowControl: some View {
        HStack {
            Text("Window (s):")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
            TextField("30", text: $windowSecondsText)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
                .frame(width: 60)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.bottom, 4)
    }
}

#Preview {
    LiveNeuroFeedbackView()
        .environmentObject(PsychoPyDeviceManager())
}
