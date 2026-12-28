//
//  ClearOfFold.swift
//  Sujud
//
//  Keeps content that doesn't scroll off the fold of iPhone Duo.
//

import SwiftUI

extension View {
    /// Gives this view the larger side of the fold while iPhone Duo is
    /// partly folded, and all the space there is otherwise.
    @ViewBuilder
    func clearOfFold() -> some View {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            modifier(ClearOfFold())
        } else {
            self
        }
        #else
        self
        #endif
    }
}

#if os(iOS)
@available(iOS 27.1, *)
private struct ClearOfFold: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { proxy in
            // Only there while the phone is partly folded, not when it's flat.
            let fold = proxy.reservedRegions(kind: .division).first?.frame
            let area = FoldLayout.area(in: proxy.size, clearOf: fold)
            content
                .frame(width: area.width, height: area.height)
                // Padding rather than an offset, so it flips in right-to-left
                // languages as the fold's frame does.
                .padding(.leading, area.minX)
                .padding(.top, area.minY)
                .animation(.smooth, value: area)
        }
    }
}
#endif

nonisolated enum FoldLayout {
    /// The larger part of `size` on one side of `fold`: the leading or top
    /// one if they're equal, and all of it if there's no fold.
    static func area(in size: CGSize, clearOf fold: CGRect?) -> CGRect {
        let whole = CGRect(origin: .zero, size: size)
        guard let fold = fold?.intersection(whole), !fold.isEmpty else { return whole }
        if fold.height > fold.width {
            let before = CGRect(x: 0, y: 0, width: fold.minX, height: size.height)
            let after = CGRect(x: fold.maxX, y: 0, width: size.width - fold.maxX, height: size.height)
            return after.width > before.width ? after : before
        } else {
            let above = CGRect(x: 0, y: 0, width: size.width, height: fold.minY)
            let below = CGRect(x: 0, y: fold.maxY, width: size.width, height: size.height - fold.maxY)
            return below.height > above.height ? below : above
        }
    }
}
