//
//  TaskSelectionView.swift
//  iOS_PsychoPy
//
//  Lets the user pick a PsychoJS .js task from the editable Documents folder and run it. This is the same
//  selection UI that used to live directly in ContentView (the app's original
//  "Welcome" screen), now reached via the "Run Tasks" button once a Muse device
//  is connected and ready.
//

import SwiftUI
import MuseKit

struct TaskSelectionView: View {
    @EnvironmentObject private var deviceManager: PsychoPyDeviceManager
    @State private var tasks: [PsychoPyTask] = []
    @State private var selectedTask: PsychoPyTask?
    @State private var taskLibraryError: String?

    var body: some View {
        VStack(spacing: 28) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 64))
                .foregroundStyle(.tint)

            VStack(spacing: 8) {
                Text("Select a Task")
                    .font(.largeTitle.bold())
                Text("Choose a JavaScript experiment to run on this device.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Text("Connect the iPad to a computer and open the app under Finder's Files tab. Add .js tasks to PsychoPyTasks and their resources to task_Data.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)

            Menu {
                ForEach(tasks) { task in
                    Button {
                        selectedTask = task
                    } label: {
                        if selectedTask == task {
                            Label(task.fileName, systemImage: "checkmark")
                        } else {
                            Text(task.fileName)
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedTask?.fileName ?? "Select a .js task")
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                }
                .padding()
                .frame(maxWidth: 440)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled(tasks.isEmpty)

            if let description = selectedTask?.configuration.description, !description.isEmpty {
                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
            }

            if let taskLibraryError {
                Text(taskLibraryError)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            } else if tasks.isEmpty {
                Text("No JavaScript tasks were found in PsychoPyTasks.")
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            NavigationLink {
                if let selectedTask {
                    PsychoPyTaskView(task: selectedTask)
                        .environmentObject(deviceManager)
                }
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: 440)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedTask == nil)
        }
        .padding(32)
        .navigationTitle("Run Tasks")
        .inlineNavigationTitleIfAvailable()
        .onAppear(perform: refreshTasks)
    }

    private func refreshTasks() {
        do {
            tasks = try PsychoPyTaskLibrary.availableTasks()
            taskLibraryError = nil
            if let selectedTask, !tasks.contains(selectedTask) {
                self.selectedTask = nil
            }
        } catch {
            tasks = []
            selectedTask = nil
            taskLibraryError = "Could not prepare the editable PsychoPyTasks folder: \(error.localizedDescription)"
        }
    }
}

#Preview {
    NavigationStack {
        TaskSelectionView()
            .environmentObject(PsychoPyDeviceManager())
    }
}
