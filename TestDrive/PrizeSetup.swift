import SwiftUI

/// Edits each mode independently so switching modes preserves unfinished changes.
struct PrizeSetup: View {
    private enum Field { case points, winners }

    @State private var isCombined: Bool
    @State private var input: String
    @State private var selectedRow: String
    @State private var payInput: String
    @State private var payRows: String
    @FocusState private var field: Field?

    let lastResult: Int?
    let play: ([[Int]], [Int]?) -> Void

    // MARK: - Initializer

    init(
        points: [Int], winner: Int?, paySpins: [[Int]], payWinners: [Int]?,
        isCombined: Bool, lastResult: Int?, play: @escaping ([[Int]], [Int]?) -> Void
    ) {
        _isCombined = State(initialValue: isCombined)
        _input = State(initialValue: Self.format([points]))
        _selectedRow = State(initialValue: Self.formatWinners(winner.map { [$0] }))
        _payInput = State(initialValue: Self.format(paySpins))
        _payRows = State(initialValue: Self.formatWinners(payWinners))
        self.lastResult = lastResult
        self.play = play
    }

    // MARK: - Body

    var body: some View {
        let draft = Draft(
            input: isCombined ? payInput : input,
            selection: isCombined ? payRows : selectedRow,
            combined: isCombined
        )
        NavigationStack {
            Form {
                Picker("Mode", selection: $isCombined) {
                    Text("Single spin").tag(false)
                    Text("Pay spins").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                if let lastResult {
                    LabeledContent("Last result", value: "\(lastResult.formatted()) points")
                }

                Section {
                    if let batch = draft.batch {
                        Text("\(batch.count) spins • \(batch.range.lowerBound.formatted())–\(batch.range.upperBound.formatted()) pts")
                            .font(.headline)
                            .foregroundStyle(.tint)
                    }
                    TextField("Point values", text: isCombined ? $payInput : $input, axis: .vertical)
                        .lineLimit(isCombined ? 4...10 : 3...8)
                        .keyboardType(.numbersAndPunctuation)
                        .focused($field, equals: .points)
                } header: {
                    Text(isCombined ? "Points per spin" : "Point values")
                } footer: {
                    if let issue = draft.pointIssue {
                        Text(issue).foregroundStyle(.red)
                    } else if isCombined {
                        Text("Enter one spin per line, with points separated by commas. One tile from each line adds to the total.")
                    } else {
                        Text("Separate whole numbers with commas or spaces. Repeat a value to give it more tiles.")
                    }
                }

                Section {
                    TextField("Random", text: isCombined ? $payRows : $selectedRow, axis: .vertical)
                        .lineLimit(1...4)
                        .keyboardType(isCombined ? .numbersAndPunctuation : .numberPad)
                        .focused($field, equals: .winners)
                        .accessibilityLabel(isCombined ? "Winning tiles" : "Winning tile")
                } header: {
                    Text(isCombined ? "Winning tiles" : "Winning tile")
                } footer: {
                    if let issue = draft.winnerIssue {
                        Text(issue).foregroundStyle(.red)
                    } else if isCombined {
                        Text("Enter one tile number per spin, starting at 1. Separate them with commas or leave blank for random picks.")
                    } else if let points = draft.spins.first {
                        Text("Enter a tile from 1 to \(points.count), or leave blank for a random spin.")
                    }
                }

                Button {
                    play(draft.spins, draft.winners)
                } label: {
                    Text("Open wheel").bold().frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .disabled(draft.pointIssue != nil || draft.winnerIssue != nil)

                if isCombined {
                    Button("Restore Pay example") {
                        payInput = Self.format(PayExample.spins)
                        payRows = Self.formatWinners(PayExample.winners)
                    }
                }
            }
            .navigationTitle("Spin and Win")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .keyboard) {
                    Button("Done") { field = nil }
                }
            }
        }
    }

    // MARK: - Editing

    private static func format(_ spins: [[Int]]) -> String {
        spins.map { $0.map(String.init).joined(separator: ", ") }.joined(separator: "\n")
    }

    private static func formatWinners(_ winners: [Int]?) -> String {
        winners?.map { String($0 + 1) }.joined(separator: ", ") ?? ""
    }

    /// Validates the displayed one-based tile numbers before converting to indices.
    struct Draft {
        var spins: [[Int]] = []
        var winners: [Int]?
        var batch: PaySpinBatch?
        var pointIssue: LocalizedStringKey?
        var winnerIssue: LocalizedStringKey?

        init(input: String, selection: String, combined: Bool) {
            let lines = combined
                ? input.trimmingCharacters(in: .newlines).split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
                : [input[...]]
            for (index, line) in lines.enumerated() {
                let tokens = combined
                    ? line.split(separator: ",", omittingEmptySubsequences: false)
                    : line.split { $0 == "," || $0.isWhitespace }
                let values = tokens.compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
                guard !values.isEmpty, values.count == tokens.count,
                      !combined || values.allSatisfy({ $0 >= 0 }) else {
                    pointIssue = combined
                        ? "On line \(index + 1), enter whole numbers of 0 or more, separated by commas."
                        : "Enter at least one whole number."
                    return
                }
                spins.append(values)
            }

            if combined {
                guard spins.count >= 2 else {
                    pointIssue = "Enter at least two spins on separate lines."
                    return
                }
                batch = PaySpinBatch(spins: spins)
                guard batch != nil else {
                    pointIssue = "The combined total is too large. Use smaller point values."
                    return
                }
            }

            guard !selection.allSatisfy(\.isWhitespace) else { return }
            let rows = selection.split(separator: ",", omittingEmptySubsequences: false)
            guard rows.count == spins.count else {
                winnerIssue = combined
                    ? "Enter \(spins.count) winning tile numbers or clear the field for random picks."
                    : "Enter one winning tile number or leave blank for a random spin."
                return
            }
            var indices: [Int] = []
            for (index, row) in rows.enumerated() {
                let count = spins[index].count
                guard let tile = Int(row.trimmingCharacters(in: .whitespacesAndNewlines)),
                      (1...count).contains(tile) else {
                    winnerIssue = combined
                        ? "For spin \(index + 1), choose a tile from 1 to \(count)."
                        : "Choose a tile from 1 to \(count), or leave blank for a random spin."
                    return
                }
                indices.append(tile - 1)
            }
            winners = indices
        }
    }
}
