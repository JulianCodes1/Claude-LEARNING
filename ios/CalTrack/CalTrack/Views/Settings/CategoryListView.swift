import SwiftUI
import SwiftData

/// Manage the colored "calendars" events can belong to.
struct CategoryListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \EventCategory.sortIndex) private var categories: [EventCategory]

    @State private var editing: EventCategory?
    @State private var isCreating = false

    var body: some View {
        List {
            Section {
                ForEach(categories) { category in
                    HStack {
                        Circle()
                            .fill(Color(hex: category.colorHex))
                            .frame(width: 14, height: 14)
                        Text(category.name)
                        Spacer()
                        Button {
                            category.isVisible.toggle()
                            try? context.save()
                        } label: {
                            Image(systemName: category.isVisible ? "eye" : "eye.slash")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(category.isVisible ? "Hide \(category.name)" : "Show \(category.name)")
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editing = category }
                }
                .onDelete(perform: delete)
            } footer: {
                Text("Hidden calendars keep their events but stay off the month view. Deleting a calendar keeps its events and clears their color.")
            }

            Section {
                Button {
                    isCreating = true
                } label: {
                    Label("Add Calendar", systemImage: "plus")
                }
            }
        }
        .navigationTitle("Calendars")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { category in
            CategoryEditorView(category: category)
        }
        .sheet(isPresented: $isCreating) {
            CategoryEditorView(category: nil, sortIndex: categories.count)
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(categories[index])
        }
        try? context.save()
    }
}

struct CategoryEditorView: View {
    let category: EventCategory?
    var sortIndex: Int = 0

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var colorHex: String = Color.categoryHexOptions.first ?? "0A84FF"

    private let columns = Array(repeating: GridItem(.flexible()), count: 5)

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Calendar name", text: $name)
                }
                Section("Color") {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Color.categoryHexOptions, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 34, height: 34)
                                .overlay {
                                    if hex == colorHex {
                                        Circle().stroke(Color.primary, lineWidth: 2.5).padding(-4)
                                    }
                                }
                                .onTapGesture { colorHex = hex }
                                .accessibilityLabel("Color \(hex)")
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle(category == nil ? "New Calendar" : "Edit Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let category {
                    name = category.name
                    colorHex = category.colorHex
                }
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let category {
            category.name = trimmed
            category.colorHex = colorHex
        } else {
            context.insert(EventCategory(name: trimmed, colorHex: colorHex, sortIndex: sortIndex))
        }
        try? context.save()
        dismiss()
    }
}
