//
//  MuseSignalQualityView.swift
//  iOS_PsychoPy
//
//  Visual feedback for the "Check Signals" flow: the "HeadAvatar" cartoon portrait with a
//  headband holding 8 sensor boxes (4 fNIRS optode pods + 4 EEG electrodes), arranged
//  left-to-right exactly as a front-facing view of the head (the subject's right-side sensors
//  appear on the viewer's left):
//  TP10, right fNIRS (long), AF8, right fNIRS (short), left fNIRS (short), AF7, left fNIRS
//  (long), TP9. Each box is colored green ("excellent"), yellow ("good"/acceptable), or red
//  ("poor") -- see `MuseSignalQualityLevel`. Below the face is a combined fNIRS/EEG quality
//  table, reposition instructions (including EEG-specific and upside-down-specific guidance),
//  and a retry action. A passing (good-or-better) check lets the user continue manually; only an
//  all-excellent result auto-advances to task selection after a short countdown the user can
//  skip.
//

import SwiftUI
import Combine
import MuseKit

/// One of the 8 sensor positions shown on the headband, in left-to-right screen order.
private enum SensorSlot: Identifiable {
    case eeg(MuseEEGElectrode)
    case fnirs(MuseFNIRSChannel)

    var id: String {
        switch self {
        case .eeg(let electrode): return "eeg-\(electrode.rawValue)"
        case .fnirs(let channel): return "fnirs-\(channel.rawValue)"
        }
    }

    /// Left-to-right order matching a front-facing view of the head (the subject's right side
    /// is on the viewer's left, as when looking at another person): the two temporal EEG
    /// electrodes sit isolated at the outer edges of the headband, with the remaining 6
    /// anterior sensors (fNIRS long/short + AF7/AF8) clustered together in the middle.
    static let orderedSlots: [SensorSlot] = [
        .eeg(.tp10),
        .fnirs(.rightLong),
        .eeg(.af8),
        .fnirs(.rightShort),
        .fnirs(.leftShort),
        .eeg(.af7),
        .fnirs(.leftLong),
        .eeg(.tp9),
    ]
}

/// Maps a `MuseSignalQualityLevel` to the app's green/yellow/red quality color scheme. `nil`
/// (not yet measured / mid-check) is neutral gray.
private func qualityColor(_ level: MuseSignalQualityLevel?) -> Color {
    switch level {
    case .excellent: return .green
    case .good: return .yellow
    case .poor: return .red
    case nil: return .gray.opacity(0.5)
    }
}

/// Cartoon head diagram (front view): the "HeadAvatar" portrait asset with a headband holding 8
/// color-coded sensor boxes (no text labels, matching the reference sketch), 4 fNIRS optode pods
/// and 4 EEG electrodes. The headband sits low across the forehead -- above the eyes/glasses,
/// below the hairline -- overlapping the portrait (as it would if actually worn), rather than
/// floating above it.
struct MuseFaceQualityView: View {
    let fnirs: MuseFNIRSQualityReport?
    let eeg: MuseEEGQualityReport?
    let isChecking: Bool

    private let headDiameter: CGFloat = 260
    private let boxSize = CGSize(width: 26, height: 40)

    /// The "HeadAvatar" portrait's forehead (bald skin above the glasses) spans roughly from the
    /// top of the image down to about 37% of its height; centering the headband around 30% down
    /// keeps it on the forehead, just above the glasses, matching where the Muse headband
    /// actually sits when worn. Expressed as an offset from the image's vertical center.
    private var headbandVerticalOffset: CGFloat { (0.30 - 0.5) * headDiameter }

