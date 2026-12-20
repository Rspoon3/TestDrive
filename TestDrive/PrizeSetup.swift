import SwiftUI

/// Lets testers change both the prize order and an optional predetermined outcome.
struct PrizeSetup: View {
    @State private var input: String
    @State private var selectedRow: String
    let lastResult: Int?
    let play: ([Int], Int?) -> Void

    private var values: [Int]? {
        let tokens = input.split { $0 == "," || $0.isWhitespace }
        let values = tokens.compactMap { Int($0) }
        return values.count == tokens.count && !values.isEmpty ? values : nil
    }

    init(points: [Int], winner: Int?, lastResult: Int?, play: @escaping ([Int], Int?) -> Void) {
        _input = State(initialValue: points.map(String.init).joined(separator: ", "))
        _selectedRow = State(initialValue: winner.map { String($0 + 1) } ?? "")
        self.lastResult = lastResult
        self.play = play
    }

    var body: some View {
        let entries = values
        let row = Int(selectedRow)
        let validRow = selectedRow.isEmpty || (row ?? 0) > 0 && (row ?? 0) <= (entries?.count ?? 0)
        NavigationStack {
            Form {
                if let lastResult {
                    LabeledContent("Last spin", value: "\(lastResult) points")
                }
                Section {
                    TextField("Point values", text: $input, axis: .vertical)
                        .lineLimit(3...8)
                        .keyboardType(.numbersAndPunctuation)
                } header: {
                    Text("Point values")
                } footer: {
                    Text("Separate whole numbers with commas or spaces. Repeat a value to give it more tiles.")
                }

                Section {
                    LabeledContent("Winning tile") {
                        TextField("Random", text: $selectedRow)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.numberPad)
                    }
                } footer: {
                    if let entries {
                        Text("Enter a tile from 1 to \(entries.count), or leave blank for a random spin.")
                    } else {
                        Text("Enter at least one valid point value.")
                    }
                }

                Button {
                    if let entries { play(entries, row.map { $0 - 1 }) }
                } label: {
                    Text("Open wheel").bold().frame(maxWidth: .infinity)
                }
                .disabled(entries == nil || !validRow)
            }
            .navigationTitle("Spin and Win")
            .scrollDismissesKeyboard(.interactively)
        }
    }
}
