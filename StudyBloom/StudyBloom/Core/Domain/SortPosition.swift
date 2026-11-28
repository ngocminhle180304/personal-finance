import Foundation

/// Sparse floating-point ordering so inserting/reordering touches one record.
enum SortPosition {
    static let step: Double = 1024
    /// Below this gap a midpoint loses precision and the list must be rebalanced.
    static let minimumGap: Double = 1e-6

    static func appended(after last: Double?) -> Double {
        (last ?? 0) + step
    }

    static func prepended(before first: Double?) -> Double {
        (first ?? step * 2) - step
    }

    /// Midpoint between neighbours; nil means "rebalance first".
    static func between(_ lower: Double?, _ upper: Double?) -> Double? {
        switch (lower, upper) {
        case (nil, nil): return step
        case (let l?, nil): return appended(after: l)
        case (nil, let u?): return prepended(before: u)
        case (let l?, let u?):
            guard u - l > minimumGap * 2 else { return nil }
            return l + (u - l) / 2
        }
    }

    /// Evenly spaced positions for `count` items, preserving order.
    static func rebalanced(count: Int) -> [Double] {
        guard count > 0 else { return [] }
        return (1...count).map { Double($0) * step }
    }
}