    var body: some View {
        ZStack {
            // Face portrait.
            Image("HeadAvatar")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: headDiameter, height: headDiameter)

            // Headband, worn low across the forehead -- overlapping the portrait (not floating
            // above it) the way it would sit if actually worn.
            headband
                .offset(y: headbandVerticalOffset)
        }
        .frame(width: headDiameter + 40, height: headDiameter + 40)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    /// Gray band worn low across the forehead holding all 8 sensor boxes: the two temporal
    /// electrodes (TP9/TP10) isolated at the outer edges, the other 6 anterior sensors clustered
    /// in the middle -- matching the reference layout.
    private var headband: some View {
        let slots = SensorSlot.orderedSlots
        return ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(white: 0.55))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(white: 0.3), lineWidth: 1))
                .frame(width: headDiameter * 0.92, height: boxSize.height + 14)

            HStack(spacing: 0) {
                sensorBox(for: slots[0])
                Spacer().frame(width: 14)
                HStack(spacing: 5) {
                    ForEach(Array(slots[1..<7])) { slot in
                        sensorBox(for: slot)
                    }
                }
                Spacer().frame(width: 14)
                sensorBox(for: slots[7])
            }
        }
    }

    @ViewBuilder
    private func sensorBox(for slot: SensorSlot) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(color(for: slot))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.35), lineWidth: 1))
            .frame(width: boxSize.width, height: boxSize.height)
    }

    private func color(for slot: SensorSlot) -> Color {
        if isChecking { return qualityColor(nil) }
        switch slot {
        case .fnirs(let channel):
            return qualityColor(fnirs?.quality(for: channel)?.level)
        case .eeg(let electrode):
            guard let eeg, !eeg.isPlaceholder else { return qualityColor(nil) }
            return qualityColor(eeg.quality(for: electrode)?.level)
        }
    }

    private var accessibilitySummary: String {
        if isChecking { return "Signal quality check in progress." }
        var parts: [String] = MuseFNIRSChannel.allCases.map { channel -> String in
            let level = fnirs?.quality(for: channel)?.level
            return "\(channel.displayName): \(describe(level))"
        }
        if let eeg, !eeg.isPlaceholder {
            parts += [MuseEEGElectrode.af7, .af8, .tp9, .tp10].map { electrode -> String in
                "EEG \(electrode.displayName): \(describe(eeg.quality(for: electrode)?.level))"
            }
            if eeg.isLikelyUpsideDown {
                parts.append("Headset orientation: likely upside down")
            }
        } else {
            parts.append("EEG electrodes: not yet measured")
        }
        return parts.joined(separator: ", ")
    }

    private func describe(_ level: MuseSignalQualityLevel?) -> String {
        switch level {
        case .excellent: return "excellent"
        case .good: return "good"
        case .poor: return "poor"
        case nil: return "not yet measured"
        }
    }
}

/// Full "Check Signals" results panel: the head diagram, a combined fNIRS/EEG quality table,
/// reposition instructions when any channel fails (with distinct guidance for EEG-only and
/// upside-down cases), and a retry button. `.good`-or-better results let the user continue
/// manually right away; only an all-`.excellent` result auto-advances (via `onContinue`) after a
/// short countdown that the user can also skip with a button.
struct MuseSignalQualityResultView: View {
    let report: MuseSignalQualityReport
    let onCheckAgain: () -> Void
    let onContinue: () -> Void
    /// When set, a failed result also offers a "Continue Anyway" button (used after repeated failures).
    var onContinueAnyway: (() -> Void)? = nil

    /// How long to let the user review an all-excellent result before auto-advancing.
    private static let autoAdvanceSeconds = 15

    @State private var secondsRemaining = MuseSignalQualityResultView.autoAdvanceSeconds

    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var sciPoorThresholdText: String {
        String(format: "%.2f", MuseFNIRSQualityEstimator.sciPoorThreshold)
    }

    struct AlternateSignalQualityResultView: View {
        let report: AlternateSignalQualityReport
        let onCheckAgain: () -> Void
        let onContinue: () -> Void
        var onContinueAnyway: (() -> Void)? = nil

