public import Foundation

/// Picks the hidden browser panes to discard so the memory held by hidden web
/// content fits a budget, starting with the pane hidden longest, like a
/// Chrome tab discard (https://github.com/manaflow-ai/cmux/issues/15069).
///
/// Panes can share a WebContent process, which frees its memory only once no
/// pane uses it, so the process is the unit of eviction. A process that also
/// backs a visible pane is not hidden memory and is never counted.
///
/// A WebContent footprint misses the tiles each live page keeps rendered in
/// cmux and the GPU, so the planner also caps how many hidden panes keep a
/// live page, however little their processes measure.
public struct BrowserHiddenWebViewMemoryBudgetPlanner: Sendable {
    public struct Pane: Equatable, Sendable {
        public let id: UUID
        /// The pane's live WebContent process, or nil when it has none.
        public let processID: Int?
        public let isVisible: Bool
        public let hiddenAt: Date?
        /// Whether the pane may be discarded now.
        public let isEvictable: Bool

        public init(id: UUID, processID: Int?, isVisible: Bool, hiddenAt: Date?, isEvictable: Bool) {
            self.id = id
            self.processID = processID
            self.isVisible = isVisible
            self.hiddenAt = hiddenAt
            self.isEvictable = isEvictable
        }
    }

    public struct Plan: Equatable, Sendable {
        /// Physical memory held by processes that back only hidden panes.
        public let hiddenFootprintBytes: UInt64
        /// The same after the planned discards.
        public let remainingHiddenFootprintBytes: UInt64
        /// Panes to discard, hidden longest first.
        public let panesToDiscard: [UUID]
    }

    public let budgetBytes: UInt64
    /// Hidden panes that may keep a live page, whatever their processes measure.
    public let maximumLiveHiddenPanes: Int

    public init(budgetBytes: UInt64, maximumLiveHiddenPanes: Int = .max) {
        self.budgetBytes = budgetBytes
        self.maximumLiveHiddenPanes = max(0, maximumLiveHiddenPanes)
    }

    public init(budgetMB: Int, maximumLiveHiddenPanes: Int = .max) {
        let megabytes = max(0, budgetMB)
        let budgetBytes = megabytes > Int.max / 1_048_576
            ? UInt64.max
            : UInt64(megabytes) * 1_048_576
        self.init(budgetBytes: budgetBytes, maximumLiveHiddenPanes: maximumLiveHiddenPanes)
    }

    /// - Parameter footprintBytes: The physical footprint of a process, or
    ///   nil when it cannot be measured. Called only for hidden processes.
    public func plan(panes: [Pane], footprintBytes: (Int) -> UInt64?) -> Plan {
        let visibleProcessIDs = Set(panes.filter(\.isVisible).compactMap(\.processID))
        var hiddenPanesByProcess: [Int: [Pane]] = [:]
        for pane in panes where !pane.isVisible {
            guard let processID = pane.processID, !visibleProcessIDs.contains(processID) else { continue }
            hiddenPanesByProcess[processID, default: []].append(pane)
        }
        var footprints: [Int: UInt64] = [:]
        for processID in hiddenPanesByProcess.keys {
            footprints[processID] = footprintBytes(processID)
        }
        let hiddenFootprintBytes = footprints.values.reduce(0, +)

        // A process is as old as its most recently hidden pane.
        let evictableProcesses = hiddenPanesByProcess
            .filter { processID, panes in
                (footprints[processID] ?? 0) > 0 && panes.allSatisfy(\.isEvictable)
            }
            .map { processID, panes in
                (
                    processID: processID,
                    hiddenAt: panes.map { $0.hiddenAt ?? .distantFuture }.max() ?? .distantFuture,
                    paneIDs: panes.map(\.id)
                )
            }
            .sorted { ($0.hiddenAt, $0.processID) < ($1.hiddenAt, $1.processID) }

        var remainingBytes = hiddenFootprintBytes
        var panesToDiscard: [UUID] = []
        for process in evictableProcesses {
            guard remainingBytes > budgetBytes else { break }
            panesToDiscard += process.paneIDs
            remainingBytes -= footprints[process.processID] ?? 0
        }

        // Past the cap, discard the panes hidden longest one at a time. This
        // includes panes sharing a visible pane's process, which the budget
        // never sees, since each discard still frees that page's tiles.
        let budgetDiscards = Set(panesToDiscard)
        let liveHiddenPanes = panes.filter { pane in
            !pane.isVisible && pane.processID != nil && !budgetDiscards.contains(pane.id)
        }
        let excess = liveHiddenPanes.count - maximumLiveHiddenPanes
        if excess > 0 {
            let capDiscards = liveHiddenPanes
                .filter(\.isEvictable)
                .sorted {
                    ($0.hiddenAt ?? .distantFuture, $0.id.uuidString)
                        < ($1.hiddenAt ?? .distantFuture, $1.id.uuidString)
                }
                .prefix(excess)
                .map(\.id)
            panesToDiscard += capDiscards
            // A hidden process frees its memory once all of its panes go.
            let discarded = Set(panesToDiscard)
            for (processID, panes) in hiddenPanesByProcess
            where panes.contains(where: { capDiscards.contains($0.id) })
                && panes.allSatisfy({ discarded.contains($0.id) }) {
                remainingBytes -= footprints[processID] ?? 0
            }
        }
        return Plan(
            hiddenFootprintBytes: hiddenFootprintBytes,
            remainingHiddenFootprintBytes: remainingBytes,
            panesToDiscard: panesToDiscard
        )
    }
}
