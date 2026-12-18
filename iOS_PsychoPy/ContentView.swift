//
//  ContentView.swift
//  iOS_PsychoPy
//
//  Created by Theodore Huppert on 9/15/26.
//

import SwiftUI
import MuseKit

/// The app's welcome screen: connect a supported acquisition device, then run a task. Branded for
/// Stony Brook University ("SBU Brain Viewer") with the `SBU_Brain` asset and a black color
/// scheme accented with SBU red.
struct ContentView: View {
    @StateObject private var deviceManager = PsychoPyDeviceManager()
    /// Observed so the selected device is stopped and released when the app is backgrounded --
    /// iOS gives no reliable "app is closing" callback, so `.background` is the standard place to
    /// do BLE cleanup through the device coordinator, which stops acquisition and resets
    /// connection state.
    @Environment(\.scenePhase) private var scenePhase

    /// Stony Brook University's brand red (#990000, "Seawolves Red").
    private static let sbuRed = Color(red: 0.6, green: 0, blue: 0)

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 24) {
                    Spacer(minLength: 8)

                    Image("SBU_Brain")
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 160)

                    VStack(spacing: 6) {
                        Text("SBU Brain Viewer")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)
                        Text("Connect a Muse, Mendi, or Mendi-SereniBrain device, then choose a JavaScript experiment to run.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                    }

                    VStack(spacing: 16) {
                        NavigationLink {
                            DeviceConnectView()
                                .environmentObject(deviceManager)
                        } label: {
                            Label("Connect Device", systemImage: "dot.radiowaves.left.and.right")
                                .font(.headline)
                                .frame(maxWidth: 440)
                                .padding()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Self.sbuRed)

                        NavigationLink {
                            TaskSelectionView()
                                .environmentObject(deviceManager)
                        } label: {
                            Label("Run Tasks", systemImage: "play.fill")
                                .font(.headline)
                                .frame(maxWidth: 440)
                                .padding()
                        }
                        .buttonStyle(.bordered)
                        .tint(Self.sbuRed)
                        .disabled(!deviceManager.isDeviceReady)
                    }

                    deviceStatus

                    Spacer()

                    footer
                }
                .padding(32)
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                // App is being backgrounded -- stop and release the selected device rather
                // than leaving it connected/streaming with nobody listening.
                deviceManager.disconnect()
            }
        }
    }

    @ViewBuilder
    private var deviceStatus: some View {
        if deviceManager.isDeviceReady {
            Label(
                "Connected: \(deviceManager.connectedDeviceName ?? "device")",
                systemImage: "checkmark.seal.fill"
            )
            .foregroundStyle(.green)
        } else {
            Label("No recording device connected", systemImage: "exclamationmark.circle")
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    private var footer: some View {
        VStack(spacing: 2) {
            Text("Copyright 2026 Stony Brook University")
            Text("Written by Dr. Ted Huppert")
        }
        .font(.caption2)
        .foregroundStyle(.white.opacity(0.45))
        .multilineTextAlignment(.center)
    }
}

#Preview {
    ContentView()
}