        var body: some View {
            VStack(spacing: 18) {
                Image(systemName: report.passed ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(report.passed ? .green : .orange)

                Text(report.passed ? "Signal quality is good enough to proceed." : "Adjust the device and check signals again.")
                    .font(.headline)
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    ForEach(report.channels) { channel in
                        HStack {
                            Text(channel.modality)
                            Spacer()
                            Text(String(format: "%.1f %@", channel.value, channel.unit))
                                .monospacedDigit()
                            Image(systemName: iconName(for: channel.level))
                                .foregroundStyle(color(for: channel.level))
                        }
                    }
                    if let ambientRatio = report.ambientRatio {
                        HStack {
                            Text("Ambient-light ratio")
                            Spacer()
                            Text(String(format: "%.3f (limit 0.040)", ambientRatio))
                                .monospacedDigit()
                        }
                    }
                    if let eegStandardDeviation = report.eegStandardDeviation,
                       let eegLevel = report.eegLevel {
                        HStack {
                            Text("EEG amplitude")
                            Spacer()
                            Text(String(format: "%.0f raw units", eegStandardDeviation))
                                .monospacedDigit()
                            Image(systemName: iconName(for: eegLevel))
                                .foregroundStyle(color(for: eegLevel))
                        }
                    }
                }
                .font(.subheadline)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if report.passed {
                    Text("fNIRS thresholds: poor below 15 dB, excellent at 25 dB. EEG contact is reported separately and does not block recording. EEG is excellent below 500 raw units and poor at 2,000; flatline and artifact checks are also applied.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    HStack {
                        Button("Check Again", action: onCheckAgain)
                            .buttonStyle(.bordered)
                        Button("Continue", action: onContinue)
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    Text("Reposition the sensors for better scalp contact and reduce room-light interference. fNIRS quality requires at least 15 dB cardiac SNR and ambient ratio below 0.040.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Check Signals Again", action: onCheckAgain)
                        .buttonStyle(.borderedProminent)
                    if let onContinueAnyway {
                        ContinueAnywayPrompt(action: onContinueAnyway)
                    }
                }
            }
            .padding()
        }

        private func iconName(for level: MuseSignalQualityLevel) -> String {
            switch level {
            case .excellent: "checkmark.circle.fill"
            case .good: "exclamationmark.triangle.fill"
            case .poor: "xmark.circle.fill"
            }
        }

        private func color(for level: MuseSignalQualityLevel) -> Color {
            switch level {
            case .excellent: .green
            case .good: .yellow
            case .poor: .red
            }
        }
    }

    private var eegPoorThresholdText: String {
        String(format: "%.0f", MuseEEGQualityEstimator.poorThresholdMicrovolts)
    }

