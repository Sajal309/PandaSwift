import Foundation

extension DataFrame {

    public func join(
        _ other: DataFrame,
        on: String? = nil,
        how: JoinType = .left,
        lsuffix: String = "_x",
        rsuffix: String = "_y"
    ) -> DataFrame? {
        if let on = on {
            return merge(other, on: [on], how: how, suffixes: (lsuffix, rsuffix)) as DataFrame?
        }

        return try? merge(
            other,
            how: how,
            leftIndex: true,
            rightIndex: true,
            suffixes: (lsuffix, rsuffix)
        )
    }
}
