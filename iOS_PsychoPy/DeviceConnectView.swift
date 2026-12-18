//
//  DeviceConnectView.swift
//  iOS_PsychoPy
//
//  Scans for supported BLE devices, lets the user choose one, and runs its signal-quality check.
//

import SwiftUI
import MuseKit

struct DeviceConnectView: View {
    @EnvironmentObject private var deviceManager: PsychoPyDeviceManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            header

            deviceList

            statusFooter
        }
        .padding(24)
        .navigationTitle("Connect Device")
        .inlineNavigationTitleIfAvailable()
        .onAppear { deviceManager.startScanning() }
        .onDisappear { deviceManager.stopScanning() }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "dot.radiowaves.left.and.right")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Find a Recording Device")
                .font(.title2.bold())
            Text("Power on a supported Muse or Mendi device and keep it nearby. SereniBrain is offered when both BLE components are in range.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder
    private var deviceList: some View {
        switch deviceManager.connectionState {
        case .idle, .scanning:
            List(deviceManager.discoveredDevices) { device in
                Button {
                    deviceManager.connect(to: device)
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(device.kind.displayName).font(.headline)
                            Text("\(device.name) · RSSI \(device.rssi)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if deviceManager.discoveredDevices.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Searching for Muse and Mendi devices…")
                            .foregroundStyle(.secondary)
                    }
                }
            }

        case .connecting:
            ProgressView("Connecting…")

        case .connected, .checkingSignal, .ready:
            connectedContent

        case .failed(let message):
            ContentUnavailableView(
                "Connection Problem",
                systemImage: "exclamationmark.triangle",
                description: Text(message)
            )
            Button("Try Again") {
                deviceManager.startScanning()
            }
            .buttonStyle(.bordered)
        }
    }

    private var connectedContent: some View {
        VStack(spacing: 20) {
            Label(
                deviceManager.connectedDeviceName ?? "Recording device",
                systemImage: "checkmark.seal.fill"
            )
            .foregroundStyle(.green)
            .font(.headline)

            switch deviceManager.connectionState {
            case .checkingSignal(let secondsRemaining):
                VStack(spacing: 16) {
                    if deviceManager.selectedKind == .muse {
                        MuseFaceQualityView(fnirs: nil, eeg: nil, isChecking: true)
                    } else {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 48))
                            .foregroundStyle(.tint)
                    }
                    ProgressView()
                    Text("Collecting data… \(secondsRemaining)s remaining")
                        .foregroundStyle(.secondary)
                }

            case .ready:
                if deviceManager.selectedKind == .muse, let report = deviceManager.lastSignalQualityReport {
                    MuseSignalQualityResultView(
                        report: report,
                        onCheckAgain: runSignalCheck,
                        onContinue: { dismiss() }
                    )
                } else if let report = deviceManager.alternateSignalQualityReport {
                    MuseSignalQualityResultView.AlternateSignalQualityResultView(
                        report: report,
                        onCheckAgain: runSignalCheck,
                        onContinue: { dismiss() }
                    )
                } else {
                    Label("Signal Quality: Good", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.headline)
                }

            default:
                if deviceManager.selectedKind == .muse, let report = deviceManager.lastSignalQualityReport {
                    MuseSignalQualityResultView(
                        report: report,
                        onCheckAgain: runSignalCheck,
                        onContinue: { dismiss() },
                        onContinueAnyway: continueAnywayAction
                    )
                } else if let report = deviceManager.alternateSignalQualityReport {
                    MuseSignalQualityResultView.AlternateSignalQualityResultView(
                        report: report,
                        onCheckAgain: runSignalCheck,
                        onContinue: { dismiss() },
                        onContinueAnyway: continueAnywayAction
                    )
                } else {
                    Button(action: runSignalCheck) {
                        Text("Check Signals")
                            .font(.headline)
                            .frame(maxWidth: 320)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    if let continueAnywayAction {
                        ContinueAnywayPrompt(action: continueAnywayAction)
                    }
                }
                if let dataError = deviceManager.dataError {
                    Text(dataError)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func runSignalCheck() {
        deviceManager.runSignalCheck(duration: 20) { _ in }
    }

    /// Non-nil once the user has failed enough signal checks to be allowed to proceed anyway.
    private var continueAnywayAction: (() -> Void)? {
        guard deviceManager.canOverridePoorSignal else { return nil }
        return {
            deviceManager.continueDespitePoorSignal()
            dismiss()
        }
    }

    private var statusFooter: some View {
        Group {
            switch deviceManager.connectionState {
            case .scanning:
                Text("Scanning for available devices…")
            case .idle:
                Text(" ")
            default:
                EmptyView()
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

#Preview {
    NavigationStack {
        DeviceConnectView()
            .environmentObject(PsychoPyDeviceManager())
    }
}