    var body: some View {
        VStack(spacing: 20) {
            MuseFaceQualityView(fnirs: report.fnirs, eeg: report.eeg, isChecking: false)

            qualityTable

            if report.passed {
                passedContent
            } else {
                repositionInstructions
                Button(action: onCheckAgain) {
                    Text("Check Signals Again")
                        .font(.headline)
                        .frame(maxWidth: 320)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                if let onContinueAnyway {
                    ContinueAnywayPrompt(action: onContinueAnyway)
                }
            }
        }
        .onReceive(countdownTimer) { _ in
            guard report.allExcellent else { return }
            guard secondsRemaining > 0 else { return }
            secondsRemaining -= 1
            if secondsRemaining == 0 {
                onContinue()
            }
        }
    }

    @ViewBuilder
    private var passedContent: some View {
        if report.allExcellent {
            VStack(spacing: 12) {
                Label("Signal quality is excellent — you're ready to run a task.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.headline)
                    .multilineTextAlignment(.center)

                Button(action: onContinue) {
                    Text("Continue (\(secondsRemaining)s)")
                        .font(.headline)
                        .frame(maxWidth: 320)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            VStack(spacing: 12) {
                Label(
                    "Signal quality is good enough to proceed, though some sensors (shown in yellow above) " +
                    "could be better. You can continue now, or reposition the headset and check again.",
                    systemImage: "checkmark.circle.fill"
                )
                .foregroundStyle(.yellow)
                .font(.headline)
                .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Button(action: onCheckAgain) {
                        Text("Check Signals Again")
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.bordered)

                    Button(action: onContinue) {
                        Text("Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: 320)
            }
        }
    }

    /// Combined fNIRS + EEG quality table: rows are sensor pairs (short/long fNIRS, anterior/
    /// temporal EEG), columns are Left/Right, replacing the old single-column list that put
    /// values at the far edges of the view.
    private var qualityTable: some View {
        Grid(alignment: .center, horizontalSpacing: 20, verticalSpacing: 10) {
            GridRow {
                Text("")
                Text("Left").font(.caption.bold()).foregroundStyle(.secondary)
                Text("Right").font(.caption.bold()).foregroundStyle(.secondary)
            }

            Divider().gridCellColumns(3)

            GridRow {
                Text("fNIRS (short)").font(.subheadline).gridColumnAlignment(.leading)
                fnirsCell(.leftShort)
                fnirsCell(.rightShort)
            }
            GridRow {
                Text("fNIRS (long)").font(.subheadline)
                fnirsCell(.leftLong)
                fnirsCell(.rightLong)
            }
            GridRow {
                Text("EEG (AF7/AF8)").font(.subheadline)
                eegCell(.af7)
                eegCell(.af8)
            }
            GridRow {
                Text("EEG (TP9/TP10)").font(.subheadline)
                eegCell(.tp9)
                eegCell(.tp10)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal)
    }

    @ViewBuilder
    private func fnirsCell(_ channel: MuseFNIRSChannel) -> some View {
        if let quality = report.fnirs?.quality(for: channel) {
            qualityValueCell(level: quality.level, valueText: String(format: "SCI %.2f", quality.sci))
        } else {
            Text("—").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func eegCell(_ electrode: MuseEEGElectrode) -> some View {
        if !report.eeg.isPlaceholder, let quality = report.eeg.quality(for: electrode) {
            qualityValueCell(level: quality.level, valueText: String(format: "%.0f µV", quality.stdMicrovolts))
        } else {
            Text("—").foregroundStyle(.secondary)
        }
    }

    private func qualityValueCell(level: MuseSignalQualityLevel, valueText: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: iconName(for: level))
                .foregroundStyle(qualityColor(level))
            Text(valueText)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private func iconName(for level: MuseSignalQualityLevel) -> String {
        switch level {
        case .excellent: return "checkmark.circle.fill"
        case .good: return "exclamationmark.triangle.fill"
        case .poor: return "xmark.circle.fill"
        }
    }

    private var repositionInstructions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Reposition the headset", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)

            if report.eeg.isLikelyUpsideDown {
                Text(
                    "The headband appears to be worn upside down (or is off your head). Flip it so the fNIRS " +
                    "sensor pods sit low on your forehead and the wider band is across the back of your head, " +
                    "then check again."
                )
                .font(.callout)
                .foregroundStyle(.secondary)
            }

            if let fnirs = report.fnirs, !fnirs.allGood {
                Text(
                    "One or more optical channels (shown in red above) are below the SCI \(sciPoorThresholdText) " +
                    "quality threshold. Try adjusting the headband so it sits flat against your forehead, make " +
                    "sure hair is moved out from under the sensor pods, and snug the band slightly, then check " +
                    "again."
                )
                .font(.callout)
                .foregroundStyle(.secondary)
            }

            if !report.eeg.isPlaceholder && !report.eeg.allElectrodesGood && !report.eeg.isLikelyUpsideDown {
                Text(
                    "One or more EEG electrodes (shown in red above) are noisier than the \(eegPoorThresholdText) " +
                    "µV quality threshold, suggesting poor skin contact. Make sure hair is moved out from under " +
                    "the electrodes and the band is snug, then check again."
                )
                .font(.callout)
                .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal)
    }
}

/// Shown after repeated failed signal checks so data collection can proceed with poor signal.
struct ContinueAnywayPrompt: View {
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text("Signal quality still does not pass after \(PsychoPyDeviceManager.failedSignalChecksBeforeOverride) attempts. You may continue with data collection anyway, but data quality may be reduced.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(action: action) {
                Text("Continue Anyway")
                    .font(.headline)
                    .frame(maxWidth: 320)
                    .padding()
            }
            .buttonStyle(.bordered)
            .tint(.orange)
        }
    }
}
