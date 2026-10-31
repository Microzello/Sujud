//
//  CityPicker.swift
//  SujudTV
//
//  For when Location Services are off: search for a city with the
//  on-screen keyboard and choose it from Apple Maps' suggestions.
//

import MapKit
import SwiftUI

struct CityPicker: View {
    @Environment(LocationService.self) private var locationService
    @Environment(\.dismiss) private var dismiss
    @State private var search = CitySearch()

    var body: some View {
        NavigationStack {
            List(search.results, id: \.self) { result in
                Button {
                    Task { await choose(result) }
                } label: {
                    VStack(alignment: .leading) {
                        Text(result.title)
                        if !result.subtitle.isEmpty {
                            Text(result.subtitle)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $search.query, prompt: Text("Search for a City"))
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func choose(_ result: MKLocalSearchCompletion) async {
        let request = MKLocalSearch.Request(completion: result)
        guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else { return }
        locationService.choose(item.placemark.coordinate)
        dismiss()
    }
}

/// Suggestions for the text typed so far.
@MainActor
@Observable
private final class CitySearch: NSObject, MKLocalSearchCompleterDelegate {
    var query = "" {
        didSet { completer.queryFragment = query }
    }
    private(set) var results: [MKLocalSearchCompletion] = []
    @ObservationIgnored private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
        if #available(tvOS 18, *) {
            // Cities and towns, without their streets.
            completer.addressFilter = MKAddressFilter(including: .locality)
        }
    }

    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        MainActor.assumeIsolated {
            results = query.isEmpty ? [] : completer.results
        }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        MainActor.assumeIsolated {
            results = []
        }
    }
}
